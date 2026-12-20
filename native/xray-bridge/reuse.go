package bridge

import (
	"context"
	"sync"
	"time"

	"github.com/xtls/xray-core/common/mux"
	"github.com/xtls/xray-core/features/outbound"
	"github.com/xtls/xray-core/proxy"
	"github.com/xtls/xray-core/proxy/tun"
	"github.com/xtls/xray-core/transport"
	"github.com/xtls/xray-core/transport/internet"
)

// Один занятый канал не должен задерживать новый запрос. Свободный
// канал можно использовать ещё раз без нового подключения к серверу.
// Срок жизни простаивающего соединения определяет сам Xray.
type streamWorker interface {
	Dispatch(context.Context, *transport.Link) bool
	Closed() bool
	Close() error
}

type streamSlot struct {
	worker streamWorker
	busy   bool
}

type reusableStreams struct {
	outbound.Handler
	create func() (streamWorker, error)
	mu     sync.Mutex
	closed bool
	slots  [4]streamSlot
}

func withReuse(h outbound.Handler) outbound.Handler {
	provider, ok := h.(proxy.GetOutbound)
	dialer, canDial := h.(internet.Dialer)
	if !ok || !canDial {
		return h
	}
	factory := &mux.DialingWorkerFactory{
		Proxy: provider.GetOutbound(), Dialer: dialer,
		Strategy: mux.ClientStrategy{MaxConcurrency: 1, MaxConnection: 128},
	}
	return &reusableStreams{Handler: h, create: func() (streamWorker, error) { return factory.Create() }}
}

func (h *reusableStreams) acquire() *streamSlot {
	h.mu.Lock()
	defer h.mu.Unlock()
	if h.closed {
		return nil
	}
	var empty *streamSlot
	for i := range h.slots {
		slot := &h.slots[i]
		if slot.busy {
			continue
		}
		if slot.worker != nil && !slot.worker.Closed() {
			slot.busy = true
			return slot
		}
		if empty == nil {
			empty = slot
		}
	}
	if empty == nil {
		return nil
	}
	worker, err := h.create()
	if err != nil {
		return nil
	}
	empty.worker, empty.busy = worker, true
	return empty
}

// После остановки большого файла за ним в канале ещё могут оставаться
// непрочитанные данные. Оставляем только быстрые ответы не больше окна
// TCP локального TUN. Саму передачу ни по времени, ни по размеру не прерываем.
func canReuse(elapsed time.Duration, received int64) bool {
	return elapsed < 4*time.Second && received > 0 && received <= 256<<10
}

func (h *reusableStreams) Dispatch(ctx context.Context, link *transport.Link) {
	// Только синхронный TCP из TUN. UDP, наблюдатель и служебные запросы
	// остаются у исходного обработчика. В очереди свободного места не ждём.
	if writer, ok := link.Writer.(*tun.TCPWriter); ok && writer.Counter != nil && ctx.Err() == nil {
		if slot := h.acquire(); slot != nil {
			first, observed := writer.Counter.(*firstDelivery)
			if !observed {
				first = &firstDelivery{Counter: writer.Counter}
				copyWriter := *writer
				copyWriter.Counter = first
				copyLink := *link
				copyLink.Writer = &copyWriter
				link = &copyLink
			}
			started := time.Now()
			// В этой версии Xray false возвращается только до принятия потока.
			// После принятия никогда не повторяем Dispatch, даже при обрыве.
			accepted := slot.worker.Dispatch(ctx, link)
			if !accepted || ctx.Err() != nil || !canReuse(time.Since(started), first.bytes.Load()) {
				_ = slot.worker.Close()
			}
			h.mu.Lock()
			slot.busy = false
			h.mu.Unlock()
			if accepted {
				return
			}
		}
	}
	h.Handler.Dispatch(ctx, link)
}

func (h *reusableStreams) Close() error {
	h.mu.Lock()
	h.closed = true
	for i := range h.slots {
		if w := h.slots[i].worker; w != nil {
			_ = w.Close()
		}
	}
	h.mu.Unlock()
	return h.Handler.Close()
}
