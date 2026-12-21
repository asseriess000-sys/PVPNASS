package main

import (
	"bufio"
	"context"
	"encoding/json"
	"errors"
	"io"
	"net"
	"sort"
	"strings"
	"time"

	"golang.org/x/sys/windows"
)

const protocolVersion = 4

type request struct {
	JSONRPC string `json:"jsonrpc"`
	ID      int    `json:"id"`
	Method  string `json:"method"`
	Params  struct {
		startParams
		probeOptions
	} `json:"params"`
}
type session struct {
	privileged      bool
	files           *coreFiles
	process         *child
	p               startParams
	config          []byte
	phase           string
	lease           windows.Handle
	adapterReserved bool
	retries         int
	network         networkMonitor
}

func (s *session) stop() error {
	var err error
	if s.lease != 0 {
		err = recoverProxy()
		windows.CloseHandle(s.lease)
		s.lease = 0
	}
	err = errors.Join(err, s.stopCore())
	if s.files != nil {
		s.files.close()
		s.files = nil
	}
	s.config = nil
	s.p = startParams{}
	s.phase = "stopped"
	return err
}
func (s *session) stopCore() error {
	if s.process != nil {
		s.process.stop()
		s.process = nil
	}
	if s.adapterReserved {
		if err := recoverAdapter(); err != nil {
			return err
		}
		s.adapterReserved = false
	}
	return nil
}
func networkSignature() string {
	interfaces, err := net.Interfaces()
	if err != nil {
		return ""
	}
	var parts []string
	seen := map[string]bool{}
	for _, i := range interfaces {
		if i.Flags&net.FlagUp == 0 || i.Flags&net.FlagLoopback != 0 || strings.EqualFold(i.Name, "pvpnass-tun") {
			continue
		}
		addrs, err := i.Addrs()
		if err != nil {
			return ""
		}
		for _, a := range addrs {
			// Временные IPv6-адреса в одной подсети не означают смену сети.
			ip, subnet, err := net.ParseCIDR(a.String())
			if err != nil || !ip.IsGlobalUnicast() {
				continue
			}
			key := i.Name + "=" + subnet.String()
			if !seen[key] {
				parts = append(parts, key)
				seen[key] = true
			}
		}
	}
	sort.Strings(parts)
	return strings.Join(parts, ";")
}
func (s *session) launch(ctx context.Context) error {
	// Xray opens an existing adapter by name. Never adopt another session's
	// adapter, even when it happens to have our configured name.
	if s.privileged {
		if err := recoverAdapter(); err != nil {
			return err
		}
		interfaces, err := net.Interfaces()
		if err != nil {
			return err
		}
		for _, iface := range interfaces {
			if strings.EqualFold(iface.Name, "pvpnass-tun") {
				return errors.New("adapter already in use")
			}
		}
		if err := reserveAdapter(); err != nil {
			return err
		}
		s.adapterReserved = true
	}
	ch, err := s.files.launch(s.config)
	if err != nil {
		return err
	}
	s.process = ch
	limit := 8 * time.Second
	if s.privileged {
		limit = 24 * time.Second
	}
	if err = ch.ready(ctx, s.p, limit); err != nil {
		return err
	}
	if s.lease != 0 {
		// При перезапуске порт тот же. Сохраняем исходную запись отката
		// и не перезаписываем выбор пользователя или другого VPN.
		if s.phase == "running" {
			current, readErr := readProxy()
			if readErr != nil || !ownsProxy(current, s.p.HTTP) {
				return errors.New("proxy ownership changed")
			}
		} else if err = installProxy(s.p.HTTP); err != nil {
			return err
		}
	}
	s.phase = "running"
	if s.privileged {
		s.network = networkMonitor{current: networkSignature(), last: time.Now()}
	}
	return nil
}
func (s *session) start(ctx context.Context, p startParams) error {
	if s.files != nil || !validPorts(p) {
		return invalid
	}
	var err error
	config := []byte(p.Config)
	if !s.privileged && windows.GetCurrentProcessToken().IsElevated() {
		return errors.New("user session requires standard privileges")
	}
	if s.privileged {
		config, err = tunConfig(p)
		if err != nil {
			return err
		}
		ensureServiceConsole()
	} else {
		config, err = userConfig(p.Config)
		if err != nil {
			return err
		}
	}
	if len(config) == 0 {
		return invalid
	}
	s.files, err = openCore()
	if err != nil {
		return err
	}
	if p.SystemProxy {
		s.lease, err = proxyLease()
		if err == nil {
			err = recoverProxy()
		}
	}
	s.config = config
	p.Config = nil
	s.p = p
	s.retries = 0
	if err == nil {
		err = s.launch(ctx)
	}
	if err != nil {
		_ = s.stop()
		s.phase = "failed"
	}
	return err
}
func (s *session) restart(ctx context.Context, crash bool) {
	if s.stopCore() != nil {
		_ = s.stop()
		s.phase = "failed"
		return
	}
	if !crash {
		s.retries = 0
	}
	for s.retries < 3 {
		s.retries++
		select {
		case <-ctx.Done():
			_ = s.stop()
			return
		case <-time.After(time.Duration(s.retries) * 300 * time.Millisecond):
		}
		if s.launch(ctx) == nil {
			return
		}
		if s.stopCore() != nil {
			break
		}
	}
	_ = s.stop()
	s.phase = "failed"
}

func serve(parent context.Context, in io.Reader, out io.Writer, privileged bool) {
	ctx, cancel := context.WithCancel(parent)
	defer cancel()
	requests := make(chan request)
	go func() {
		defer cancel()
		sc := bufio.NewScanner(in)
		sc.Buffer(make([]byte, 4096), 1<<20)
		for sc.Scan() {
			var r request
			if json.Unmarshal(sc.Bytes(), &r) != nil {
				return
			}
			select {
			case requests <- r:
			case <-ctx.Done():
				return
			}
		}
	}()
	s := session{privileged: privileged, phase: "stopped"}
	defer s.stop()
	enc := json.NewEncoder(out)
	tick := time.NewTicker(2 * time.Second)
	defer tick.Stop()
	for {
		var died <-chan struct{}
		if s.process != nil {
			died = s.process.done
		}
		select {
		case <-ctx.Done():
			return
		case <-died:
			s.restart(ctx, true)
		case <-tick.C:
			if s.process != nil {
				if s.lease != 0 {
					current, err := readProxy()
					if err == nil && !ownsProxy(current, s.p.HTTP) {
						_ = s.stop()
						s.phase = "failed"
						continue
					}
				}
				// Для прокси новые сокеты следуют маршрутам ОС. При смене сети
				// перестраивать маршруты нужно только службе TUN.
				if s.privileged && s.network.changed(networkSignature(), time.Now()) {
					s.restart(ctx, false)
				}
			}
		case r := <-requests:
			var result any
			var err error
			if r.JSONRPC != "2.0" {
				err = invalid
			} else {
				switch r.Method {
				case "version":
					result = object{"protocol": protocolVersion, "core": exeHash, "profileOptions": 1}
				case "start":
					err = s.start(ctx, r.Params.startParams)
					result = s.phase
				case "probe":
					if s.privileged || s.process == nil || s.p.SystemProxy || s.p.User == "" || s.p.Password == "" {
						err = invalid
					} else {
						result, err = probeLatency(ctx, s.p, r.Params.probeOptions)
					}
				case "stop":
					err = s.stop()
					result = s.phase
				case "status":
					result = s.phase
				case "stats":
					if s.process == nil {
						err = errors.New("inactive")
					} else {
						result, err = s.files.stats(ctx, s.p.Stats)
					}
				default:
					err = invalid
				}
			}
			response := object{"jsonrpc": "2.0", "id": r.ID}
			if err != nil {
				code := -32000
				if errors.Is(err, invalid) {
					code = -32602
				}
				response["error"] = object{"code": code, "message": "Request failed"}
			} else {
				response["result"] = result
			}
			if enc.Encode(response) != nil {
				return
			}
		}
	}
}

// Не рвём работающий туннель из-за единичного события DHCP или сбоя чтения.
type networkMonitor struct {
	current, candidate string
	count              int
	last               time.Time
	resume             bool
}

func (m *networkMonitor) changed(next string, now time.Time) bool {
	if !m.last.IsZero() && now.Unix()-m.last.Unix() > 12 {
		m.resume = true
	}
	m.last = now
	if next == "" || (next == m.current && !m.resume) {
		m.candidate = ""
		m.count = 0
		return false
	}
	if next != m.candidate {
		m.candidate = next
		m.count = 0
	}
	m.count++
	if m.count < 3 {
		return false
	}
	m.current = next
	m.resume = false
	m.count = 0
	return true
}
