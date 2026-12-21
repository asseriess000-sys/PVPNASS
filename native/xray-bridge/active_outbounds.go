package bridge

import (
	"encoding/json"
	"sync/atomic"

	"github.com/xtls/xray-core/core"
)

// Индекс совпадает с позицией в готовом JSON, в том числе у выходов без
// тега. Вместо имени сервера и адреса храним только счётчик живых Dispatch.
// Прямые выходы, внутренние службы и неизвестные протоколы не показываем.
type outboundCounters []*atomic.Int64

func newOutboundCounters(outputs []*core.OutboundHandlerConfig) outboundCounters {
	var counters outboundCounters
	tags := make(map[string]bool, len(outputs))
	for i, out := range outputs {
		if tag := out.GetTag(); tag != "" {
			if tags[tag] {
				// Нельзя однозначно связать обработчик с номером в конфиге.
				return nil
			}
			tags[tag] = true
		}
		kind := out.GetProxySettings().GetType()
		if isProxy(kind) || kind == "xray.proxy.wireguard.DeviceConfig" {
			if counters == nil {
				counters = make(outboundCounters, len(outputs))
			}
			counters[i] = new(atomic.Int64)
		}
	}
	return counters
}

func (c outboundCounters) snapshot() string {
	if len(c) == 0 {
		return ""
	}
	// Ограничиваем размер ответа независимо от числа выходов в профиле.
	result := struct {
		Items [][2]int64 `json:"items"`
		More  int        `json:"more"`
	}{Items: make([][2]int64, 0, 3)}
	for i, counter := range c {
		if counter == nil {
			continue
		}
		if n := counter.Load(); n > 0 {
			if len(result.Items) < cap(result.Items) {
				result.Items = append(result.Items, [2]int64{int64(i + 1), n})
			} else {
				result.More++
			}
		}
	}
	raw, _ := json.Marshal(result)
	return string(raw)
}

// ActiveOutbounds возвращает снимок действующего сеанса только по запросу
// видимого экрана. Нет фонового опроса ядра и чтения передаваемых данных.
func ActiveOutbounds() string {
	mu.Lock()
	defer mu.Unlock()
	if currentLimits == nil || running == nil {
		return ""
	}
	return currentLimits.outputs.snapshot()
}
