package main

import (
	"crypto/md5"
	"encoding/binary"
	"errors"
	"strings"
	"unsafe"

	"golang.org/x/sys/windows"
	"golang.org/x/sys/windows/registry"
)

const tunName = "pvpnass-tun"
const tunJournal = `SOFTWARE\PVPNASS\Helper`

// Xray 26.11.9 derives NetCfgInstanceId from the literal adapter name.
// MD5 here reproduces its device identifier, not an integrity check.
func adapterID() string {
	sum := md5.Sum([]byte(tunName))
	guid := windows.GUID{Data1: binary.LittleEndian.Uint32(sum[:4]), Data2: binary.LittleEndian.Uint16(sum[4:6]), Data3: binary.LittleEndian.Uint16(sum[6:8])}
	copy(guid.Data4[:], sum[8:])
	return guid.String()
}
func ownedDevice(id string, hardware []string) bool {
	if !strings.EqualFold(id, adapterID()) {
		return false
	}
	for _, h := range hardware {
		if strings.EqualFold(h, "Wintun") {
			return true
		}
	}
	return false
}
func checkDevice(remove bool) error {
	class, err := windows.GUIDFromString("{4d36e972-e325-11ce-bfc1-08002be10318}")
	if err != nil {
		return err
	}
	set, err := windows.SetupDiGetClassDevsEx(&class, "", 0, windows.DIGCF_PRESENT, 0, "")
	if err != nil {
		return err
	}
	defer set.Close()
	for i := 0; ; i++ {
		device, err := set.EnumDeviceInfo(i)
		if errors.Is(err, windows.ERROR_NO_MORE_ITEMS) {
			return nil
		}
		if err != nil {
			return err
		}
		h, err := set.OpenDevRegKey(device, windows.DICS_FLAG_GLOBAL, 0, windows.DIREG_DRV, registry.QUERY_VALUE)
		if err != nil {
			continue
		}
		key := registry.Key(h)
		id, _, err := key.GetStringValue("NetCfgInstanceId")
		key.Close()
		if err != nil || !strings.EqualFold(id, adapterID()) {
			continue
		}
		if !remove {
			return errors.New("reserved adapter exists")
		}
		prop, err := set.DeviceRegistryProperty(device, windows.SPDRP_HARDWAREID)
		if err != nil {
			return err
		}
		hardware, _ := prop.([]string)
		if !ownedDevice(id, hardware) {
			return errors.New("adapter ownership mismatch")
		}
		p := windows.RemoveDeviceParams{ClassInstallHeader: *windows.MakeClassInstallHeader(windows.DIF_REMOVE), Scope: windows.DI_REMOVEDEVICE_GLOBAL}
		if err = set.SetClassInstallParams(device, &p.ClassInstallHeader, uint32(unsafe.Sizeof(p))); err != nil {
			return err
		}
		return set.CallClassInstaller(windows.DIF_REMOVE, device)
	}
}
func reserveAdapter() error {
	if err := checkDevice(false); err != nil {
		return err
	}
	k, _, err := registry.CreateKey(registry.LOCAL_MACHINE, tunJournal, registry.QUERY_VALUE|registry.SET_VALUE)
	if err != nil {
		return err
	}
	defer k.Close()
	if err = k.SetStringValue("Adapter", adapterID()); err != nil {
		return err
	}
	return flushKey(k)
}
func recoverAdapter() error {
	k, err := registry.OpenKey(registry.LOCAL_MACHINE, tunJournal, registry.QUERY_VALUE|registry.SET_VALUE)
	if errors.Is(err, registry.ErrNotExist) {
		return nil
	}
	if err != nil {
		return err
	}
	defer k.Close()
	id, _, err := k.GetStringValue("Adapter")
	if errors.Is(err, registry.ErrNotExist) {
		return nil
	}
	if err != nil {
		return err
	}
	if !strings.EqualFold(id, adapterID()) {
		return invalid
	}
	if err = checkDevice(true); err != nil {
		return err
	}
	return k.DeleteValue("Adapter")
}
