package main

import (
	"golang.org/x/sys/windows"
	"os"
	"path/filepath"
	"unsafe"
)

// Wait for the installer so that Settings can recheck service availability
// after UAC cancellation, installation and upgrades alike.
func setup() error {
	exe, err := os.Executable()
	if err != nil {
		return err
	}
	file, err := windows.UTF16PtrFromString(filepath.Join(filepath.Dir(exe), "pvpnass-tun-setup.exe"))
	if err != nil {
		return err
	}
	verb, _ := windows.UTF16PtrFromString("runas")
	info := struct {
		Size, Mask                        uint32
		Window                            uintptr
		Verb, File, Args, Directory       *uint16
		Show                              int32
		Instance, IDList, Class, ClassKey uintptr
		HotKey                            uint32
		Icon                              uintptr
		Process                           windows.Handle
	}{Mask: 0x40 | 0x100, Verb: verb, File: file, Show: windows.SW_SHOWNORMAL}
	info.Size = uint32(unsafe.Sizeof(info))
	call := windows.NewLazySystemDLL("shell32.dll").NewProc("ShellExecuteExW")
	ok, _, err := call.Call(uintptr(unsafe.Pointer(&info)))
	if ok == 0 {
		return err
	}
	defer windows.CloseHandle(info.Process)
	if _, err = windows.WaitForSingleObject(info.Process, windows.INFINITE); err != nil {
		return err
	}
	var code uint32
	if err = windows.GetExitCodeProcess(info.Process, &code); err != nil {
		return err
	}
	if code != 0 {
		return invalid
	}
	return nil
}
