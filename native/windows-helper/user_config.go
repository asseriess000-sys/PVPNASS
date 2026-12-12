package main

import (
	"encoding/json"
	"strings"
)

// Subscription JSON originates outside the application. A user-mode session
// may keep provider routing, but must not enable scripts, log keys to a file,
// or create a kernel device through a provider-supplied outbound.
func userConfig(raw json.RawMessage) ([]byte, error) {
	var c object
	if json.Unmarshal(raw, &c) != nil {
		return nil, invalid
	}
	for key := range c {
		switch key {
		case "dns", "routing", "outbounds", "inbounds", "api", "policy", "stats", "log", "fakedns", "observatory", "burstObservatory":
		default:
			return nil, invalid
		}
	}
	if hasLocalResource(c) {
		return nil, invalid
	}
	ins, ok := c["inbounds"].([]any)
	if !ok || len(ins) == 0 {
		return nil, invalid
	}
	for _, item := range ins {
		in, ok := item.(map[string]any)
		if !ok || in["listen"] != "127.0.0.1" || !one("socks", "http")(in["protocol"]) {
			return nil, invalid
		}
	}
	outs, ok := c["outbounds"].([]any)
	if !ok || len(outs) == 0 {
		return nil, invalid
	}
	for _, item := range outs {
		out, ok := item.(map[string]any)
		if !ok {
			return nil, invalid
		}
		if !one("vless", "vmess", "trojan", "hysteria", "shadowsocks", "socks", "http", "wireguard", "freedom", "blackhole", "dns", "loopback")(out["protocol"]) {
			return nil, invalid
		}
		if out["protocol"] == "wireguard" {
			settings, ok := out["settings"].(map[string]any)
			if !ok {
				return nil, invalid
			}
			settings["noKernelTun"] = true
		}
	}
	return json.Marshal(c)
}
func hasLocalResource(v any) bool {
	switch node := v.(type) {
	case map[string]any:
		for key, value := range node {
			k := strings.ToLower(key)
			if k == "script" || k == "lua" || k == "masterkeylog" || (strings.HasSuffix(k, "file") && !strings.HasSuffix(k, "profile")) || k == "keylogpath" {
				return true
			}
			if hasLocalResource(value) {
				return true
			}
		}
	case []any:
		for _, item := range node {
			if hasLocalResource(item) {
				return true
			}
		}
	case string:
		s := strings.ToLower(node)
		return strings.HasPrefix(s, "ext:") || strings.HasPrefix(s, "ext-ip:") || strings.HasPrefix(s, "ext-domain:") || strings.HasPrefix(s, "file://")
	}
	return false
}
