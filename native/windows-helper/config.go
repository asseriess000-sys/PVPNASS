package main

import (
	"encoding/json"
	"errors"
	"net"
	"net/url"
	"regexp"
	"strconv"
	"strings"
)

var invalid = errors.New("unsupported configuration")

type object = map[string]any
type check func(any) bool

func fields(spec map[string]check) check {
	return func(v any) bool {
		m, ok := v.(map[string]any)
		if !ok {
			return false
		}
		for k, x := range m {
			f := spec[k]
			if f == nil || !f(x) {
				return false
			}
		}
		return true
	}
}
func each(f check) check { return boundedList(256, f) }
func boundedList(limit int, f check) check {
	return func(v any) bool {
		a, ok := v.([]any)
		if !ok || len(a) > limit {
			return false
		}
		for _, x := range a {
			if !f(x) {
				return false
			}
		}
		return true
	}
}
func one(values ...string) check {
	return func(v any) bool {
		for _, s := range values {
			if v == s {
				return true
			}
		}
		return false
	}
}
func str(v any) bool {
	s, ok := v.(string)
	return ok && len(s) <= 8192 && !strings.ContainsAny(s, "\x00\r\n")
}
func number(v any) bool {
	n, ok := v.(float64)
	return ok && n >= 0 && n == float64(int(n)) && n <= 1<<30
}

// Xray uses -1 here to leave UDP traffic outside the TCP multiplexer.
func xudpConcurrency(v any) bool {
	n, ok := v.(float64)
	return ok && (n == -1 || number(v))
}
func boolean(v any) bool { _, ok := v.(bool); return ok }

var hostPattern = regexp.MustCompile(`^[a-zA-Z0-9][a-zA-Z0-9.-]{0,252}$`)

func host(v any) bool {
	s, ok := v.(string)
	return ok && (net.ParseIP(s) != nil || hostPattern.MatchString(s))
}
func dnsAddress(v any) bool {
	s, ok := v.(string)
	if !ok {
		return false
	}
	if net.ParseIP(s) != nil {
		return true
	}
	u, e := url.Parse(s)
	return e == nil && u.User == nil && host(u.Hostname()) && one("https", "tls", "tcp", "udp")(u.Scheme) && !strings.ContainsAny(s, `\`)
}
func port(v any) bool {
	n, ok := v.(float64)
	return ok && n >= 1 && n <= 65535 && float64(int(n)) == n
}
func peer(v any) bool {
	s, ok := v.(string)
	if !ok {
		return false
	}
	h, p, e := net.SplitHostPort(s)
	n, e2 := strconv.Atoi(p)
	return e == nil && e2 == nil && host(h) && n > 0 && n <= 65535
}
func cidr(v any) bool {
	s, ok := v.(string)
	if !ok {
		return false
	}
	_, _, e := net.ParseCIDR(s)
	return e == nil
}
func routeValue(v any) bool {
	s, ok := v.(string)
	if !ok {
		return false
	}
	if strings.HasPrefix(s, "regexp:") && str(s) {
		_, err := regexp.Compile(s[len("regexp:"):])
		return err == nil
	}
	return geoList.MatchString(s) || cidr(s) || host(s) || strings.HasPrefix(s, "domain:") && host(s[7:]) || strings.HasPrefix(s, "full:") && host(s[5:])
}

var geoList = regexp.MustCompile(`^(geosite|geoip):!?[a-zA-Z0-9_-]+(@[a-zA-Z0-9_-]+)?$`)
var tagName = regexp.MustCompile(`^[a-zA-Z0-9_.-]{1,128}$`)

func tag(v any) bool { s, ok := v.(string); return ok && tagName.MatchString(s) }

var credentials = fields(map[string]check{
	"id":         str,
	"encryption": str,
	"security":   str,
	"flow":       str,
	"password":   str,
	"user":       str,
	"pass":       str,
	"method":     str,
})
var server = fields(map[string]check{
	"address":  host,
	"port":     port,
	"users":    each(credentials),
	"password": str,
	"method":   str,
})
var outboundSettings = fields(map[string]check{
	"address":     func(v any) bool { return host(v) || each(cidr)(v) },
	"port":        port,
	"id":          str,
	"encryption":  str,
	"flow":        str,
	"security":    str,
	"user":        str,
	"pass":        str,
	"password":    str,
	"method":      str,
	"version":     number,
	"secretKey":   str,
	"mtu":         number,
	"reserved":    each(number),
	"noKernelTun": func(v any) bool { return v == true },
	"peers": each(fields(map[string]check{
		"publicKey":    str,
		"preSharedKey": str,
		"endpoint":     peer,
		"keepAlive":    number,
	})),
	"vnext":   each(server),
	"servers": each(server),
})
var quic = fields(map[string]check{
	"congestion":                  str,
	"bbrProfile":                  str,
	"debug":                       boolean,
	"disablePathMTUDiscovery":     boolean,
	"maxIdleTimeout":              number,
	"keepAlivePeriod":             number,
	"maxIncomingStreams":          number,
	"initStreamReceiveWindow":     number,
	"maxStreamReceiveWindow":      number,
	"initConnectionReceiveWindow": number,
	"maxConnectionReceiveWindow":  number,
})
var masks = each(fields(map[string]check{
	"type": one("salamander", "mkcp-legacy", "udphop"),
	"settings": fields(map[string]check{
		"password":    str,
		"header":      str,
		"value":       str,
		"mode":        one("intervalRemote"),
		"remotePorts": str,
	})}))
var domainStrategy = one("AsIs", "UseIP", "UseIPv4", "UseIPv6", "ForceIP", "ForceIPv4", "ForceIPv6")
var rangePattern = regexp.MustCompile(`^[0-9]{1,9}(-[0-9]{1,9})?$`)

func numericRange(v any) bool {
	s, ok := v.(string)
	return number(v) || ok && rangePattern.MatchString(s)
}

var xhttpExtra = fields(map[string]check{
	"headers":      fields(map[string]check{"Host": host}),
	"noGRPCHeader": boolean, "noSSEHeader": boolean, "xPaddingBytes": numericRange,
	"scMaxBufferedPosts": number, "scMaxEachPostBytes": numericRange, "scMinPostsIntervalMs": numericRange, "scStreamUpServerSecs": numericRange,
	"xmux": fields(map[string]check{
		"cMaxReuseTimes": numericRange, "maxConcurrency": numericRange, "maxConnections": numericRange,
		"hKeepAlivePeriod": number, "hMaxRequestTimes": numericRange, "hMaxReusableSecs": numericRange,
	}),
})
var stream = fields(map[string]check{
	"network":  one("raw", "tcp", "ws", "grpc", "httpupgrade", "xhttp", "kcp", "hysteria"),
	"security": one("none", "tls", "reality"),
	"sockopt": fields(map[string]check{
		"domainStrategy": one("UseIP"),
	}),
	"realitySettings": fields(map[string]check{
		"serverName":    host,
		"fingerprint":   str,
		"publicKey":     str,
		"password":      str,
		"shortId":       str,
		"spiderX":       str,
		"mldsa65Verify": str,
	}),
	"tlsSettings": fields(map[string]check{
		"enableSessionResumption": boolean,
		"serverName":              host,
		"alpn":                    each(str),
		"fingerprint":             str,
		"pinnedPeerCertSha256":    str,
		"verifyPeerCertByName":    str,
	}),
	"wsSettings": fields(map[string]check{
		"headers":         fields(map[string]check{"Host": host}),
		"path":            str,
		"host":            host,
		"heartbeatPeriod": number,
	}),
	"httpupgradeSettings": fields(map[string]check{
		"headers": fields(map[string]check{"Host": host}),
		"path":    str,
		"host":    host,
	}),
	"grpcSettings": fields(map[string]check{
		"serviceName": str,
		"authority":   str,
		"multiMode":   boolean,
	}),
	"xhttpSettings": fields(map[string]check{
		"path":          str,
		"host":          func(v any) bool { return v == "" || host(v) },
		"mode":          one("auto", "packet-up", "stream-up", "stream-one"),
		"extra":         xhttpExtra,
		"xPaddingBytes": str,
		"noGRPCHeader":  boolean,
	}),
	"tcpSettings": rawSettings,
	"rawSettings": rawSettings,
	"kcpSettings": fields(nil),
	"hysteriaSettings": fields(map[string]check{
		"version": number,
		"auth":    str,
	}),
	"finalmask": fields(map[string]check{
		"quicParams": quic,
		"tcp": each(fields(map[string]check{
			"type": one("fragment"), "settings": fields(map[string]check{"delay": numericRange, "length": numericRange, "packets": one("tlshello")}),
		})),
		"udp": masks,
	}),
})
var rawSettings = fields(map[string]check{
	"header": fields(map[string]check{
		"type": one("none", "http"),
		"request": fields(map[string]check{
			"path": each(str),
			"headers": fields(map[string]check{
				"Host": each(host),
			})}),
	}),
})
var outbound = fields(map[string]check{
	"tag":            tag,
	"protocol":       one("vless", "vmess", "trojan", "hysteria", "shadowsocks", "socks", "http", "wireguard"),
	"settings":       outboundSettings,
	"streamSettings": stream,
	"mux":            fields(map[string]check{"enabled": boolean, "concurrency": number, "xudpConcurrency": xudpConcurrency, "xudpProxyUDP443": one("reject", "allow", "skip")}),
})
var simpleExit = fields(map[string]check{
	"tag": tag, "protocol": one("blackhole", "dns"), "settings": fields(nil),
})
var loopbackExit = fields(map[string]check{
	"tag": tag, "protocol": one("loopback"), "settings": fields(map[string]check{"inboundTag": tag}),
})
var directExit = fields(map[string]check{
	"tag": tag, "protocol": one("freedom"), "settings": fields(map[string]check{"domainStrategy": domainStrategy}),
	"streamSettings": fields(map[string]check{"sockopt": fields(map[string]check{"domainStrategy": domainStrategy, "dialerProxy": tag})}),
})

func localOutbound(o object) bool {
	return simpleExit(o) || loopbackExit(o) || directExit(o)
}

var processName = regexp.MustCompile(`^[A-Za-z0-9_. -]{1,120}$`)
var routing = fields(map[string]check{
	"domainStrategy": one("AsIs", "IPIfNonMatch", "IPOnDemand"),
	"domainMatcher":  one("hybrid", "linear"),
	"balancers":      each(balancer),
	"rules": each(fields(map[string]check{
		"type":    one("field"),
		"ruleTag": tag, "balancerTag": tag,
		"inboundTag":  each(tag),
		"process":     each(func(v any) bool { s, ok := v.(string); return ok && processName.MatchString(s) }),
		"outboundTag": tag,
		"ip":          each(routeValue),
		"domain":      boundedList(4096, routeValue),
		"protocol":    each(one("http", "tls", "quic", "bittorrent")),
		"network":     one("udp", "tcp", "tcp,udp"),
		"port":        func(v any) bool { s, ok := v.(string); return port(v) || ok && portList.MatchString(s) },
	})),
})
var portList = regexp.MustCompile(`^[0-9]{1,5}(-[0-9]{1,5})?(,[0-9]{1,5}(-[0-9]{1,5})?)*$`)
var dnsServer = fields(map[string]check{
	"address":       dnsAddress,
	"queryStrategy": one("UseIP", "UseIPv4", "UseIPv6"),
	"timeoutMs":     number, "finalQuery": boolean,
	"port":         port,
	"domains":      boundedList(4096, routeValue),
	"tag":          tag,
	"skipFallback": boolean,
})
var dns = fields(map[string]check{
	"disableCache": boolean, "disableFallback": boolean, "disableFallbackIfMatch": boolean,
	"enableParallelQuery": boolean, "serveExpiredTTL": number, "serveStale": boolean, "useSystemHosts": boolean,
	"tag":           tag,
	"queryStrategy": one("UseIP", "UseIPv4", "UseIPv6"),
	"servers":       each(func(v any) bool { return dnsAddress(v) || dnsServer(v) }),
})

type startParams struct {
	Config      json.RawMessage `json:"config"`
	Stats       int             `json:"stats"`
	HTTP        int             `json:"http"`
	User        string          `json:"user"`
	Password    string          `json:"password"`
	SystemProxy bool            `json:"systemProxy"`
}

func validPorts(p startParams) bool {
	return p.Stats >= 1024 && p.Stats <= 65535 && p.HTTP >= 1024 && p.HTTP <= 65535 && p.Stats != p.HTTP
}

func tunConfig(p startParams) ([]byte, error) {
	var c object
	if !validPorts(p) || p.SystemProxy || len(p.User) < 1 || len(p.Password) < 16 || !str(p.User) || !str(p.Password) || json.Unmarshal(p.Config, &c) != nil {
		return nil, invalid
	}
	// Наблюдатели и балансировщики входят в политику провайдера.
	if hasLocalResource(c) {
		return nil, invalid
	}
	for key := range c {
		switch key {
		case "log", "api", "policy", "stats", "inbounds", "outbounds", "routing", "dns":
		case "observatory":
			if !observer(c[key]) {
				return nil, invalid
			}
		case "burstObservatory":
			if !burstObserver(c[key]) {
				return nil, invalid
			}
		default:
			return nil, invalid
		}
	}
	outs, ok := c["outbounds"].([]any)
	if !ok || len(outs) == 0 || len(outs) > 256 || !routing(c["routing"]) || !dns(c["dns"]) {
		return nil, invalid
	}
	for _, item := range outs {
		o, ok := item.(map[string]any)
		if !ok || o["protocol"] == nil {
			return nil, invalid
		}
		if localOutbound(o) {
			continue
		}
		if !outbound(o) || o["settings"] == nil {
			return nil, invalid
		}
		if o["protocol"] == "wireguard" {
			o["settings"].(map[string]any)["noKernelTun"] = true
		}
	}
	// Only validated outbounds, routing and DNS survive. Host routes, local
	// listeners, logs and management services are owned by the service.
	tun := object{"tag": "tun-in", "protocol": "tun", "settings": object{
		"name": "pvpnass-tun", "desc": "PVPNASS", "mtu": 1500, "gateway": []string{"172.19.0.1/30", "fdfe:dcba:9876::1/126"}, "dns": []string{"172.19.0.2"}, "autoSystemRoutingTable": []string{"0.0.0.0/0", "::/0"}, "autoOutboundsInterface": "auto", "autoSystemWfpBlockLeak": []string{"dns", "misconfigtun"}},
		"sniffing": object{"enabled": true, "destOverride": []string{"http", "tls", "quic"}, "routeOnly": true}}
	http := object{"tag": "http-in", "listen": "127.0.0.1", "protocol": "http", "port": p.HTTP, "settings": object{"accounts": []object{{"user": p.User, "pass": p.Password}}}}
	result := object{"log": object{"loglevel": "none", "access": "none", "error": "none"}, "inbounds": []object{tun, http}, "dns": c["dns"], "routing": c["routing"],
		"outbounds": outs,
		"stats":     object{}, "policy": object{"system": object{"statsOutboundUplink": true, "statsOutboundDownlink": true}}, "api": object{"tag": "api", "listen": endpoint(p.Stats), "services": []string{"StatsService"}}}
	for _, key := range []string{"observatory", "burstObservatory"} {
		if value, ok := c[key]; ok {
			result[key] = value
		}
	}
	return json.Marshal(result)
}
func endpoint(port int) string { return "127.0.0.1:" + strconv.Itoa(port) }
