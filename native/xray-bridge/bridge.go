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
	"github.com/xtls/xray-core/features/routing"
	"github.com/xtls/xray-core/features/stats"
)

var mu sync.Mutex
var running *core.Instance
var mobile *mobilePool
var invalid = errors.New("profile")
var probes sync.Map

func Version() string { return xray.XrayVersion() }

func SetAssets(path string) error { return os.Setenv("XRAY_LOCATION_ASSET", path) }

// Только разбор, без core.New: конструкторы TUN и WireGuard меняют состояние.
func Test(config string) bool {
	_, err := core.LoadConfig("json", strings.NewReader(config))
	return err == nil
}

func open(config string, cellular bool) (*core.Instance, *mobilePool, error) {
	c, err := core.LoadConfig("json", strings.NewReader(config))
	if err != nil {
		return nil, nil, invalid
	}
	var pool *mobilePool
	if cellular {
		pool = prepareMobile(c)
	}
	s, err := core.New(c)
	if err != nil {
		return nil, nil, invalid
	}
	if pool != nil {
		r, _ := s.GetFeature(routing.RouterType()).(routing.BalancerOverrider)
		if pool.bind(r) != nil {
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

func Start(config string, fd int, cellular bool) error {
	mu.Lock()
	defer mu.Unlock()
	if running != nil || fd <= 0 {
		return invalid
	}
	if err := os.Setenv("XRAY_TUN_FD", strconv.Itoa(fd)); err != nil {
		return invalid
	}
	defer os.Unsetenv("XRAY_TUN_FD")
	var err error
	running, mobile, err = open(config, cellular)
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
		tag := mobile.targets[mobile.index]
		received := m.GetCounter("outbound>>>" + tag + ">>>traffic>>>downlink")
		if received == nil || !mobile.sample(time.Now(), read("uplink"), down, received.Value()) {
			mobile = nil
		}
	}
	return down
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
	s, _, err := open(config, false)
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
