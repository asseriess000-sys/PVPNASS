package bridge

import (
	"context"
	"errors"
	"io"
	"net"
	"net/http"
	"net/url"
	"regexp"
	"strings"
	"sync"
	"sync/atomic"
	"time"

	xnet "github.com/xtls/xray-core/common/net"
	"github.com/xtls/xray-core/common/session"
	"github.com/xtls/xray-core/core"
)

// VpnService исключает пакет приложения из маршрута Android во избежание
// петли. Запрос обновления передаём самому диспетчеру активного Xray.
// Доступ к произвольным URL, дополнительному прокси и заголовкам не нужен.
const (
	releasesPath = "/repos/asseriess000-sys/PVPNASS/releases"
	headerWait   = 20 * time.Second
	readWait     = 25 * time.Second
	updateWait   = 5 * time.Minute
)

var updateFailed = errors.New("update unavailable")
var downloadPath = regexp.MustCompile("^/asseriess000-sys/PVPNASS/releases/download/[a-zA-Z0-9][a-zA-Z0-9+._-]*/[a-zA-Z0-9][a-zA-Z0-9+._-]*$")
var pageNumber = regexp.MustCompile("^[1-9][0-9]{0,5}$")
var geoDownload = regexp.MustCompile("^/XTLS/Xray-rules-dat/releases/download/[0-9]{14}/(?:geoip-lite|geosite)[.]dat$")

func allowUpdateURL(u *url.URL, geo bool) bool {
	if u.Scheme != "https" || u.User != nil || u.Fragment != "" || u.Opaque != "" ||
		(u.Host != u.Hostname() && u.Host != u.Hostname()+":443") ||
		u.Path == "" || strings.ContainsAny(u.Path, "\\\r\n\x00") {
		return false
	}
	if geo {
		switch u.Hostname() {
		case "api.github.com":
			return u.RawQuery == "" && !u.ForceQuery && u.EscapedPath() == "/repos/XTLS/Xray-rules-dat/releases/latest"
		case "github.com":
			return u.RawQuery == "" && !u.ForceQuery && geoDownload.MatchString(u.EscapedPath())
		case "release-assets.githubusercontent.com":
			// Дополнительно Kotlin принимает CDN только при перенаправлении
			// ранее проверенного файла. Сам запрос за редиректом не идёт.
			return true
		default:
			return false
		}
	}
	switch u.Hostname() {
	case "api.github.com":
		q, err := url.ParseQuery(u.RawQuery)
		if u.EscapedPath() != releasesPath || err != nil || len(q["per_page"]) != 1 || q.Get("per_page") != "100" {
			return false
		}
		return len(q) == 1 || len(q) == 2 && len(q["page"]) == 1 && pageNumber.MatchString(q.Get("page"))
	case "github.com":
		return u.RawQuery == "" && downloadPath.MatchString(u.EscapedPath())
	case "release-assets.githubusercontent.com", "objects.githubusercontent.com":
		// Временную подписанную ссылку от GitHub проверяет также получатель
		// редиректа в Kotlin. Не преобразуем и не записываем её параметры.
		return true
	}
	return false
}

func updateHTTP(ctx context.Context, address, agent, etag string) (*http.Request, error) {
	return releaseHTTP(ctx, address, agent, etag, false)
}

func geoHTTP(ctx context.Context, address, agent, etag string) (*http.Request, error) {
	return releaseHTTP(ctx, address, agent, etag, true)
}

func releaseHTTP(ctx context.Context, address, agent, etag string, geo bool) (*http.Request, error) {
	if len(address) > 16384 || len(agent) == 0 || len(agent) > 256 || len(etag) > 2048 ||
		strings.ContainsAny(agent+etag, "\r\n\x00") || strings.Contains(address, "#") {
		return nil, updateFailed
	}
	r, err := http.NewRequestWithContext(ctx, http.MethodGet, address, nil)
	if err != nil || !allowUpdateURL(r.URL, geo) {
		return nil, updateFailed
	}
	r.Header.Set("User-Agent", agent)
	r.Header.Set("Accept-Encoding", "identity")
	if r.URL.Hostname() == "api.github.com" {
		r.Header.Set("Accept", "application/vnd.github+json")
		if etag != "" {
			r.Header.Set("If-None-Match", etag)
		}
	} else if etag != "" {
		return nil, updateFailed
	}
	return r, nil
}

// Запрос живёт ровно в одном экземпляре ядра. Смена сервера или сети
// завершает чтение с ошибкой. Новое подключение требует нового запроса.
type UpdateRequest struct {
	owner      *sessionLimits
	request    *http.Request
	cancel     context.CancelFunc
	used       atomic.Bool
	readMu     sync.Mutex
	responseMu sync.Mutex
	response   *http.Response
	closed     bool
}

func PrepareUpdate(address, agent, etag string) *UpdateRequest {
	return prepareRequest(address, agent, etag, updateHTTP)
}

// PrepareGeo использует отдельный фиксированный источник данных. В отличие
// от обновления приложения, здесь допустимы только два файла одного выпуска.
func PrepareGeo(address, agent, etag string) *UpdateRequest {
	return prepareRequest(address, agent, etag, geoHTTP)
}

func prepareRequest(address, agent, etag string, build func(context.Context, string, string, string) (*http.Request, error)) *UpdateRequest {
	ctx, cancel := context.WithTimeout(context.Background(), updateWait)
	req, err := build(ctx, address, agent, etag)
	if err != nil {
		cancel()
		return nil
	}
	return bindTransfer(req, cancel)
}

// Общие с подпиской только время жизни запроса в текущем ядре и лимит
// одновременных загрузок. Источники и HTTP-заголовки проверяются отдельно.
func bindTransfer(req *http.Request, cancel context.CancelFunc) *UpdateRequest {
	mu.Lock()
	defer mu.Unlock()
	l := currentLimits
	if running == nil || !running.IsRunning() || l == nil || l.checkTag == "" || !l.inbound[l.checkTag] || len(l.updates) >= 4 {
		cancel()
		return nil
	}
	p := &UpdateRequest{request: req, owner: l, cancel: cancel}
	if l.updates == nil {
		l.updates = make(map[*UpdateRequest]struct{})
	}
	l.updates[p] = struct{}{}
	context.AfterFunc(req.Context(), func() {
		p.close()
		mu.Lock()
		delete(l.updates, p)
		mu.Unlock()
	})
	return p
}

func (p *UpdateRequest) route(ctx context.Context) context.Context {
	// Не подставляем принудительный outbound. Если правила профиля явно
	// разрешают direct для GitHub, это тоже выбор данного профиля.
	ctx = session.ContextWithContent(ctx, &session.Content{Protocol: "tls"})
	return session.ContextWithInbound(ctx, &session.Inbound{
		Tag: p.owner.checkTag, Name: p.owner.checkInput, CanSpliceCopy: 3,
	})
}

func (p *UpdateRequest) transport() *http.Transport {
	return &http.Transport{
		DisableKeepAlives: true, DisableCompression: true, MaxConnsPerHost: 1,
		MaxResponseHeaderBytes: 64 << 10,
		TLSHandshakeTimeout:    headerWait, ResponseHeaderTimeout: headerWait,
		DialContext: func(ctx context.Context, network, addr string) (net.Conn, error) {
			if network != "tcp" || p.request == nil || addr != p.request.URL.Hostname()+":443" {
				return nil, updateFailed
			}
			dest := xnet.TCPDestination(xnet.DomainAddress(p.request.URL.Hostname()), 443)
			return p.dial(ctx, dest)
		},
	}
}

func (p *UpdateRequest) dial(ctx context.Context, dest xnet.Destination) (net.Conn, error) {
	mu.Lock()
	defer mu.Unlock()
	if ctx.Err() != nil || p.request.Context().Err() != nil || running == nil || !running.IsRunning() || p.owner == nil || currentLimits != p.owner {
		return nil, updateFailed
	}
	// core.Dial выдаёт только внутренний канал. Во время чтения HTTPS
	// блокировка не удерживается, остановка VPN доступна немедленно.
	return core.Dial(p.route(p.request.Context()), running, dest)
}

func (p *UpdateRequest) Start() error {
	return p.start(p.transport())
}

func (p *UpdateRequest) start(tr http.RoundTripper) (failure error) {
	return p.startWithin(tr, headerWait)
}

func (p *UpdateRequest) startWithin(tr http.RoundTripper, wait time.Duration) (failure error) {
	if p == nil || p.request == nil || !p.used.CompareAndSwap(false, true) || p.request.Context().Err() != nil {
		return updateFailed
	}
	defer func() {
		if recover() != nil {
			failure = updateFailed
		}
		if failure != nil {
			p.Cancel()
		}
	}()
	timeout := time.AfterFunc(wait, p.cancel)
	defer timeout.Stop()
	// RoundTrip передаёт 3xx вызывающему коду без обработки Location.
	r, err := tr.RoundTrip(p.request)
	if err != nil || r == nil || r.Body == nil {
		return updateFailed
	}
	p.responseMu.Lock()
	defer p.responseMu.Unlock()
	if !timeout.Stop() || p.closed || p.request.Context().Err() != nil ||
		(r.Header.Get("Content-Encoding") != "" && !strings.EqualFold(r.Header.Get("Content-Encoding"), "identity")) {
		_ = r.Body.Close()
		return updateFailed
	}
	p.response = r
	return nil
}

func (p *UpdateRequest) Status() int64 {
	p.responseMu.Lock()
	defer p.responseMu.Unlock()
	if p.response == nil {
		return 0
	}
	return int64(p.response.StatusCode)
}

func (p *UpdateRequest) Header(name string) string {
	p.responseMu.Lock()
	defer p.responseMu.Unlock()
	if p.response == nil {
		return ""
	}
	switch strings.ToLower(name) {
	case "location", "etag", "link", "content-length", "retry-after", "x-ratelimit-reset", "x-ratelimit-remaining", "content-type":
		return p.response.Header.Get(name)
	}
	return ""
}

// Возвращаем только текущую порцию. Код установки сам проверяет лимит,
// длину и SHA-256 по записанному файлу. Обрыв всегда отличается от EOF.
func (p *UpdateRequest) Read(count int64) (chunk []byte, failure error) {
	return p.readWithin(count, readWait)
}

func (p *UpdateRequest) readWithin(count int64, wait time.Duration) (chunk []byte, failure error) {
	if p == nil || count <= 0 || !p.readMu.TryLock() {
		return nil, updateFailed
	}
	defer p.readMu.Unlock()
	defer func() {
		if recover() != nil {
			chunk = nil
			failure = updateFailed
		}
		if failure != nil {
			p.Cancel()
		}
	}()
	p.responseMu.Lock()
	r := p.response
	closed := p.closed
	p.responseMu.Unlock()
	if r == nil || closed || p.request.Context().Err() != nil {
		return nil, updateFailed
	}
	b := make([]byte, min(count, 256<<10))
	deadline := time.AfterFunc(wait, p.cancel)
	defer deadline.Stop()
	for {
		n, err := r.Body.Read(b)
		if p.request.Context().Err() != nil || (err != nil && !errors.Is(err, io.EOF)) {
			return nil, updateFailed
		}
		if n > 0 || err != nil {
			return b[:n], nil
		}
	}
}

func (p *UpdateRequest) Cancel() {
	if p != nil && p.cancel != nil {
		p.cancel()
		p.close()
	}
}

func (p *UpdateRequest) close() {
	p.responseMu.Lock()
	if p.closed {
		p.responseMu.Unlock()
		return
	}
	p.closed = true
	r := p.response
	p.responseMu.Unlock()
	if r != nil {
		_ = r.Body.Close()
	}
}
