package bridge

import (
	"context"
	"io"
	"sync"
	"testing"
	"time"

	"github.com/xtls/xray-core/app/proxyman"
	manager "github.com/xtls/xray-core/app/proxyman/outbound"
	"github.com/xtls/xray-core/app/router"
	"github.com/xtls/xray-core/app/stats"
	"github.com/xtls/xray-core/common/buf"
	"github.com/xtls/xray-core/features/outbound"
	"github.com/xtls/xray-core/proxy/tun"
	"github.com/xtls/xray-core/transport"
)

// Тесты ограничены маршрутизатором, реестром и писателями в память.
// Ни ядра, ни адаптера, ни сетевого соединения для этого не нужно.
func recoveryPool(t *testing.T) (*mobilePool, *router.Router) {
	t.Helper()
	c := parseFixture(t, sampleProfile)
	p := preparePool(c, false)
	r := new(router.Router)
	if err := r.Init(context.Background(), mobileRouter(t, c), nil, nil, nil); err != nil {
		t.Fatal(err)
	}
	t.Cleanup(func() { _ = r.Close() })
	if err := p.bind(r); err != nil {
		t.Fatal(err)
	}
	return p, r
}

func TestRecoveryAfterSuccessAndNoFalseSwitches(t *testing.T) {
	p, r := recoveryPool(t)
	old := p.current.Load()
	now := time.Unix(100, 0)
	at := func(s int) time.Time { return now.Add(time.Duration(s) * time.Second) }
	check := func(s int, tag string, fast bool) {
		t.Helper()
		// Старый поток продолжает передавать данные даже при зависании новых.
		if p.sample(at(s), int64(s*100), int64(s*300), int64(s*400)) != fast {
			t.Fatalf("sampling at %d", s)
		}
		if got, err := r.GetOverrideTarget(p.tag); err != nil || got != tag {
			t.Fatalf("at %d got %q", s, got)
		}
	}
	old.begin(at(0), old.tag)
	old.delivered()
	check(1, "exit-3", false)
	check(3600, "exit-3", false)
	old.begin(at(3601), old.tag)
	check(3611, "exit-3", false)
	for range 20 {
		old.begin(at(3630), old.tag)
	}
	check(3639, "exit-3", false)
	old.delivered()
	for _, s := range []int{3640, 3642, 3644} {
		old.begin(at(s), old.tag)
	}
	check(3647, "exit-3", true)
	old.delivered()
	check(3648, "exit-3", false)
	for _, s := range []int{3650, 3652, 3654} {
		old.begin(at(s), old.tag)
	}
	check(3710, "exit-3", false) // пауза, затем пробуждение
	for _, s := range []int{3712, 3715, 3717} {
		old.begin(at(s), old.tag)
	}
	check(3719, "exit-3", true)
	check(3720, "exit-1", false)
	active := p.current.Load()
	if active == old {
		t.Fatal("stale generation")
	}
	for _, s := range []int{3721, 3722, 3725} {
		active.begin(at(s), active.tag)
	}
	old.delivered()
	check(3729, "exit-2", false)
	p.current.Load().delivered()
	check(3829, "exit-2", false)
	if p.switches != 2 {
		t.Fatal("unexpected churn")
	}
}

func TestLastCandidateWrapsOnlyWithFreshDemandAndCooldown(t *testing.T) {
	p, _ := recoveryPool(t)
	first := p.current.Load()
	first.delivered()
	now := time.Unix(100, 0)
	fail := func() {
		w := p.current.Load()
		w.begin(now, w.tag)
		w.begin(now.Add(2*time.Second), w.tag)
		w.begin(now.Add(4*time.Second), w.tag)
		now = now.Add(8 * time.Second)
		p.sample(now, 1, 1, 1)
	}
	for i := 1; i <= len(p.targets); i++ {
		fail()
		if p.switches != i || p.index != i%len(p.targets) {
			t.Fatalf("switch %d", i)
		}
	}
	if first == p.current.Load() {
		t.Fatal("reused old evidence")
	}
	first.delivered()
	fail()
	if p.index != 0 {
		t.Fatal("backoff missing")
	}
	now = now.Add(2 * time.Minute)
	p.sample(now, 1000, 0, 0)
	if p.index != 0 {
		t.Fatal("idle wakeup changed target")
	}
	fail()
	if p.index != 1 {
		t.Fatal("no recovery after backoff")
	}
}

type memoryHandler struct {
	outbound.Handler
	tag        string
	dispatched *transport.Link
}

func (h *memoryHandler) Tag() string                                   { return h.tag }
func (h *memoryHandler) Dispatch(_ context.Context, l *transport.Link) { h.dispatched = l }
func (h *memoryHandler) Close() error                                  { return nil }

type rejectedWrite struct{}

func (rejectedWrite) WriteMultiBuffer(mb buf.MultiBuffer) error {
	buf.ReleaseMulti(mb)
	return io.ErrClosedPipe
}

func TestObserverPreservesDefaultAndConfirmsOnlySuccessfulFirstWrite(t *testing.T) {
	p, _ := recoveryPool(t)
	ctx := context.Background()
	m, err := manager.New(ctx, &proxyman.OutboundConfig{})
	if err != nil {
		t.Fatal(err)
	}
	defer m.Close()
	handlers := map[string]*memoryHandler{}
	for _, tag := range []string{"exit-1", "exit-2", "exit-3", "exit-4", "direct"} {
		h := &memoryHandler{tag: tag}
		handlers[tag] = h
		if err = m.AddHandler(ctx, h); err != nil {
			t.Fatal(err)
		}
	}
	if err = p.observe(m); err != nil {
		t.Fatal(err)
	}
	if m.GetDefaultHandler().Tag() != "exit-1" || m.GetHandler("direct") != handlers["direct"] || len(m.Select([]string{"exit-"})) != 4 {
		t.Fatal("changed routing")
	}
	orig := &stats.Counter{}
	tcp := &tun.TCPWriter{Writer: buf.Discard, Counter: orig}
	link := &transport.Link{Writer: tcp}
	for _, tag := range []string{"exit-1", "direct"} {
		m.GetHandler(tag).Dispatch(ctx, link)
		if handlers[tag].dispatched != link {
			t.Fatal("unrelated connection tracked")
		}
	}
	target := p.targets[0]
	m.GetHandler(target).Dispatch(ctx, &transport.Link{Writer: buf.Discard})
	if handlers[target].dispatched.Writer != buf.Discard {
		t.Fatal("non-TCP writer changed")
	}
	tcp.Writer = rejectedWrite{}
	m.GetHandler(target).Dispatch(ctx, link)
	send := func() error {
		b := buf.New()
		_, _ = b.Write([]byte("abcd"))
		return handlers[target].dispatched.Writer.WriteMultiBuffer(buf.MultiBuffer{b})
	}
	w := p.current.Load()
	if send() == nil || w.confirmed || orig.Value() != 0 {
		t.Fatal("failed write counted")
	}
	tcp.Writer = buf.Discard
	m.GetHandler(target).Dispatch(ctx, link)
	if err = send(); err != nil || !w.confirmed || w.attempts != 0 || orig.Value() != 4 || tcp.Counter != orig {
		t.Fatal("first delivery not recorded")
	}
	w.begin(time.Now(), w.tag)
	if err = send(); err != nil || w.attempts != 1 || orig.Value() != 8 {
		t.Fatal("old data masks new failure")
	}
}

func TestParallelDeliveryKeepsCounters(t *testing.T) {
	w := &deliveryWindow{}
	c := &firstDelivery{Counter: &stats.Counter{}, window: w}
	c.Add(0)
	if w.confirmed {
		t.Fatal("empty write confirmed")
	}
	var group sync.WaitGroup
	for range 64 {
		group.Add(1)
		go func() {
			defer group.Done()
			for range 100 {
				w.begin(time.Now(), w.tag)
				c.Add(16)
				w.state(time.Now())
			}
		}()
	}
	group.Wait()
	if !w.confirmed || c.Value() != 64*100*16 {
		t.Fatal("concurrent delivery lost")
	}
}
