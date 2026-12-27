package bridge

import (
	"bytes"
	"context"
	"encoding/json"
	"errors"
	"regexp"
	"strings"
	"syscall"

	"github.com/xtls/xray-core/app/proxyman"
	xnet "github.com/xtls/xray-core/common/net"
	"github.com/xtls/xray-core/core"
	"github.com/xtls/xray-core/proxy/dokodemo"
	xhttp "github.com/xtls/xray-core/proxy/http"
	"github.com/xtls/xray-core/proxy/socks"
)

// Один экземпляр ядра и одна отмена для всех открытых входов, в том числе
// при совместном запуске Android TUN и локальных портов.
var cancelSession context.CancelFunc

type ProxyProfile struct {
	config *core.Config
}

type localAccess struct {
	SocksPort    uint32 `json:"socksPort"`
	HTTPPort     uint32 `json:"httpPort"`
	User         string `json:"user,omitempty"`
	Password     string `json:"password,omitempty"`
	HTTPUser     string `json:"httpUser,omitempty"`
	HTTPPassword string `json:"httpPassword,omitempty"`
}

var proxyUser = regexp.MustCompile(`^[a-zA-Z0-9._-]{3,48}$`)
var proxyPassword = regexp.MustCompile(`^[!-~]{12,96}$`)

func PrepareProxy(config string) (p *ProxyProfile) {
	defer func() {
		if recover() != nil {
			p = nil
		}
	}()
	if !sessionRoot(config) {
		return nil
	}
	c, err := core.LoadConfig("json", strings.NewReader(config))
	if err != nil || proxyInputs(c) == nil {
		return nil
	}
	return &ProxyProfile{config: c}
}

func sessionRoot(config string) bool {
	return safeDocument(config) && quietDocument(config, true)
}

func quietDocument(config string, requireLog bool) bool {
	var root struct {
		Log      map[string]string
		Inbounds []json.RawMessage
	}
	if json.Unmarshal([]byte(config), &root) != nil {
		return false
	}
	// Экземпляр замера без входов может не содержать лог вообще.
	if !requireLog && len(root.Inbounds) == 0 && root.Log == nil {
		return true
	}
	log := root.Log
	return len(log) == 3 &&
		log["loglevel"] == "none" && log["access"] == "none" && log["error"] == "none"
}

// Проверяем результат разбора ядром, включая диапазоны портов и фактически
// выбранную авторизацию. Названия входов могут прийти из правил провайдера.
func proxyInputs(c *core.Config) *localAccess {
	if c == nil || len(c.Outbound) == 0 {
		return nil
	}
	return localInputs(c, false)
}

var dnsTag = regexp.MustCompile(`^pvpnass-dns-local(-[1-9][0-9]*)*$`)

func localInputs(c *core.Config, vpn bool) *localAccess {
	if c == nil || len(c.Inbound) == 0 || len(c.Inbound) > 4 {
		return nil
	}
	a := new(localAccess)
	seen := make(map[string]bool)
	ports := make(map[uint32]bool)
	hasTun, hasDNS := false, false
	for _, in := range c.Inbound {
		if in.GetTag() == "" || seen[in.Tag] || in.ProxySettings == nil {
			return nil
		}
		seen[in.Tag] = true
		if vpn && in.Tag == "tun-in" {
			if !tunInput(in) {
				return nil
			}
			hasTun = true
			continue
		}
		if in.ReceiverSettings == nil {
			return nil
		}
		raw, err := in.ReceiverSettings.GetInstance()
		r, ok := raw.(*proxyman.ReceiverConfig)
		if err != nil || !ok || r.StreamSettings != nil || r.ReceiveOriginalDestination ||
			!bytes.Equal(r.Listen.GetIp(), []byte{127, 0, 0, 1}) || len(r.PortList.GetRange()) != 1 {
			return nil
		}
		port := r.PortList.Range[0]
		if port.GetFrom() < 1024 || port.From != port.To || port.From > 65535 || ports[port.From] {
			return nil
		}
		ports[port.From] = true
		raw, err = in.ProxySettings.GetInstance()
		if err != nil {
			return nil
		}
		var accounts map[string]string
		switch cfg := raw.(type) {
		case *dokodemo.Config:
			// Только конкретный локальный вход DNS, без перенаправления
			// на произвольный адрес, порт или назначение из запроса.
			n := cfg.AllowedNetworks
			if !vpn || hasDNS || !dnsTag.MatchString(in.Tag) || r.SniffingSettings.GetEnabled() ||
				cfg.FollowRedirect || len(cfg.PortMap) != 0 || cfg.RewritePort != 53 ||
				!bytes.Equal(cfg.RewriteAddress.GetIp(), []byte{1, 1, 1, 1}) || len(n) != 2 ||
				!((n[0] == xnet.Network_TCP && n[1] == xnet.Network_UDP) ||
					(n[0] == xnet.Network_UDP && n[1] == xnet.Network_TCP)) {
				return nil
			}
			hasDNS = true
			continue
		case *socks.ServerConfig:
			if a.SocksPort != 0 || cfg.AuthType != socks.AuthType_PASSWORD ||
				cfg.UdpEnabled || cfg.Address != nil {
				return nil
			}
			a.SocksPort, accounts = port.From, cfg.Accounts
		case *xhttp.ServerConfig:
			if a.HTTPPort != 0 || cfg.AllowTransparent {
				return nil
			}
			a.HTTPPort, accounts = port.From, cfg.Accounts
		default:
			return nil
		}
		if len(accounts) != 1 {
			return nil
		}
		for user, pass := range accounts {
			if !proxyUser.MatchString(user) || !proxyPassword.MatchString(pass) {
				return nil
			}
			if port.From == a.SocksPort {
				a.User, a.Password = user, pass
			} else {
				a.HTTPUser, a.HTTPPassword = user, pass
			}
		}
	}
	if vpn != hasTun || !vpn && a.SocksPort == 0 && a.HTTPPort == 0 {
		return nil
	}
	return a
}

// Access не возвращает профиль, адрес сервера или данные подписки.
func (a *localAccess) encode() string {
	if a == nil || a.SocksPort == 0 && a.HTTPPort == 0 {
		return ""
	}
	data, _ := json.Marshal(a)
	return string(data)
}

func (p *ProxyProfile) Access() string { return proxyInputs(p.config).encode() }
func (p *Profile) Access() string      { return localInputs(p.config, true).encode() }

func (p *ProxyProfile) Start() (failure string) {
	mu.Lock()
	defer mu.Unlock()
	defer func() {
		if recover() != nil {
			failure = "connectionFailed"
		}
		if cleanupFailed {
			failure = errCleanup.Error()
		}
	}()
	if cleanupFailed {
		return errCleanup.Error()
	}
	if running != nil || p == nil || proxyInputs(p.config) == nil {
		return "unsupportedProfile"
	}
	// Закрыть слушающие сокеты недостаточно, нужно остановить уже
	// принятые соединения при смене сервера или нажатии «Отключить».
	ctx, cancel := context.WithCancel(context.Background())
	defer func() {
		if cancelSession == nil {
			cancel()
		}
	}()
	s, _, err := open(ctx, p.config, false, false)
	if errors.Is(err, syscall.EADDRINUSE) {
		return "portUnavailable"
	}
	if err != nil {
		return "connectionFailed"
	}
	running, cancelSession = s, cancel
	p.config = nil
	return ""
}
