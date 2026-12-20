package bridge

import (
	"context"
	"sync"
	"sync/atomic"
	"testing"
	"time"

	"github.com/xtls/xray-core/app/stats"
	"github.com/xtls/xray-core/common/buf"
	"github.com/xtls/xray-core/proxy/tun"
	"github.com/xtls/xray-core/transport"
)

type memoryWorker struct {
	stopped atomic.Bool
	accept  bool
	run     func()
}

func (w *memoryWorker) Closed() bool { return w.stopped.Load() }
func (w *memoryWorker) Close() error { w.stopped.Store(true); return nil }
func (w *memoryWorker) Dispatch(ctx context.Context, link *transport.Link) bool {
	if w.run != nil {
		w.run()
	}
	if w.accept && w.run != nil {
		link.Writer.(*tun.TCPWriter).Counter.Add(128)
	}
	return w.accept
}

func TestIndependentBusyStreamsAndReuse(t *testing.T) {
	ctx, cancel := context.WithTimeout(context.Background(), 3*time.Second)
	defer cancel()
	normal := &memoryHandler{}
	enter := make(chan struct{}, 4)
	unblock := make(chan struct{})
	created := 0
	h := &reusableStreams{Handler: normal, create: func() (streamWorker, error) {
		created++
		return &memoryWorker{accept: true, run: func() {
			enter <- struct{}{}
			select {
			case <-unblock:
			case <-ctx.Done():
			}
		}}, nil
	}}
	l := &transport.Link{Writer: &tun.TCPWriter{Writer: buf.Discard, Counter: &stats.Counter{}}}
	var wg sync.WaitGroup
	for i := 0; i < len(h.slots); i++ {
		wg.Add(1)
		go func() { defer wg.Done(); h.Dispatch(ctx, l) }()
		select {
		case <-enter:
		case <-ctx.Done():
			t.Fatal("blocked by another stream")
		}
	}
	if created != 4 || normal.dispatched != nil {
		t.Fatal("unexpected fallback")
	}
	h.Dispatch(ctx, l)
	if normal.dispatched != l {
		t.Fatal("overflow queued behind busy streams")
	}
	close(unblock)
	wg.Wait()
	normal.dispatched = nil
	h.Dispatch(ctx, l)
	if normal.dispatched != nil || created != 4 {
		t.Fatal("idle channel not reused")
	}
	nonTCP := &transport.Link{Writer: buf.Discard}
	h.Dispatch(ctx, nonTCP)
	if normal.dispatched != nonTCP {
		t.Fatal("UDP or internal traffic changed")
	}
	if h.Close() != nil || h.acquire() != nil {
		t.Fatal("acquired after close")
	}
	for _, s := range h.slots {
		if !s.worker.Closed() {
			t.Fatal("worker survived session")
		}
	}
}

func TestNoReplayAndDeadWorkerDiscarded(t *testing.T) {
	for _, accepted := range []bool{false, true} {
		direct := &memoryHandler{}
		w := &memoryWorker{accept: accepted}
		h := &reusableStreams{Handler: direct, create: func() (streamWorker, error) { return w, nil }}
		l := &transport.Link{Writer: &tun.TCPWriter{Counter: &firstDelivery{Counter: &stats.Counter{}, window: &deliveryWindow{}}}}
		h.Dispatch(context.Background(), l)
		if !w.Closed() || (direct.dispatched != nil) == accepted {
			t.Fatalf("accepted=%v", accepted)
		}
	}
}

type providerOverride struct{ selected string }

func (o *providerOverride) SetOverrideTarget(_, target string) error { o.selected = target; return nil }
func (o *providerOverride) GetOverrideTarget(string) (string, error) { return o.selected, nil }

func TestWatchProviderFirstKeepsSelectionUntilStall(t *testing.T) {
	c := parseFixture(t, sampleProfile)
	before := encoded(t, c)
	p := preparePool(c, true)
	r := &providerOverride{}
	if p == nil || p.bind(r) != nil || r.selected != "" || encoded(t, c) != before {
		t.Fatal("provider changed at startup")
	}
	w := p.current.Load()
	now := time.Unix(100, 0)
	w.begin(now, "exit-3")
	w.delivered()
	p.sample(now, 1, 1, 1)
	if r.selected != "" {
		t.Fatal("healthy provider overridden")
	}
	for _, s := range []int{1, 3, 5} {
		w.begin(now.Add(time.Duration(s)*time.Second), "exit-2")
	}
	p.sample(now.Add(10*time.Second), 1, 1, 1)
	if r.selected != "exit-4" {
		t.Fatal("wrong recovery after exit-2", r.selected)
	}
}

func TestReuseOnlyAfterSmallPromptDelivery(t *testing.T) {
	for _, test := range []struct {
		elapsed  time.Duration
		received int64
		want     bool
	}{
		{time.Second, 0, false},
		{2 * time.Second, 256 << 10, true},
		{2 * time.Second, 256<<10 + 1, false},
		{4 * time.Second, 1, false},
		{25 * time.Second, 311296, false},
		{350 * time.Millisecond, 600, true},
	} {
		if canReuse(test.elapsed, test.received) != test.want {
			t.Errorf("reuse for %v", test)
		}
	}
}
