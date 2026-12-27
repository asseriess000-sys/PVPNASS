package bridge

import (
	"errors"
	"testing"

	"github.com/xtls/xray-core/common/serial"
	"github.com/xtls/xray-core/core"
	"github.com/xtls/xray-core/proxy/tun"
)

func TestUncertainCloseBlocksNewSessions(t *testing.T) {
	// Только функции-заглушки. Никаких fd, экземпляров ядра или портов.
	if running != nil || cleanupFailed {
		t.Fatal("unexpected initial state")
	}
	t.Cleanup(func() { mu.Lock(); cleanupFailed = false; mu.Unlock() })
	for _, closeFn := range []func() error{
		func() error { return errors.New("private data") },
		func() error { panic("private data") },
	} {
		mu.Lock()
		if closeComponent(func() error { return nil }) != nil || cleanupFailed {
			mu.Unlock()
			t.Fatal("clean close rejected")
		}
		err := closeComponent(closeFn)
		mu.Unlock()
		if err != errCleanup || !cleanupFailed || Stop() != errCleanup || Stop() != errCleanup ||
			IsRunning() || ConfigureSession(0, 0, 0) || QueryStats(true) != -1 {
			t.Fatal("uncertain close lost")
		}
		if new(Profile).Start(0, false, false) != errCleanup || new(ProxyProfile).Start() != "cleanupFailed" {
			t.Fatal("startup allowed after uncertain cleanup")
		}
		mu.Lock()
		cleanupFailed = false
		mu.Unlock()
	}
}

func TestOffline(t *testing.T) {
	if Version() != "26.11.9" {
		t.Fatal(Version())
	}
	if Test("bad") || !Test(`{"outbounds":[{"protocol":"freedom"}]}`) {
		t.Fatal("parser")
	}
	if IsRunning() || QueryStats(true) != -1 || QueryStats(false) != -1 {
		t.Fatal("unexpected session")
	}
	if Stop() != nil {
		t.Fatal("stop without start")
	}
}

func TestMalformedProviderNeverPanics(t *testing.T) {
	for _, raw := range []string{
		"{}", "null", `{"outbounds":[null]}`,
		`{"outbounds":[{"protocol":"freedom"}],"routing":{"balancers":[null]}}`,
		`{"outbounds":[{"protocol":"freedom"}],"inbounds":[{"protocol":"socks","port":1080}]}`,
	} {
		if Prepare(raw) != nil {
			t.Fatal("unexpected malformed or listening profile accepted")
		}
	}
}

func TestOnlyAndroidSessionInput(t *testing.T) {
	// Готовые структуры в памяти. Без загрузки конфигурации с TUN,
	// дескрипторов, создания экземпляра ядра или портов.
	c := &core.Config{}
	if sessionInput(c) {
		t.Fatal("missing input")
	}
	cfg := &tun.Config{Name: "pvpnass-tun", MTU: 1500}
	in := &core.InboundHandlerConfig{Tag: "tun-in", ProxySettings: serial.ToTypedMessage(cfg)}
	c.Inbound = []*core.InboundHandlerConfig{in}
	if !sessionInput(c) {
		t.Fatal("unexpected rejection")
	}
	p := &Profile{config: c}
	if p.configureMTU(1500, 1279) || p.configureMTU(1500, 1501) ||
		p.configureMTU(1420, 1400) || !p.configureMTU(1500, 1412) ||
		!p.configureMTU(1412, 1280) || !p.configureMTU(1280, 1500) ||
		!p.configureMTU(1500, 1500) || !sessionInput(c) {
		t.Fatal("MTU endpoints must agree across Android and Xray")
	}
	if PrepareVpn(`{"outbounds":[{"protocol":"freedom"}]}`, 1500, 1500) != nil {
		t.Fatal("missing TUN")
	}
	c.Inbound = append(c.Inbound, in)
	if sessionInput(c) {
		t.Fatal("duplicate input")
	}
	c.Inbound = c.Inbound[:1]
	in.Tag = "other"
	if sessionInput(c) {
		t.Fatal("unexpected input tag")
	}
	in.Tag = "tun-in"
	cfg.AutoOutboundsInterface = "auto"
	in.ProxySettings = serial.ToTypedMessage(cfg)
	if sessionInput(c) {
		t.Fatal("unexpected auto-binding")
	}
}
