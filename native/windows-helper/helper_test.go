package main

import (
	"bufio"
	"bytes"
	"context"
	"encoding/json"
	"io"
	"net"
	"os"
	"os/exec"
	"path/filepath"
	"strings"
	"testing"
	"time"
)

func fixture(t *testing.T, name string) object {
	t.Helper()
	b, err := os.ReadFile(filepath.Join("../../app/test/golden/xray", name+".json"))
	if err != nil {
		t.Fatal(err)
	}
	var c object
	if err = json.Unmarshal(b, &c); err != nil {
		t.Fatal(err)
	}
	return c
}
func params(t *testing.T, c object) startParams {
	t.Helper()
	b, e := json.Marshal(c)
	if e != nil {
		t.Fatal(e)
	}
	return startParams{Config: b, Stats: 20810, HTTP: 20809, User: "fixture-user", Password: "fixture-password-000"}
}
func TestTunConversion(t *testing.T) {
	for _, name := range []string{"vless-raw-reality-vision-tun", "hysteria2-salamander-tun", "xray-json-subscription-tun"} {
		t.Run(name, func(t *testing.T) {
			c := fixture(t, name)
			c["log"] = object{"access": "unexpected-path"}
			c["api"] = object{"services": []string{"HandlerService"}}
			c["inbounds"] = []any{object{"protocol": "http", "listen": "0.0.0.0"}}
			r := c["routing"].(map[string]any)
			r["rules"] = append([]any{object{"process": []any{"fixture-process"}, "outboundTag": "direct"}}, r["rules"].([]any)...)
			data, e := tunConfig(params(t, c))
			if e != nil {
				t.Fatal(e)
			}
			for _, forbidden := range []string{"unexpected-path", "HandlerService", `"listen":"0.0.0.0"`} {
				if bytes.Contains(data, []byte(forbidden)) {
					t.Fatal("untrusted setting survived")
				}
			}
			for _, required := range []string{"pvpnass-tun", "autoSystemWfpBlockLeak", "::/0", "StatsService", "fixture-password-000"} {
				if !bytes.Contains(data, []byte(required)) {
					t.Fatal("missing", required)
				}
			}
			dir := t.TempDir()
			config := filepath.Join(dir, "tun.json")
			pb := filepath.Join(dir, "tun.pb")
			if err := os.WriteFile(config, data, 0600); err != nil {
				t.Fatal(err)
			}
			// D20: conversion is the only Xray operation used by this test.
			var pin struct{ Tag string }
			pinData, e := os.ReadFile("../../tools/xray-pin.json")
			if e != nil {
				t.Fatal(e)
			}
			if e = json.Unmarshal(pinData, &pin); e != nil {
				t.Fatal(e)
			}
			exe := filepath.Join("../../native/third_party/xray", pin.Tag, "bin/xray.exe")
			if _, err := os.Stat(exe); os.IsNotExist(err) {
				t.Skip("pinned core not downloaded")
			}
			if out, e := exec.Command(exe, "convert", "pb", "-outpbfile", pb, config).CombinedOutput(); e != nil {
				t.Fatalf("offline convert: %v: %s", e, out)
			}
			b, e := os.ReadFile(pb)
			if e != nil || !bytes.Contains(b, []byte("fixture-process")) {
				t.Fatal("pinned core did not compile the process rule")
			}
		})
	}
}
func TestSanitizerRejectsUnknownFields(t *testing.T) {
	for _, key := range []string{"script", "certificateFile", "dialerProxy", "unexpected"} {
		c := fixture(t, "vless-raw-reality-vision-tun")
		out := c["outbounds"].([]any)[0].(map[string]any)
		out["streamSettings"].(map[string]any)["realitySettings"].(map[string]any)[key] = "invalid"
		if _, err := tunConfig(params(t, c)); err == nil {
			t.Fatal("accepted", key)
		}
	}
	c := fixture(t, "vless-raw-reality-vision-tun")
	c["routing"].(map[string]any)["script"] = "invalid"
	if _, e := tunConfig(params(t, c)); e == nil {
		t.Fatal("routing file accepted")
	}
	p := params(t, fixture(t, "hysteria2-salamander-tun"))
	p.Stats = p.HTTP
	if _, e := tunConfig(p); e == nil {
		t.Fatal("port collision")
	}
}

func TestTunKeepsPanelRoutes(t *testing.T) {
	c := fixture(t, "xray-json-subscription-rules")
	outs := c["outbounds"].([]any)
	outs[1].(object)["tag"] = "local"
	routing := c["routing"].(object)
	routing["rules"] = []any{
		object{"inboundTag": []string{"tun-in"}, "domain": []string{"domain:ru"}, "outboundTag": "local"},
		object{"network": "tcp,udp", "outboundTag": "proxy"},
	}
	result, err := tunConfig(params(t, c))
	if err != nil {
		t.Fatal(err)
	}
	var got object
	if err := json.Unmarshal(result, &got); err != nil {
		t.Fatal(err)
	}
	for _, key := range []string{"outbounds", "routing", "dns"} {
		want, _ := json.Marshal(c[key])
		actual, _ := json.Marshal(got[key])
		if !bytes.Equal(actual, want) {
			t.Fatalf("panel %s changed", key)
		}
	}
	outs[1].(object)["settings"] = object{"redirect": "example.com:80"}
	if _, err := tunConfig(params(t, c)); err == nil {
		t.Fatal("accepted unchecked auxiliary settings")
	}
}
func TestRestoreTarget(t *testing.T) {
	old := proxySettings{Flags: 13, Server: "old.invalid:88", Bypass: "office"}
	ours := proxySettings{Flags: 3, Server: "127.0.0.1:22222", Bypass: "<local>"}
	j := proxyJournal{old, ours}
	if v, ok := restoreTarget(ours, j); !ok || v != old {
		t.Fatal("PAC/autodetect or previous proxy lost")
	}
	external := proxySettings{Flags: 1, Server: "other.invalid:80"}
	if _, ok := restoreTarget(external, j); ok {
		t.Fatal("overwrote another application")
	}
	edited := ours
	edited.Bypass = "changed"
	v, ok := restoreTarget(edited, j)
	if !ok || v.Bypass != "changed" || v.Server != old.Server {
		t.Fatal("lost user edits")
	}
}
func TestProxyOwnershipOnRestart(t *testing.T) {
	const port = 22222
	current := ourProxy(port)
	current.Bypass = "office"
	if !ownsProxy(current, port) {
		t.Fatal("editing exclusions should preserve the session")
	}
	if ownsProxy(current, port+1) {
		t.Fatal("another proxy owns the endpoint")
	}
	current.Flags = 1
	if ownsProxy(current, port) {
		t.Fatal("user disabled proxy")
	}
}
func TestUserProfiles(t *testing.T) {
	files, err := filepath.Glob("../../app/test/golden/xray/*.json")
	if err != nil || len(files) == 0 {
		t.Fatal("missing fixtures")
	}
	for _, file := range files {
		data, err := os.ReadFile(file)
		if err != nil {
			t.Fatal(err)
		}
		_, err = userConfig(data)
		var fixture struct{ Inbounds []struct{ Protocol string } }
		if err := json.Unmarshal(data, &fixture); err != nil {
			t.Fatal(err)
		}
		hasTun := false
		for _, in := range fixture.Inbounds {
			if in.Protocol == "tun" {
				hasTun = true
			}
		}
		if hasTun {
			if err == nil {
				t.Fatal("user session accepted a tun inbound")
			}
			continue
		}
		if err != nil {
			t.Errorf("unsupported fixture: %s", filepath.Base(file))
		}
	}
	c := fixture(t, "xray-json-subscription-rules")
	c["routing"].(map[string]any)["script"] = "example.lua"
	if _, err = userConfig(params(t, c).Config); err == nil {
		t.Fatal("local script reference accepted")
	}
}

func TestStatsValues(t *testing.T) {
	got, err := parseCounters([]byte(`{"stat":[{"name":"outbound>>>proxy>>>traffic>>>uplink","value":"4096"},{"name":"outbound>>>proxy>>>traffic>>>downlink","value":2048}]}`))
	if err != nil || got.Up != 4096 || got.Down != 2048 {
		t.Fatal(got, err)
	}
}

func TestOwnedListeners(t *testing.T) {
	// Ordinary dummy sockets only. Never accept traffic or register a proxy.
	var ports []int
	for i := 0; i < 2; i++ {
		listener, err := net.Listen("tcp4", "127.0.0.1:0")
		if err != nil {
			t.Fatal(err)
		}
		defer listener.Close()
		ports = append(ports, listener.Addr().(*net.TCPAddr).Port)
	}
	process, err := os.FindProcess(os.Getpid())
	if err != nil {
		t.Fatal(err)
	}
	defer process.Release()
	ch := child{cmd: &exec.Cmd{Process: process}, done: make(chan struct{})}
	if err = ch.ready(context.Background(), startParams{HTTP: ports[0], Stats: ports[1]}, time.Second); err != nil {
		t.Fatal(err)
	}
	foreign, err := listeners(0)
	if err != nil || foreign[ports[0]] || foreign[ports[1]] {
		t.Fatal("foreign listener matched", err)
	}
}

func TestAdapterOwnership(t *testing.T) {
	if !ownedDevice(adapterID(), []string{"Wintun"}) || ownedDevice(adapterID(), []string{"Ethernet"}) || ownedDevice("{00000000-0000-0000-0000-000000000000}", []string{"Wintun"}) {
		t.Fatal("adapter ownership check")
	}
}
func TestIdleRPCAndLeaseEOF(t *testing.T) {
	// Only read-only status and rejected input. Never dispatch a valid start.
	in, w := io.Pipe()
	r, out := io.Pipe()
	done := make(chan struct{})
	go func() { defer close(done); serve(context.Background(), in, out, true) }()
	lines := bufio.NewReader(r)
	for _, tc := range []struct{ method, want string }{{"version", `"protocol":4`}, {"status", `"result":"stopped"`}, {"start", `"code":-32602`}, {"probe", `"code":-32602`}, {"missing", `"error"`}} {
		_, err := io.WriteString(w, `{"jsonrpc":"2.0","id":7,"method":"`+tc.method+`"}`+"\n")
		if err != nil {
			t.Fatal(err)
		}
		line, err := lines.ReadString('\n')
		if err != nil || !strings.Contains(line, tc.want) {
			t.Fatal(line, err)
		}
	}
	w.Close()
	select {
	case <-done:
	case <-time.After(time.Second):
		t.Fatal("session survived EOF")
	}
	r.Close()
	in.Close()
	out.Close()
}
