package bridge

import (
	"encoding/json"
	"strings"
	"testing"

	"github.com/xtls/xray-core/common/serial"
	"github.com/xtls/xray-core/core"
	"github.com/xtls/xray-core/proxy/tun"
)

// Проверка статической конфигурации без создания ядра и открытия портов.
func TestIndependentProxyPorts(t *testing.T) {
	first, second := strings.Repeat("x", 12), strings.Repeat("y", 96)
	socks := `{"listen":"127.0.0.1","port":10808,"tag":"s","protocol":"socks",
		"settings":{"auth":"password","udp":false,"accounts":[{"user":"first","pass":"` + first + `"}]}}`
	http := `{"listen":"127.0.0.1","port":10809,"tag":"h","protocol":"http",
		"settings":{"accounts":[{"user":"second","pass":"` + second + `"}]}}`
	dns := `{"listen":"127.0.0.1","port":10853,"tag":"pvpnass-dns-local","protocol":"dokodemo-door",
		"settings":{"address":"1.1.1.1","port":53,"network":"tcp,udp"}}`
	config := func(inputs string) string {
		return `{"log":{"loglevel":"none","access":"none","error":"none"},
			"inbounds":[` + inputs + `],"outbounds":[{"protocol":"freedom"}]}`
	}
	for i, entry := range []struct {
		ports string
		auth  localAccess
	}{
		{socks, localAccess{SocksPort: 10808, User: "first", Password: first}},
		{http, localAccess{HTTPPort: 10809, HTTPUser: "second", HTTPPassword: second}},
		{socks + "," + http, localAccess{SocksPort: 10808, User: "first", Password: first, HTTPPort: 10809, HTTPUser: "second", HTTPPassword: second}},
		{http + "," + socks, localAccess{SocksPort: 10808, User: "first", Password: first, HTTPPort: 10809, HTTPUser: "second", HTTPPassword: second}},
	} {
		proxy := PrepareProxy(config(entry.ports))
		var access localAccess
		if proxy == nil || json.Unmarshal([]byte(proxy.Access()), &access) != nil || access != entry.auth {
			t.Fatalf("local proxy credentials %d", i)
		}
		wantTag := "s"
		if access.SocksPort == 0 {
			wantTag = "h"
		}
		if activeInput(proxy.config.Inbound) != wantTag {
			t.Fatalf("active check chose an unavailable proxy port %d", i)
		}
		if access.SocksPort == 0 && strings.Contains(proxy.Access(), `"user"`) ||
			access.HTTPPort == 0 && strings.Contains(proxy.Access(), `"httpUser"`) {
			t.Fatalf("disabled port exposed credentials %d", i)
		}
		cfg, err := core.LoadConfig("json", strings.NewReader(config(entry.ports+","+dns)))
		if err != nil {
			t.Fatalf("combined profile %d", i)
		}
		cfg.Inbound = append(cfg.Inbound, &core.InboundHandlerConfig{
			Tag: "tun-in", ProxySettings: serial.ToTypedMessage(&tun.Config{Name: "pvpnass-tun", MTU: 1400}),
		})
		tunnel := &Profile{config: cfg}
		copy := &Profile{config: tunnel.copyConfig()}
		if activeInput(cfg.Inbound) != "tun-in" || activeInput(copy.config.Inbound) != "tun-in" {
			t.Fatalf("combined profile did not preserve the VPN input %d", i)
		}
		if !sessionInput(cfg) || tunnel.Access() != proxy.Access() || copy.Access() != proxy.Access() {
			t.Fatalf("combined credentials changed on network switch %d", i)
		}
	}
	for i, bad := range []string{
		"", strings.Replace(http, "second", "", 1), strings.Replace(http, second, "", 1),
		strings.Replace(http, second, first+" ", 1), strings.Replace(http, "127.0.0.1", "0.0.0.0", 1),
		strings.Replace(http, `"accounts":[`, `"accounts":[{"user":"extra","pass":"`+first+`"},`, 1),
		strings.Replace(http, `"accounts"`, `"unused"`, 1),
		socks + "," + strings.Replace(http, "10809", "10808", 1),
		socks + "," + strings.Replace(http, second, "", 1),
		http + "," + strings.NewReplacer("10809", "10810", `"h"`, `"h2"`).Replace(http),
	} {
		if PrepareProxy(config(bad)) != nil {
			t.Errorf("invalid port or account accepted %d", i)
		}
	}
}
