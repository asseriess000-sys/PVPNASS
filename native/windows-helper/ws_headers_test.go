package main

import (
	"encoding/json"
	"reflect"
	"strings"
	"testing"
)

func TestWSSettingsRestrictedHeaders(t *testing.T) {
	c := fixture(t, "vless-ws-tls-earlydata")
	ws := func(cfg object) object {
		out := cfg["outbounds"].([]any)[0].(object)
		return out["streamSettings"].(object)["wsSettings"].(object)
	}
	fields := ws(c)
	fields["headers"] = object{
		"User-Agent":      "Sample/1.0 (desktop)",
		"Accept":          "*/*",
		"Accept-Language": "en, ru;q=0.8",
		"Cache-Control":   "no-cache",
		"Pragma":          "no-cache",
	}
	raw, err := tunConfig(params(t, c))
	if err != nil {
		t.Fatal(err)
	}
	var result object
	if json.Unmarshal(raw, &result) != nil || !reflect.DeepEqual(ws(result), fields) {
		t.Fatal("safe WS headers missing after conversion")
	}
	for i, value := range []any{
		"bad", []any{"invalid"}, object{"Authorization": "sample"},
		object{"Accept": "valid", "ACCEPT": "duplicate"},
		object{"Cookie": "sample"}, object{"Proxy-Authorization": "sample"},
		object{"X-Forwarded-For": "192.0.2.1"}, object{"X-HWID": "sample"},
		object{"User-Agent": "sample\r\n"}, object{"User-Agent": "a\x00b"},
		object{"Accept": "not\tvalid"}, object{"Accept": " *"},
		object{"User-Agent": strings.Repeat("a", 257)},
		object{"Accept": "https://example.invalid"}, object{"Accept": []any{"*/*"}},
		object{"Host": "second.example.invalid"}, object{"Connection": "close"},
		object{"Sec-WebSocket-Protocol": "sample"}, object{"Origin": "sample"},
	} {
		fields["headers"] = value
		if _, err := tunConfig(params(t, c)); err == nil {
			t.Fatalf("invalid WS field accepted at index %d", i)
		}
	}
	delete(fields, "host")
	fields["headers"] = object{"Host": "legacy.example.invalid"}
	if _, err := tunConfig(params(t, c)); err != nil {
		t.Fatal("legacy host field rejected")
	}
}
