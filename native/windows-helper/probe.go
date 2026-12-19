package main

import (
	"context"
	"net/http"
	"net/url"
	"online.pvpnass.client/windows-helper/probe"
	"time"
)

type probeOptions = probe.Options

func probeLatency(parent context.Context, p startParams, o probeOptions) (int, error) {
	if !o.Valid() {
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
	return probe.Measure(ctx, transport, o, time.Now)
}
