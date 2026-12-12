package main

import (
	"context"
	"errors"
	"fmt"
	"io"
	"net"
	"os"
	"path/filepath"
	"strings"
	"time"

	winio "github.com/Microsoft/go-winio"
	"golang.org/x/sys/windows"
	"golang.org/x/sys/windows/svc"
	"golang.org/x/sys/windows/svc/mgr"
)

const serviceName = "PvpnassHelper"
const pipePath = `\\.\pipe\PVPNASS.Helper.v1`

// WinIO reads pipe attributes. FILE_GENERIC_WRITE would also grant the
// client permission to create another server instance of the same pipe.
const clientAccess = windows.FILE_GENERIC_READ | windows.FILE_WRITE_DATA

func activeUser() (string, error) {
	var t windows.Token
	if err := windows.WTSQueryUserToken(windows.WTSGetActiveConsoleSessionId(), &t); err != nil {
		return "", err
	}
	defer t.Close()
	u, err := t.GetTokenUser()
	if err != nil {
		return "", err
	}
	return u.User.Sid.String(), nil
}
func serveUser(ctx context.Context, sid string) error {
	listener, err := winio.ListenPipe(pipePath, &winio.PipeConfig{SecurityDescriptor: fmt.Sprintf("D:P(A;;GA;;;SY)(A;;0x%x;;;%s)", clientAccess, sid), InputBufferSize: 65536, OutputBufferSize: 65536})
	if err != nil {
		return err
	}
	defer listener.Close()
	scope, cancel := context.WithCancel(ctx)
	defer cancel()
	go func() { <-scope.Done(); listener.Close() }()
	// Only one session owns the adapter. Closing its pipe releases the lease.
	for {
		conn, err := listener.Accept()
		if err != nil {
			return err
		}
		done := make(chan struct{})
		go func(c net.Conn) {
			select {
			case <-scope.Done():
				c.Close()
			case <-done:
			}
		}(conn)
		serve(scope, conn, conn, true)
		close(done)
		conn.Close()
	}
}

type service struct{}

func startListener(sid string) (context.CancelFunc, chan struct{}) {
	ctx, cancel := context.WithCancel(context.Background())
	done := make(chan struct{})
	go func() { defer close(done); _ = serveUser(ctx, sid) }()
	return cancel, done
}

func (service) Execute(_ []string, requests <-chan svc.ChangeRequest, state chan<- svc.Status) (bool, uint32) {
	state <- svc.Status{State: svc.StartPending}
	job, err := ownChildren()
	if err != nil {
		return false, 1
	}
	_ = job
	if err := recoverAdapter(); err != nil {
		return false, 1
	}
	running := svc.Status{State: svc.Running, Accepts: svc.AcceptStop | svc.AcceptShutdown | svc.AcceptSessionChange}
	state <- running
	tick := time.NewTicker(time.Second)
	defer tick.Stop()
	var sid string
	var cancel context.CancelFunc
	var done chan struct{}
	stop := func() {
		if cancel != nil {
			cancel()
			<-done
			cancel = nil
			done = nil
			sid = ""
		}
	}
	defer stop()
	for {
		select {
		case <-tick.C:
			current, _ := activeUser()
			if current != sid {
				stop()
			}
			if current != "" && cancel == nil {
				sid = current
				cancel, done = startListener(sid)
			}
		case <-done:
			cancel()
			cancel = nil
			done = nil
			sid = ""
		case r := <-requests:
			switch r.Cmd {
			case svc.Stop, svc.Shutdown:
				state <- svc.Status{State: svc.StopPending, WaitHint: 12000}
				return false, 0
			case svc.Interrogate:
				state <- running
			case svc.SessionChange:
				if current, _ := activeUser(); current != sid {
					stop()
					done = nil
				}
			}
		}
	}
}
func remote() error {
	ctx, cancel := context.WithTimeout(context.Background(), 4*time.Second)
	defer cancel()
	conn, err := winio.DialPipeAccess(ctx, pipePath, clientAccess)
	if err != nil {
		return err
	}
	defer conn.Close()
	status, err := serviceStatus()
	if err != nil {
		return err
	}
	// Verify the pipe before forwarding any subscription credentials.
	fd, ok := conn.(interface{ Fd() uintptr })
	if !ok {
		return invalid
	}
	var pid uint32
	if windows.GetNamedPipeServerProcessId(windows.Handle(fd.Fd()), &pid) != nil || pid == 0 || pid != status.ProcessId || status.State != svc.Running {
		return invalid
	}
	done := make(chan struct{}, 2)
	go func() { _, _ = io.Copy(conn, os.Stdin); done <- struct{}{} }()
	go func() { _, _ = io.Copy(os.Stdout, conn); done <- struct{}{} }()
	<-done
	return nil
}
func serviceStatus() (svc.Status, error) {
	scm, err := windows.OpenSCManager(nil, nil, windows.SC_MANAGER_CONNECT)
	if err != nil {
		return svc.Status{}, err
	}
	defer windows.CloseServiceHandle(scm)
	name, _ := windows.UTF16PtrFromString(serviceName)
	h, err := windows.OpenService(scm, name, windows.SERVICE_QUERY_STATUS)
	if err != nil {
		return svc.Status{}, err
	}
	service := mgr.Service{Handle: h}
	defer service.Close()
	return service.Query()
}

func manage(action string) error {
	exe, err := os.Executable()
	if err != nil {
		return err
	}
	installRoot, err := windows.KnownFolderPath(windows.FOLDERID_ProgramFilesX64, 0)
	if err != nil || !strings.EqualFold(exe, filepath.Join(installRoot, "PVPNASS Helper", "pvpnass-helper.exe")) {
		return errors.New("service management requires installed helper")
	}
	m, err := mgr.Connect()
	if err != nil {
		return err
	}
	defer m.Disconnect()
	s, err := m.OpenService(serviceName)
	if errors.Is(err, windows.ERROR_SERVICE_DOES_NOT_EXIST) {
		if action != "register" {
			return nil
		}
		s, err = m.CreateService(serviceName, exe, mgr.Config{StartType: mgr.StartAutomatic, DisplayName: "PVPNASS TUN", Description: "PVPNASS Windows tunnel service"}, "service")
	}
	if err != nil {
		return err
	}
	defer s.Close()
	if action == "register" {
		config, err := s.Config()
		if err != nil {
			return err
		}
		config.BinaryPathName = fmt.Sprintf(`"%s" service`, filepath.Clean(exe))
		config.StartType = mgr.StartAutomatic
		if err = s.UpdateConfig(config); err != nil {
			return err
		}
		if err = s.SetRecoveryActions([]mgr.RecoveryAction{{Type: mgr.ServiceRestart, Delay: 3 * time.Second}, {Type: mgr.ServiceRestart, Delay: 10 * time.Second}}, 86400); err != nil {
			return err
		}
		err = s.Start()
		if errors.Is(err, windows.ERROR_SERVICE_ALREADY_RUNNING) {
			return nil
		}
		return err
	}
	st, err := s.Query()
	if err != nil {
		return err
	}
	if st.State != svc.Stopped {
		if st.State != svc.StopPending {
			if _, err = s.Control(svc.Stop); err != nil {
				return err
			}
		}
		limit := time.Now().Add(15 * time.Second)
		for st.State != svc.Stopped {
			if time.Now().After(limit) {
				return errors.New("stop timeout")
			}
			time.Sleep(150 * time.Millisecond)
			st, err = s.Query()
			if err != nil {
				return err
			}
		}
	}
	if action == "unregister" {
		return s.Delete()
	}
	return nil
}

func run() error {
	if len(os.Args) != 2 {
		return invalid
	}
	switch os.Args[1] {
	case "verify-files":
		files, err := openCore()
		if err != nil {
			return err
		}
		files.close()
		return nil
	case "available":
		st, err := serviceStatus()
		if errors.Is(err, windows.ERROR_SERVICE_DOES_NOT_EXIST) {
			os.Exit(2)
		}
		if err != nil {
			return err
		}
		if st.State != svc.Running {
			os.Exit(3)
		}
		return nil
	case "setup":
		return setup()
	case "service":
		return svc.Run(serviceName, service{})
	case "client":
		return remote()
	case "register", "prepare-update", "unregister":
		return manage(os.Args[1])
	case "recover":
		lease, err := proxyLease()
		if err != nil {
			return err
		}
		defer windows.CloseHandle(lease)
		return recoverProxy()
	case "user":
		job, err := ownChildren()
		if err != nil {
			return err
		}
		// Closing our own kill-on-close job terminates this broker too. Let the OS
		// release it after all deferred session cleanup has finished.
		_ = job
		serve(context.Background(), os.Stdin, os.Stdout, false)
		return nil
	}
	return invalid
}
func main() {
	if run() != nil {
		os.Exit(1)
	}
}
