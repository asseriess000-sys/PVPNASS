package main

import (
	"context"
	"io"
	"net"
	"net/http"
	"net/http/httptrace"
	"online.pvpnass.client/windows-helper/probe"
	"strings"
	"testing"
	"time"
)

type offlineTrip func(*http.Request) (*http.Response, error)

func TestCustomProbeEndpoint(t *testing.T) {
	opt := probeOptions{Mode: "fresh", Method: "GET", Samples: 1, Timeout: 3}
	for _, v := range []string{"http://test.example", "https://user@a.example", "https://127.0.0.1/", "https://router.local/", "https://a.example:8080/", "https://a.example/?secret", "https://a.example/#hash", "https://[::1]/", "https://localhost/", "https://a.example/%0A"} {
		opt.Service = v
		if opt.Valid() {
			t.Fatal("unsafe endpoint accepted")
		}
	}
	opt.Service = "https://node.example/check_204"
	if !opt.Valid() {
		t.Fatal("rejected valid endpoint")
	}
	for _, tc := range []struct {
		code, size int
		accept     bool
	}{{200, 128, true}, {204, 0, true}, {302, 0, false}, {404, 0, false}, {200, 65537, false}} {
		trip := offlineTrip(func(req *http.Request) (*http.Response, error) {
			if req.URL.String() != opt.Service {
				t.Fatal("wrong endpoint")
			}
			httptrace.ContextClientTrace(req.Context()).GotConn(httptrace.GotConnInfo{Conn: new(net.TCPConn)})
			return &http.Response{StatusCode: tc.code, Body: io.NopCloser(strings.NewReader(strings.Repeat("x", tc.size)))}, nil
		})
		_, err := probe.Measure(context.Background(), trip, opt, time.Now)
		if (err == nil) != tc.accept {
			t.Fatalf("status %d size %d", tc.code, tc.size)
		}
	}
}

func (f offlineTrip) RoundTrip(r *http.Request) (*http.Response, error) { return f(r) }

func TestProbeSamples(t *testing.T) {
	for _, tc := range []struct {
		name, mode  string
		status      int
		replace     bool
		want, calls int
	}{
		{"warm median ignores handshake", "keepAlive", 204, false, 41, 4},
		{"fresh includes handshake", "fresh", 204, false, 59, 3},
		{"redirect", "keepAlive", 302, false, 0, 1},
		{"portal", "fresh", 200, false, 0, 1},
		{"new connection", "keepAlive", 204, true, 0, 3},
	} {
		t.Run(tc.name, func(t *testing.T) {
			var clock time.Time
			calls := 0
			conn := new(net.TCPConn)
			trip := offlineTrip(func(req *http.Request) (*http.Response, error) {
				if req.Method != "GET" || req.URL.String() != "https://www.gstatic.com/generate_204" || req.Header.Get("Cache-Control") != "no-cache" {
					t.Fatal("request")
				}
				if tc.replace {
					conn = new(net.TCPConn)
				}
				httptrace.ContextClientTrace(req.Context()).GotConn(httptrace.GotConnInfo{Conn: conn, Reused: calls > 0 && tc.mode == "keepAlive"})
				clock = clock.Add([]time.Duration{900, 41, 59, 17}[calls] * time.Millisecond)
				calls++
				return &http.Response{StatusCode: tc.status, Body: http.NoBody}, nil
			})
			got, err := probe.Measure(context.Background(), trip, probeOptions{Mode: tc.mode, Samples: 3}, func() time.Time { return clock })
			if got != tc.want || (err != nil) != (tc.want == 0) || calls != tc.calls {
				t.Fatalf("ms=%d calls=%d err=%v", got, calls, err)
			}
		})
	}
}
func TestProbeBoundsAndCancellation(t *testing.T) {
	ctx, cancel := context.WithCancel(context.Background())
	cancel()
	for _, o := range []probeOptions{{Mode: "direct", Samples: 3, Timeout: 10}, {Mode: "fresh", Samples: 2, Timeout: 10}, {Mode: "fresh", Samples: 3, Timeout: 60}} {
		if _, err := probeLatency(ctx, startParams{}, o); err != invalid {
			t.Fatal(err)
		}
	}
	if _, err := probe.Measure(ctx, nil, probeOptions{Mode: "fresh", Samples: 1, Timeout: 5}, time.Now); err != context.Canceled {
		t.Fatal(err)
	}
}

func TestProbeReconnectDiscardsPartialSeries(t *testing.T) {
	var clock time.Time
	calls := 0
	conn := new(net.TCPConn)
	trip := offlineTrip(func(req *http.Request) (*http.Response, error) {
		if calls == 2 {
			conn = new(net.TCPConn)
		}
		httptrace.ContextClientTrace(req.Context()).GotConn(httptrace.GotConnInfo{Conn: conn, Reused: calls != 0 && calls != 2})
		clock = clock.Add([]time.Duration{900, 1, 850, 51, 35, 44}[calls] * time.Millisecond)
		calls++
		return &http.Response{StatusCode: 204, Body: http.NoBody}, nil
	})
	got, err := probe.Measure(context.Background(), trip, probeOptions{Mode: "keepAlive", Samples: 3}, func() time.Time { return clock })
	if err != nil || got != 44 || calls != 6 {
		t.Fatalf("ms=%d calls=%d err=%v", got, calls, err)
	}
}

func TestProbeRejectsReuseAndLateSuccess(t *testing.T) {
	for _, late := range []bool{false, true} {
		ctx, cancel := context.WithCancel(context.Background())
		trip := offlineTrip(func(req *http.Request) (*http.Response, error) {
			httptrace.ContextClientTrace(req.Context()).GotConn(httptrace.GotConnInfo{Conn: new(net.TCPConn), Reused: !late})
			if late {
				cancel()
			}
			return &http.Response{StatusCode: 204, Body: http.NoBody}, nil
		})
		got, err := probe.Measure(ctx, trip, probeOptions{Mode: "fresh", Samples: 1}, time.Now)
		cancel()
		if err == nil || got != 0 {
			t.Fatalf("late=%v, got %d", late, got)
		}
	}
}

func TestProbeServicesAndPairs(t *testing.T) {
	for _, service := range []string{"apple", "cloudflare"} {
		var clock time.Time
		var conn net.Conn
		calls := 0
		trip := offlineTrip(func(r *http.Request) (*http.Response, error) {
			second := calls%2 == 1
			if !second {
				conn = new(net.TCPConn)
			}
			if r.Close != second || r.Method != "HEAD" {
				t.Fatal("pair")
			}
			httptrace.ContextClientTrace(r.Context()).GotConn(httptrace.GotConnInfo{Conn: conn, Reused: second})
			calls++
			clock = clock.Add(time.Duration(calls) * time.Millisecond)
			code := 204
			if service == "apple" {
				code = 200
				if r.URL.Host != "captive.apple.com" {
					t.Fatal("apple")
				}
			} else if r.URL.Host != "cp.cloudflare.com" {
				t.Fatal("cloudflare")
			}
			return &http.Response{StatusCode: code, Body: http.NoBody}, nil
		})
		got, err := probe.Measure(context.Background(), trip, probeOptions{Method: "HEAD", Service: service, Mode: "double", Samples: 3}, func() time.Time { return clock })
		if err != nil || got != 4 || calls != 6 {
			t.Fatalf("%v %v %v", err, got, calls)
		}
	}
}

func TestAppleRequiresSuccessAndRestrictsTargets(t *testing.T) {
	for _, tc := range []struct {
		body  string
		valid bool
	}{
		{"<HTML><BODY>Success</BODY></HTML>", true}, {"Wi-Fi login", false}, {strings.Repeat("x", 4096) + "Success", false},
	} {
		trip := offlineTrip(func(r *http.Request) (*http.Response, error) {
			if r.Method != "GET" || r.URL.String() != "https://captive.apple.com/hotspot-detect.html" {
				t.Fatal("target")
			}
			httptrace.ContextClientTrace(r.Context()).GotConn(httptrace.GotConnInfo{Conn: new(net.TCPConn)})
			return &http.Response{StatusCode: 200, Body: io.NopCloser(strings.NewReader(tc.body))}, nil
		})
		_, err := probe.Measure(context.Background(), trip, probeOptions{Method: "GET", Service: "apple", Mode: "fresh", Samples: 1}, time.Now)
		if (err == nil) != tc.valid {
			t.Fatal("unexpected response acceptance")
		}
	}
	for _, o := range []probeOptions{
		{Mode: "keepAlive", Method: "POST", Samples: 3, Timeout: 10},
		{Mode: "double", Service: "example.invalid", Samples: 3, Timeout: 10},
	} {
		if o.Valid() {
			t.Fatal("invalid option was accepted")
		}
	}
}

func TestRewarmAfterBrokenTransportIsBounded(t *testing.T) {
	for _, mode := range []string{"keepAlive", "double"} {
		for _, broken := range []bool{false, true} {
			var clock time.Time
			var conn net.Conn
			calls := 0
			trip := offlineTrip(func(req *http.Request) (*http.Response, error) {
				calls++
				if calls%2 == 0 && (calls == 2 || broken) {
					return nil, io.ErrUnexpectedEOF
				}
				if calls%2 == 1 {
					conn = new(net.TCPConn)
				}
				httptrace.ContextClientTrace(req.Context()).GotConn(httptrace.GotConnInfo{Conn: conn, Reused: calls%2 == 0})
				clock = clock.Add(time.Duration(calls) * time.Millisecond)
				return &http.Response{StatusCode: 204, Body: http.NoBody}, nil
			})
			got, err := probe.Measure(context.Background(), trip, probeOptions{Mode: mode, Samples: 1, Timeout: 5}, func() time.Time { return clock })
			if calls != 4 || (err != nil) != broken || (!broken && got != 4) {
				t.Fatalf("%s broken=%v calls=%d got=%d err=%v", mode, broken, calls, got, err)
			}
		}
	}
}
