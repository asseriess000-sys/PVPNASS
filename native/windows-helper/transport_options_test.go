package main

import (
	"encoding/json"
	"reflect"
	"testing"
)

func convertedOutbound(t *testing.T, c object) object {
	t.Helper()
	data, err := tunConfig(params(t, c))
	if err != nil {
		t.Fatal(err)
	}
	var got object
	if err := json.Unmarshal(data, &got); err != nil {
		t.Fatal(err)
	}
	return got["outbounds"].([]any)[0].(object)
}

func rejectOption(t *testing.T, c, target object, key string, attempts ...any) {
	t.Helper()
	original, ok := target[key]
	defer func() {
		if ok {
			target[key] = original
		} else {
			delete(target, key)
		}
	}()
	for i, bad := range attempts {
		target[key] = bad
		if _, err := tunConfig(params(t, c)); err == nil {
			t.Fatalf("invalid %s accepted at %d", key, i)
		}
	}
}

func TestTunWireguardPeerLimits(t *testing.T) {
	c := fixture(t, "wireguard")
	first := c["outbounds"].([]any)[0].(object)
	settings := first["settings"].(object)
	p := settings["peers"].([]any)[0].(object)
	p["allowedIPs"] = []any{"192.0.2.0/24", "2001:db8::/32"}
	settings["remoteDNS"] = []any{"192.0.2.53", "2001:db8::53"}
	delete(settings, "noKernelTun")
	got := convertedOutbound(t, c)["settings"].(object)
	if got["noKernelTun"] != true || !reflect.DeepEqual(got["peers"], settings["peers"]) || !reflect.DeepEqual(got["remoteDNS"], settings["remoteDNS"]) {
		t.Fatal("WireGuard restrictions changed")
	}
	oversized := make([]any, 129)
	for i := range oversized {
		oversized[i] = "192.0.2.0/24"
	}
	rejectOption(t, c, p, "allowedIPs", nil, "192.0.2.0/24", []any{}, []any{"0.0.0.0/0", "example.invalid"}, []any{"::/129"}, []any{"192.0.2.0/24\n"}, oversized)
	rejectOption(t, c, settings, "postUp", "not-a-command")
	rejectOption(t, c, settings, "remoteDNS", nil, "192.0.2.53", []any{}, []any{"example.invalid"}, []any{"https://example.invalid"}, []any{"::1"}, []any{"::ffff:127.0.0.1"}, []any{"fd00::1%net"}, []any{"255.255.255.255"}, []any{"192.0.2.1", "192.0.2.2", "192.0.2.3", "192.0.2.4", "192.0.2.5"})
	rejectOption(t, c, settings, "noKernelTun", false)
	rejectOption(t, c, first, "protocol", "vless")
	delete(settings, "remoteDNS")
	rejectOption(t, c, first, "protocol", "vless")
}

func TestTunHysteriaLimits(t *testing.T) {
	c := fixture(t, "hysteria2-port-hopping")
	mask := c["outbounds"].([]any)[0].(object)["streamSettings"].(object)["finalmask"].(object)
	hop := mask["udp"].([]any)[0].(object)
	settings := hop["settings"].(object)
	settings["interval"] = float64(5)
	rates := object{"brutalUp": "12 Mbps", "brutalDown": "100000 Mbps"}
	mask["quicParams"] = rates
	converted := convertedOutbound(t, c)["streamSettings"].(object)["finalmask"]
	if !reflect.DeepEqual(mask, converted) {
		t.Fatal("Hysteria limits changed")
	}
	rejectOption(t, c, settings, "interval", nil, -1, 0, 4, 5.1, 86401, "5", "5-30", object{})
	rejectOption(t, c, hop, "type", "salamander", "mkcp-legacy")
	for _, key := range []string{"brutalUp", "brutalDown"} {
		rejectOption(t, c, rates, key, nil, 100, "-1 Mbps", "1000", "0 Mbps", "100001 Mbps", "5 Mbps\n", "10 g", "0.1 Mbps")
	}
	settings["interval"] = 86400
	convertedOutbound(t, c)
}
