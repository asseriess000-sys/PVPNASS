// Package bridge owns a single TUN instance. Probes never open listening ports.
package bridge

import (
	"context"
	"errors"
	"net"
	"net/http"
	"net/http/httptrace"
	"os"
	"sort"
	"strconv"
	"strings"
	"sync"
	"time"

	"github.com/xtls/libxray/xray"
	xnet "github.com/xtls/xray-core/common/net"
	"github.com/xtls/xray-core/common/session"
	"github.com/xtls/xray-core/core"
	"github.com/xtls/xray-core/features/stats"
)

var mu sync.Mutex
var running *core.Instance
var invalid = errors.New("profile")
var probes sync.Map

func Version() string { return xray.XrayVersion() }

func SetAssets(path string) error { return os.Setenv("XRAY_LOCATION_ASSET", path) }

// Только разбор, без core.New: конструкторы TUN и WireGuard меняют состояние.
func Test(config string) bool {
	_, err := core.LoadConfig("json", strings.NewReader(config))
	return err == nil
}

func open(config string) (*core.Instance, error) {
	c, err := core.LoadConfig("json", strings.NewReader(config))
	if err != nil {
		return nil, invalid
	}
	s, err := core.New(c)
	if err != nil {
		return nil, invalid
	}
	if err = s.Start(); err != nil {
		_ = s.Close()
		return nil, invalid
	}
	return s, nil
}

func Start(config string, fd int) error {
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
	running, err = open(config)
	return err
}

func Stop() error {
	mu.Lock()
	defer mu.Unlock()
	if running == nil {
		return nil
	}
	s := running
	running = nil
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
	suffix := ">>>traffic>>>downlink"
	if up {
		suffix = ">>>traffic>>>uplink"
	}
	if count := m.GetCounter("inbound>>>tun-in" + suffix); count != nil {
		return count.Value()
	}
	return 0
}

func CancelProbes() {
	probes.Range(func(_, v any) bool { v.(context.CancelFunc)(); return true })
}

func MeasureDelay(config, tag string, fresh bool, samples, seconds int) int64 {
	if samples < 1 || samples > 5 || seconds <= 0 || seconds > 20 {
		return -1
	}
	ctx, cancel := context.WithTimeout(context.Background(), time.Duration(seconds)*time.Second)
	probes.Store(ctx, cancel)
	defer probes.Delete(ctx)
	defer cancel()
	s, err := open(config)
	if err != nil {
		return -1
	}
	defer s.Close()
	transport := &http.Transport{DisableKeepAlives: fresh, DisableCompression: true,
		DialContext: func(c context.Context, network, addr string) (net.Conn, error) {
			dest, err := xnet.ParseDestination("tcp:" + addr)
			if err != nil {
				return nil, err
			}
			return core.Dial(session.ContextWithInbound(c, &session.Inbound{Tag: tag}), s, dest)
		}}
	defer transport.CloseIdleConnections()
	var times []int64
	var warm net.Conn
	for len(times) < samples {
		var info httptrace.GotConnInfo
		trace := &httptrace.ClientTrace{GotConn: func(i httptrace.GotConnInfo) { info = i }}
		req, _ := http.NewRequestWithContext(httptrace.WithClientTrace(ctx, trace), "GET", "https://www.gstatic.com/generate_204", nil)
		start := time.Now()
		res, err := transport.RoundTrip(req)
		if err != nil {
			return -1
		}
		elapsed := time.Since(start)
		res.Body.Close()
		if res.StatusCode != 204 {
			return -1
		}
		if !fresh && warm == nil {
			warm = info.Conn
			continue
		}
		if !fresh && (!info.Reused || warm != info.Conn) {
			return -1
		}
		times = append(times, max(1, elapsed.Round(time.Millisecond).Milliseconds()))
	}
	sort.Slice(times, func(i, j int) bool { return times[i] < times[j] })
	return times[len(times)/2]
}
