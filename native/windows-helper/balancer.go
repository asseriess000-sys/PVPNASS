package main

import (
	"net/url"
	"strings"
	"time"
)

// Служба принимает только известные параметры автоматического выбора.
// Адреса наблюдателей — веб-адреса без встроенного логина и пароля.
func webTarget(v any) bool {
	s, ok := v.(string)
	if !ok || !str(s) || strings.Contains(s, `\`) {
		return false
	}
	u, err := url.Parse(s)
	return err == nil && u.User == nil && host(u.Hostname()) && one("https", "http")(u.Scheme)
}

func duration(v any) bool {
	s, ok := v.(string)
	if !ok {
		return false
	}
	d, err := time.ParseDuration(s)
	return err == nil && d > 0 && d <= 24*time.Hour
}

func interval(v any) bool {
	if !duration(v) {
		return false
	}
	d, _ := time.ParseDuration(v.(string))
	return d >= time.Second
}

func positiveSample(v any) bool {
	return number(v) && v.(float64) > 0 && v.(float64) <= 32
}

var selector = each(tag)
var observer = fields(map[string]check{
	"subjectSelector": selector, "probeUrl": webTarget, "probeURL": webTarget,
	"probeInterval": interval, "enableConcurrency": boolean,
})
var burstObserver = fields(map[string]check{
	"subjectSelector": selector,
	"pingConfig": fields(map[string]check{
		"destination": webTarget, "connectivity": func(v any) bool { return v == "" || webTarget(v) },
		"interval": interval, "timeout": duration, "sampling": positiveSample, "httpMethod": one("GET", "HEAD"),
	}),
})
var balancer = fields(map[string]check{
	"tag": tag, "selector": selector, "fallbackTag": tag,
	"strategy": fields(map[string]check{
		"type": one("leastLoad", "leastPing", "random", "roundRobin"),
		"settings": fields(map[string]check{
			"maxRTT": duration, "baselines": each(duration), "expected": number,
			"tolerance": func(v any) bool { n, ok := v.(float64); return ok && n >= 0 && n <= 1 },
			"costs": each(fields(map[string]check{
				"match": str, "regexp": boolean, "value": func(v any) bool { n, ok := v.(float64); return ok && n >= 0 && n <= 1e6 },
			})),
		}),
	}),
})
