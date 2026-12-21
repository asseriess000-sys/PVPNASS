package bridge

import (
	"context"
	"sync"
	"testing"

	xnet "github.com/xtls/xray-core/common/net"
	"github.com/xtls/xray-core/common/serial"
	"github.com/xtls/xray-core/core"
	"github.com/xtls/xray-core/transport"
)

func testOutput(tag, kind string) *core.OutboundHandlerConfig {
	return &core.OutboundHandlerConfig{
		Tag:           tag,
		ProxySettings: &serial.TypedMessage{Type: "xray.proxy." + kind},
	}
}

func TestActiveOutboundSnapshot(t *testing.T) {
	active := newOutboundCounters([]*core.OutboundHandlerConfig{
		testOutput("private-direct", "freedom.Config"),
		testOutput("private-tag", "vless.outbound.Config"),
		testOutput("", "trojan.ClientConfig"),
		testOutput("private-dns", "dns.Config"),
		testOutput("private-wg", "wireguard.DeviceConfig"),
		testOutput("", "hysteria.ClientConfig"),
		testOutput("private-socks", "socks.ClientConfig"),
	})
	if active[0] != nil || active[3] != nil || active.snapshot() != `{"items":[],"more":0}` {
		t.Fatal("idle snapshot")
	}
	for i, counter := range active {
		if counter != nil {
			counter.Add(int64(i))
		}
	}
	if active.snapshot() != `{"items":[[2,1],[3,2],[5,4]],"more":2}` {
		t.Fatal("wrong numbering, leaked tag or unbounded response")
	}
	for _, ignored := range [][]*core.OutboundHandlerConfig{
		{testOutput("a", "blackhole.Config"), testOutput("b", "freedom.Config")},
		{testOutput("a", "socks.ClientConfig"), testOutput("a", "socks.ClientConfig")},
		nil,
	} {
		if newOutboundCounters(ignored).snapshot() != "" {
			t.Fatal("reported ambiguous or unsupported exits")
		}
	}
}

func TestActiveOutboundDispatch(t *testing.T) {
	old := pendingLimits
	t.Cleanup(func() { pendingLimits = old })
	pendingLimits = limits{tcp: 1, udp: 1}
	l := startLimits(&core.Config{
		Inbound: []*core.InboundHandlerConfig{
			{Tag: "in"},
			{Tag: "dns", ProxySettings: &serial.TypedMessage{Type: "xray.proxy.dokodemo.Config"}},
		},
		Outbound: []*core.OutboundHandlerConfig{
			testOutput("a", "socks.ClientConfig"),
			testOutput("b", "http.ClientConfig"),
		},
	})
	defer l.close()
	io := new(limitedIO)
	link := &transport.Link{Reader: io, Writer: io}
	expect := func(want string) {
		t.Helper()
		if got := l.outputs.snapshot(); got != want {
			t.Fatalf("got %s, expected %s", got, want)
		}
	}
	const idle = `{"items":[],"more":0}`
	const first = `{"items":[[1,1]],"more":0}`
	const both = `{"items":[[1,1],[2,1]],"more":0}`
	want := idle
	second := l.wrapAt(1)(&fakeFlow{receive: func(context.Context) { expect(want) }})
	second.Dispatch(flowContext("internal-probe", xnet.Network_TCP), link)
	second.Dispatch(flowContext("dns", xnet.Network_UDP), link)
	primary := l.wrapAt(0)(&fakeFlow{receive: func(ctx context.Context) {
		want = first
		expect(want)
		second.Dispatch(ctx, link)
		second.Dispatch(flowContext("in", xnet.Network_TCP), link)
		if io.closed.Load() != 2 {
			t.Fatal("overquota TCP not rejected")
		}
		expect(first)
		want = both
		second.Dispatch(flowContext("in", xnet.Network_UDP), link)
		expect(first)
	}})
	primary.Dispatch(flowContext("in", xnet.Network_TCP), link)
	expect(idle)
}

func TestActiveOutboundCountersRemainScoped(t *testing.T) {
	previous := currentLimits
	instance := running
	t.Cleanup(func() { currentLimits = previous; running = instance })
	outputs := []*core.OutboundHandlerConfig{testOutput("proxy", "socks.ClientConfig")}
	l := &sessionLimits{inbound: map[string]bool{"in": true}, outputs: newOutboundCounters(outputs)}
	currentLimits = l
	running = nil
	if ActiveOutbounds() != "" {
		t.Fatal("exposed closed session")
	}
	running = &core.Instance{} // No core created or started.
	var ready, done sync.WaitGroup
	release := make(chan struct{})
	h := l.wrapAt(0)(&fakeFlow{receive: func(context.Context) {
		ready.Done()
		<-release
	}})
	ready.Add(64)
	done.Add(64)
	for range 64 {
		go func() {
			defer done.Done()
			h.Dispatch(flowContext("in", xnet.Network_TCP), &transport.Link{})
		}()
	}
	ready.Wait()
	old := ActiveOutbounds()
	currentLimits = &sessionLimits{outputs: newOutboundCounters(outputs)}
	current := ActiveOutbounds()
	close(release)
	done.Wait()
	if old != `{"items":[[1,64]],"more":0}` || current != `{"items":[],"more":0}` ||
		ActiveOutbounds() != current || l.outputs.snapshot() != current {
		t.Fatal("cross-session state or counter leak")
	}
}
