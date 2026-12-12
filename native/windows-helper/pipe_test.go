package main

import (
	"bufio"
	"context"
	"fmt"
	"io"
	"os"
	"testing"
	"time"

	winio "github.com/Microsoft/go-winio"
	"golang.org/x/sys/windows"
)

func TestLocalPipeHandshake(t *testing.T) {
	if clientAccess&windows.FILE_APPEND_DATA != 0 {
		t.Fatal("client could create pipe instances")
	}
	// Unique test-only pipe. No installed service, network or core is involved.
	name := fmt.Sprintf(`\\.\pipe\PVPNASS.Test.%d.%d`, os.Getpid(), time.Now().UnixNano())
	sid, err := windows.GetCurrentProcessToken().GetTokenUser()
	if err != nil {
		t.Fatal(err)
	}
	listener, err := winio.ListenPipe(name, &winio.PipeConfig{SecurityDescriptor: "D:P(A;;GA;;;" + sid.User.Sid.String() + ")"})
	if err != nil {
		t.Fatal(err)
	}
	defer listener.Close()
	ctx, cancel := context.WithTimeout(context.Background(), 3*time.Second)
	defer cancel()
	done := make(chan struct{})
	go func() {
		defer close(done)
		c, e := listener.Accept()
		if e != nil {
			return
		}
		defer c.Close()
		serve(ctx, c, c, true)
	}()
	client, err := winio.DialPipeAccess(ctx, name, clientAccess)
	if err != nil {
		t.Fatal(err)
	}
	defer client.Close()
	_ = client.SetDeadline(time.Now().Add(2 * time.Second))
	var pid uint32
	fd := client.(interface{ Fd() uintptr }).Fd()
	if err = windows.GetNamedPipeServerProcessId(windows.Handle(fd), &pid); err != nil || int(pid) != os.Getpid() {
		t.Fatal("server identity", err)
	}
	_, err = io.WriteString(client, `{"jsonrpc":"2.0","id":1,"method":"status"}`+"\n")
	if err != nil {
		t.Fatal(err)
	}
	reply, err := bufio.NewReader(client).ReadString('\n')
	if err != nil || reply != `{"id":1,"jsonrpc":"2.0","result":"stopped"}`+"\n" {
		t.Fatal("status", err)
	}
	client.Close()
	select {
	case <-done:
	case <-ctx.Done():
		t.Fatal("server did not release session")
	}
}
