package bridge

import (
	"slices"
	"strings"
	"sync/atomic"
	"time"

	"github.com/xtls/xray-core/app/observatory"
	"github.com/xtls/xray-core/app/observatory/burst"
	"github.com/xtls/xray-core/app/policy"
	"github.com/xtls/xray-core/app/router"
	"github.com/xtls/xray-core/common/serial"
	"github.com/xtls/xray-core/core"
	"github.com/xtls/xray-core/features/routing"
)

// Выбор для одного запуска Android. Сохранённый профиль остаётся исходным:
// на обычном Wi-Fi снова работает проверка из подписки.
type mobilePool struct {
	tag                  string
	targets              []string
	override             routing.BalancerOverrider
	index                int
	uploaded, downloaded int64
	pending              time.Time
	lastReply            int64
	handshake            time.Time
	current              atomic.Pointer[deliveryWindow]
	tracking, fast       bool
	switches             int
	nextChange           time.Time
}

func matchesTag(tag string, selectors []string) bool {
	for _, prefix := range selectors {
		if prefix != "" && strings.HasPrefix(tag, prefix) {
			return true
		}
	}
	return false
}

// Не распространяем автоматический переход на freedom, blackhole, служебные
// выходы или неизвестные протоколы. Имя тега не определяет назначение выхода.
func isProxy(kind string) bool {
	switch kind {
	case "xray.proxy.vless.outbound.Config", "xray.proxy.vmess.outbound.Config",
		"xray.proxy.trojan.ClientConfig", "xray.proxy.shadowsocks.ClientConfig",
		"xray.proxy.shadowsocks_2022.ClientConfig", "xray.proxy.hysteria.ClientConfig",
		"xray.proxy.socks.ClientConfig", "xray.proxy.http.ClientConfig":
		return true
	}
	return false
}

// Меняем только однозначную группу, у которой проверка доступности и
// балансировщик обслуживают одни и те же выходы. Маршруты, DNS, параметры
// транспорта и TLS не редактируем. При неоднозначности сохраняем весь JSON.
func preparePool(c *core.Config, providerFirst bool) *mobilePool {
	var config *router.Config
	var probes []string
	var counters *policy.Config
	routeIndex, observerIndex, policyIndex := -1, -1, -1
	for i, app := range c.App {
		switch app.Type {
		case serial.GetMessageType(&policy.Config{}):
			if policyIndex != -1 {
				return nil
			}
			msg, err := app.GetInstance()
			if err != nil {
				return nil
			}
			counters, policyIndex = msg.(*policy.Config), i
		case serial.GetMessageType(&router.Config{}):
			if routeIndex != -1 {
				return nil
			}
			msg, err := app.GetInstance()
			if err != nil {
				return nil
			}
			config, routeIndex = msg.(*router.Config), i
		case serial.GetMessageType(&observatory.Config{}), serial.GetMessageType(&burst.Config{}):
			if observerIndex != -1 {
				return nil
			}
			msg, err := app.GetInstance()
			if err != nil {
				return nil
			}
			probes = msg.(interface{ GetSubjectSelector() []string }).GetSubjectSelector()
			observerIndex = i
		}
	}
	stats := counters.GetSystem().GetStats()
	if stats == nil || !stats.InboundUplink || !stats.InboundDownlink {
		return nil
	}
	if config == nil || config.Script != "" || len(config.BalancingRule) != 1 || len(probes) == 0 {
		return nil
	}
	b := config.BalancingRule[0]
	if b.Tag == "" || (b.Strategy != "leastping" && b.Strategy != "leastload") {
		return nil
	}
	used := false
	for _, rule := range config.Rule {
		if rule.GetBalancingTag() == b.Tag {
			used = true
			break
		}
	}
	if !used {
		return nil
	}
	if slices.Contains(probes, "") || slices.Contains(b.OutboundSelector, "") {
		return nil
	}
	var order []string
	seen := make(map[string]bool)
	for _, out := range c.Outbound {
		selected := matchesTag(out.Tag, b.OutboundSelector)
		if selected != matchesTag(out.Tag, probes) {
			return nil
		}
		if !selected {
			continue
		}
		if seen[out.Tag] || !isProxy(out.GetProxySettings().GetType()) {
			return nil
		}
		seen[out.Tag] = true
		order = append(order, out.Tag)
	}
	if len(order) < 2 {
		return nil
	}
	// Не подменяем явный запрет или выход вне группы. Без fallback Xray
	// при недоступности проверок использует первый выход конфигурации.
	first := b.FallbackTag
	if first == "" {
		first = c.Outbound[0].Tag
	}
	if !seen[first] {
		return nil
	}
	for i, tag := range order {
		if tag == first {
			copy(order[1:i+1], order[:i])
			order[0] = first
			break
		}
	}
	// На раздаче сохраняем исходный выбор и проверки провайдера.
	// Первый выход профиля может быть доступен, но заметно медленнее.
	if providerFirst {
		p := &mobilePool{tag: b.Tag, targets: order, tracking: true}
		p.current.Store(&deliveryWindow{})
		return p
	}
	// Для roundrobin без fallbackTag ядру не требуется observatory.
	// До старта закрепляем один выход, чтобы DNS и сайты не меняли адрес
	// между запросами. Override применяется только к новым соединениям.
	b.Strategy, b.StrategySettings, b.FallbackTag = "roundrobin", nil, ""
	// Счётчик самого выхода не путает ответ через прокси с разрешённым
	// прямым трафиком, сообщением об ошибке DNS или ответом локального сервиса.
	stats.OutboundDownlink = true
	c.App[policyIndex] = serial.ToTypedMessage(counters)
	c.App[routeIndex] = serial.ToTypedMessage(config)
	c.App = append(c.App[:observerIndex], c.App[observerIndex+1:]...)
	p := &mobilePool{tag: b.Tag, targets: order}
	p.current.Store(&deliveryWindow{tag: order[0]})
	return p
}

func (p *mobilePool) bind(r routing.BalancerOverrider) error {
	if r == nil {
		return invalid
	}
	p.override = r
	if p.current.Load().tag == "" {
		return nil
	}
	return r.SetOverrideTarget(p.tag, p.targets[0])
}

// Сам по себе ответ транспорта (например, согласование соединения)
// не подтверждает доставку данных в TUN. Учитываем смежные отсчёты:
// ядро может записать ответ в TUN чуть позже, чем прочитало из сокета.
// Никогда не повторяем запрос и не выходим из группы провайдера.
const mobileWait = 6 * time.Second

// Возвращает необходимость ускоренного опроса. После первого ответа
// обработчики продолжают наблюдать за новыми соединениями до Stop.
func (p *mobilePool) sample(now time.Time, up, down, fromTarget int64) bool {
	confirmed, suspect, stalled, source := p.current.Load().state(now)
	if confirmed {
		p.tracking = true
	}
	if p.tracking {
		if stalled && !now.Before(p.nextChange) {
			if source != "" {
				i := slices.Index(p.targets, source)
				if i < 0 {
					return false
				}
				p.index = i
			}
			return p.advance(now)
		}
		return suspect && !now.Before(p.nextChange)
	}
	// До первого ответа поддерживаем и приложения без TCP. Не переносим
	// результат от старого выхода и не листаем группу после долгого сна.
	if up < p.uploaded || down < p.downloaded || fromTarget < p.lastReply ||
		!p.pending.IsZero() && now.Sub(p.pending) > freshAttempt {
		p.pending, p.handshake = time.Time{}, time.Time{}
	}
	if fromTarget > p.lastReply {
		p.handshake = now
	}
	if down > p.downloaded && !p.handshake.IsZero() && now.Sub(p.handshake) <= 3*time.Second {
		p.tracking = true
		return false
	}
	if up > p.uploaded && down == p.downloaded && p.pending.IsZero() {
		p.pending = now
	}
	p.uploaded, p.downloaded, p.lastReply = up, down, fromTarget
	// Ускоряем очередной отсчёт только пока ждём ответ. Иначе телефон
	// после простоя опрашивал бы ядро чаще даже без единого запроса.
	if now.Before(p.nextChange) || p.pending.IsZero() {
		return false
	}
	if now.Sub(p.pending) < mobileWait {
		return true
	}
	return p.advance(now)
}

func (p *mobilePool) advance(now time.Time) bool {
	next := (p.index + 1) % len(p.targets)
	tag := p.targets[next]
	if p.override == nil || p.override.SetOverrideTarget(p.tag, tag) != nil {
		p.nextChange = now.Add(30 * time.Second)
		return false
	}
	p.index = next
	p.switches++
	p.current.Store(&deliveryWindow{tag: tag})
	p.pending, p.handshake, p.lastReply = time.Time{}, time.Time{}, 0
	// Для повторного перехода нужна новая серия попыток на этом выходе.
	// После полного круга даём сети восстановиться без частых переключений.
	if p.tracking || next+1 == len(p.targets) {
		p.tracking = true
		p.nextChange = now.Add(stallWait)
		if p.switches%len(p.targets) == 0 {
			p.nextChange = now.Add(30 * time.Second)
		}
		return false
	}
	return true
}
