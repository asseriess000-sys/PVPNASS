package bridge

import (
	"compress/gzip"
	"context"
	"crypto/tls"
	"encoding/json"
	"errors"
	"io"
	"net"
	"net/http"
	"net/netip"
	"net/url"
	"regexp"
	"strconv"
	"strings"
	"sync"
	"time"
	"unicode/utf8"

	xnet "github.com/xtls/xray-core/common/net"
)

const subscriptionLimit = 10 << 20

var (
	subscriptionFailed = errors.New("subscription unavailable")
	subscriptionTag    = regexp.MustCompile(`^(?:W/)?"[\x21\x23-\x7e]{1,256}"$`)
	subscriptionLabel  = regexp.MustCompile(`^[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?$`)
	numericLabel       = regexp.MustCompile(`^(?:[0-9]+|0x[0-9a-f]+)$`)
	specialAddresses   = []netip.Prefix{
		netip.MustParsePrefix("0.0.0.0/8"), netip.MustParsePrefix("100.64.0.0/10"),
		netip.MustParsePrefix("192.0.0.0/24"), netip.MustParsePrefix("192.0.2.0/24"),
		netip.MustParsePrefix("192.88.99.0/24"), netip.MustParsePrefix("198.18.0.0/15"),
		netip.MustParsePrefix("198.51.100.0/24"), netip.MustParsePrefix("203.0.113.0/24"),
		netip.MustParsePrefix("240.0.0.0/4"), netip.MustParsePrefix("2001::/23"),
		netip.MustParsePrefix("2001:db8::/32"), netip.MustParsePrefix("2002::/16"),
		netip.MustParsePrefix("3fff::/20"),
	}
)

// Только публичный IP или полное имя. Само имя передаём без разрешения
// системным DNS. Выбор DNS и маршрута остаётся у активного профиля Xray.
func subscriptionHost(host string) bool {
	if addr, err := netip.ParseAddr(host); err == nil {
		if addr.Zone() != "" || !addr.IsGlobalUnicast() || addr.IsPrivate() ||
			addr.Is6() && addr.As16()[0]>>5 != 1 {
			return false
		}
		for _, p := range specialAddresses {
			if p.Contains(addr) {
				return false
			}
		}
		return true
	}
	if len(host) > 253 || !strings.Contains(host, ".") {
		return false
	}
	for _, suffix := range []string{".local", ".localhost", ".lan", ".home", ".internal", ".home.arpa", ".localdomain", ".onion"} {
		if strings.HasSuffix(host, suffix) {
			return false
		}
	}
	labels := strings.Split(host, ".")
	if numericLabel.MatchString(labels[len(labels)-1]) {
		return false
	}
	for _, label := range labels {
		if !subscriptionLabel.MatchString(label) {
			return false
		}
	}
	return true
}

func subscriptionPort(u *url.URL) xnet.Port {
	if u.Port() == "" {
		return 443
	}
	n, err := strconv.ParseUint(u.Port(), 10, 16)
	if err != nil || n == 0 || u.Port() != strconv.Itoa(int(n)) {
		return 0
	}
	return xnet.Port(n)
}

func subscriptionHTTP(ctx context.Context, address, fields string) (*http.Request, error) {
	if len(address) > 65536 || len(fields) > 4096 || strings.ContainsAny(address, "#\\") {
		return nil, subscriptionFailed
	}
	decoded, err := url.PathUnescape(address)
	if err != nil || strings.IndexFunc(decoded, func(r rune) bool { return r < 32 || r == 127 || r == '\\' }) >= 0 {
		return nil, subscriptionFailed
	}
	r, err := http.NewRequestWithContext(ctx, http.MethodGet, address, nil)
	if err != nil || r.URL.String() != address || r.URL.Scheme != "https" || r.URL.User != nil ||
		r.URL.Opaque != "" || strings.HasSuffix(r.URL.Host, ":") ||
		subscriptionPort(r.URL) == 0 || !subscriptionHost(r.URL.Hostname()) {
		return nil, subscriptionFailed
	}
	decoder := json.NewDecoder(strings.NewReader(fields))
	if first, err := decoder.Token(); err != nil || first != json.Delim('{') {
		return nil, subscriptionFailed
	}
	for decoder.More() {
		key, err := decoder.Token()
		name, ok := key.(string)
		if err != nil || !ok || r.Header.Get(name) != "" {
			return nil, subscriptionFailed
		}
		var value string
		if decoder.Decode(&value) != nil || len(value) < 1 || len(value) > 261 ||
			strings.IndexFunc(value, func(c rune) bool { return c < 32 || c > 126 }) >= 0 {
			return nil, subscriptionFailed
		}
		switch name {
		case "if-none-match":
			if !subscriptionTag.MatchString(value) {
				return nil, subscriptionFailed
			}
		case "user-agent":
			if len(value) > 256 {
				return nil, subscriptionFailed
			}
		case "accept":
			if value != "*/*" {
				return nil, subscriptionFailed
			}
		case "x-hwid", "x-device-os", "x-ver-os", "x-device-model":
			if len(value) > 64 {
				return nil, subscriptionFailed
			}
		default:
			return nil, subscriptionFailed
		}
		r.Header.Set(name, value)
	}
	if end, err := decoder.Token(); err != nil || end != json.Delim('}') || r.Header.Get("User-Agent") == "" {
		return nil, subscriptionFailed
	}
	if _, err := decoder.Token(); err != io.EOF {
		return nil, subscriptionFailed
	}
	r.Header.Set("Accept-Encoding", "gzip")
	return r, nil
}

// SubscriptionRequest выполняет один GET. Переход на другой URL требует
// новой проверки в Android и Dart. Отмена пересекается с Start и Read.
type SubscriptionRequest struct {
	transfer         *UpdateRequest
	connect, receive time.Duration
	readMu           sync.Mutex
	left             int64
	failMu           sync.Mutex
	failure          string
}

func PrepareSubscription(address, fields string, connectMs, receiveMs, maxBytes int64) *SubscriptionRequest {
	if connectMs < 1 || connectMs > 60000 || receiveMs < 1 || receiveMs > 60000 || maxBytes < 1 || maxBytes > subscriptionLimit {
		return nil
	}
	connect := time.Duration(connectMs) * time.Millisecond
	receive := time.Duration(receiveMs) * time.Millisecond
	ctx, cancel := context.WithTimeout(context.Background(), connect+receive)
	req, err := subscriptionHTTP(ctx, address, fields)
	if err != nil {
		cancel()
		return nil
	}
	transfer := bindTransfer(req, cancel)
	if transfer == nil {
		return nil
	}
	return &SubscriptionRequest{transfer: transfer, connect: connect, receive: receive, left: maxBytes}
}

func (p *SubscriptionRequest) transport() *http.Transport {
	return &http.Transport{
		DisableKeepAlives: true, DisableCompression: true, MaxConnsPerHost: 1,
		MaxResponseHeaderBytes: 64 << 10,
		TLSHandshakeTimeout:    p.connect, ResponseHeaderTimeout: p.receive,
		DialContext: func(ctx context.Context, network, addr string) (net.Conn, error) {
			u := p.transfer.request.URL
			port := subscriptionPort(u)
			if network != "tcp" || port == 0 || addr != net.JoinHostPort(u.Hostname(), strconv.Itoa(int(port))) {
				return nil, subscriptionFailed
			}
			return p.transfer.dial(ctx, xnet.TCPDestination(xnet.ParseAddress(u.Hostname()), port))
		},
	}
}

func (p *SubscriptionRequest) fail(code string) {
	p.failMu.Lock()
	defer p.failMu.Unlock()
	p.failure = code
}

// Failure возвращает только известную приложению категорию, без текста
// ошибок TLS, URL панели, токенов и вложенных заголовков.
func (p *SubscriptionRequest) Failure() string {
	p.failMu.Lock()
	defer p.failMu.Unlock()
	if p.failure != "" {
		return p.failure
	}
	if errors.Is(p.transfer.request.Context().Err(), context.DeadlineExceeded) {
		return "timeout"
	}
	return "noConnection"
}

func (p *SubscriptionRequest) Start() error {
	return p.start(p.transport())
}

func (p *SubscriptionRequest) start(tr http.RoundTripper) error {
	if p.transfer.startWithin(subscriptionTransport{p, tr}, p.connect+p.receive) != nil {
		return subscriptionFailed
	}
	return nil
}

type subscriptionTransport struct {
	owner *SubscriptionRequest
	tr    http.RoundTripper
}

func (s subscriptionTransport) RoundTrip(req *http.Request) (*http.Response, error) {
	r, err := s.tr.RoundTrip(req)
	p := s.owner
	if err != nil {
		var cert *tls.CertificateVerificationError
		var record tls.RecordHeaderError
		var alert tls.AlertError
		var transient net.Error
		switch {
		case errors.As(err, &cert), errors.As(err, &record), errors.As(err, &alert):
			p.fail("tlsError")
		case errors.As(err, &transient) && transient.Timeout():
			p.fail("timeout")
		}
		return nil, subscriptionFailed
	}
	if r == nil || r.Body == nil {
		return nil, subscriptionFailed
	}
	if r.StatusCode != http.StatusOK {
		// Ни тело ошибки, ни данные редиректа приложению не передаём.
		r.Header.Del("Content-Encoding")
		return r, nil
	}
	if r.ContentLength > p.left {
		p.fail("tooLarge")
		_ = r.Body.Close()
		return nil, subscriptionFailed
	}
	switch strings.ToLower(strings.Join(r.Header.Values("Content-Encoding"), ",")) {
	case "", "identity":
	case "gzip":
		compressed := &io.LimitedReader{R: r.Body, N: p.left + 1}
		reader, err := gzip.NewReader(compressed)
		if err != nil || compressed.N <= 0 {
			if compressed.N <= 0 {
				p.fail("tooLarge")
			}
			_ = r.Body.Close()
			return nil, subscriptionFailed
		}
		r.Body = &subscriptionGzip{r.Body, reader, compressed, p}
		r.Header.Del("Content-Length")
		r.Header.Del("Content-Encoding")
	default:
		_ = r.Body.Close()
		return nil, subscriptionFailed
	}
	return r, nil
}

type subscriptionGzip struct {
	io.Closer
	reader     *gzip.Reader
	compressed *io.LimitedReader
	owner      *SubscriptionRequest
}

func (g *subscriptionGzip) Read(b []byte) (int, error) {
	n, err := g.reader.Read(b)
	if g.compressed.N <= 0 {
		g.owner.fail("tooLarge")
		return 0, subscriptionFailed
	}
	return n, err
}

func (p *SubscriptionRequest) Status() int64 { return p.transfer.Status() }

func (p *SubscriptionRequest) Headers() string {
	p.transfer.responseMu.Lock()
	defer p.transfer.responseMu.Unlock()
	r := p.transfer.response
	if r == nil || p.transfer.closed {
		return ""
	}
	headers := map[string][]string{}
	for key, values := range r.Header {
		name := strings.ToLower(key)
		switch name {
		case "content-type", "content-length", "content-disposition", "location", "etag", "encrypt-tag",
			"x-hwid-active", "x-hwid-not-supported", "x-hwid-max-devices-reached", "x-hwid-limit",
			"profile-title", "profile-description", "profile-update-interval", "profile-web-page-url",
			"subscription-name", "subscription-userinfo", "subscription-refill-date", "homepage",
			"announce", "announce-url", "support-url", "support-email", "sort-order", "routing", "autorouting",
			"hide-check", "hide-url", "dont-use-filter", "fallback-url",
			"expiry-banner-text", "expiry-banner-button-text", "expiry-banner-button-url", "expiry-banner-url", "expiry-banner-bg-color",
			"banner-text", "banner-button-text", "banner-button-url", "banner-url", "banner-bg-color",
			"sub-info-text", "sub-info-button-text", "sub-info-button-link", "sub-info-color", "sub-expire", "sub-expire-button-link":
			for _, v := range values {
				if !utf8.ValidString(v) {
					latin := make([]rune, len(v))
					for i, b := range []byte(v) {
						latin[i] = rune(b)
					}
					v = string(latin)
				}
				headers[name] = append(headers[name], v)
			}
		}
	}
	data, _ := json.Marshal(headers)
	return string(data)
}

func (p *SubscriptionRequest) Read() ([]byte, error) {
	if !p.readMu.TryLock() {
		return nil, subscriptionFailed
	}
	defer p.readMu.Unlock()
	if p.Status() != http.StatusOK {
		return nil, subscriptionFailed
	}
	chunk, err := p.transfer.readWithin(min(p.left+1, 64<<10), p.receive)
	if err != nil {
		return nil, subscriptionFailed
	}
	p.left -= int64(len(chunk))
	if p.left < 0 {
		p.fail("tooLarge")
		p.Cancel()
		return nil, subscriptionFailed
	}
	return chunk, nil
}

func (p *SubscriptionRequest) Cancel() { p.transfer.Cancel() }
