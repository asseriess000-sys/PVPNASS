// Package bridge owns a single TUN instance. Probes never open listening ports.
package bridge

import (
	"context"
	"errors"
	"net"
	"net/http"
	"online.pvpnass.client/windows-helper/probe"
	"os"
	"strconv"
	"strings"
	"sync"
	"time"

	"github.com/xtls/libxray/xray"
	xnet "github.com/xtls/xray-core/common/net"
	"github.com/xtls/xray-core/common/session"
	"github.com/xtls/xray-core/core"
	"github.com/xtls/xray-core/features/outbound"
	"github.com/xtls/xray-core/features/routing"
	"github.com/xtls/xray-core/features/stats"
	"google.golang.org/protobuf/proto"
)

var mu sync.Mutex
var running *core.Instance
var mobile *mobilePool
var invalid = errors.New("profile")
var probes sync.Map

func Version() string { return xray.XrayVersion() }

func SetAssets(path string) error { return os.Setenv("XRAY_LOCATION_ASSET", path) }

// Profile живёт ровно один сеанс службы. До получения TUN возможен только
// разбор. На смене сети копируем protobuf, чтобы заново не читать JSON
// и не переносить изменённый мобильный балансировщик в профиль Wi-Fi.
type Profile struct {
	config *core.Config
}

func Prepare(config string) *Profile {
	c, err := core.LoadConfig("json", strings.NewReader(config))
	if err != nil || c == nil {
		return nil
	}
	return &Profile{config: c}
}

func Test(config string) bool { return Prepare(config) != nil }

func (p *Profile) copyConfig() *core.Config {
	return proto.Clone(p.config).(*core.Config)
}

func open(c *core.Config, adaptive, providerFirst bool) (*core.Instance, *mobilePool, error) {
	var pool *mobilePool
	if adaptive {
		pool = preparePool(c, providerFirst)
	}
	reusable := isolateWebSocketTCP(c)
	s, err := core.New(c)
	if err != nil {
		return nil, nil, invalid
	}
	m, _ := s.GetFeature(outbound.ManagerType()).(outbound.Manager)
	for _, tag := range reusable {
		if wrapHandler(m, tag, withReuse) != nil {
			_ = s.Close()
			return nil, nil, invalid
		}
	}
	if pool != nil {
		r, _ := s.GetFeature(routing.RouterType()).(routing.BalancerOverrider)
		if pool.bind(r) != nil || pool.observe(m) != nil {
			_ = s.Close()
			return nil, nil, invalid
		}
	}
	if err = s.Start(); err != nil {
		_ = s.Close()
		return nil, nil, invalid
	}
	return s, pool, nil
}

func (p *Profile) Start(fd int, adaptive, providerFirst bool) error {
	mu.Lock()
	defer mu.Unlock()
	if running != nil || fd <= 0 || p == nil || p.config == nil {
		return invalid
	}
	if err := os.Setenv("XRAY_TUN_FD", strconv.Itoa(fd)); err != nil {
		return invalid
	}
	defer os.Unsetenv("XRAY_TUN_FD")
	var err error
	running, mobile, err = open(p.copyConfig(), adaptive, providerFirst)
	return err
}

func Stop() error {
	mu.Lock()
	defer mu.Unlock()
	if running == nil {
		return nil
	}
	s := running
	running, mobile = nil, nil
	if s.Close() != nil {
		return errors.New("stop")
	}
	return nil
}

// Один счётчик на TUN: балансировщики и цепочки выходов не удваивают байты.
func QueryStats(up bool) int64 {
	mu.Lock()
	defer mu.Unlock()
	if running == nil || !running.IsRunning() {
		return -1
	}
	m, ok := running.GetFeature(stats.ManagerType()).(stats.Manager)
	if !ok {
		return 0
	}
	read := func(direction string) int64 {
		if count := m.GetCounter("inbound>>>tun-in>>>traffic>>>" + direction); count != nil {
			return count.Value()
		}
		return 0
	}
	if up {
		return read("uplink")
	}
	down := read("downlink")
	if mobile != nil {
		var sent, received int64
		if !mobile.tracking {
			sent = read("uplink")
			tag := mobile.targets[mobile.index]
			if c := m.GetCounter("outbound>>>" + tag + ">>>traffic>>>downlink"); c != nil {
				received = c.Value()
			}
		}
		mobile.fast = mobile.sample(time.Now(), sent, down, received)
	}
	return down
}

// Ускоренный опрос нужен при старте или нескольких попытках без ответа.
func Selecting() bool {
	mu.Lock()
	defer mu.Unlock()
	return mobile != nil && mobile.fast
}

// Только режим, число переходов и факт первой успешной доставки в TUN.
// Не возвращаем теги, адреса, данные соединения или имена сетей.
func RouteStatus() string {
	mu.Lock()
	defer mu.Unlock()
	if mobile == nil {
		return "provider"
	}
	confirmed, _, _, _ := mobile.current.Load().state(time.Now())
	status := "waiting"
	if confirmed {
		status = "ready"
	}
	return status + " changes=" + strconv.Itoa(mobile.switches)
}

func CancelProbes() {
	probes.Range(func(_, v any) bool { v.(context.CancelFunc)(); return true })
}

func MeasureDelay(config, tag, method, service, mode string, balanced bool, samples, seconds int) int64 {
	o := probe.Options{Method: method, Service: service, Mode: mode, Samples: samples, Timeout: seconds, Balanced: balanced}
	if !o.Valid() {
		return -1
	}
	ctx, cancel := context.WithTimeout(context.Background(), time.Duration(seconds)*time.Second)
	probes.Store(ctx, cancel)
	defer probes.Delete(ctx)
	defer cancel()
	profile := Prepare(config)
	if profile == nil || ctx.Err() != nil {
		return -1
	}
	s, _, err := open(profile.config, false, false)
	if err != nil {
		return -1
	}
	defer s.Close()
	transport := &http.Transport{DisableKeepAlives: mode == "fresh", MaxResponseHeaderBytes: 32 << 10, MaxConnsPerHost: 1, DisableCompression: true,
		DialContext: func(c context.Context, network, addr string) (net.Conn, error) {
			dest, err := xnet.ParseDestination("tcp:" + addr)
			if err != nil {
				return nil, err
			}
			return core.Dial(session.ContextWithInbound(c, &session.Inbound{Tag: tag}), s, dest)
		}}
	defer transport.CloseIdleConnections()
	ms, err := probe.Measure(ctx, transport, o, time.Now)
	if err != nil {
		return -1
	}
	return int64(ms)
}
