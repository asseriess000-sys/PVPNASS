package main

import (
	"encoding/json"
	"errors"
	"net"
	"net/netip"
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

// An empty/malformed list must never become Xray's implicit dual-stack
// default. This is the peer's allow-list, not a set of Windows routes.
func allowedPeerIPs(v any) bool {
	a, ok := v.([]any)
	return ok && len(a) > 0 && boundedList(128, cidr)(a)
}

// WireGuard's userspace resolver expects literal IP addresses. Reject
// interface scopes, special addresses and URLs at the service boundary too.
func wireguardDNS(v any) bool {
	a, ok := v.([]any)
	return ok && len(a) > 0 && boundedList(4, func(v any) bool {
		s, _ := v.(string)
		ip, err := netip.ParseAddr(s)
		return err == nil && ip.Zone() == "" && !ip.Is4In6() && ip.IsGlobalUnicast()
	})(a)
}

func hopInterval(v any) bool {
	n, ok := v.(float64)
	return ok && number(n) && n >= 5 && n <= 86400
}

// Xray's bandwidth field also accepts bare numbers as bits per second.
// The importer emits only whole megabits per second with an explicit unit.
var hyRate = regexp.MustCompile("^[1-9][0-9]{0,4} Mbps$|^100000 Mbps$")

func hyBandwidth(v any) bool {
	s, ok := v.(string)
	return ok && hyRate.MatchString(s)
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
	"remoteDNS":   wireguardDNS,
	"mtu":         number,
	"reserved":    each(number),
	"noKernelTun": func(v any) bool { return v == true },
	"peers": each(fields(map[string]check{
		"publicKey":    str,
		"preSharedKey": str,
		"endpoint":     peer,
		"keepAlive":    number,
		"allowedIPs":   allowedPeerIPs,
	})),
	"vnext":   each(server),
	"servers": each(server),
})
var quic = fields(map[string]check{
	"congestion":                  str,
	"brutalUp":                    hyBandwidth,
	"brutalDown":                  hyBandwidth,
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
var udpMask = fields(map[string]check{
	"type": one("salamander", "mkcp-legacy", "udphop"),
	"settings": fields(map[string]check{
		"password":    str,
		"header":      str,
		"value":       str,
		"mode":        one("intervalRemote"),
		"remotePorts": str,
		"interval":    hopInterval,
	}),
})

var masks = each(func(v any) bool {
	if !udpMask(v) {
		return false
	}
	m := v.(object)
	settings, _ := m["settings"].(object)
	return settings["interval"] == nil ||
		m["type"] == "udphop" && settings["mode"] == "intervalRemote" && settings["remotePorts"] != nil
})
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

// Keep this list in sync with WebSocketHeaders. The privileged helper must
// validate the entire map independently of the link parser. In particular,
// never allow credentials, forwarded addresses or protocol control fields.
var wsHeaderValue = regexp.MustCompile(`^[A-Za-z0-9 .,/;=()_*+\-]{1,256}$`)
var wsSettings = fields(map[string]check{
	"headers": fields(map[string]check{
		"Host":            host,
		"User-Agent":      validWSHeader,
		"Accept":          validWSHeader,
		"Accept-Language": validWSHeader,
		"Cache-Control":   validWSHeader,
		"Pragma":          validWSHeader,
	}),
	"path":            str,
	"host":            host,
	"heartbeatPeriod": number,
})

func validWSHeader(v any) bool {
	s, ok := v.(string)
	return ok && len(s) <= 256 && s == strings.TrimSpace(s) && wsHeaderValue.MatchString(s)
}

func validWSSettings(v any) bool {
	if !wsSettings(v) {
		return false
	}
	settings := v.(object)
	headers, _ := settings["headers"].(object)
	return settings["host"] == nil || headers["Host"] == nil
}

var stream = fields(map[string]check{
	"network":  one("raw", "tcp", "ws", "grpc", "httpupgrade", "xhttp", "kcp", "hysteria"),
	"security": one("none", "tls", "reality"),
	"sockopt": fields(map[string]check{
		"domainStrategy": one("UseIP", "UseIPv4v6", "UseIPv6v4"),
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
	"wsSettings": validWSSettings,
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
		settings := o["settings"].(object)
		if o["protocol"] == "wireguard" {
			settings["noKernelTun"] = true
		} else if settings["remoteDNS"] != nil {
			return nil, invalid
		} else if peers, ok := settings["peers"].([]any); ok {
			for _, entry := range peers {
				if entry.(object)["allowedIPs"] != nil {
					return nil, invalid
				}
			}
		}
	}
	// Only copy a boolean and a bounded whole number from application input.
	// Never pass inbounds or policy objects directly to a privileged process.
	routeOnly := true
	if ins, ok := c["inbounds"].([]any); ok && len(ins) == 1 {
		in, _ := ins[0].(object)
		if in["protocol"] == "tun" && in["tag"] == "tun-in" {
			sniff, _ := in["sniffing"].(object)
			if sniff["enabled"] == true && sniff["routeOnly"] == false {
				routeOnly = false
			}
		}
	}
	stats := object{"system": object{"statsOutboundUplink": true, "statsOutboundDownlink": true}}
	policy, _ := c["policy"].(object)
	levels, _ := policy["levels"].(object)
	base, _ := levels["0"].(object)
	if timeout, exists := base["connIdle"]; exists {
		n, ok := timeout.(float64)
		if !ok || n < 30 || n > 3600 || float64(int(n)) != n {
			return nil, invalid
		}
		stats["levels"] = object{"0": object{"connIdle": int(n)}}
	}
	// Host routes, listeners, logs and management services are owned by the service.
	tun := object{"tag": "tun-in", "protocol": "tun", "settings": object{
		"name": "pvpnass-tun", "desc": "PVPNASS", "mtu": 1500, "gateway": []string{"172.19.0.1/30", "fdfe:dcba:9876::1/126"}, "dns": []string{"172.19.0.2"}, "autoSystemRoutingTable": []string{"0.0.0.0/0", "::/0"}, "autoOutboundsInterface": "auto", "autoSystemWfpBlockLeak": []string{"dns", "misconfigtun"}},
		"sniffing": object{"enabled": true, "destOverride": []string{"http", "tls", "quic"}, "routeOnly": routeOnly}}
	http := object{"tag": "http-in", "listen": "127.0.0.1", "protocol": "http", "port": p.HTTP, "settings": object{"accounts": []object{{"user": p.User, "pass": p.Password}}}}
	result := object{"log": object{"loglevel": "none", "access": "none", "error": "none"}, "inbounds": []object{tun, http}, "dns": c["dns"], "routing": c["routing"],
		"outbounds": outs,
		"stats":     object{}, "policy": stats, "api": object{"tag": "api", "listen": endpoint(p.Stats), "services": []string{"StatsService"}}}
	for _, key := range []string{"observatory", "burstObservatory"} {
		if value, ok := c[key]; ok {
			result[key] = value
		}
	}
	return json.Marshal(result)
}
func endpoint(port int) string { return "127.0.0.1:" + strconv.Itoa(port) }
