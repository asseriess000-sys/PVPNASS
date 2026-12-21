package main

import (
	"bytes"
	"encoding/json"
	"testing"
)

func TestTunConstrainedProfileOptions(t *testing.T) {
	for _, strategy := range []string{"UseIP", "UseIPv4v6", "UseIPv6v4"} {
		c := fixture(t, "vless-raw-reality-vision-tun")
		out := c["outbounds"].([]any)[0].(object)
		stream := out["streamSettings"].(object)
		stream["sockopt"] = object{"domainStrategy": strategy}
		input := c["inbounds"].([]any)[0].(object)
		input["listen"] = "0.0.0.0"
		input["sniffing"] = object{"enabled": true, "routeOnly": false, "destOverride": []string{"unexpected"}}
		c["policy"] = object{"levels": object{"0": object{"connIdle": 32, "handshake": 5634}, "1": object{"connIdle": 2048}}}
		data, err := tunConfig(params(t, c))
		if err != nil {
			t.Fatal(err)
		}
		var got object
		if err := json.Unmarshal(data, &got); err != nil {
			t.Fatal(err)
		}
		sniff := got["inbounds"].([]any)[0].(object)["sniffing"].(object)
		if sniff["routeOnly"] != false || sniff["enabled"] != true || !bytes.Contains(data, []byte(strategy)) {
			t.Fatal("application options lost")
		}
		policy := got["policy"].(object)["levels"].(object)
		if len(policy) != 1 || policy["0"].(object)["connIdle"] != float64(32) {
			t.Fatal("timeout lost")
		}
		for _, forbidden := range []string{"unexpected", "handshake", "\"listen\":\"0.0.0.0\""} {
			if bytes.Contains(data, []byte(forbidden)) {
				t.Fatal("untrusted field survived")
			}
		}
		for _, v := range []any{"ForceIP", "AsIs", "UseIp", "other", true, nil} {
			stream["sockopt"] = object{"domainStrategy": v}
			if _, err := tunConfig(params(t, c)); err == nil {
				t.Fatalf("invalid server order %v", v)
			}
		}
	}
}
func TestTunIdleLimit(t *testing.T) {
	c := fixture(t, "hysteria2-salamander-tun")
	for _, v := range []any{30, 3600, 29, 3601, -1, 40.5, "43", true, nil} {
		c["policy"] = object{"levels": object{"0": object{"connIdle": v}}}
		_, err := tunConfig(params(t, c))
		if (err == nil) != (v == 30 || v == 3600) {
			t.Fatalf("unexpected result for %v", v)
		}
	}
}
