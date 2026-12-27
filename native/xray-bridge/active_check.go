package bridge

import (
	"context"
	"errors"
	"io"
	"net"
	"net/http"
	"net/http/httptrace"
	"slices"
	"sync/atomic"
	"syscall"
	"time"

	xnet "github.com/xtls/xray-core/common/net"
	"github.com/xtls/xray-core/common/session"
	"github.com/xtls/xray-core/core"
	"github.com/xtls/xray-core/features/stats"
	"online.pvpnass.client/windows-helper/probe"
)

// Результат канала остаётся целым числом. Ошибки не выносят наружу
// ни имя выхода, ни адрес, ни диагностический текст стороннего сервера.
const (
	checkFailed    int64 = -1
	checkDirect    int64 = -2
	checkBlocked   int64 = -3
	checkTimeout   int64 = -4
	checkInactive  int64 = -5
	checkInvalid   int64 = -6
	checkLimit     int64 = -7
	checkTransport int64 = -8
)

// Сопоставляемся с реальными входами подготовленного ядра. При совместной
// работе TUN и портов проверяем TUN, для одних портов предпочитаем SOCKS.
func activeInput(inputs []*core.InboundHandlerConfig) string {
	var socks, httpTag string
	for _, in := range inputs {
		switch in.GetProxySettings().GetType() {
		case "xray.proxy.tun.Config":
			if in.GetTag() == "tun-in" {
				return in.GetTag()
			}
		case "xray.proxy.socks.ServerConfig":
			socks = in.GetTag()
		case "xray.proxy.http.ServerConfig":
			httpTag = in.GetTag()
		}
	}
	if socks != "" {
		return socks
	}
	return httpTag
}

type activeRoute struct{}

// ReserveBytes читает только реальный TUN без изменения статистики и
// состояния адаптивного выбора. Отсутствие счётчика не равно молчанию.
func ReserveBytes(up bool) int64 {
	mu.Lock()
	defer mu.Unlock()
	if running == nil || !running.IsRunning() || currentLimits == nil ||
		currentLimits.checkTag != "tun-in" || mobile != nil {
		return -1
	}
	m, ok := running.GetFeature(stats.ManagerType()).(stats.Manager)
	if !ok {
		return -1
	}
	direction := "downlink"
	if up {
		direction = "uplink"
	}
	c := m.GetCounter("inbound>>>tun-in>>>traffic>>>" + direction)
	if c == nil {
		return -1
	}
	return c.Value()
}

// ActiveCheck живёт только до завершения одного запроса. У него нет
// ссылки на профиль, нового экземпляра Xray или общей очереди замеров.
type ActiveCheck struct {
	owner   *sessionLimits
	ctx     context.Context
	cancel  context.CancelFunc
	options probe.Options
	used    atomic.Bool
	route   atomic.Int64
	failed  atomic.Int64
}

// Сопоставляем лишь номер фактического проксируемого выхода в пределах
// одного экземпляра ядра. Не раскрываем его адрес, имя, ключ или тег.
func (p *ActiveCheck) selectRoute(counter *atomic.Int64) {
	if p.owner == nil || counter == nil {
		return
	}
	if index := slices.Index(p.owner.outputs, counter); index >= 0 {
		p.route.CompareAndSwap(0, int64(index+1))
	}
}

func (p *ActiveCheck) noteFailure(err error, connected bool) {
	route := p.route.Load()
	if route <= 0 || connected || p.ctx == nil || p.ctx.Err() == context.Canceled {
		return
	}
	// Не считаем отказом сервера ошибки сертификата, HTTP-статус,
	// перенаправление и молчание сайта после установления TLS.
	if errors.Is(err, context.DeadlineExceeded) || errors.Is(err, io.EOF) ||
		errors.Is(err, syscall.ECONNRESET) || errors.Is(err, syscall.ECONNREFUSED) {
		p.failed.Store(route)
	}
}

// FailedRoute возвращает ноль, если причина отказа неоднозначна.
func (p *ActiveCheck) FailedRoute() int64 {
	if p == nil {
		return 0
	}
	return p.failed.Load()
}

func PrepareActive(service string, seconds int) *ActiveCheck {
	options := probe.Options{Service: service, Timeout: seconds, Samples: 1, Method: http.MethodGet, Mode: "fresh"}
	if !options.Valid() {
		return &ActiveCheck{}
	}
	mu.Lock()
	defer mu.Unlock()
	l := currentLimits
	if running == nil || !running.IsRunning() || l == nil || l.checkTag == "" {
		return nil
	}
	ctx, cancel := context.WithTimeout(context.Background(), time.Duration(seconds)*time.Second)
	return &ActiveCheck{ctx: ctx, cancel: cancel, options: options, owner: l}
}

func (p *ActiveCheck) Cancel() {
	if p != nil && p.cancel != nil {
		p.cancel()
	}
}

func (p *ActiveCheck) statusLocked() int64 {
	if p.owner == nil || currentLimits != p.owner || running == nil || !running.IsRunning() {
		return checkInactive
	}
	if p.ctx.Err() == context.DeadlineExceeded {
		return checkTimeout
	}
	if p.ctx.Err() != nil {
		return checkFailed
	}
	return 0
}

func (p *ActiveCheck) reserve() int64 {
	mu.Lock()
	defer mu.Unlock()
	if status := p.statusLocked(); status != 0 {
		return status
	}
	if p.owner.check != nil {
		return checkFailed
	}
	p.owner.check = p
	return 0
}

func (p *ActiveCheck) context() context.Context {
	ctx := context.WithValue(p.ctx, activeRoute{}, p)
	// HTTPS всегда начинается с TLS. Передаём реальный протокол в правила,
	// не подставляя IP-адрес, имя пользователя или метку принудительного выхода.
	ctx = session.ContextWithContent(ctx, &session.Content{Protocol: "tls"})
	return session.ContextWithInbound(ctx, &session.Inbound{
		Tag: p.owner.checkTag, Name: p.owner.checkInput, CanSpliceCopy: 3,
	})
}

func (p *ActiveCheck) transport() *http.Transport {
	return &http.Transport{
		DisableKeepAlives: true, DisableCompression: true,
		MaxResponseHeaderBytes: 32 << 10, MaxConnsPerHost: 1,
		DialContext: func(c context.Context, network, addr string) (net.Conn, error) {
			// Домен передаём Xray как есть. Нет резолвера net/http, системного
			// прокси и запасного маршрута при остановке или смене ядра.
			dest, err := xnet.ParseDestination("tcp:" + addr)
			if err != nil || network != "tcp" || dest.Port != 443 || !dest.Address.Family().IsDomain() {
				return nil, invalid
			}
			mu.Lock()
			defer mu.Unlock()
			if c.Err() != nil || p.statusLocked() != 0 || p.owner.check != p {
				return nil, errors.New("inactive session")
			}
			// core.Dial сразу создаёт пару внутренних каналов. Сама передача
			// идёт после освобождения mu, поэтому Stop не ждёт ответа сервера.
			return core.Dial(p.context(), running, dest)
		},
	}
}

func (p *ActiveCheck) Run() (result int64) {
	if p == nil || !p.used.CompareAndSwap(false, true) {
		return checkFailed
	}
	if p.ctx == nil {
		return checkInvalid
	}
	defer p.Cancel()
	defer func() {
		if recover() != nil {
			result = checkFailed
		}
	}()
	if status := p.reserve(); status != 0 {
		return status
	}
	defer func() {
		mu.Lock()
		defer mu.Unlock()
		p.owner.check = nil
		if status := p.statusLocked(); status != 0 {
			result = status
		}
	}()
	transport := p.transport()
	defer transport.CloseIdleConnections()
	var connected atomic.Bool
	ctx := httptrace.WithClientTrace(p.ctx, &httptrace.ClientTrace{
		GotConn:              func(httptrace.GotConnInfo) { connected.Store(true) },
		GotFirstResponseByte: func() { connected.Store(true) },
	})
	ms, err := probe.Measure(ctx, transport, p.options, time.Now)
	p.noteFailure(err, connected.Load())
	return p.outcome(ms, err)
}

func (p *ActiveCheck) outcome(ms int, err error) int64 {
	if errors.Is(err, context.DeadlineExceeded) || p.ctx.Err() == context.DeadlineExceeded {
		return checkTimeout
	}
	if p.ctx.Err() != nil {
		return checkFailed
	}
	route := p.route.Load()
	if route < 0 {
		return route
	}
	if route == 0 {
		// Диспетчер закрыл поток до вызова выхода. Не считаем его туннелем.
		return checkBlocked
	}
	if err != nil || ms <= 0 {
		return checkTransport
	}
	return int64(ms)
}
