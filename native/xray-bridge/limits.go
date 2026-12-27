package bridge

import (
	"context"
	"encoding/json"
	"errors"
	"runtime/debug"
	"runtime/metrics"
	"slices"
	"sync/atomic"

	"github.com/xtls/xray-core/common"
	xnet "github.com/xtls/xray-core/common/net"
	"github.com/xtls/xray-core/common/session"
	"github.com/xtls/xray-core/core"
	"github.com/xtls/xray-core/features/outbound"
	"github.com/xtls/xray-core/transport"
)

// Служба передаёт эти параметры отдельно от JSON поставщика. Очередной
// запуск после смены сети получает новый набор счётчиков. Пробы в отдельном
// процессе не участвуют ни в квотах, ни в показаниях памяти сеанса.
type limits struct {
	memoryMiB, tcp, udp int
}

var pendingLimits limits
var currentLimits *sessionLimits

func ConfigureSession(memoryMiB, tcp, udp int) bool {
	mu.Lock()
	defer mu.Unlock()
	if cleanupFailed || running != nil {
		return false
	}
	pendingLimits = limits{}
	if !slices.Contains([]int{0, 40, 60, 80, 100, 150}, memoryMiB) ||
		tcp < 0 || tcp > 65535 || udp < 0 || udp > 65535 {
		return false
	}
	pendingLimits = limits{memoryMiB, tcp, udp}
	return true
}

type flowLimit struct {
	max    int64
	active atomic.Int64
}

func (f *flowLimit) acquire() bool {
	for {
		count := f.active.Load()
		if f.max != 0 && count >= f.max {
			return false
		}
		if f.active.CompareAndSwap(count, count+1) {
			return true
		}
	}
}

type sessionLimits struct {
	tcp, udp   flowLimit
	inbound    map[string]bool
	restore    int64
	outputs    outboundCounters
	direct     []bool
	localDNS   string
	checkTag   string
	checkInput string
	check      *ActiveCheck
	updates    map[*UpdateRequest]struct{}
}

func startLimits(c *core.Config) *sessionLimits {
	if len(c.Inbound) == 0 {
		return nil
	}
	settings := pendingLimits
	pendingLimits = limits{}
	l := &sessionLimits{inbound: make(map[string]bool), restore: -1}
	l.tcp.max, l.udp.max = int64(settings.tcp), int64(settings.udp)
	l.checkTag = activeInput(c.Inbound)
	for _, in := range c.Inbound {
		l.inbound[in.GetTag()] = true
		if in.GetTag() == l.checkTag {
			switch in.GetProxySettings().GetType() {
			case "xray.proxy.tun.Config":
				l.checkInput = "tun"
			case "xray.proxy.socks.ServerConfig":
				l.checkInput = "socks"
			case "xray.proxy.http.ServerConfig":
				l.checkInput = "http"
			}
		}
		if in.GetProxySettings().GetType() == "xray.proxy.dokodemo.Config" {
			l.localDNS = in.GetTag()
		}
	}
	l.outputs = newOutboundCounters(c.Outbound)
	l.direct = make([]bool, len(c.Outbound))
	for i, out := range c.Outbound {
		l.direct[i] = out.GetProxySettings().GetType() == "xray.proxy.freedom.Config"
	}
	if settings.memoryMiB != 0 {
		l.restore = debug.SetMemoryLimit(int64(settings.memoryMiB) << 20)
	}
	return l
}

func (l *sessionLimits) close() {
	if l != nil && l.restore >= 0 {
		debug.SetMemoryLimit(l.restore)
		l.restore = -1
	}
}

// Вызывается по запросу экрана. Runtime/metrics даёт используемую память
// Go без полной остановки приложения и без памяти, уже отданной Android.
func CoreStats() string {
	mu.Lock()
	defer mu.Unlock()
	if currentLimits == nil || running == nil {
		return ""
	}
	s := []metrics.Sample{{Name: "/memory/classes/total:bytes"}, {Name: "/memory/classes/heap/released:bytes"}}
	metrics.Read(s)
	total, released := s[0].Value.Uint64(), s[1].Value.Uint64()
	stats, _ := json.Marshal(map[string]int64{
		"memoryMiB": int64((total - min(total, released) + (1<<20 - 1)) >> 20),
		"tcp":       currentLimits.tcp.active.Load(), "udp": currentLimits.udp.active.Load(),
	})
	return string(stats)
}

type limitedHandler struct {
	outbound.Handler
	limits  *sessionLimits
	counter *atomic.Int64
	direct  bool
}

type chargedFlow struct{}

func (h *limitedHandler) Dispatch(ctx context.Context, link *transport.Link) {
	in := session.InboundFromContext(ctx)
	out := session.OutboundsFromContext(ctx)
	check, _ := ctx.Value(activeRoute{}).(*ActiveCheck)
	if check != nil && ctx.Value(chargedFlow{}) != h.limits &&
		(check.owner != h.limits || h.counter == nil || h.direct || ctx.Err() != nil ||
			in == nil || h.limits.checkTag == "" || in.Tag != h.limits.checkTag ||
			!h.limits.inbound[in.Tag] ||
			len(out) == 0 || out[len(out)-1].Target.Network != xnet.Network_TCP) {
		// Правило отправило проверочный адрес напрямую или на служебный
		// выход. Не подключаемся и не показываем такой ответ как успех VPN.
		code := checkBlocked
		if check.owner != h.limits {
			code = checkInactive
		} else if h.direct {
			code = checkDirect
		}
		check.route.CompareAndSwap(0, code)
		common.Interrupt(link.Writer)
		common.Interrupt(link.Reader)
		return
	}
	// За один запрос может отвечать цепочка выходов. Берём место только
	// на её первом шаге, не учитываем DNS ядра и проверки наблюдателя.
	if in == nil || !h.limits.inbound[in.Tag] || len(out) == 0 ||
		ctx.Value(chargedFlow{}) == h.limits {
		h.Handler.Dispatch(ctx, link)
		return
	}
	var f *flowLimit
	switch out[len(out)-1].Target.Network {
	case xnet.Network_TCP:
		f = &h.limits.tcp
	case xnet.Network_UDP:
		f = &h.limits.udp
	default:
		h.Handler.Dispatch(ctx, link)
		return
	}
	if !f.acquire() {
		// В очередь не ставим. Иначе при заполнении квоты накапливаются
		// ожидающие соединения с буферами, ради которых её и включили.
		if check != nil {
			check.route.CompareAndSwap(0, checkLimit)
		}
		session.SubmitOutboundErrorToOriginator(ctx, errors.New("session flow limit"))
		common.Interrupt(link.Writer)
		common.Interrupt(link.Reader)
		return
	}
	defer f.active.Add(-1)
	if check != nil {
		check.route.CompareAndSwap(0, 1)
	} else if h.counter != nil && in.Tag != h.limits.localDNS {
		h.counter.Add(1)
		defer h.counter.Add(-1)
	}
	h.Handler.Dispatch(context.WithValue(ctx, chargedFlow{}, h.limits), link)
}

func (l *sessionLimits) wrapAt(index int) func(outbound.Handler) outbound.Handler {
	return func(h outbound.Handler) outbound.Handler {
		w := &limitedHandler{Handler: h, limits: l}
		if index >= 0 && index < len(l.outputs) {
			w.counter = l.outputs[index]
		}
		if index >= 0 && index < len(l.direct) {
			w.direct = l.direct[index]
		}
		return w
	}
}

// RemoveHandler поддерживает только непустые теги. Если в подписке есть
// безымянные выходы, регистрируем их сразу с обёрткой в исходном порядке,
// сохраняя первый выход по умолчанию и не придумывая тег для правил.
func (l *sessionLimits) newCore(ctx context.Context, c *core.Config) (*core.Instance, error) {
	if l == nil || !slices.ContainsFunc(c.Outbound, func(o *core.OutboundHandlerConfig) bool {
		return o.GetTag() == ""
	}) {
		return core.NewWithContext(ctx, c)
	}
	s, err := core.NewWithContext(ctx, &core.Config{App: c.App, Inbound: c.Inbound})
	if err != nil {
		return nil, err
	}
	ok := false
	defer func() {
		if !ok {
			_ = closeComponent(s.Close)
		}
	}()
	m, _ := s.GetFeature(outbound.ManagerType()).(outbound.Manager)
	if m == nil {
		return nil, invalid
	}
	for i, output := range c.Outbound {
		if output.GetTag() != "" {
			if core.AddOutboundHandler(s, output) != nil {
				return nil, invalid
			}
			continue
		}
		raw, err := core.CreateObject(s, output)
		h, valid := raw.(outbound.Handler)
		if err != nil || !valid {
			return nil, invalid
		}
		if m.AddHandler(ctx, l.wrapAt(i)(h)) != nil {
			_ = closeComponent(h.Close)
			return nil, invalid
		}
	}
	ok = true
	return s, nil
}
