package bridge

import (
	"encoding/json"
	"strings"
	"testing"

	"github.com/xtls/xray-core/common/serial"
	"github.com/xtls/xray-core/core"
	"github.com/xtls/xray-core/proxy/tun"
)

// Проверяем только разбор: не открываем порты, не создаём ядро и не
// обращаемся к сети. Маркеры ниже сформированы только в памяти теста.
func TestLocalProxyPolicy(t *testing.T) {
	user, pass := "pvpnass-"+strings.Repeat("a", 8), strings.Repeat("b", 32)
	auth := `"accounts":[{"user":"` + user + `","pass":"` + pass + `"}]`
	raw := `{"log":{"loglevel":"none","access":"none","error":"none"},
		"inbounds":[
			{"listen":"127.0.0.1","port":1080,"tag":"provider-socks","protocol":"socks",
			 "sniffing":{"enabled":true,"destOverride":["http","tls"],"routeOnly":true},
			 "settings":{"auth":"password","udp":false,` + auth + `}},
			{"listen":"127.0.0.1","port":8080,"tag":"provider-http","protocol":"http",
			 "settings":{` + auth + `}}
		],"outbounds":[{"protocol":"freedom"}],
		"stats":{},"policy":{"system":{"statsInboundUplink":true,"statsInboundDownlink":true}}}`
	p := PrepareProxy(raw)
	if p == nil || Prepare(raw) != nil {
		t.Fatal("proxy and VPN profiles must be distinct")
	}
	var result localAccess
	if json.Unmarshal([]byte(p.Access()), &result) != nil ||
		result != (localAccess{SocksPort: 1080, HTTPPort: 8080, User: user, Password: pass,
			HTTPUser: user, HTTPPassword: pass}) ||
		strings.Contains(p.Access(), "provider-") {
		t.Fatal("unexpected access fields")
	}
	for i, invalid := range [][2]string{
		{"127.0.0.1", "0.0.0.0"}, {"127.0.0.1", "::1"}, {"127.0.0.1", "localhost"},
		{`"listen":"127.0.0.1",`, ""}, {"1080", "8080"}, {"1080", "80"},
		{"1080", `"1080-1082"`}, {"provider-socks", "provider-http"},
		{"provider-socks", ""}, {`"udp":false`, `"udp":true`},
		{`"auth":"password"`, `"auth":"noauth"`}, {pass, "short"}, {user, ""},
		{pass, strings.Repeat("c", 97)}, {auth, `"accounts":[]`},
		{`"settings":{` + auth, `"settings":{"allowTransparent":true,` + auth},
		{`"settings":{` + auth, `"settings":{"accounts":[]`},
		{`"inbounds":[`, `"inbounds":[null,`},
		{`"stats":{}`, `"metrics":{"listen":"127.0.0.1:8082"}`},
		{`"error":"none"`, `"error":"stderr"`},
		{`"port":1080`, `"streamSettings":{"network":"tcp"},"port":1080`},
	} {
		bad := strings.Replace(raw, invalid[0], invalid[1], 1)
		if bad == raw || PrepareProxy(bad) != nil {
			t.Errorf("unsafe setting accepted: case %d", i)
		}
	}
	if PrepareProxy("bad") != nil || QueryStats(false) != -1 {
		t.Fatal("unexpected proxy session")
	}
}

// Дескриптор TUN не нужен: добавляем только готовое сообщение protobuf.
// Никакой экземпляр Xray и ни один слушающий порт при этом не создаются.
func TestOptionalHTTPAndMixedLocalListeners(t *testing.T) {
	password := strings.Repeat("!", 12)
	socks := `{"listen":"127.0.0.1","port":1080,"tag":"local","protocol":"socks",
		"settings":{"auth":"password","udp":false,"accounts":[{"user":"a.B-3","pass":"` + password + `"}]}}`
	dns := `{"listen":"127.0.0.1","port":10853,"tag":"pvpnass-dns-local","protocol":"dokodemo-door",
		"settings":{"address":"1.1.1.1","port":53,"network":"tcp,udp"}}`
	raw := func(in string) string {
		return `{"log":{"loglevel":"none","access":"none","error":"none"},
			"inbounds":[` + in + `],"outbounds":[{"protocol":"freedom"}]}`
	}
	proxy := PrepareProxy(raw(socks))
	if proxy == nil || !strings.Contains(proxy.Access(), `"httpPort":0`) ||
		PrepareProxy(raw(dns)) != nil || PrepareProxy(raw(socks+","+dns)) != nil {
		t.Fatal("proxy-only mode")
	}
	for _, value := range []string{"ab", "a:b", strings.Repeat("a", 49)} {
		if PrepareProxy(strings.Replace(raw(socks), "a.B-3", value, 1)) != nil {
			t.Error("invalid user accepted")
		}
	}
	for _, value := range []string{"123", password + " ", strings.Repeat("a", 97)} {
		if PrepareProxy(strings.Replace(raw(socks), password, value, 1)) != nil {
			t.Error("invalid password accepted")
		}
	}
	tunnel := &core.InboundHandlerConfig{Tag: "tun-in",
		ProxySettings: serial.ToTypedMessage(&tun.Config{Name: "pvpnass-tun", MTU: 1500})}
	mixed := func(in string) *Profile {
		c, err := core.LoadConfig("json", strings.NewReader(raw(in)))
		if err != nil {
			return nil
		}
		c.Inbound = append(c.Inbound, tunnel)
		if !sessionInput(c) {
			return nil
		}
		return &Profile{config: c}
	}
	for _, text := range []string{socks, socks + "," + dns, dns + "," + socks} {
		m := mixed(text)
		if m == nil || m.Access() != proxy.Access() {
			t.Fatal("mixed mode lost credentials")
		}
	}
	if m := mixed(dns); m == nil || m.Access() != "" {
		t.Fatal("DNS-only extra listener")
	}
	if mixed(dns+","+strings.NewReplacer("10853", "10854", "dns-local", "dns-local-1").Replace(dns)) != nil {
		t.Fatal("duplicate DNS listener")
	}
	if mixed(strings.Replace(dns, "dns-local", "dns-local-1-2", 1)) == nil {
		t.Fatal("local DNS suffix collision")
	}
	for i, bad := range [][2]string{
		{"1.1.1.1", "1.0.0.1"}, {"127.0.0.1", "0.0.0.0"}, {"10853", "1080"},
		{`"port":53`, `"port":123`}, {"tcp,udp", "udp"}, {"pvpnass-dns-local", "random"},
		{`"address"`, `"followRedirect":true,"address"`},
		{`"address"`, `"portMap":{"10853":"127.0.0.1:8080"},"address"`},
	} {
		if mixed(socks+","+strings.Replace(dns, bad[0], bad[1], 1)) != nil {
			t.Errorf("unsafe local DNS accepted: %d", i)
		}
	}
}

// Имитируем уже готовые правила и DNS поставщика. Разбираем только
// локальный вход DNS, подставляя готовую структуру TUN в память теста.
func TestLocalDNSPreservesProviderPolicy(t *testing.T) {
	raw := `{"log":{"loglevel":"none","access":"none","error":"none"},
		"dns":{"tag":"pvpnass-dns-local","servers":["192.0.2.1"]},
		"inbounds":[{"listen":"127.0.0.1","port":11553,"tag":"pvpnass-dns-local-1-1",
			"protocol":"dokodemo-door","settings":{"address":"1.1.1.1","port":53,"network":"tcp,udp"}}],
		"outbounds":[{"protocol":"freedom","tag":"provider"},
			{"protocol":"dns","tag":"pvpnass-local-query"}],
		"routing":{"rules":[
			{"inboundTag":["pvpnass-dns-local-1-1"],"outboundTag":"pvpnass-local-query"},
			{"inboundTag":["pvpnass-dns-local"],"outboundTag":"provider"},
			{"inboundTag":["tun-in"],"outboundTag":"provider"}]},
		"policy":{"levels":{"0":{"connIdle":65}},"system":{"statsInboundUplink":true,"statsInboundDownlink":true}},
		"stats":{}}`
	cfg, err := core.LoadConfig("json", strings.NewReader(raw))
	if err != nil || !sessionRoot(raw) {
		t.Fatal("provider DNS template")
	}
	cfg.Inbound = append(cfg.Inbound, &core.InboundHandlerConfig{
		Tag: "tun-in", ProxySettings: serial.ToTypedMessage(&tun.Config{Name: "pvpnass-tun", MTU: 1420}),
	})
	p := &Profile{config: cfg}
	if !sessionInput(cfg) || p.Access() != "" || !p.configureMTU(1420, 1412) ||
		!sessionInput(p.copyConfig()) || len(cfg.Outbound) != 2 || cfg.Outbound[0].Tag != "provider" {
		t.Fatal("provider DNS policy or local listener changed")
	}
}
