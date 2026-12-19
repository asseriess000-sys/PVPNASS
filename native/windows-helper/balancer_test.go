package main

import (
	"bytes"
	"context"
	"encoding/json"
	"fmt"
	"net"
	"net/http"
	"net/http/httptrace"
	"online.pvpnass.client/windows-helper/probe"
	"testing"
	"time"
)

func TestTunAutoProfile(t *testing.T) {
	c := fixture(t, "xray-json-subscription-tun")
	route := c["routing"].(object)
	domains := []string{"regexp:.*"}
	for i := 0; i < 300; i++ {
		domains = append(domains, fmt.Sprintf("domain:site-%d.invalid", i))
	}
	route["domainMatcher"] = "hybrid"
	route["rules"] = append(route["rules"].([]any), object{"type": "field", "ruleTag": "example", "domain": domains, "balancerTag": "auto"})
	route["balancers"] = []object{{"tag": "auto", "selector": []string{"proxy"}, "fallbackTag": "proxy", "strategy": object{"type": "leastLoad", "settings": object{"expected": 1, "maxRTT": "2s", "tolerance": 0.34}}}}
	c["dns"].(object)["disableFallbackIfMatch"] = true
	c["dns"].(object)["enableParallelQuery"] = true
	c["dns"].(object)["serveExpiredTTL"] = 60
	c["dns"].(object)["servers"] = []object{{"address": "1.1.1.1", "timeoutMs": 3000, "finalQuery": true, "queryStrategy": "UseIPv4"}}
	out := c["outbounds"].([]any)[0].(object)
	out["streamSettings"] = object{"network": "xhttp", "xhttpSettings": object{"host": "", "path": "/", "mode": "auto", "extra": object{"xmux": object{"maxConcurrency": "16-32"}, "noSSEHeader": false}}}
	for key, observer := range map[string]object{
		"observatory":      {"subjectSelector": []string{"proxy"}, "probeUrl": "https://example.invalid/", "probeInterval": "2m", "enableConcurrency": true},
		"burstObservatory": {"subjectSelector": []string{"proxy"}, "pingConfig": object{"destination": "https://example.invalid/", "connectivity": "", "interval": "1m", "sampling": 3, "timeout": "4s", "httpMethod": "GET"}},
	} {
		c[key] = observer
		b, err := tunConfig(params(t, c))
		if err != nil {
			t.Fatalf("%s rejected", key)
		}
		var got object
		if json.Unmarshal(b, &got) != nil {
			t.Fatal("invalid result")
		}
		for _, field := range []string{key, "routing", "dns", "outbounds"} {
			before, _ := json.Marshal(c[field])
			after, _ := json.Marshal(got[field])
			if !bytes.Equal(before, after) {
				t.Fatalf("lost %s", field)
			}
		}
		observer["script"] = "forbidden"
		if _, err = tunConfig(params(t, c)); err == nil {
			t.Fatal("unexpected observer parameter accepted")
		}
		delete(c, key)
	}
	for _, v := range []string{"file:///invalid", "http://user:pass@example.invalid", "ext:rules"} {
		c["observatory"] = object{"probeUrl": v}
		if _, err := tunConfig(params(t, c)); err == nil {
			t.Fatal("invalid observer target accepted")
		}
	}
	delete(c, "observatory")
	route["rules"] = []object{{"domain": make([]string, 4097), "outboundTag": "proxy"}}
	if _, err := tunConfig(params(t, c)); err == nil {
		t.Fatal("unbounded domain list")
	}
}

func TestAutoProbeRetriesOnlyInitialTransportFailure(t *testing.T) {
	for _, tc := range []struct {
		balanced bool
		status   int
		want     int
	}{
		{true, 204, 3}, {false, 204, 1}, {true, 302, 1},
	} {
		calls := 0
		conn := new(net.TCPConn)
		trip := offlineTrip(func(req *http.Request) (*http.Response, error) {
			calls++
			if calls == 1 && tc.status == 204 {
				return nil, context.DeadlineExceeded
			}
			httptrace.ContextClientTrace(req.Context()).GotConn(httptrace.GotConnInfo{Conn: conn, Reused: calls > 2})
			return &http.Response{StatusCode: tc.status, Body: http.NoBody}, nil
		})
		ms, err := probe.Measure(context.Background(), trip, probeOptions{Mode: "keepAlive", Samples: 1, Timeout: 5, Balanced: tc.balanced}, time.Now)
		if calls != tc.want || (err == nil) != (tc.want == 3) || (ms > 0) != (tc.want == 3) {
			t.Fatalf("calls=%d ms=%d err=%v", calls, ms, err)
		}
	}
}
