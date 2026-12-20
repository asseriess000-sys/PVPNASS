package bridge

import (
	"context"
	"sync"
	"sync/atomic"
	"time"

	"github.com/xtls/xray-core/features/outbound"
	"github.com/xtls/xray-core/features/stats"
	"github.com/xtls/xray-core/proxy/tun"
	"github.com/xtls/xray-core/transport"
)

// Учитываем первую успешную запись в TUN отдельно для каждого нового
// TCP-соединения. Ни служебный пакет Mux, ни ответ DNS, ни продолжающийся
// видеопоток не подтверждают работу новых соединений. Адресов и содержимого
// здесь нет. При смене выхода создаётся новое окно даже для прежнего тега.
type deliveryWindow struct {
	tag         string
	mu          sync.Mutex
	confirmed   bool
	source      string
	first, last time.Time
	attempts    int
}

const (
	stallWait    = 8 * time.Second
	retryGap     = 2 * time.Second
	freshAttempt = 12 * time.Second
)

func (w *deliveryWindow) begin(now time.Time, tag string) {
	w.mu.Lock()
	defer w.mu.Unlock()
	if w.attempts == 0 || now.Sub(w.last) > freshAttempt {
		w.first = now
		w.attempts = 0
	}
	w.attempts++
	w.last = now
	w.source = tag
}

func (w *deliveryWindow) delivered() {
	w.mu.Lock()
	defer w.mu.Unlock()
	w.confirmed = true
	w.attempts = 0
}

func (w *deliveryWindow) state(now time.Time) (confirmed, suspect, stalled bool, source string) {
	w.mu.Lock()
	defer w.mu.Unlock()
	// Не меняем выход из-за простоя, одной загрузки, одновременного
	// запуска вкладок или первой проверки после долгого сна.
	if w.attempts < 3 || w.last.Sub(w.first) < retryGap || now.Sub(w.last) > freshAttempt {
		return w.confirmed, false, false, w.source
	}
	return w.confirmed, true, now.Sub(w.first) >= stallWait, w.source
}

type firstDelivery struct {
	stats.Counter
	window *deliveryWindow
	bytes  atomic.Int64
}

func (c *firstDelivery) Add(n int64) int64 {
	prev := c.Counter.Add(n)
	if n > 0 && c.bytes.Add(n) == n && c.window != nil {
		c.window.delivered()
	}
	return prev
}

type observedHandler struct {
	outbound.Handler
	current *atomic.Pointer[deliveryWindow]
}

func (h *observedHandler) Dispatch(ctx context.Context, link *transport.Link) {
	// Xray вызывает Add только после успешной записи. Сохраняем исходные
	// типы reader/writer, их закрытие, контекст, маршрутизацию и счёт байтов.
	w := h.current.Load()
	if writer, ok := link.Writer.(*tun.TCPWriter); ok && writer.Counter != nil && w != nil && (w.tag == "" || w.tag == h.Tag()) {
		w.begin(time.Now(), h.Tag())
		copyWriter := *writer
		copyWriter.Counter = &firstDelivery{Counter: writer.Counter, window: w}
		copyLink := *link
		copyLink.Writer = &copyWriter
		link = &copyLink
	}
	h.Handler.Dispatch(ctx, link)
}

// До Start в закреплённой версии Xray RemoveHandler снимает регистрацию,
// не закрывая обработчик. Сразу возвращаем тот же обработчик под прежним
// тегом. По одному, чтобы сохранить порядок и выход по умолчанию.
func wrapHandler(m outbound.Manager, tag string, wrap func(outbound.Handler) outbound.Handler) error {
	if m == nil {
		return invalid
	}
	ctx := context.Background()
	h := m.GetHandler(tag)
	if h == nil {
		return invalid
	}
	wrapper := wrap(h)
	if m.RemoveHandler(ctx, tag) != nil {
		return invalid
	}
	if err := m.AddHandler(ctx, wrapper); err != nil {
		_ = wrapper.Close()
		return invalid
	}
	return nil
}

func (p *mobilePool) observe(m outbound.Manager) error {
	for _, tag := range p.targets {
		if err := wrapHandler(m, tag, func(h outbound.Handler) outbound.Handler {
			return &observedHandler{Handler: h, current: &p.current}
		}); err != nil {
			return err
		}
	}
	return nil
}
