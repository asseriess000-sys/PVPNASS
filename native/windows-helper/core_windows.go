package main

import (
	"bytes"
	"context"
	"crypto/sha256"
	"encoding/binary"
	"encoding/hex"
	"encoding/json"
	"errors"
	"io"
	"os"
	"os/exec"
	"path/filepath"
	"strconv"
	"strings"
	"syscall"
	"time"
	"unsafe"

	"golang.org/x/sys/windows"
)

var exeHash, dllHash, geoIPHash, geositeHash string // injected from tools/xray-pin.json
type coreFiles struct {
	dir   string
	locks []*os.File
}

func openCore() (*coreFiles, error) {
	exe, err := os.Executable()
	if err != nil {
		return nil, err
	}
	c := &coreFiles{dir: filepath.Join(filepath.Dir(exe), "core")}
	for _, item := range [][2]string{
		{"xray.exe", exeHash}, {"wintun.dll", dllHash},
		{"geoip.dat", geoIPHash}, {"geosite.dat", geositeHash},
	} {
		path := filepath.Join(c.dir, item[0])
		ptr, err := windows.UTF16PtrFromString(path)
		if err != nil {
			c.close()
			return nil, err
		}
		h, err := windows.CreateFile(ptr, windows.GENERIC_READ, windows.FILE_SHARE_READ, nil, windows.OPEN_EXISTING, windows.FILE_ATTRIBUTE_NORMAL, 0)
		if err != nil {
			c.close()
			return nil, err
		}
		f := os.NewFile(uintptr(h), path)
		c.locks = append(c.locks, f)
		sum := sha256.New()
		_, err = io.Copy(sum, f)
		if err != nil || hex.EncodeToString(sum.Sum(nil)) != item[1] {
			c.close()
			return nil, errors.New("integrity")
		}
	}
	return c, nil
}
func (c *coreFiles) close() {
	for _, f := range c.locks {
		f.Close()
	}
}
func (c *coreFiles) command(ctx context.Context, args ...string) *exec.Cmd {
	cmd := exec.CommandContext(ctx, filepath.Join(c.dir, "xray.exe"), args...)
	cmd.Dir = c.dir
	cmd.Env = append(os.Environ(), "XRAY_LOCATION_ASSET="+c.dir)
	cmd.SysProcAttr = &syscall.SysProcAttr{HideWindow: true, CreationFlags: windows.CREATE_NEW_PROCESS_GROUP}
	return cmd
}

func ownChildren() (windows.Handle, error) {
	job, err := windows.CreateJobObject(nil, nil)
	if err != nil {
		return 0, err
	}
	var info windows.JOBOBJECT_EXTENDED_LIMIT_INFORMATION
	info.BasicLimitInformation.LimitFlags = windows.JOB_OBJECT_LIMIT_KILL_ON_JOB_CLOSE
	_, err = windows.SetInformationJobObject(job, windows.JobObjectExtendedLimitInformation, uintptr(unsafe.Pointer(&info)), uint32(unsafe.Sizeof(info)))
	if err == nil {
		err = windows.AssignProcessToJobObject(job, windows.CurrentProcess())
	}
	if err != nil {
		windows.CloseHandle(job)
		return 0, err
	}
	return job, nil
}

// Verify listener ownership without opening a connection to an unrelated process.
var tcpTable = windows.NewLazySystemDLL("iphlpapi.dll").NewProc("GetExtendedTcpTable")

func listeners(pid int) (map[int]bool, error) {
	var size uint32
	tcpTable.Call(0, uintptr(unsafe.Pointer(&size)), 0, windows.AF_INET, 3, 0)
	if size < 4 || size > 16<<20 {
		return nil, invalid
	}
	data := make([]byte, size)
	rc, _, _ := tcpTable.Call(uintptr(unsafe.Pointer(&data[0])), uintptr(unsafe.Pointer(&size)), 0, windows.AF_INET, 3, 0)
	if rc != 0 {
		return nil, syscall.Errno(rc)
	}
	ports := map[int]bool{}
	for i, n := 4, int(binary.LittleEndian.Uint32(data)); n > 0 && i+24 <= len(data); i, n = i+24, n-1 {
		if int(binary.LittleEndian.Uint32(data[i+20:])) == pid && bytes.Equal(data[i+4:i+8], []byte{127, 0, 0, 1}) {
			ports[int(binary.BigEndian.Uint16(data[i+8:]))] = true
		}
	}
	return ports, nil
}

type child struct {
	cmd  *exec.Cmd
	done chan struct{}
}

func ensureServiceConsole() {
	// Windows services and GUI children usually have no console. A shared
	// console lets Xray handle CTRL_BREAK and tear down its own Wintun/WFP
	// resources on stop. Only allocate it when starting an actual session.
	kernel := windows.NewLazySystemDLL("kernel32.dll")
	window, _, _ := kernel.NewProc("GetConsoleWindow").Call()
	if window == 0 {
		ok, _, _ := kernel.NewProc("AllocConsole").Call()
		if ok != 0 {
			window, _, _ = kernel.NewProc("GetConsoleWindow").Call()
			windows.NewLazySystemDLL("user32.dll").NewProc("ShowWindow").Call(window, windows.SW_HIDE)
		}
	}
}
func (c *coreFiles) launch(config []byte) (*child, error) {
	cmd := c.command(context.Background(), "run", "-format", "json", "-config", "stdin:")
	cmd.Stdin = bytes.NewReader(config)
	if err := cmd.Start(); err != nil {
		return nil, err
	}
	ch := &child{cmd, make(chan struct{})}
	go func() { _ = cmd.Wait(); close(ch.done) }()
	return ch, nil
}
func (ch *child) stop() {
	select {
	case <-ch.done:
		return
	default:
	}
	if windows.GenerateConsoleCtrlEvent(windows.CTRL_BREAK_EVENT, uint32(ch.cmd.Process.Pid)) == nil {
		select {
		case <-ch.done:
			return
		case <-time.After(6 * time.Second):
		}
	}
	_ = ch.cmd.Process.Kill()
	<-ch.done
}
func (ch *child) ready(ctx context.Context, p startParams, limit time.Duration) error {
	timeout := time.NewTimer(limit)
	defer timeout.Stop()
	tick := time.NewTicker(60 * time.Millisecond)
	defer tick.Stop()
	for {
		select {
		case <-ctx.Done():
			return ctx.Err()
		case <-ch.done:
			return errors.New("core exited")
		case <-timeout.C:
			return errors.New("core timeout")
		case <-tick.C:
			ports, _ := listeners(ch.cmd.Process.Pid)
			if ports[p.HTTP] && ports[p.Stats] {
				return nil
			}
		}
	}
}

type counters struct {
	Up   int64 `json:"up"`
	Down int64 `json:"down"`
}

func (c *coreFiles) stats(ctx context.Context, port int) (counters, error) {
	ctx, cancel := context.WithTimeout(ctx, 3*time.Second)
	defer cancel()
	cmd := c.command(ctx, "api", "statsquery", "--server="+endpoint(port), "-timeout", "2", "-pattern", "outbound>>>")
	out, err := cmd.Output()
	if err != nil {
		return counters{}, err
	}
	return parseCounters(out)
}
func parseCounters(data []byte) (counters, error) {
	var result struct {
		Stat []struct {
			Name  string
			Value json.RawMessage
		}
	}
	if err := json.Unmarshal(data, &result); err != nil {
		return counters{}, err
	}
	var sum counters
	for _, s := range result.Stat {
		parts := strings.Split(s.Name, ">>>")
		if len(parts) != 4 || parts[0] != "outbound" || parts[2] != "traffic" || parts[1] == "block" || parts[1] == "dns-out" {
			continue
		}
		n, err := strconv.ParseInt(strings.Trim(string(s.Value), "\""), 10, 64)
		if err != nil && len(s.Value) > 0 {
			return counters{}, err
		}
		switch parts[3] {
		case "uplink":
			sum.Up += n
		case "downlink":
			sum.Down += n
		}
	}
	return sum, nil
}
