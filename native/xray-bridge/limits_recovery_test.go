package bridge

import (
	"context"
	"encoding/json"
	"sync"
	"testing"
	"time"

	xnet "github.com/xtls/xray-core/common/net"
	"github.com/xtls/xray-core/core"
	"github.com/xtls/xray-core/transport"
)

// Подменяем выход. Все потоки остаются в памяти, сеть и сокеты не нужны.
func holdFlows(t *testing.T, limits *sessionLimits, network xnet.Network, quota int) func() {
	t.Helper()
	done := sync.WaitGroup{}
	release := make(chan struct{})
	finish := sync.OnceFunc(func() { close(release); done.Wait() })
	t.Cleanup(finish)
	const excess = 64
	total := quota + excess
	result := make(chan int32, total)
	handler := limits.wrapAt(0)(&fakeFlow{receive: func(context.Context) {
		result <- 0
		<-release
	}})
	for i := range total {
		tag := []string{"tun-in", "local"}[i%2]
		done.Go(func() {
			io := new(limitedIO)
			handler.Dispatch(flowContext(tag, network), &transport.Link{Reader: io, Writer: io})
			if n := io.closed.Load(); n != 0 {
				result <- n
			}
		})
	}
	timeout := time.NewTimer(15 * time.Second)
	defer timeout.Stop()
	var accepted, denied int
	for range total {
		select {
		case n := <-result:
			switch n {
			case 0:
				accepted++
			case 2:
				denied++
			default:
				t.Fatal("only one direction of a rejected flow was closed")
			}
		case <-timeout.C:
			t.Fatal("stalled reservation")
		}
	}
	if accepted != quota || denied != excess {
		t.Fatalf("quota %d, accepted %d, denied %d", quota, accepted, denied)
	}
	return finish
}

func TestFlowsAcrossHandoverAndCoreStats(t *testing.T) {
	// Нулевое значение Instance служит только признаком сеанса для CoreStats.
	// Здесь нет core.New, Start, TUN и обращений к системным интерфейсам.
	if running != nil || currentLimits != nil {
		t.Fatal("unexpected active session")
	}
	t.Cleanup(func() { running, currentLimits = nil, nil })
	running = &core.Instance{}
	check := func(tcp, udp int) {
		t.Helper()
		stats := make(map[string]int)
		if json.Unmarshal([]byte(CoreStats()), &stats) != nil || len(stats) != 3 ||
			stats["tcp"] != tcp || stats["udp"] != udp || stats["memoryMiB"] < 1 {
			t.Fatalf("invalid live stats, expected tcp=%d udp=%d", tcp, udp)
		}
	}
	session := func() *sessionLimits {
		l := &sessionLimits{inbound: map[string]bool{"tun-in": true, "local": true}, restore: -1}
		l.tcp.max, l.udp.max = 256, 128
		currentLimits = l
		return l
	}
	first := session()
	endTCP := holdFlows(t, first, xnet.Network_TCP, 256)
	endUDP := holdFlows(t, first, xnet.Network_UDP, 128)
	check(256, 128)
	endTCP()
	check(0, 128)
	second := session()
	check(0, 0)
	newUDP := holdFlows(t, second, xnet.Network_UDP, 128)
	newTCP := holdFlows(t, second, xnet.Network_TCP, 256)
	endUDP()
	check(256, 128)
	if first.tcp.active.Load() != 0 || first.udp.active.Load() != 0 {
		t.Fatal("old session leaked active slots")
	}
	newUDP()
	check(256, 0)
	newTCP()
	check(0, 0)
}

func TestFlowSlotsSurviveRepeatedFailureAndCancellation(t *testing.T) {
	l := &sessionLimits{inbound: map[string]bool{"tun-in": true}}
	l.tcp.max, l.udp.max = 1, 1
	io := new(limitedIO)
	link := &transport.Link{Reader: io, Writer: io}
	handler := l.wrapAt(0)(&fakeFlow{receive: func(ctx context.Context) {
		if ctx.Err() == nil {
			panic("test handler failure")
		}
	}})
	for i := range 4096 {
		network := []xnet.Network{xnet.Network_TCP, xnet.Network_UDP}[i%2]
		ctx, cancel := context.WithCancel(flowContext("tun-in", network))
		fail := i%4 < 2
		if !fail {
			cancel()
		}
		func() {
			defer func() {
				if (recover() != nil) != fail {
					t.Fatal("lost error or valid flow")
				}
			}()
			handler.Dispatch(ctx, link)
		}()
		cancel()
		if l.tcp.active.Load() != 0 || l.udp.active.Load() != 0 || io.closed.Load() != 0 {
			t.Fatal("flow count grew after failure")
		}
	}
}
