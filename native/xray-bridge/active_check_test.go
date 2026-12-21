package bridge

import (
	"context"
	"errors"
	"sync/atomic"
	"testing"
	"time"

	"github.com/xtls/xray-core/app/dispatcher"
	"github.com/xtls/xray-core/common"
	xnet "github.com/xtls/xray-core/common/net"
	"github.com/xtls/xray-core/common/serial"
	"github.com/xtls/xray-core/common/session"
	"github.com/xtls/xray-core/core"
	"github.com/xtls/xray-core/features/outbound"
	"github.com/xtls/xray-core/features/routing"
	"github.com/xtls/xray-core/proxy/blackhole"
	"github.com/xtls/xray-core/proxy/freedom"
	proxyHTTP "github.com/xtls/xray-core/proxy/http"
	"github.com/xtls/xray-core/proxy/socks"
	"github.com/xtls/xray-core/proxy/tun"
	vless "github.com/xtls/xray-core/proxy/vless/outbound"
	"github.com/xtls/xray-core/transport"
)

func TestActiveInputUsesProfileOrderAndActualTags(t *testing.T) {
	input := func(tag, kind string) *core.InboundHandlerConfig {
		return &core.InboundHandlerConfig{Tag: tag, ProxySettings: &serial.TypedMessage{Type: "xray.proxy." + kind}}
	}
	dns := input("dns", "dokodemo.Config")
	http := input("custom-http-1", "http.ServerConfig")
	socks := input("local-socks-7", "socks.ServerConfig")
	tun := input("tun-in", "tun.Config")
	for _, row := range []struct {
		in  []*core.InboundHandlerConfig
		tag string
	}{
		{nil, ""},
		{[]*core.InboundHandlerConfig{dns}, ""},
		{[]*core.InboundHandlerConfig{input("wrong", "tun.Config")}, ""},
		{[]*core.InboundHandlerConfig{http}, "custom-http-1"},
		{[]*core.InboundHandlerConfig{http, socks}, "local-socks-7"},
		{[]*core.InboundHandlerConfig{socks, http}, "local-socks-7"},
		{[]*core.InboundHandlerConfig{socks, http, dns, tun}, "tun-in"},
		{[]*core.InboundHandlerConfig{tun, socks, http, dns}, "tun-in"},
	} {
		if got := activeInput(row.in); got != row.tag {
			t.Fatalf("got %q want %q", got, row.tag)
		}
	}
}

func TestActiveCheckRejectsDirectAndInternalPaths(t *testing.T) {
	l := &sessionLimits{
		inbound:  map[string]bool{"in": true, "other": true},
		checkTag: "in",
		outputs: newOutboundCounters([]*core.OutboundHandlerConfig{
			testOutput("private", "socks.ClientConfig"),
			testOutput("direct", "freedom.Config"),
		}),
	}
	request := func(tag string, net xnet.Network) context.Context {
		return context.WithValue(flowContext(tag, net), activeRoute{}, &ActiveCheck{owner: l})
	}
	seen := 0
	proxy := l.wrapAt(0)(&fakeFlow{receive: func(context.Context) {
		seen++
		if l.outputs[0].Load() != 0 || l.tcp.active.Load() != 1 {
			t.Fatal("synthetic traffic reached the UI or bypassed quota")
		}
	}})
	direct := l.wrapAt(1)(&fakeFlow{receive: func(context.Context) {
		t.Fatal("direct check escaped")
	}})
	io := new(limitedIO)
	link := &transport.Link{Writer: io, Reader: io}
	ok := request("in", xnet.Network_TCP)
	proxy.Dispatch(ok, link)
	if seen != 1 || l.tcp.active.Load() != 0 || io.closed.Load() != 0 {
		t.Fatal("valid synthetic dispatch denied")
	}
	cancelled, cancel := context.WithCancel(ok)
	cancel()
	direct.Dispatch(ok, link)
	proxy.Dispatch(request("in", xnet.Network_UDP), link)
	proxy.Dispatch(request("other", xnet.Network_TCP), link)
	proxy.Dispatch(context.WithValue(context.Background(), activeRoute{}, &ActiveCheck{owner: l}), link)
	proxy.Dispatch(context.WithValue(ok, activeRoute{}, &ActiveCheck{owner: &sessionLimits{}}), link)
	proxy.Dispatch(cancelled, link)
	if seen != 1 || io.closed.Load() != 12 {
		t.Fatal("accepted invalid synthetic dispatch")
	}
	// Действующий пользовательский маршрут напрямую не затрагиваем.
	l.wrapAt(1)(&fakeFlow{receive: func(context.Context) { seen++ }}).Dispatch(flowContext("in", xnet.Network_TCP), link)
	if seen != 2 {
		t.Fatal("normal traffic was blocked")
	}
}

func TestActiveCheckNoCoreNoFallback(t *testing.T) {
	if running != nil || currentLimits != nil {
		t.Fatal("unexpected active session")
	}
	if PrepareActive("google", 1) != nil || PrepareActive("http://x.invalid", 5).Run() != checkInvalid ||
		PrepareActive("cloudflare", 21).Run() != checkInvalid || (*ActiveCheck)(nil).Run() != checkFailed {
		t.Fatal("admitted without a running core")
	}
	ctx, cancel := context.WithCancel(context.Background())
	defer cancel()
	p := &ActiveCheck{ctx: ctx, cancel: cancel, owner: &sessionLimits{}}
	tr := p.transport()
	if tr.Proxy != nil || tr.Dial != nil || tr.DialTLS != nil || tr.DialTLSContext != nil ||
		!tr.DisableKeepAlives || !tr.DisableCompression || tr.MaxResponseHeaderBytes != 32<<10 || tr.MaxConnsPerHost != 1 {
		t.Fatal("transport allows fallback")
	}
	for _, addr := range []string{"fixture.invalid:443", "127.0.0.1:443", "fixture.invalid:80"} {
		if c, err := tr.DialContext(ctx, "tcp", addr); err == nil || c != nil {
			t.Fatal("transport did not fail closed")
		}
	}
	if p.Run() != checkInactive || p.Run() != checkFailed || ctx.Err() == nil {
		t.Fatal("check was reusable")
	}
}

// Используем диспетчер закреплённой версии Xray без экземпляра ядра,
// слушателей, DNS и системных сокетов. Все выходы заканчиваются в памяти.
type activeSink struct {
	outbound.Handler
	received atomic.Int32
}

func (*activeSink) Tag() string { return "fixture" }
func (s *activeSink) Dispatch(_ context.Context, link *transport.Link) {
	s.received.Add(1)
	common.Interrupt(link.Reader)
	common.Interrupt(link.Writer)
}

type activeManager struct {
	outbound.Manager
	selected outbound.Handler
}

func (m activeManager) GetDefaultHandler() outbound.Handler { return m.selected }

type activeRouter struct {
	routing.DefaultRouter
	seen chan routing.Context
}

func (r *activeRouter) PickRoute(input routing.Context) (routing.Route, error) {
	r.seen <- input
	return nil, common.ErrNoClue
}

func TestActiveCheckDispatcherProtocolAndErrors(t *testing.T) {
	tunIn := &core.InboundHandlerConfig{Tag: "tun-in", ProxySettings: serial.ToTypedMessage(&tun.Config{})}
	httpIn := &core.InboundHandlerConfig{Tag: "pvpnass-local-http-1", ProxySettings: serial.ToTypedMessage(&proxyHTTP.ServerConfig{})}
	socksIn := &core.InboundHandlerConfig{Tag: "pvpnass-local-socks-1", ProxySettings: serial.ToTypedMessage(&socks.ServerConfig{})}
	proxy := &core.OutboundHandlerConfig{Tag: "direct", ProxySettings: serial.ToTypedMessage(&vless.Config{})}
	direct := &core.OutboundHandlerConfig{Tag: "proxy", ProxySettings: serial.ToTypedMessage(&freedom.Config{})}
	block := &core.OutboundHandlerConfig{Tag: "proxy", ProxySettings: serial.ToTypedMessage(&blackhole.Config{})}
	for _, row := range []struct {
		in        []*core.InboundHandlerConfig
		tag, name string
		output    *core.OutboundHandlerConfig
		expected  int64
	}{
		{[]*core.InboundHandlerConfig{socksIn, httpIn, tunIn}, "tun-in", "tun", proxy, 42},
		{[]*core.InboundHandlerConfig{socksIn}, "pvpnass-local-socks-1", "socks", proxy, 42},
		{[]*core.InboundHandlerConfig{httpIn}, "pvpnass-local-http-1", "http", proxy, 42},
		{[]*core.InboundHandlerConfig{tunIn}, "tun-in", "tun", direct, checkDirect},
		{[]*core.InboundHandlerConfig{tunIn}, "tun-in", "tun", block, checkBlocked},
		{[]*core.InboundHandlerConfig{tunIn}, "tun-in", "tun", proxy, checkLimit},
	} {
		l := startLimits(&core.Config{Inbound: row.in, Outbound: []*core.OutboundHandlerConfig{row.output}})
		if row.expected == checkLimit {
			l.tcp.max = 1
			l.tcp.active.Store(1)
		}
		sink := new(activeSink)
		d := new(dispatcher.DefaultDispatcher)
		router := &activeRouter{seen: make(chan routing.Context, 1)}
		if err := d.Init(&dispatcher.Config{}, activeManager{selected: l.wrapAt(0)(sink)}, router, nil, nil); err != nil {
			t.Fatal(err)
		}
		ctx, cancel := context.WithTimeout(context.Background(), time.Second)
		p := &ActiveCheck{owner: l, ctx: ctx, cancel: cancel}
		input := p.context()
		if session.InboundFromContext(input).Name != row.name || session.GetForcedOutboundTagFromContext(input) != "" {
			cancel()
			t.Fatal("wrong synthetic inbound, protocol or forced route")
		}
		link, err := d.Dispatch(input, xnet.TCPDestination(xnet.DomainAddress("fixture.invalid"), 443))
		if err != nil {
			cancel()
			t.Fatal(err)
		}
		stop := context.AfterFunc(ctx, func() { common.Interrupt(link.Reader) })
		_, _ = link.Reader.ReadMultiBuffer()
		stop()
		got := p.outcome(42, nil)
		onErr := p.outcome(0, errors.New("synthetic transport error"))
		cancel()
		l.close()
		select {
		case seen := <-router.seen:
			if seen.GetInboundTag() != row.tag || seen.GetProtocol() != "tls" || seen.GetTargetPort() != 443 ||
				seen.GetTargetDomain() != "fixture.invalid" || seen.GetNetwork() != xnet.Network_TCP {
				t.Fatal("wrong request passed to Xray routing")
			}
		default:
			t.Fatal("dispatcher bypassed routing")
		}
		if got != row.expected || (row.expected > 0) != (sink.received.Load() == 1) {
			t.Fatalf("unexpected result for %q: got %d want %d", row.name, got, row.expected)
		}
		if row.expected > 0 && onErr != checkTransport || row.expected < 0 && onErr != row.expected {
			t.Fatal("lost the original failure")
		}
	}
}

func TestActiveCheckDeadlineAndMissingRoute(t *testing.T) {
	ctx, cancel := context.WithDeadline(context.Background(), time.Now().Add(-time.Second))
	defer cancel()
	p := &ActiveCheck{ctx: ctx}
	if p.outcome(0, errors.New("closed pipe")) != checkTimeout {
		t.Fatal("timeout hidden by transport")
	}
	p = &ActiveCheck{ctx: context.Background()}
	if p.outcome(42, nil) != checkBlocked || p.outcome(0, context.DeadlineExceeded) != checkTimeout {
		t.Fatal("unconfirmed route accepted")
	}
}

func TestCancelActiveCheckDoesNotCancelProbeQueue(t *testing.T) {
	probeCtx, cancelProbe := context.WithCancel(context.Background())
	probes.Store(probeCtx, cancelProbe)
	defer probes.Delete(probeCtx)
	defer cancelProbe()
	activeCtx, cancelActive := context.WithCancel(context.Background())
	defer cancelActive()
	request := &ActiveCheck{ctx: activeCtx, cancel: cancelActive}
	currentLimits = &sessionLimits{check: request, restore: -1}
	if Stop() != nil || activeCtx.Err() == nil || probeCtx.Err() != nil {
		t.Fatal("cancellation crossed independent requests")
	}
	request.Cancel()
	otherCtx, cancelOther := context.WithCancel(context.Background())
	defer cancelOther()
	CancelProbes()
	if probeCtx.Err() == nil || otherCtx.Err() != nil {
		t.Fatal("cancel scope")
	}
}
