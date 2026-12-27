package bridge

import (
	"bytes"
	"context"
	"errors"
	"io"
	"net/http"
	"strings"
	"sync"
	"testing"
	"time"

	"github.com/xtls/xray-core/common/session"
)

const apiURL = "https://api.github.com/repos/asseriess000-sys/PVPNASS/releases?per_page=100&page=1"
const assetURL = "https://github.com/asseriess000-sys/PVPNASS/releases/download/v1.0.8/PVPNASS-1.0.8-android-arm64-v8a.apk"
const userAgent = "PVPNASS/1.0.8 (Android)"

func TestGeoAndApplicationUpdatesStaySeparate(t *testing.T) {
	const root = "https://github.com/XTLS/Xray-rules-dat/releases/download/"
	const api = "https://api.github.com/repos/XTLS/Xray-rules-dat/releases/latest"
	const suffix = "20261222002010/geoip-lite.dat"
	for _, u := range []string{api, root + suffix, root + "20261222002010/geosite.dat"} {
		if req, err := geoHTTP(context.Background(), u, userAgent, ""); err != nil || req.URL.String() != u || req.Method != "GET" {
			t.Fatal("official geodata rejected")
		}
		if req, err := updateHTTP(context.Background(), u, userAgent, ""); err == nil || req != nil {
			t.Fatal("geodata URL accepted for application update")
		}
		if PrepareGeo(u, userAgent, "") != nil {
			t.Fatal("geodata must never bypass a missing session")
		}
	}
	for _, u := range []string{
		apiURL, assetURL, api + "?etag=x", api + "#x", root + "20261222002010/geoip.dat",
		root + "202612220010/geosite.dat", root + "20261222002010/other.dat",
		root + "20261222002010/%2e%2e/geosite.dat", root + suffix + "?query=1",
		strings.Replace(api, "https://", "http://", 1), strings.Replace(api, "api.github.com", "api.github.com:444", 1),
		strings.Replace(api, "api.github.com", "name@api.github.com", 1),
		"https://objects.githubusercontent.com/abc", "https://release-assets.githubusercontent.com.example.org/file",
	} {
		if req, err := geoHTTP(context.Background(), u, userAgent, ""); err == nil || req != nil {
			t.Fatal("unexpected geo destination")
		}
	}
	const redirected = "https://release-assets.githubusercontent.com/github-production-release-asset/a/b?sig=example"
	if req, err := geoHTTP(context.Background(), redirected, userAgent, ""); err != nil || req.Header.Get("Cookie") != "" || req.Header.Get("Authorization") != "" {
		t.Fatal("geodata redirect")
	}
	if req, err := geoHTTP(context.Background(), redirected, userAgent, "private-cache"); err == nil || req != nil {
		t.Fatal("conditional data sent to CDN")
	}
}

func TestReleaseAddressAndHeaders(t *testing.T) {
	for _, u := range []string{
		apiURL, strings.Replace(apiURL, "per_page=100&page=1", "page=14&per_page=100", 1),
		assetURL, strings.Replace(assetURL, "github.com/", "github.com:443/", 1),
		"https://release-assets.githubusercontent.com/github-production-release-asset/a/b?sig=example",
		"https://objects.githubusercontent.com/abc?download=1",
	} {
		req, err := updateHTTP(context.Background(), u, userAgent, "")
		if err != nil || req.Method != "GET" || req.URL.String() != u || req.Header.Get("User-Agent") != userAgent ||
			req.Header.Get("Accept-Encoding") != "identity" || req.Header.Get("Authorization") != "" || req.Header.Get("Cookie") != "" {
			t.Fatal("expected a single uncredentialed request")
		}
	}
	for _, u := range []string{
		"http://github.com/asseriess000-sys/PVPNASS/releases/download/tag/file",
		"https://github.com:444/asseriess000-sys/PVPNASS/releases/download/tag/file",
		"https://x@github.com/asseriess000-sys/PVPNASS/releases/download/tag/file",
		"https://github.com/mirror/PVPNASS/releases/download/tag/file",
		"https://github.com/asseriess000-sys/PVPNASS/releases/download/tag/../other",
		"https://github.com/asseriess000-sys/PVPNASS/releases/download/%2e%2e/foo",
		"https://github.com/asseriess000-sys/PVPNASS/releases/download/tag/file%2Fother",
		"https://github.com./asseriess000-sys/PVPNASS/releases/download/tag/file",
		"https://127.0.0.1/asset",
		"https://release-assets.githubusercontent.com.example.org/download",
		"https://a.github.com/asseriess000-sys/PVPNASS/releases/download/v1/file",
		"https://api.github.com/repos/asseriess000-sys/PVPNASS/releases/latest",
		apiURL + "#more", apiURL + "&page=2", apiURL + "&other=1", strings.Replace(apiURL, "page=1", "page=-1", 1),
	} {
		if req, err := updateHTTP(context.Background(), u, userAgent, ""); err == nil || req != nil {
			t.Fatal("invalid destination admitted")
		}
	}
	for _, param := range [][2]string{{userAgent + "\r\nOther: 1", ""}, {userAgent, "tag\nOther: 1"}, {userAgent, strings.Repeat("x", 8192)}} {
		if req, err := updateHTTP(context.Background(), apiURL, param[0], param[1]); err == nil || req != nil {
			t.Fatal("invalid header admitted")
		}
	}
	req, err := updateHTTP(context.Background(), apiURL, userAgent, "W/\"example\"")
	if err != nil || req.Header.Get("If-None-Match") != "W/\"example\"" ||
		req.Header.Get("Accept") != "application/vnd.github+json" {
		t.Fatal("missing API headers")
	}
	if req, err := updateHTTP(context.Background(), assetURL, userAgent, "private-cache"); err == nil || req != nil {
		t.Fatal("conditional header sent to another host")
	}
}

func TestUpdateCannotFallBackToSystem(t *testing.T) {
	if running != nil || currentLimits != nil || PrepareUpdate(apiURL, userAgent, "") != nil {
		t.Fatal("no session")
	}
	p := &UpdateRequest{owner: &sessionLimits{checkTag: "tun-in", checkInput: "tun"}}
	tr := p.transport()
	if tr.Proxy != nil || tr.Dial != nil || tr.DialTLS != nil || tr.DialTLSContext != nil ||
		!tr.DisableKeepAlives || !tr.DisableCompression || tr.MaxResponseHeaderBytes != 64<<10 || tr.MaxConnsPerHost != 1 ||
		(tr.TLSClientConfig != nil && tr.TLSClientConfig.InsecureSkipVerify) {
		t.Fatal("transport allows fallback")
	}
	for _, addr := range []string{"api.github.com:443", "127.0.0.1:443", "github.com:80"} {
		if c, err := tr.DialContext(context.Background(), "tcp", addr); err == nil || c != nil {
			t.Fatal("used a closed session")
		}
	}
	ctx := p.route(context.Background())
	in := session.InboundFromContext(ctx)
	if in.Tag != "tun-in" || in.Name != "tun" || session.GetForcedOutboundTagFromContext(ctx) != "" ||
		session.ContentFromContext(ctx).Protocol != "tls" {
		t.Fatal("not using the active input for policy evaluation")
	}
}

type updateRoundTrip func(*http.Request) (*http.Response, error)

func (f updateRoundTrip) RoundTrip(r *http.Request) (*http.Response, error) { return f(r) }

func testUpdate(t *testing.T, status int, content []byte) *UpdateRequest {
	t.Helper()
	ctx, cancel := context.WithTimeout(context.Background(), time.Second)
	req, err := updateHTTP(ctx, apiURL, userAgent, "")
	if err != nil {
		cancel()
		t.Fatal(err)
	}
	p := &UpdateRequest{request: req, cancel: cancel}
	t.Cleanup(p.Cancel)
	calls := 0
	if err := p.start(updateRoundTrip(func(r *http.Request) (*http.Response, error) {
		calls++
		if calls != 1 || r != req {
			t.Fatal("unexpected automatic retry or redirect")
		}
		return &http.Response{StatusCode: status, Header: http.Header{
			"Location": {assetURL}, "Etag": {"\"tag\""}, "Set-Cookie": {"unsafe=fixture"}, "Content-Length": {"1572864"},
			"X-Ratelimit-Remaining": {"3"}, "Retry-After": {"60"}, "Link": {"next"},
		}, Body: io.NopCloser(bytes.NewReader(content))}, nil
	})); err != nil {
		t.Fatal(err)
	}
	if calls != 1 || p.Status() != int64(status) || p.Header("ETag") != "\"tag\"" || p.Header("Set-Cookie") != "" ||
		p.Header("X-RateLimit-Remaining") != "3" || p.Header("retry-after") != "60" || p.Header("Link") != "next" ||
		p.Header("location") != assetURL || p.Header("Content-Length") != "1572864" {
		t.Fatal("unexpected response headers")
	}
	return p
}

func TestUpdateManualRedirectAndStreaming(t *testing.T) {
	for _, status := range []int{302, 304, 403, 429, 503} {
		testUpdate(t, status, nil).Cancel()
	}
	content := bytes.Repeat([]byte{0, 1, 2, 3}, 100000)
	p := testUpdate(t, 200, content)
	if err := p.Start(); err == nil {
		t.Fatal("cannot send twice")
	}
	var data []byte
	for {
		b, err := p.Read(1 << 32)
		if err != nil || len(b) > 256<<10 {
			t.Fatal("invalid read")
		}
		if len(b) == 0 {
			break
		}
		data = append(data, b...)
	}
	if !bytes.Equal(content, data) {
		t.Fatal("bytes lost or duplicated")
	}
	p.Cancel()
	if b, err := p.Read(32); err == nil || b != nil {
		t.Fatal("read after cancel")
	}
}

func TestUpdateClosedAndRedacted(t *testing.T) {
	ctx, cancel := context.WithTimeout(context.Background(), time.Second)
	defer cancel()
	req, err := updateHTTP(ctx, apiURL, userAgent, "")
	if err != nil {
		t.Fatal(err)
	}
	p := &UpdateRequest{request: req, cancel: cancel}
	defer p.Cancel()
	err = p.start(updateRoundTrip(func(*http.Request) (*http.Response, error) { return nil, errors.New("private-address") }))
	if err == nil || strings.Contains(err.Error(), "private") || strings.Contains(err.Error(), "http") {
		t.Fatal("unsafe error")
	}
	if p.Status() != 0 || p.Header("Location") != "" {
		t.Fatal("unexpected metadata")
	}
}

func TestUpdateCancellationDuringStart(t *testing.T) {
	ctx, cancel := context.WithTimeout(context.Background(), time.Second)
	defer cancel()
	req, err := updateHTTP(ctx, apiURL, userAgent, "")
	if err != nil {
		t.Fatal(err)
	}
	p := &UpdateRequest{request: req, cancel: cancel}
	entered := make(chan struct{})
	var wg sync.WaitGroup
	wg.Add(1)
	go func() {
		defer wg.Done()
		<-entered
		p.Cancel()
	}()
	err = p.start(updateRoundTrip(func(r *http.Request) (*http.Response, error) {
		close(entered)
		<-r.Context().Done()
		return nil, r.Context().Err()
	}))
	wg.Wait()
	if err == nil || ctx.Err() != context.Canceled {
		t.Fatal("not cancelled in flight")
	}
}

func TestUpdateRejectsEncodedOrInterruptedBodies(t *testing.T) {
	ctx, cancel := context.WithTimeout(context.Background(), time.Second)
	defer cancel()
	req, err := updateHTTP(ctx, apiURL, userAgent, "")
	if err != nil {
		t.Fatal(err)
	}
	p := &UpdateRequest{request: req, cancel: cancel}
	defer p.Cancel()
	err = p.start(updateRoundTrip(func(*http.Request) (*http.Response, error) {
		return &http.Response{StatusCode: 200, Header: http.Header{"Content-Encoding": {"gzip"}}, Body: io.NopCloser(strings.NewReader("sample"))}, nil
	}))
	if err == nil || p.Status() != 0 || p.request.Context().Err() == nil {
		t.Fatal("unexpected encoding accepted")
	}

	interrupted := testUpdate(t, 200, nil)
	body, writer := io.Pipe()
	interrupted.response.Body = body
	if err := writer.CloseWithError(io.ErrUnexpectedEOF); err != nil {
		t.Fatal(err)
	}
	if chunk, err := interrupted.Read(32); err == nil || chunk != nil || interrupted.request.Context().Err() == nil {
		t.Fatal("truncation treated as EOF")
	}
}

type blockedUpdate struct {
	io.ReadCloser
	started chan struct{}
}

func (b blockedUpdate) Read(buf []byte) (int, error) {
	close(b.started)
	return b.ReadCloser.Read(buf)
}

func TestUpdateCancelUnblocksReader(t *testing.T) {
	p := testUpdate(t, 200, nil)
	body, writer := io.Pipe()
	defer writer.Close()
	started := make(chan struct{})
	p.response.Body = blockedUpdate{body, started}
	done := make(chan error, 1)
	go func() { _, err := p.Read(1); done <- err }()
	select {
	case <-started:
	case <-time.After(2 * time.Second):
		t.Fatal("reader did not start")
	}
	if _, err := p.Read(1); err == nil {
		t.Fatal("concurrent read admitted")
	}
	p.Cancel()
	select {
	case err := <-done:
		if err == nil {
			t.Fatal("cancel treated as EOF")
		}
	case <-time.After(2 * time.Second):
		t.Fatal("read did not stop")
	}
}
