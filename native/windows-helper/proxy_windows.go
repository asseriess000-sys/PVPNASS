package main

import (
	"encoding/json"
	"errors"
	"fmt"
	"golang.org/x/sys/windows"
	"golang.org/x/sys/windows/registry"
	"os"
	"runtime"
	"unsafe"
)

// WinINet uses an aligned union (DWORD, pointer or FILETIME). The project ships x64.
type internetOption struct {
	Kind  uint32
	Value uintptr
}
type optionList struct {
	Size         uint32
	Connection   *uint16
	Count, Error uint32
	Options      *internetOption
}
type proxySettings struct {
	Flags          uint32
	Server, Bypass string
}
type proxyJournal struct{ Before, Applied proxySettings }

var wininet = windows.NewLazySystemDLL("wininet.dll")
var setOption = wininet.NewProc("InternetSetOptionW")
var queryOption = wininet.NewProc("InternetQueryOptionW")
var globalFree = windows.NewLazySystemDLL("kernel32.dll").NewProc("GlobalFree")

func readProxy() (proxySettings, error) {
	opts := []internetOption{{Kind: 10}, {Kind: 2}, {Kind: 3}}
	list := optionList{Count: 3, Options: &opts[0]}
	list.Size = uint32(unsafe.Sizeof(list))
	size := list.Size
	ok, _, err := queryOption.Call(0, 75, uintptr(unsafe.Pointer(&list)), uintptr(unsafe.Pointer(&size)))
	if ok == 0 {
		return proxySettings{}, err
	}
	value := func(opt *internetOption) string {
		ptr := *(**uint16)(unsafe.Pointer(&opt.Value))
		if ptr == nil {
			return ""
		}
		defer globalFree.Call(uintptr(unsafe.Pointer(ptr)))
		return windows.UTF16PtrToString(ptr)
	}
	return proxySettings{uint32(opts[0].Value), value(&opts[1]), value(&opts[2])}, nil
}
func writeProxy(p proxySettings) error {
	server, err := windows.UTF16PtrFromString(p.Server)
	if err != nil {
		return err
	}
	bypass, err := windows.UTF16PtrFromString(p.Bypass)
	if err != nil {
		return err
	}
	opts := []internetOption{{1, uintptr(p.Flags)}, {2, uintptr(unsafe.Pointer(server))}, {3, uintptr(unsafe.Pointer(bypass))}}
	list := optionList{Count: 3, Options: &opts[0]}
	list.Size = uint32(unsafe.Sizeof(list))
	ok, _, err := setOption.Call(0, 75, uintptr(unsafe.Pointer(&list)), uintptr(list.Size))
	runtime.KeepAlive(server)
	runtime.KeepAlive(bypass)
	runtime.KeepAlive(opts)
	if ok == 0 {
		return err
	}
	for _, flag := range []uintptr{39, 37} {
		if ok, _, err = setOption.Call(0, flag, 0, 0); ok == 0 {
			return err
		}
	}
	return nil
}

const journalKey = `Software\PVPNASS\ProxyRecovery`
const runKey = `Software\Microsoft\Windows\CurrentVersion\Run`
const recoveryName = "PVPNASSProxyRecovery"

// A changed server or flags indicate a new owner (another VPN or the user).
// Preserve a separately edited bypass list while removing our endpoint.
func restoreTarget(now proxySettings, j proxyJournal) (proxySettings, bool) {
	if now.Server != j.Applied.Server {
		return now, false
	}
	if now.Flags == j.Applied.Flags {
		now.Flags = j.Before.Flags
	}
	now.Server = j.Before.Server
	if now.Bypass == j.Applied.Bypass {
		now.Bypass = j.Before.Bypass
	}
	return now, true
}

func recoverProxy() error {
	k, err := registry.OpenKey(registry.CURRENT_USER, journalKey, registry.QUERY_VALUE|registry.SET_VALUE)
	if errors.Is(err, registry.ErrNotExist) {
		return nil
	}
	if err != nil {
		return err
	}
	defer k.Close()
	data, _, err := k.GetBinaryValue("State")
	if !errors.Is(err, registry.ErrNotExist) {
		if err != nil {
			return err
		}
		var journal proxyJournal
		if err = json.Unmarshal(data, &journal); err != nil {
			return err
		}
		current, err := readProxy()
		if err != nil {
			return err
		}
		if old, ok := restoreTarget(current, journal); ok {
			if err = writeProxy(old); err != nil {
				return err
			}
		}
		if err = k.DeleteValue("State"); err != nil {
			return err
		}
	}
	run, err := registry.OpenKey(registry.CURRENT_USER, runKey, registry.SET_VALUE)
	if errors.Is(err, registry.ErrNotExist) {
		return nil
	}
	if err != nil {
		return err
	}
	defer run.Close()
	err = run.DeleteValue(recoveryName)
	if errors.Is(err, registry.ErrNotExist) {
		return nil
	}
	return err
}
func ourProxy(port int) proxySettings {
	return proxySettings{3, fmt.Sprintf("127.0.0.1:%d", port), "<local>"}
}

func ownsProxy(current proxySettings, port int) bool {
	expected := ourProxy(port)
	return current.Server == expected.Server && current.Flags == expected.Flags
}

func installProxy(port int) error {
	before, err := readProxy()
	if err != nil {
		return err
	}
	applied := ourProxy(port)
	data, err := json.Marshal(proxyJournal{before, applied})
	if err != nil {
		return err
	}
	k, _, err := registry.CreateKey(registry.CURRENT_USER, journalKey, registry.QUERY_VALUE|registry.SET_VALUE)
	if err != nil {
		return err
	}
	defer k.Close()
	exe, err := os.Executable()
	if err != nil {
		return err
	}
	run, _, err := registry.CreateKey(registry.CURRENT_USER, runKey, registry.QUERY_VALUE|registry.SET_VALUE)
	if err != nil {
		return err
	}
	defer run.Close()
	if err = run.SetStringValue(recoveryName, `"`+exe+`" recover`); err != nil {
		return err
	}
	if err = k.SetBinaryValue("State", data); err != nil {
		return err
	}
	// Flush the rollback information before publishing the endpoint.
	for _, key := range []registry.Key{k, run} {
		if err := flushKey(key); err != nil {
			return err
		}
	}
	return writeProxy(applied)
}
func flushKey(key registry.Key) error {
	flush := windows.NewLazySystemDLL("advapi32.dll").NewProc("RegFlushKey")
	if code, _, _ := flush.Call(uintptr(key)); code != 0 {
		return windows.Errno(code)
	}
	return nil
}

// Keep the kernel object open for the entire lease, including rollback.
func proxyLease() (windows.Handle, error) {
	sid, err := windows.GetCurrentProcessToken().GetTokenUser()
	if err != nil {
		return 0, err
	}
	name, _ := windows.UTF16PtrFromString(`Global\PVPNASS.Proxy.` + sid.User.Sid.String())
	h, err := windows.CreateMutex(nil, false, name)
	if err != nil {
		if h != 0 {
			windows.CloseHandle(h)
		}
		return 0, err
	}
	return h, nil
}
