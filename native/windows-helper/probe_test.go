package main

import (
	"context"
	"net"
	"net/http"
	"net/http/httptrace"
	"testing"
	"time"
)

type offlineTrip func(*http.Request) (*http.Response, error)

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
				if req.Method != "GET" || req.URL.String() != probeURL || req.Header.Get("Cache-Control") != "no-cache" {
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
			got, err := measureRequests(context.Background(), trip, probeOptions{Mode: tc.mode, Samples: 3}, func() time.Time { return clock })
			if got != tc.want || (err != nil) != (tc.want == 0) || calls != tc.calls {
				t.Fatalf("ms=%d calls=%d err=%v", got, calls, err)
			}
		})
	}
}
func TestProbeBoundsAndCancellation(t *testing.T) {
	ctx, cancel := context.WithCancel(context.Background())
	cancel()
	for _, o := range []probeOptions{{"direct", 3, 10, false}, {"fresh", 2, 10, false}, {"fresh", 3, 60, false}} {
		if _, err := probeLatency(ctx, startParams{}, o); err != invalid {
			t.Fatal(err)
		}
	}
	if _, err := measureRequests(ctx, nil, probeOptions{"fresh", 1, 5, false}, time.Now); err != context.Canceled {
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
	got, err := measureRequests(context.Background(), trip, probeOptions{Mode: "keepAlive", Samples: 3}, func() time.Time { return clock })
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
		got, err := measureRequests(ctx, trip, probeOptions{Mode: "fresh", Samples: 1}, time.Now)
		cancel()
		if err == nil || got != 0 {
			t.Fatalf("late=%v, got %d", late, got)
		}
	}
}
