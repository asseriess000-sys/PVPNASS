package bridge

import (
	"net"
	"os"
	"path/filepath"
	"runtime"
	"testing"

	"github.com/xtls/xray-core/common/geodata"
	"google.golang.org/protobuf/proto"
)

// Два каталога с одинаковыми именами и тегами, но разными доменами и IP.
// Только локальная загрузка таблиц, без core.New, открытия сокетов и TUN.
func TestGeoDirectorySwitch(t *testing.T) {
	const key = "XRAY_LOCATION_ASSET"
	const code = "PVPNASSTEST"
	t.Setenv(key, "")
	fixture := func(address byte, domain string) string {
		dir := t.TempDir()
		write := func(name string, value proto.Message) {
			b, err := proto.Marshal(value)
			if err != nil {
				t.Fatal(err)
			}
			if err = os.WriteFile(filepath.Join(dir, name), b, 0600); err != nil {
				t.Fatal(err)
			}
		}
		write("geoip.dat", &geodata.GeoIPList{Entry: []*geodata.GeoIP{{
			Code: code, Cidr: []*geodata.CIDR{{Ip: []byte{192, 0, 2, address}, Prefix: 32}},
		}}})
		write("geosite.dat", &geodata.GeoSiteList{Entry: []*geodata.GeoSite{{
			Code: code, Domain: []*geodata.Domain{{Type: geodata.Domain_Full, Value: domain}},
		}}})
		return dir
	}

	old := fixture(11, "first.invalid")
	next := fixture(22, "second.invalid")
	var keep []any
	check := func(path string, ip, other byte, domain, excluded string) {
		t.Helper()
		if err := SetAssets(path); err != nil {
			t.Fatal(err)
		}
		ips, err := geodata.ParseIPRules([]string{"geoip:" + code})
		if err != nil {
			t.Fatal(err)
		}
		matchIP, err := geodata.IPReg.BuildIPMatcher(ips)
		if err != nil {
			t.Fatal(err)
		}
		sites, err := geodata.ParseDomainRules([]string{"geosite:" + code}, geodata.Domain_Full)
		if err != nil {
			t.Fatal(err)
		}
		matchDomain, err := geodata.DomainReg.BuildDomainMatcher(sites)
		if err != nil {
			t.Fatal(err)
		}
		if !matchIP.Match(net.IPv4(192, 0, 2, ip)) || matchIP.Match(net.IPv4(192, 0, 2, other)) {
			t.Errorf("wrong IP match after selecting %s", domain)
		}
		if !matchDomain.MatchAny(domain) || matchDomain.MatchAny(excluded) {
			t.Errorf("wrong domain match after selecting %s", domain)
		}
		keep = append(keep, matchIP, matchDomain)
	}
	check(old, 11, 22, "first.invalid", "second.invalid")
	check(next, 22, 11, "second.invalid", "first.invalid")
	check(old, 11, 22, "first.invalid", "second.invalid")
	broken := fixture(33, "ignored.invalid")
	// Проверка возврата GeoIP после того, как загрузка GeoSite уже не смогла
	// найти тег. Сам файл существует, его контроль формата здесь не участвует.
	other, err := proto.Marshal(&geodata.GeoSiteList{Entry: []*geodata.GeoSite{{
		Code: "OTHER", Domain: []*geodata.Domain{{Type: geodata.Domain_Full, Value: "other.invalid"}},
	}}})
	if err != nil {
		t.Fatal(err)
	}
	if err := os.WriteFile(filepath.Join(broken, "geosite.dat"), other, 0600); err != nil {
		t.Fatal(err)
	}
	if SetAssets(broken) == nil || os.Getenv(key) != old {
		t.Error("failed switch changed active directory")
	}
	check(old, 11, 33, "first.invalid", "ignored.invalid")
	runtime.KeepAlive(keep)
}
