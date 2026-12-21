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
	"github.com/xtls/xray-core/core"
	xhttp "github.com/xtls/xray-core/proxy/http"
	"github.com/xtls/xray-core/proxy/socks"
)

// Время жизни обоих локальных портов ограничено одним запуском.
// Общая блокировка mu не позволяет запустить их параллельно с TUN.
var cancelProxy context.CancelFunc
var proxyTags [2]string

type ProxyProfile struct {
	config *core.Config
}

type localAccess struct {
	SocksPort uint32 `json:"socksPort"`
	HTTPPort  uint32 `json:"httpPort"`
	User      string `json:"user"`
	Password  string `json:"password"`
}

// LocalAuth.random() генерирует эти значения для каждого нового сеанса.
var proxyUser = regexp.MustCompile(`^pvpnass-[0-9a-f]{8}$`)
var proxyPassword = regexp.MustCompile(`^[0-9a-f]{32}$`)

func PrepareProxy(config string) (p *ProxyProfile) {
	defer func() {
		if recover() != nil {
			p = nil
		}
	}()
	// Другие разделы Xray (например, API и metrics) тоже умеют открывать
	// порты. Список согласован с AndroidProfile.sanitize().
	var root map[string]json.RawMessage
	if json.Unmarshal([]byte(config), &root) != nil {
		return nil
	}
	for k := range root {
		switch k {
		case "inbounds", "outbounds", "log", "dns", "routing", "observatory",
			"burstObservatory", "stats", "policy", "fakedns":
		default:
			return nil
		}
	}
	var log map[string]string
	if json.Unmarshal(root["log"], &log) != nil || len(log) != 3 ||
		log["loglevel"] != "none" || log["access"] != "none" || log["error"] != "none" {
		return nil
	}
	c, err := core.LoadConfig("json", strings.NewReader(config))
	if err != nil || proxyInputs(c) == nil {
		return nil
	}
	return &ProxyProfile{config: c}
}

// Проверяем результат разбора ядром, включая диапазоны портов и фактически
// выбранную авторизацию. Названия входов могут прийти из правил провайдера.
func proxyInputs(c *core.Config) *localAccess {
	if c == nil || len(c.Outbound) == 0 || len(c.Inbound) != 2 ||
		c.Inbound[0].GetTag() == c.Inbound[1].GetTag() {
		return nil
	}
	a := new(localAccess)
	for _, in := range c.Inbound {
		if in.GetTag() == "" || in.ReceiverSettings == nil || in.ProxySettings == nil {
			return nil
		}
		raw, err := in.ReceiverSettings.GetInstance()
		r, ok := raw.(*proxyman.ReceiverConfig)
		if err != nil || !ok || r.StreamSettings != nil || r.ReceiveOriginalDestination ||
			!bytes.Equal(r.Listen.GetIp(), []byte{127, 0, 0, 1}) || len(r.PortList.GetRange()) != 1 {
			return nil
		}
		port := r.PortList.Range[0]
		if port.GetFrom() < 1024 || port.From != port.To || port.From > 65535 {
			return nil
		}
		raw, err = in.ProxySettings.GetInstance()
		if err != nil {
			return nil
		}
		var accounts map[string]string
		switch cfg := raw.(type) {
		case *socks.ServerConfig:
			if cfg.AuthType != socks.AuthType_PASSWORD || cfg.UdpEnabled || cfg.Address != nil {
				return nil
			}
			a.SocksPort, accounts = port.From, cfg.Accounts
		case *xhttp.ServerConfig:
			if cfg.AllowTransparent {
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
			if !proxyUser.MatchString(user) || !proxyPassword.MatchString(pass) ||
				(a.User != "" && (a.User != user || a.Password != pass)) {
				return nil
			}
			a.User, a.Password = user, pass
		}
	}
	if a.SocksPort == 0 || a.HTTPPort == 0 || a.SocksPort == a.HTTPPort {
		return nil
	}
	return a
}

// Access не возвращает профиль, адрес сервера или данные подписки.
func (p *ProxyProfile) Access() string {
	data, _ := json.Marshal(proxyInputs(p.config))
	return string(data)
}

func (p *ProxyProfile) Start() (failure string) {
	mu.Lock()
	defer mu.Unlock()
	defer func() {
		if recover() != nil {
			failure = "connectionFailed"
		}
	}()
	if running != nil || p == nil || proxyInputs(p.config) == nil {
		return "unsupportedProfile"
	}
	// Закрыть слушающие сокеты недостаточно, нужно остановить уже
	// принятые соединения при смене сервера или нажатии «Отключить».
	ctx, cancel := context.WithCancel(context.Background())
	defer func() {
		if cancelProxy == nil {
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
	running, cancelProxy = s, cancel
	proxyTags = [2]string{p.config.Inbound[0].Tag, p.config.Inbound[1].Tag}
	p.config = nil
	return ""
}
