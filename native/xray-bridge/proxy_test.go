package bridge

import (
	"encoding/json"
	"strings"
	"testing"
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
		result != (localAccess{SocksPort: 1080, HTTPPort: 8080, User: user, Password: pass}) ||
		strings.Contains(p.Access(), "provider-") {
		t.Fatal("unexpected access fields")
	}
	for i, invalid := range [][2]string{
		{"127.0.0.1", "0.0.0.0"}, {"127.0.0.1", "::1"}, {"127.0.0.1", "localhost"},
		{`"listen":"127.0.0.1",`, ""}, {"1080", "8080"}, {"1080", "80"},
		{"1080", `"1080-1082"`}, {"provider-socks", "provider-http"},
		{"provider-socks", ""}, {`"udp":false`, `"udp":true`},
		{`"auth":"password"`, `"auth":"noauth"`}, {pass, "short"}, {user, ""},
		{pass, strings.Repeat("c", 32)}, {auth, `"accounts":[]`},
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
