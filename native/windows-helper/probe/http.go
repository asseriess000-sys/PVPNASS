package probe

import (
	"context"
	"errors"
	"io"
	"net"
	"net/http"
	"net/http/httptrace"
	"sort"
	"strings"
	"time"
)

// Только фиксированный HTTPS-адрес. Адрес и пароль локального входа берём
// из запущенного сеанса, а не из запроса измерения.
const probeURL = "https://www.gstatic.com/generate_204"

type Options struct {
	Mode     string `json:"mode"`
	Samples  int    `json:"samples"`
	Timeout  int    `json:"timeout"`
	Method   string
	Service  string
	Balanced bool `json:"balanced"`
}

func (o Options) Valid() bool {
	return (o.Method == "" || o.Method == "GET" || o.Method == "HEAD") &&
		(o.Service == "" || o.Service == "google" || o.Service == "cloudflare" || o.Service == "apple") &&
		(o.Mode == "fresh" || o.Mode == "keepAlive" || o.Mode == "double") &&
		(o.Samples == 1 || o.Samples == 3 || o.Samples == 5) &&
		(o.Timeout == 5 || o.Timeout == 10 || o.Timeout == 20)
}

func Measure(ctx context.Context, transport http.RoundTripper, o Options, now func() time.Time) (int, error) {
	target, status := probeURL, 204
	switch o.Service {
	case "cloudflare":
		target = "https://cp.cloudflare.com/generate_204"
	case "apple":
		target = "https://captive.apple.com/hotspot-detect.html"
		status = 200
	}
	method := o.Method
	if method == "" {
		method = http.MethodGet
	}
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
		req, err := http.NewRequestWithContext(httptrace.WithClientTrace(attempt, trace), method, target, nil)
		if err != nil {
			cancel()
			return 0, err
		}
		// В Double каждая пара начинается с нового соединения.
		if o.Mode == "double" && warm != nil {
			req.Close = true
		}
		req.Header.Set("Cache-Control", "no-cache")
		start := now()
		// Не следуем перенаправлениям на страницу авторизации.
		res, err := transport.RoundTrip(req)
		if err != nil {
			cancel()
			// Обрыв уже прогретого канала не равен недоступному узлу.
			// У пары и Keepalive ровно один новый прогрев в исходном бюджете.
			if warm != nil && !rewarmed && ctx.Err() == nil {
				warm = nil
				rewarmed = true
				if o.Mode == "keepAlive" {
					times = times[:0]
				}
				continue
			}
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
		valid := res.StatusCode == status
		if valid && status == 200 && method == "GET" {
			body, readErr := io.ReadAll(io.LimitReader(res.Body, 4097))
			valid = readErr == nil && len(body) <= 4096 && strings.Contains(string(body), "Success")
		}
		res.Body.Close()
		cancel()
		if err := ctx.Err(); err != nil {
			return 0, err
		}
		if !valid || info.Conn == nil {
			return 0, errors.New("invalid probe response")
		}
		if o.Mode == "double" {
			if warm == nil && !info.Reused {
				warm = info.Conn
				continue
			}
			if warm != info.Conn || !info.Reused {
				if warm != nil && !rewarmed {
					warm = nil
					rewarmed = true
					continue
				}
				return 0, errors.New("unstable pair")
			}
			warm = nil
		} else if o.Mode == "keepAlive" {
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
