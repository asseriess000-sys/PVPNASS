package bridge

import (
	"context"
	"encoding/json"
	"os"
	"path/filepath"
	"testing"

	"github.com/xtls/xray-core/app/router"
	xnet "github.com/xtls/xray-core/common/net"
	"github.com/xtls/xray-core/common/session"
	"github.com/xtls/xray-core/core"
	"github.com/xtls/xray-core/features/outbound"
	rsession "github.com/xtls/xray-core/features/routing/session"
	"google.golang.org/protobuf/proto"
)

// Тест использует настоящий код выбора маршрута Xray. Менеджер знает
// только имена выходов. Создавать соединения, порты и наблюдатели не умеет.
type fixtureTargets struct {
	outbound.Manager
	tags []string
}

func (f fixtureTargets) Select(prefixes []string) []string {
	var result []string
	for _, tag := range f.tags {
		if matchesTag(tag, prefixes) {
			result = append(result, tag)
		}
	}
	return result
}

func routeFixture(t *testing.T, name string) (*router.Config, fixtureTargets) {
	t.Helper()
	raw, err := os.ReadFile(filepath.Join("..", "..", "app", "test", "golden", "routes", name+".json"))
	if err != nil {
		t.Fatal(err)
	}
	if !safeDocument(string(raw)) || !quietDocument(string(raw), true) {
		t.Fatal("unexpected application profile")
	}
	var doc struct {
		Routing   json.RawMessage
		Outbounds []struct{ Tag, Protocol string }
	}
	if json.Unmarshal(raw, &doc) != nil {
		t.Fatal("bad fixture")
	}
	// В обычном go test разбираем только routing. Ни один TUN-конфиг
	// не передаётся core.LoadConfig. Полная проверка ниже читает только
	// готовые protobuf, предварительно созданные командой xray convert pb.
	partial := parseFixture(t, "{\"routing\":"+string(doc.Routing)+"}")
	rules := mobileRouter(t, partial)
	targets := fixtureTargets{}
	want := map[string]string{"edge": "socks", "local": "freedom", "deny": "blackhole", "pvpnass-dns": "dns"}
	for _, o := range doc.Outbounds {
		if want[o.Tag] == "" || want[o.Tag] != o.Protocol {
			t.Fatal("changed outbound")
		}
		targets.tags = append(targets.tags, o.Tag)
		delete(want, o.Tag)
	}
	if len(want) != 0 {
		t.Fatal("missing outbound")
	}
	if dir := os.Getenv("PVPNASS_ROUTE_PROTOBUFS"); dir != "" {
		pb, err := os.ReadFile(filepath.Join(dir, name+".pb"))
		if err != nil {
			t.Fatal(err)
		}
		var compiled core.Config
		if proto.Unmarshal(pb, &compiled) != nil || !sessionInput(&compiled) {
			t.Fatal("invalid compiled TUN input")
		}
		final := mobileRouter(t, &compiled)
		if !proto.Equal(rules, final) {
			t.Fatal("routing changed during conversion")
		}
		types := map[string]string{
			"edge":        "xray.proxy.socks.ClientConfig",
			"local":       "xray.proxy.freedom.Config",
			"deny":        "xray.proxy.blackhole.Config",
			"pvpnass-dns": "xray.proxy.dns.Config",
		}
		if len(compiled.Outbound) != len(targets.tags) {
			t.Fatal("wrong number of compiled outbounds")
		}
		for i, out := range compiled.Outbound {
			if targets.tags[i] != out.Tag || out.ProxySettings.GetType() != types[out.Tag] {
				t.Fatalf("invalid compiled outbound %d", i)
			}
		}
		rules = final
	}
	return rules, targets
}

func TestProviderRoutes(t *testing.T) {
	for name, expected := range map[string][3]string{
		"first":   {"edge", "local", "deny"},
		"other":   {"local", "deny", "edge"},
		"changed": {"deny", "edge", "local"},
	} {
		t.Run(name, func(t *testing.T) {
			rules, targets := routeFixture(t, name)
			if rules.Script != "" || rules.DomainStrategy != router.Config_AsIs {
				t.Fatal("only local deterministic rules allowed")
			}
			for _, r := range rules.Rule {
				if r.Webhook != nil {
					t.Fatal("webhook in fixture")
				}
			}
			// Не вызываем core.New, Router.Start, DNS или отправку трафика.
			r := new(router.Router)
			if err := r.Init(context.Background(), rules, nil, targets, nil); err != nil {
				t.Fatal(err)
			}
			check := func(input string, dest xnet.Destination, want string) {
				t.Helper()
				got, err := r.PickRoute(&rsession.Context{Inbound: &session.Inbound{Tag: input}, Outbound: &session.Outbound{Target: dest}})
				if err != nil || got.GetOutboundTag() != want {
					t.Fatalf("route %s %s expected %s", input, dest, want)
				}
			}
			for i, domain := range []string{"alpha.invalid", "beta.invalid", "gamma.invalid"} {
				address := xnet.DomainAddress(domain)
				check("tun-in", xnet.TCPDestination(address, 443), expected[i])
				check("tun-in", xnet.UDPDestination(address, 443), expected[i])
				check("not-a-client", xnet.TCPDestination(address, 443), "deny")
			}
			check("tun-in", xnet.TCPDestination(xnet.DomainAddress("unmatched.invalid"), 443), "deny")
			check("tun-in", xnet.UDPDestination(xnet.ParseAddress("172.19.0.2"), 53), "pvpnass-dns")
			check("tun-in", xnet.UDPDestination(xnet.ParseAddress("172.19.0.2"), 54), "deny")
			check("internal-dns", xnet.UDPDestination(xnet.ParseAddress("192.0.2.53"), 53), "edge")
		})
	}
}
