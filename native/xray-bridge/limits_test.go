package bridge

import (
	"context"
	"runtime/debug"
	"sync"
	"sync/atomic"
	"testing"

	"github.com/xtls/xray-core/common/buf"
	xnet "github.com/xtls/xray-core/common/net"
	"github.com/xtls/xray-core/common/session"
	"github.com/xtls/xray-core/core"
	"github.com/xtls/xray-core/features/outbound"
	"github.com/xtls/xray-core/transport"
)

func TestSessionMemoryRestoredWithoutStartingCore(t *testing.T) {
	initial := debug.SetMemoryLimit(-1)
	t.Cleanup(func() {
		debug.SetMemoryLimit(initial)
		pendingLimits = limits{}
	})
	for _, invalid := range [][3]int{{-1, 0, 0}, {1, 0, 0}, {39, 0, 0}, {60, -1, 0}, {0, 0, 70000}} {
		if ConfigureSession(invalid[0], invalid[1], invalid[2]) {
			t.Fatalf("unexpected limits accepted: %v", invalid)
		}
	}
	for _, mib := range []int{0, 40, 60, 80, 100, 150} {
		if !ConfigureSession(mib, 256, 128) || CoreStats() != "" {
			t.Fatal("invalid idle state")
		}
		if startLimits(&core.Config{}) != nil || debug.SetMemoryLimit(-1) != initial {
			t.Fatal("probe touched settings")
		}
		l := startLimits(&core.Config{Inbound: []*core.InboundHandlerConfig{{Tag: "local"}}})
		if l.tcp.max != 256 || l.udp.max != 128 || pendingLimits != (limits{}) {
			t.Fatal("quota was not consumed once")
		}
		want := int64(mib) << 20
		if mib == 0 {
			want = initial
		}
		if debug.SetMemoryLimit(-1) != want {
			t.Fatal("incorrect runtime limit")
		}
		l.close()
		if debug.SetMemoryLimit(-1) != initial {
			t.Fatal("limit persisted after close")
		}
	}
}

type fakeFlow struct {
	outbound.Handler
	receive func(context.Context)
}

func (h *fakeFlow) Dispatch(c context.Context, _ *transport.Link) { h.receive(c) }

type limitedIO struct{ closed atomic.Int32 }

func (r *limitedIO) ReadMultiBuffer() (buf.MultiBuffer, error) { panic("not read") }
func (r *limitedIO) WriteMultiBuffer(buf.MultiBuffer) error    { panic("not written") }
func (r *limitedIO) Interrupt()                                { r.closed.Add(1) }

func flowContext(tag string, network xnet.Network) context.Context {
	ctx := session.ContextWithInbound(context.Background(), &session.Inbound{Tag: tag})
	return session.ContextWithOutbounds(ctx, []*session.Outbound{{Target: xnet.Destination{Network: network}}})
}

func TestSessionCapsCoverAllExitsWithoutDoubleCharging(t *testing.T) {
	limits := &sessionLimits{inbound: map[string]bool{"a": true, "b": true}}
	limits.tcp.max, limits.udp.max = 1, 1
	io := new(limitedIO)
	link := &transport.Link{Reader: io, Writer: io}
	n := 0
	second := limits.wrapAt(1)(&fakeFlow{receive: func(context.Context) { n++ }})
	first := limits.wrapAt(0)(&fakeFlow{receive: func(c context.Context) {
		if limits.tcp.active.Load() != 1 {
			t.Fatal("missing TCP reservation")
		}
		second.Dispatch(c, link)                                  // chained route
		second.Dispatch(flowContext("b", xnet.Network_TCP), link) // distinct flow, rejected
		second.Dispatch(flowContext("b", xnet.Network_UDP), link)
		second.Dispatch(flowContext("internal-dns", xnet.Network_TCP), link)
	}})
	first.Dispatch(flowContext("a", xnet.Network_TCP), link)
	if n != 3 || io.closed.Load() != 2 || limits.tcp.active.Load() != 0 || limits.udp.active.Load() != 0 {
		t.Fatal("unexpected admission or release")
	}
	second.Dispatch(flowContext("b", xnet.Network_TCP), link)
	if n != 4 {
		t.Fatal("slot was not returned")
	}
}

func TestConcurrentReservationsRemainBounded(t *testing.T) {
	for _, n := range []int64{0, 1, 7, 128, 256} {
		f := flowLimit{max: n}
		var ready, done sync.WaitGroup
		stop := make(chan struct{})
		for range 512 {
			ready.Add(1)
			done.Go(func() {
				ok := f.acquire()
				ready.Done()
				if ok {
					<-stop
					f.active.Add(-1)
				}
			})
		}
		ready.Wait()
		want := n
		if n == 0 {
			want = 512
		}
		if f.active.Load() != want {
			t.Errorf("limit %d, admitted %d", n, f.active.Load())
		}
		close(stop)
		done.Wait()
		if f.active.Load() != 0 {
			t.Error("leaked reservation")
		}
	}
}
