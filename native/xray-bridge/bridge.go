// Package bridge owns one TUN or local proxy session. Probes never open listening ports.
package bridge

import (
	"context"
	"errors"
	"net"
	"net/http"
	"online.pvpnass.client/windows-helper/probe"
	"os"
	"strconv"
	"strings"
	"sync"
	"syscall"
	"time"

	"github.com/xtls/libxray/xray"
	xnet "github.com/xtls/xray-core/common/net"
	"github.com/xtls/xray-core/common/serial"
	"github.com/xtls/xray-core/common/session"
	"github.com/xtls/xray-core/core"
	"github.com/xtls/xray-core/features/outbound"
	"github.com/xtls/xray-core/features/routing"
	"github.com/xtls/xray-core/features/stats"
	"github.com/xtls/xray-core/proxy/tun"
	"google.golang.org/protobuf/proto"
)

var mu sync.Mutex
var running *core.Instance
var mobile *mobilePool
var invalid = errors.New("profile")
var probes sync.Map
var errCleanup = errors.New("cleanupFailed")
var cleanupFailed bool

// Под mu. Xray выставляет IsRunning=false до закрытия отдельных компонентов.
// Повторное закрытие уже частично закрытого экземпляра небезопасно. После
// ошибки или паники запускаем новое ядро только в новом процессе.
func closeComponent(f func() error) (err error) {
	defer func() {
		if recover() != nil || err != nil {
			cleanupFailed = true
			err = errCleanup
		}
	}()
	return f()
}

func Version() string { return xray.XrayVersion() }

// Статус экземпляра не запускает сбор счётчиков и не меняет выбор выхода.
// Наличие работающего ядра само по себе не подтверждает доставку трафика.
func IsRunning() bool {
	mu.Lock()
	defer mu.Unlock()
	return running != nil && running.IsRunning()
}

func SetAssets(path string) error { return selectGeoDirectory(path) }

// Profile живёт ровно один сеанс службы. До получения TUN возможен только
// разбор. На смене сети копируем protobuf, чтобы заново не читать JSON
// и не переносить изменённый мобильный балансировщик в профиль Wi-Fi.
type Profile struct {
	config *core.Config
}

func Prepare(config string) (p *Profile) {
	// Некорректный сторонний шаблон (например, null вместо объекта)
	// не должен уронить процесс через JNI. Содержимое panic не выводим.
	defer func() {
		if recover() != nil {
			p = nil
		}
	}()
	if !safeDocument(config) || !quietDocument(config, false) {
		return nil
	}
	c, err := core.LoadConfig("json", strings.NewReader(config))
	if err != nil || c == nil || len(c.Outbound) == 0 ||
		(len(c.Inbound) != 0 && !sessionInput(c)) {
		return nil
	}
	return &Profile{config: c}
}

// Сохранённый профиль может быть создан в другой сети. Проверяем, что
// исходный MTU одинаков в запросе и Xray, затем применяем ровно тот размер,
// который Android задаст новому TUN. Остальные входы не меняются.
func PrepareVpn(config string, requested, effective int) (p *Profile) {
	defer func() {
		if recover() != nil {
			p = nil
		}
	}()
	p = Prepare(config)
	if p == nil || !p.configureMTU(requested, effective) {
		return nil
	}
	return p
}

func (p *Profile) configureMTU(requested, effective int) bool {
	if requested < 1280 || requested > 1500 || effective < 1280 || effective > 1500 {
		return false
	}
	for _, in := range p.config.Inbound {
		if in.GetTag() != "tun-in" {
			continue
		}
		cfg, err := in.ProxySettings.GetInstance()
		t, ok := cfg.(*tun.Config)
		if err != nil || !ok || int(t.MTU) != requested {
			return false
		}
		if requested != effective {
			t.MTU = uint32(effective)
			in.ProxySettings = serial.ToTypedMessage(t)
		}
		return true
	}
	return false
}

// Вход Android получает единственный fd от VpnService. Настройки Windows
// (выбор исходящего интерфейса, маршруты, DNS) здесь недопустимы.
func sessionInput(c *core.Config) bool {
	return localInputs(c, true) != nil
}

func tunInput(input *core.InboundHandlerConfig) bool {
	in := input.GetProxySettings()
	if in.GetType() != serial.GetMessageType(&tun.Config{}) {
		return false
	}
	msg, err := in.GetInstance()
	t, ok := msg.(*tun.Config)
	return err == nil && ok && t.Name == "pvpnass-tun" && t.MTU >= 1280 && t.MTU <= 1500 &&
		t.AutoOutboundsInterface == "" && len(t.AutoSystemRoutingTable) == 0 &&
		!t.AutoSystemDnsToGateway && len(t.AutoSystemWfpBlockLeak) == 0
}

func Test(config string) bool { return Prepare(config) != nil }

func (p *Profile) copyConfig() *core.Config {
	return proto.Clone(p.config).(*core.Config)
}

func open(ctx context.Context, c *core.Config, adaptive, providerFirst bool) (*core.Instance, *mobilePool, error) {
	var pool *mobilePool
	if adaptive {
		pool = preparePool(c, providerFirst)
	}
	reusable := isolateWebSocketTCP(c)
	limit := startLimits(c)
	started := false
	defer func() {
		if !started {
			limit.close()
		}
	}()
	s, err := limit.newCore(ctx, c)
	if err != nil {
		return nil, nil, invalid
	}
	// Если второй порт занят, первый уже мог открыться. Очистка нужна
	// и при ошибке, и при панике внутри обработчика стороннего профиля.
	defer func() {
		if !started {
			_ = closeComponent(s.Close)
		}
	}()
	m, _ := s.GetFeature(outbound.ManagerType()).(outbound.Manager)
	for _, tag := range reusable {
		if wrapHandler(m, tag, withReuse) != nil {
			return nil, nil, invalid
		}
	}
	if pool != nil {
		r, _ := s.GetFeature(routing.RouterType()).(routing.BalancerOverrider)
		if pool.bind(r) != nil || pool.observe(m) != nil {
			return nil, nil, invalid
		}
	}
	// Снаружи наблюдателя, чтобы отказ по локальной квоте не считался
	// признаком недоступности мобильного сервера.
	if limit != nil {
		for i, output := range c.Outbound {
			if output.GetTag() != "" && wrapHandler(m, output.Tag, limit.wrapAt(i)) != nil {
				return nil, nil, invalid
			}
		}
	}
	if err = s.Start(); err != nil {
		if errors.Is(err, syscall.EADDRINUSE) {
			return nil, nil, syscall.EADDRINUSE
		}
		return nil, nil, invalid
	}
	started = true
	currentLimits = limit
	return s, pool, nil
}

func (p *Profile) Start(fd int, adaptive, providerFirst bool) (err error) {
	mu.Lock()
	defer mu.Unlock()
	defer func() {
		if recover() != nil {
			err = invalid
		}
		if cleanupFailed {
			err = errCleanup
		}
	}()
	if cleanupFailed {
		return errCleanup
	}
	if running != nil || fd <= 0 || p == nil || p.config == nil || !sessionInput(p.config) {
		return invalid
	}
	if err := os.Setenv("XRAY_TUN_FD", strconv.Itoa(fd)); err != nil {
		return invalid
	}
	defer os.Unsetenv("XRAY_TUN_FD")
	ctx, cancel := context.WithCancel(context.Background())
	defer func() {
		if cancelSession == nil {
			cancel()
		}
	}()
	running, mobile, err = open(ctx, p.copyConfig(), adaptive, providerFirst)
	if errors.Is(err, syscall.EADDRINUSE) {
		return errors.New("portUnavailable")
	}
	if err == nil {
		cancelSession = cancel
	}
	return err
}

func Stop() error {
	mu.Lock()
	defer mu.Unlock()
	if cleanupFailed {
		return errCleanup
	}
	if currentLimits != nil {
		currentLimits.check.Cancel()
		for p := range currentLimits.updates {
			// Закрытие HTTP-ответа выполняется вне mu через context.AfterFunc.
			p.cancel()
		}
	}
	defer currentLimits.close()
	currentLimits = nil
	pendingLimits = limits{}
	if running == nil {
		return nil
	}
	s := running
	running, mobile = nil, nil
	if cancelSession != nil {
		cancelSession()
		cancelSession = nil
	}
	return closeComponent(s.Close)
}

// Считаем только входы. Балансировщики и цепочки выходов не удваивают байты.
func QueryStats(up bool) int64 {
	mu.Lock()
	defer mu.Unlock()
	if running == nil || !running.IsRunning() {
		return -1
	}
	m, ok := running.GetFeature(stats.ManagerType()).(stats.Manager)
	if !ok {
		return 0
	}
	count := func(tag, direction string) int64 {
		if c := m.GetCounter("inbound>>>" + tag + ">>>traffic>>>" + direction); c != nil {
			return c.Value()
		}
		return 0
	}
	read := func(direction string) int64 {
		var sum int64
		for tag := range currentLimits.inbound {
			sum += count(tag, direction)
		}
		return sum
	}
	if up {
		return read("uplink")
	}
	down := read("downlink")
	if mobile != nil {
		var sent, received int64
		if !mobile.tracking {
			sent = count("tun-in", "uplink")
			tag := mobile.targets[mobile.index]
			if c := m.GetCounter("outbound>>>" + tag + ">>>traffic>>>downlink"); c != nil {
				received = c.Value()
			}
		}
		mobile.fast = mobile.sample(time.Now(), sent, count("tun-in", "downlink"), received)
	}
	return down
}

// Ускоренный опрос нужен при старте или нескольких попытках без ответа.
func Selecting() bool {
	mu.Lock()
	defer mu.Unlock()
	return mobile != nil && mobile.fast
}

// Только режим, число переходов и факт первой успешной доставки в TUN.
// Не возвращаем теги, адреса, данные соединения или имена сетей.
func RouteStatus() string {
	mu.Lock()
	defer mu.Unlock()
	if mobile == nil {
		return "provider"
	}
	confirmed, _, _, _ := mobile.current.Load().state(time.Now())
	status := "waiting"
	if confirmed {
		status = "ready"
	}
	return status + " changes=" + strconv.Itoa(mobile.switches)
}

func CancelProbes() {
	probes.Range(func(_, v any) bool { v.(context.CancelFunc)(); return true })
}

func MeasureDelay(config, tag, method, service, mode string, balanced bool, samples, seconds int) int64 {
	o := probe.Options{Method: method, Service: service, Mode: mode, Samples: samples, Timeout: seconds, Balanced: balanced}
	if !o.Valid() {
		return -1
	}
	ctx, cancel := context.WithTimeout(context.Background(), time.Duration(seconds)*time.Second)
	probes.Store(ctx, cancel)
	defer probes.Delete(ctx)
	defer cancel()
	profile := Prepare(config)
	if profile == nil || len(profile.config.Inbound) != 0 || ctx.Err() != nil {
		return -1
	}
	// core.New меняет глобальные DNS и менеджер выходов процесса. На
	// Android замер изолирован в службе :probe. Не допускаем и двух
	// временных экземпляров в одном процессе, в том числе при отмене.
	mu.Lock()
	defer mu.Unlock()
	if cleanupFailed || running != nil || ctx.Err() != nil {
		return -1
	}
	s, _, err := open(context.Background(), profile.config, false, false)
	if err != nil {
		return -1
	}
	defer closeComponent(s.Close)
	transport := &http.Transport{DisableKeepAlives: mode == "fresh", MaxResponseHeaderBytes: 32 << 10, MaxConnsPerHost: 1, DisableCompression: true,
		DialContext: func(c context.Context, network, addr string) (net.Conn, error) {
			dest, err := xnet.ParseDestination("tcp:" + addr)
			if err != nil {
				return nil, err
			}
			return core.Dial(session.ContextWithInbound(c, &session.Inbound{Tag: tag}), s, dest)
		}}
	defer transport.CloseIdleConnections()
	ms, err := probe.Measure(ctx, transport, o, time.Now)
	if err != nil {
		return -1
	}
	return int64(ms)
}
