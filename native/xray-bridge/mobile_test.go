package bridge

import (
	"context"
	"encoding/json"
	"reflect"
	"strings"
	"testing"
	"time"

	"github.com/xtls/xray-core/app/observatory"
	"github.com/xtls/xray-core/app/observatory/burst"
	"github.com/xtls/xray-core/app/policy"
	"github.com/xtls/xray-core/app/router"
	"github.com/xtls/xray-core/common/serial"
	"github.com/xtls/xray-core/core"
)

// Только формат профиля и выбор маршрута. Нет TUN, портов или core.New.
const sampleProfile = `{
  "stats":{},
  "policy":{"system":{"statsInboundUplink":true,"statsInboundDownlink":true}},
  "dns":{"servers":["192.0.2.10","192.0.2.11"]},
  "outbounds":[
    {"tag":"exit-1","protocol":"vless","settings":{"vnext":[{"address":"192.0.2.1","port":443,"users":[{"id":"00000000-0000-0000-0000-000000000000","encryption":"none"}]}]},"streamSettings":{"security":"tls","tlsSettings":{"serverName":"example.invalid"}}},
    {"tag":"exit-2","protocol":"socks","settings":{"servers":[{"address":"192.0.2.2","port":1080}]}},
    {"tag":"exit-3","protocol":"socks","settings":{"servers":[{"address":"192.0.2.3","port":1080}]}},
    {"tag":"exit-4","protocol":"socks","settings":{"servers":[{"address":"192.0.2.4","port":1080}]}},
    {"tag":"direct","protocol":"freedom"},
    {"tag":"block","protocol":"blackhole"}
  ],
  "observatory":{"subjectSelector":["exit-"],"probeURL":"https://example.invalid/check"},
  "routing":{"domainStrategy":"AsIs","rules":[
    {"ip":["192.0.2.20"],"outboundTag":"direct"},
    {"domain":["domain:blocked.invalid"],"outboundTag":"block"},
    {"inboundTag":["tun-in"],"balancerTag":"pool"},
    {"inboundTag":["pvpnass-resolver"],"balancerTag":"pool"}],
    "balancers":[{"tag":"pool","selector":["exit-"],"strategy":{"type":"leastPing"},"fallbackTag":"exit-3"}]}
}`

func parseFixture(t *testing.T, data string) *core.Config {
	t.Helper()
	c, err := core.LoadConfig("json", strings.NewReader(data))
	if err != nil {
		t.Fatalf("fixture failed: %v", err)
	}
	return c
}

func encoded(t *testing.T, value any) string {
	t.Helper()
	data, err := json.Marshal(value)
	if err != nil {
		t.Fatal(err)
	}
	return string(data)
}

func mobileRouter(t *testing.T, c *core.Config) *router.Config {
	t.Helper()
	for _, app := range c.App {
		if app.Type == serial.GetMessageType(&router.Config{}) {
			cfg, err := app.GetInstance()
			if err != nil {
				t.Fatal(err)
			}
			return cfg.(*router.Config)
		}
	}
	t.Fatal("missing router")
	return nil
}

func TestMobileKeepsRulesDNSProxiesAndTransport(t *testing.T) {
	for _, raw := range []string{sampleProfile,
		strings.NewReplacer("\"observatory\"", "\"burstObservatory\"", "leastPing", "leastLoad", `"probeURL":"https://example.invalid/check"`, `"pingConfig":{"destination":"https://example.invalid/check"}`).Replace(sampleProfile)} {
		c := parseFixture(t, raw)
		before := encoded(t, c.Outbound)
		rules := encoded(t, mobileRouter(t, c).Rule)
		apps := map[string]string{}
		for _, app := range c.App {
			apps[app.Type] = encoded(t, app)
		}
		p := preparePool(c, false)
		if p == nil || p.tag != "pool" || !reflect.DeepEqual(p.targets, []string{"exit-3", "exit-1", "exit-2", "exit-4"}) {
			t.Fatal("unexpected candidate set", p)
		}
		if before != encoded(t, c.Outbound) || rules != encoded(t, mobileRouter(t, c).Rule) {
			t.Fatal("outbounds or rules changed")
		}
		if len(c.App) != len(apps)-1 {
			t.Fatal("expected exactly one observer removed")
		}
		for _, app := range c.App {
			switch app.Type {
			case serial.GetMessageType(&observatory.Config{}), serial.GetMessageType(&burst.Config{}):
				t.Fatal("background probe left")
			case serial.GetMessageType(&policy.Config{}):
				cfg, _ := app.GetInstance()
				if !cfg.(*policy.Config).GetSystem().GetStats().OutboundDownlink {
					t.Fatal("missing reply counter")
				}
			case serial.GetMessageType(&router.Config{}):
				b := mobileRouter(t, c).BalancingRule[0]
				if b.Strategy != "roundrobin" || b.FallbackTag != "" || b.StrategySettings != nil {
					t.Fatal("requires external checks")
				}
			default:
				if encoded(t, app) != apps[app.Type] {
					t.Fatal("unrelated app changed")
				}
			}
		}
		// Новый запуск читает неизменённый исходник.
		if len(parseFixture(t, raw).App) != len(apps) {
			t.Fatal("original profile changed")
		}
	}
}

func TestMobileRefusesAmbiguousAndDirectTargets(t *testing.T) {
	for _, pair := range [][2]string{
		{"\"fallbackTag\":\"exit-3\"", "\"fallbackTag\":\"block\""},
		{"\"fallbackTag\":\"exit-3\"", "\"fallbackTag\":\"direct\""},
		{"\"fallbackTag\":\"exit-3\"", "\"fallbackTag\":\"missing\""},
		{"\"subjectSelector\":[\"exit-\"]", "\"subjectSelector\":[\"exit-1\"]"},
		{"\"tag\":\"direct\"", "\"tag\":\"exit-5\""},
		{"\"tag\":\"block\"", "\"tag\":\"exit-5\""},
		{"leastPing", "random"},
		{"\"statsInboundUplink\":true", "\"statsInboundUplink\":false"},
		{"\"balancers\":[", "\"balancers\":[{\"tag\":\"other\",\"selector\":[\"exit-\"]},"},
		{"\"selector\":[\"exit-\"]", "\"selector\":[\"exit-2\"]"},
		{"\"tag\":\"exit-2\"", "\"tag\":\"exit-1\""},
	} {
		c := parseFixture(t, strings.Replace(sampleProfile, pair[0], pair[1], 1))
		before := encoded(t, c)
		if preparePool(c, false) != nil || before != encoded(t, c) {
			t.Fatalf("profile changed for %s", pair[1])
		}
	}
	c := parseFixture(t, `{"outbounds":[{"protocol":"freedom"}]}`)
	if preparePool(c, false) != nil {
		t.Fatal("ordinary profile changed")
	}
}

func TestMobileActualRouterFallback(t *testing.T) {
	c := parseFixture(t, sampleProfile)
	p := preparePool(c, false)
	if p == nil {
		t.Fatal("missing mobile pool")
	}
	r := new(router.Router)
	if err := r.Init(context.Background(), mobileRouter(t, c), nil, nil, nil); err != nil {
		t.Fatal(err)
	}
	defer r.Close()
	if err := p.bind(r); err != nil {
		t.Fatal(err)
	}
	now := time.Unix(100, 0)
	check := func(s, up, down, received int64, tag string, watching bool) {
		t.Helper()
		if p.sample(now.Add(time.Duration(s)*time.Second), up, down, received) != watching {
			t.Fatalf("watch at %d", s)
		}
		if target, err := r.GetOverrideTarget("pool"); err != nil || target != tag {
			t.Fatalf("at %d target %s", s, target)
		}
	}
	check(0, 0, 0, 0, "exit-3", false)
	check(45, 0, 0, 0, "exit-3", false)
	check(48, 100, 60, 0, "exit-3", false) // ответ другого маршрута
	check(50, 150, 60, 0, "exit-3", true)
	check(55, 200, 60, 0, "exit-3", true)
	check(56, 220, 60, 0, "exit-1", true)
	check(100, 220, 60, 0, "exit-1", false) // без запросов не листаем
	check(104, 310, 60, 0, "exit-1", true)
	check(113, 320, 60, 0, "exit-2", true)
	check(116, 340, 60, 0, "exit-2", true)
	check(125, 360, 60, 0, "exit-4", false)
	check(200, 460, 60, 0, "exit-4", false)
	if p.bind(nil) == nil {
		t.Fatal("missing router")
	}
}

func TestMobileStopsOnActualReply(t *testing.T) {
	c := parseFixture(t, strings.Replace(sampleProfile, `,"fallbackTag":"exit-3"`, "", 1))
	p := preparePool(c, false)
	if p == nil || p.targets[0] != "exit-1" {
		t.Fatal("default target")
	}
	now := time.Unix(100, 0)
	if !p.sample(now, 100, 0, 0) || p.sample(now.Add(20*time.Second), 150, 50, 5) {
		t.Fatal("unexpected switch after reply")
	}
	if p.index != 0 {
		t.Fatal("target changed")
	}
}

func TestScreenOffSelectionAndIdle(t *testing.T) {
	// Интервалы службы при погашенном экране. Не ждём реальные секунды
	// и не посылаем сетевых запросов.
	const idle, selecting = 15 * time.Second, 6 * time.Second
	if selecting < mobileWait || selecting >= freshAttempt {
		t.Fatal("sampling misses mobile recovery window")
	}
	p, _ := recoveryPool(t)
	now := time.Unix(100, 0)
	if p.fast || p.sample(now, 0, 0, 0) {
		t.Fatal("idle connection should not require fast polling")
	}
	now = now.Add(idle)
	if !p.sample(now, 100, 0, 0) {
		t.Fatal("no early sample scheduled for unanswered traffic")
	}
	now = now.Add(selecting)
	if !p.sample(now, 100, 0, 0) || p.switches != 1 {
		t.Fatal("screen-off selection missed the stalled exit")
	}
	now = now.Add(selecting)
	if p.sample(now, 100, 0, 0) || p.switches != 1 {
		t.Fatal("unused exit should return to idle polling")
	}
	now = now.Add(idle)
	if !p.sample(now, 200, 0, 0) || p.sample(now.Add(idle), 200, 0, 0) || p.switches != 1 {
		t.Fatal("late callback after sleep must not act on an expired attempt")
	}
	now = now.Add(2 * idle)
	if !p.sample(now, 300, 0, 0) || p.sample(now.Add(selecting), 300, 100, 150) || p.switches != 1 {
		t.Fatal("actual delivery should end fast polling without a switch")
	}
}

func TestPreparedProfileIsolation(t *testing.T) {
	profile := Prepare(sampleProfile)
	if profile == nil || Prepare("{") != nil {
		t.Fatal("invalid prepare")
	}
	before := encoded(t, profile.config)
	for i := 0; i < 10; i++ {
		c := profile.copyConfig()
		if preparePool(c, false) == nil || encoded(t, profile.config) != before || encoded(t, profile.copyConfig()) != before {
			t.Fatal("cellular profile leaked into Wi-Fi")
		}
	}
	if Selecting() {
		t.Fatal("parsing started a live session")
	}
}

func TestTransportOnlyReplyCannotFreezeSelection(t *testing.T) {
	c := parseFixture(t, sampleProfile)
	p := preparePool(c, false)
	r := new(router.Router)
	if err := r.Init(context.Background(), mobileRouter(t, c), nil, nil, nil); err != nil {
		t.Fatal(err)
	}
	defer r.Close()
	if err := p.bind(r); err != nil {
		t.Fatal(err)
	}
	now := time.Unix(100, 0)
	if !p.sample(now, 60, 0, 0) || !p.sample(now.Add(time.Second), 80, 0, 120) {
		t.Fatal("only service traffic")
	}
	if !p.sample(now.Add(mobileWait), 140, 0, 120) || p.index != 1 {
		t.Fatal("first candidate stalled")
	}
	if !p.sample(now.Add(7*time.Second), 170, 0, 20) ||
		p.sample(now.Add(8*time.Second), 180, 90, 20) || p.index != 1 {
		t.Fatal("delayed delivery did not stop selection")
	}
}
