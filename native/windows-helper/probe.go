package main

import (
	"context"
	"errors"
	"net"
	"net/http"
	"net/http/httptrace"
	"net/url"
	"sort"
	"time"
)

// Только фиксированный HTTPS-адрес. Адрес и пароль локального входа берём
// из запущенного сеанса, а не из запроса измерения.
const probeURL = "https://www.gstatic.com/generate_204"

type probeOptions struct {
	Mode     string `json:"mode"`
	Samples  int    `json:"samples"`
	Timeout  int    `json:"timeout"`
	Balanced bool   `json:"balanced"`
}

func probeLatency(parent context.Context, p startParams, o probeOptions) (int, error) {
	if (o.Mode != "keepAlive" && o.Mode != "fresh") ||
		(o.Samples != 1 && o.Samples != 3 && o.Samples != 5) ||
		(o.Timeout != 5 && o.Timeout != 10 && o.Timeout != 20) {
		return 0, invalid
	}
	ctx, cancel := context.WithTimeout(parent, time.Duration(o.Timeout)*time.Second)
	defer cancel()
	proxy := url.URL{Scheme: "http", Host: endpoint(p.HTTP), User: url.UserPassword(p.User, p.Password)}
	transport := &http.Transport{
		Proxy:                  http.ProxyURL(&proxy),
		DisableKeepAlives:      o.Mode == "fresh",
		DisableCompression:     true,
		MaxConnsPerHost:        1,
		MaxResponseHeaderBytes: 32 << 10,
	}
	defer transport.CloseIdleConnections()
	return measureRequests(ctx, transport, o, time.Now)
}

func measureRequests(ctx context.Context, transport http.RoundTripper, o probeOptions, now func() time.Time) (int, error) {
	var warm net.Conn
	rewarmed := false
	// Пока наблюдатель собирает первые ответы, начальный маршрут может
	// оказаться недоступен. Повторяем только первую попытку внутри общего срока.
	retry := o.Balanced
	times := make([]time.Duration, 0, o.Samples)
	for len(times) < o.Samples {
		if err := ctx.Err(); err != nil {
			return 0, err
		}
		var info httptrace.GotConnInfo
		trace := &httptrace.ClientTrace{GotConn: func(c httptrace.GotConnInfo) { info = c }}
		attempt := ctx
		cancel := func() {}
		if retry {
			attempt, cancel = context.WithTimeout(ctx, time.Duration(o.Timeout)*time.Second/3)
		}
		req, err := http.NewRequestWithContext(httptrace.WithClientTrace(attempt, trace), http.MethodGet, probeURL, nil)
		if err != nil {
			cancel()
			return 0, err
		}
		req.Header.Set("Cache-Control", "no-cache")
		start := now()
		// RoundTrip не следует редиректам. У 204 нет тела.
		res, err := transport.RoundTrip(req)
		if err != nil {
			cancel()
			if !retry {
				return 0, err
			}
			retry = false
			select {
			case <-ctx.Done():
				return 0, ctx.Err()
			case <-time.After(350 * time.Millisecond):
				continue
			}
		}
		retry = false
		elapsed := now().Sub(start)
		res.Body.Close()
		cancel()
		if err := ctx.Err(); err != nil {
			return 0, err
		}
		if res.StatusCode != http.StatusNoContent || info.Conn == nil {
			return 0, errors.New("invalid probe response")
		}
		if o.Mode == "keepAlive" {
			if warm == nil || info.Conn != warm || !info.Reused {
				// Go может сам повторить GET после разрыва. Отводим один
				// повтор на прогрев, не смешиваем результаты двух соединений
				// и не продлеваем общий срок серии.
				if warm != nil {
					if rewarmed {
						return 0, errors.New("unstable connection")
					}
					rewarmed = true
					times = times[:0]
				}
				warm = info.Conn
				continue
			}
		} else if info.Reused {
			return 0, errors.New("expected a fresh connection")
		}
		times = append(times, elapsed)
	}
	sort.Slice(times, func(i, j int) bool { return times[i] < times[j] })
	return max(1, int(times[len(times)/2].Round(time.Millisecond).Milliseconds())), nil
}
