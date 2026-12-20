package bridge

import (
	"slices"
	"strings"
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
// после возврата на Wi-Fi снова работает проверка из подписки.
type mobilePool struct {
	tag                  string
	targets              []string
	override             routing.BalancerOverrider
	index                int
	uploaded, downloaded int64
	pending              time.Time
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
func prepareMobile(c *core.Config) *mobilePool {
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
	if len(order) == 0 {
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
	return &mobilePool{tag: b.Tag, targets: order}
}

func (p *mobilePool) bind(r routing.BalancerOverrider) error {
	if r == nil {
		return invalid
	}
	p.override = r
	return r.SetOverrideTarget(p.tag, p.targets[0])
}

// Первый ответ выбранного выхода завершает подбор. Нет дополнительных проб,
// таймеров или повторной отправки данных пользователя. Следующий кандидат
// получает только новые запросы. Каждый выход пробуем не более одного раза.
func (p *mobilePool) sample(now time.Time, up, down, fromTarget int64) bool {
	if p.index+1 >= len(p.targets) || fromTarget > 0 || up < p.uploaded || down < p.downloaded {
		return false
	}
	if up > p.uploaded && down == p.downloaded && p.pending.IsZero() {
		p.pending = now
	}
	p.uploaded, p.downloaded = up, down
	if p.pending.IsZero() || now.Sub(p.pending) < 8*time.Second {
		return true
	}
	if p.override.SetOverrideTarget(p.tag, p.targets[p.index+1]) != nil {
		return false
	}
	p.index++
	p.pending = time.Time{}
	return p.index+1 < len(p.targets)
}
