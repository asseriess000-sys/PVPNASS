package bridge

import (
	"bytes"
	"compress/gzip"
	"context"
	"crypto/tls"
	"encoding/json"
	"errors"
	"io"
	"net/http"
	"strings"
	"testing"
	"time"

	"github.com/xtls/xray-core/common/session"
)

const subURL = "https://panel.invalid:8443/path%2Fname?token=example%2Fone+two"
const subFields = `{"accept":"*/*","user-agent":"PVPNASS/1.0.9","if-none-match":"W/\"demo\"","x-hwid":"demo","x-device-os":"Android","x-ver-os":"16","x-device-model":"Fixture"}`

func TestSubscriptionURLAndHeaders(t *testing.T) {
	for _, url := range []string{subURL, "https://panel.invalid/", "https://8.8.8.8/", "https://[2606:4700:4700::1111]:8443/provider"} {
		r, err := subscriptionHTTP(context.Background(), url, subFields)
		if err != nil || r.URL.String() != url || r.Method != http.MethodGet || r.Body != nil ||
			r.Header.Get("If-None-Match") != `W/"demo"` || r.Header.Get("X-Hwid") != "demo" ||
			r.Header.Get("Cookie") != "" || r.Header.Get("Authorization") != "" {
			t.Fatal("valid GET refused or changed")
		}
		if req, err := updateHTTP(context.Background(), url, userAgent, ""); err == nil || req != nil {
			t.Fatal("mixed update allowlist")
		}
		if req, err := geoHTTP(context.Background(), url, userAgent, ""); err == nil || req != nil {
			t.Fatal("mixed geo allowlist")
		}
	}
	for _, url := range []string{
		"http://panel.invalid/", "https://alias@panel.invalid/", "https://@panel.invalid/",
		"https://panel.invalid:/", "https://panel.invalid:0/", "https://panel.invalid:65536/",
		"https://panel.invalid/#", "https://panel.invalid/%0d", "https://panel.invalid/%5C",
		"https://panel.invalid/?s=%0a", "https://panel.invalid/?s=%", "https://panel.invalid/\\",
		"https://localhost/", "https://localhost./", "https://sub.localhost/", "https://printer.local/",
		"https://internal/", "https://sub.home.arpa/", "https://dns.lan/", "https://test..invalid/",
		"https://127.0.0.1/", "https://127.1/", "https://127.0.0.1./", "https://0x7f.0.0.1/",
		"https://0x7f000001/", "https://2130706433/", "https://0177.000.000.001/", "https://0.0.0.0/",
		"https://169.254.169.254/", "https://10.0.0.1/", "https://172.31.0.1/", "https://192.168.3.4/",
		"https://100.64.0.1/", "https://192.0.2.1/", "https://198.18.2.1/", "https://224.0.0.1/",
		"https://[::1]/", "https://[::]/", "https://[::ffff:127.0.0.1]/", "https://[::127.0.0.1]/",
		"https://[fe80::1%25wlan0]/", "https://[fc00::1]/", "https://[64:ff9b::7f00:1]/",
		"https://[2001:db8::1]/", "https://[2002:7f00:0001::]/",
	} {
		if req, err := subscriptionHTTP(context.Background(), url, subFields); err == nil || req != nil {
			t.Fatalf("unexpected synthetic destination: %s", url)
		}
	}
	for _, fields := range []string{
		`{"accept":"*/*","user-agent":"ok","authorization":"x"}`,
		`{"user-agent":"ok","cookie":"x"}`, `{"user-agent":"ok","host":"other.invalid"}`,
		`{"user-agent":"ok","x-hwid":"one","x-hwid":"two"}`,
		`{"user-agent":"ok","x-hwid":"one","X-Hwid":"two"}`,
		`{"user-agent":"ok\r\nAnother: x"}`, `{"user-agent":"ok","x-hwid":"\u0000"}`,
		`{"user-agent":"ok","if-none-match":"*"}`,
		`{"user-agent":"ok","if-none-match":"\"a\", \"b\""}`,
		`{"user-agent":"ok","if-none-match":"\"a\"\n"}`,
		`{"user-agent":"ok"}{}`, `{"user-agent":null}`, `{"user-agent":15}`,
		`{"user-agent":"` + strings.Repeat("x", 257) + `"}`, `{}`, `[]`,
	} {
		if req, err := subscriptionHTTP(context.Background(), subURL, fields); err == nil || req != nil {
			t.Fatal("invalid subscription headers")
		}
	}
}

func testSubscription(t *testing.T) *SubscriptionRequest {
	t.Helper()
	ctx, cancel := context.WithTimeout(context.Background(), time.Second)
	req, err := subscriptionHTTP(ctx, subURL, subFields)
	if err != nil {
		cancel()
		t.Fatal("valid fixture")
	}
	p := &SubscriptionRequest{transfer: &UpdateRequest{request: req, cancel: cancel, owner: &sessionLimits{checkTag: "tun-in", checkInput: "tun"}}, connect: time.Second, receive: time.Second, left: 4}
	t.Cleanup(p.Cancel)
	return p
}

func TestSubscriptionNoPlatformFallback(t *testing.T) {
	if running != nil || currentLimits != nil || PrepareSubscription(subURL, subFields, 5000, 10000, 1<<20) != nil {
		t.Fatal("missing session")
	}
	p := testSubscription(t)
	tr := p.transport()
	if tr.Proxy != nil || tr.Dial != nil || tr.DialTLS != nil || tr.DialTLSContext != nil || tr.DialContext == nil ||
		!tr.DisableKeepAlives || tr.MaxConnsPerHost != 1 || tr.MaxResponseHeaderBytes != 64<<10 ||
		(tr.TLSClientConfig != nil && tr.TLSClientConfig.InsecureSkipVerify) {
		t.Fatal("platform or TLS fallback")
	}
	for _, addr := range []string{"panel.invalid:8443", "panel.invalid:443", "other.invalid:8443", "127.0.0.1:8443"} {
		if conn, err := tr.DialContext(context.Background(), "tcp", addr); conn != nil || err == nil {
			t.Fatal("used a closed session")
		}
	}
	ctx := p.transfer.route(context.Background())
	in := session.InboundFromContext(ctx)
	if in.Tag != "tun-in" || in.Name != "tun" || session.GetForcedOutboundTagFromContext(ctx) != "" ||
		session.ContentFromContext(ctx).Protocol != "tls" {
		t.Fatal("skipped input policy")
	}
	p.Cancel()
	if p.Start() == nil || p.Status() != 0 || p.Headers() != "" {
		t.Fatal("cancelled request revived")
	}
}

func TestSubscriptionSingleResponseAndBoundedBody(t *testing.T) {
	for _, code := range []int{200, 302, 304, 404} {
		p := testSubscription(t)
		n := 0
		err := p.start(updateRoundTrip(func(r *http.Request) (*http.Response, error) {
			n++
			return &http.Response{StatusCode: code, Header: http.Header{
				"Profile-Title": {"Example"}, "X-Hwid-Limit": {"true"}, "Location": {"a", "b"}, "Etag": {`"demo"`},
				"Set-Cookie": {"must not pass"}, "Authorization": {"must not pass"}, "X-Other": {"must not pass"},
			}, Body: io.NopCloser(bytes.NewReader([]byte("body")))}, nil
		}))
		if err != nil || p.Status() != int64(code) || n != 1 {
			t.Fatal("automatic redirect or missing status")
		}
		var fields map[string][]string
		raw := p.Headers()
		if json.Unmarshal([]byte(raw), &fields) != nil || strings.Contains(raw, "must not pass") ||
			len(fields["location"]) != 2 || len(fields["etag"]) != 1 || len(fields["x-hwid-limit"]) != 1 || len(fields["profile-title"]) != 1 {
			t.Fatal("invalid subscription response fields")
		}
		if code == 200 {
			data, err := p.Read()
			if err != nil || string(data) != "body" {
				t.Fatal("body")
			}
			data, err = p.Read()
			if err != nil || len(data) != 0 {
				t.Fatal("missing EOF")
			}
		}
		p.Cancel()
		if b, err := p.Read(); err == nil || len(b) != 0 {
			t.Fatal("read after cancellation")
		}
	}
	p := testSubscription(t)
	err := p.start(updateRoundTrip(func(r *http.Request) (*http.Response, error) {
		return &http.Response{StatusCode: 200, Body: io.NopCloser(strings.NewReader("extra"))}, nil
	}))
	if err != nil {
		t.Fatal("header")
	}
	if data, err := p.Read(); err == nil || len(data) != 0 || p.Failure() != "tooLarge" {
		t.Fatal("overflow")
	}
	p = testSubscription(t)
	err = p.start(updateRoundTrip(func(r *http.Request) (*http.Response, error) {
		return nil, errors.New("private marker")
	}))
	if err == nil || strings.Contains(err.Error()+p.Failure(), "private marker") {
		t.Fatal("error leak")
	}
}

func TestSubscriptionCompressedAndDecodedLimits(t *testing.T) {
	var wire bytes.Buffer
	writer := gzip.NewWriter(&wire)
	if _, err := writer.Write(bytes.Repeat([]byte{'a'}, 4096)); err != nil {
		t.Fatal(err)
	}
	if err := writer.Close(); err != nil {
		t.Fatal(err)
	}
	for _, limit := range []int64{8, 512, 4096} {
		p := testSubscription(t)
		p.left = limit
		err := p.start(updateRoundTrip(func(r *http.Request) (*http.Response, error) {
			return &http.Response{StatusCode: 200, ContentLength: -1,
				Header: http.Header{"Content-Encoding": {"gzip"}, "Content-Length": {"40"}},
				Body:   io.NopCloser(bytes.NewReader(wire.Bytes()))}, nil
		}))
		var size int
		if err == nil {
			if strings.Contains(p.Headers(), "content-length") {
				t.Fatal("wire length in decoded headers")
			}
			for {
				var b []byte
				b, err = p.Read()
				size += len(b)
				if err != nil || len(b) == 0 {
					break
				}
			}
		}
		if limit == 4096 {
			if err != nil || size != 4096 {
				t.Fatal("valid gzip refused")
			}
		} else if err == nil || p.Failure() != "tooLarge" || int64(size) > limit {
			t.Fatal("compressed limit not enforced")
		}
	}
	p := testSubscription(t)
	err := p.start(updateRoundTrip(func(r *http.Request) (*http.Response, error) {
		return &http.Response{StatusCode: 200, ContentLength: subscriptionLimit + 1, Body: io.NopCloser(strings.NewReader(""))}, nil
	}))
	if err == nil || p.Failure() != "tooLarge" {
		t.Fatal("declared overflow")
	}
	p = testSubscription(t)
	err = p.start(updateRoundTrip(func(r *http.Request) (*http.Response, error) {
		return nil, &tls.CertificateVerificationError{Err: errors.New("private marker")}
	}))
	if err == nil || p.Failure() != "tlsError" || strings.Contains(err.Error(), "private marker") {
		t.Fatal("TLS error classification")
	}
}

func TestSubscriptionCancellationWhileWaitingForHeaders(t *testing.T) {
	p := testSubscription(t)
	waiting := make(chan struct{})
	done := make(chan error, 1)
	go func() {
		done <- p.start(updateRoundTrip(func(r *http.Request) (*http.Response, error) {
			close(waiting)
			<-r.Context().Done()
			return nil, r.Context().Err()
		}))
	}()
	<-waiting
	p.Cancel()
	select {
	case err := <-done:
		if err == nil || p.Status() != 0 || p.Headers() != "" {
			t.Fatal("cancelled result")
		}
	case <-time.After(2 * time.Second):
		t.Fatal("cancellation did not interrupt the request")
	}
}
