package bridge

import (
	"crypto/sha256"
	"fmt"
	"os"
	"path/filepath"
	"strings"
	"testing"

	"google.golang.org/protobuf/encoding/protowire"
)

func TestGeoRelease(t *testing.T) {
	digest := strings.Repeat("a", 64)
	const tag = "20261225223848"
	const base = "https://github.com/XTLS/Xray-rules-dat/releases/"
	asset := func(name string) string {
		return fmt.Sprintf(`{"name":"%s","state":"uploaded","size":8000000,"digest":"sha256:%s","browser_download_url":"%sdownload/%s/%s"}`, name, digest, base, tag, name)
	}
	data := fmt.Sprintf(`{"id":123,"draft":false,"prerelease":false,"html_url":"%stag/%s","tag_name":"%s","assets":[%s,%s,%s]}`, base, tag, tag, asset("geosite.dat"), asset("geoip-lite.dat"), asset("other"))
	if got := ParseGeoRelease([]byte(data)); got != tag+"|8000000|"+digest+"|8000000|"+digest {
		t.Fatalf("valid pair rejected: %q", got)
	}
	for _, pair := range [][2]string{
		{"20261225", "20260231"}, {"XTLS/", "other/"}, {"false", "true"}, {"8000000", "0"},
		{"8000000", "25165825"}, {"8000000", "2.3"}, {"8000000", "\"8000000\""},
		{"sha256:", "md5:"}, {digest, "x" + digest[1:]}, {"uploaded", "pending"},
		{"geosite.dat", "../geosite.dat"}, {"geoip-lite.dat", "geoip-full.dat"},
		{`"draft":false`, `"draft":true,"draft":false`}, {`"prerelease":false`, `"ignored":null`},
		{asset("other"), asset("geosite.dat")}, {"/download/" + tag, "/download/20261226000000"},
	} {
		if ParseGeoRelease([]byte(strings.Replace(data, pair[0], pair[1], 1))) != "" {
			t.Errorf("accepted altered %s", pair[0])
		}
	}
	for _, bad := range []string{"", data + "{}", strings.Repeat(" ", 512<<10) + data, `{"draft":false}`} {
		if ParseGeoRelease([]byte(bad)) != "" {
			t.Error("accepted invalid release")
		}
	}
}

func TestGeoPair(t *testing.T) {
	field := func(n protowire.Number, b []byte) []byte {
		return protowire.AppendBytes(protowire.AppendTag(nil, n, protowire.BytesType), b)
	}
	entry := func(code string, record []byte) []byte {
		return field(1, append(field(1, []byte(code)), field(2, record)...))
	}
	ip := entry("PRIVATE", append(field(1, []byte{10, 0, 0, 0}), 0x10, 0x08))
	site := entry("EXAMPLE", append(field(2, []byte("example.invalid")), field(3, field(1, []byte("cn")))...))
	extra := entry("SECOND", field(2, []byte("second.invalid")))
	write := func(dir, name string, data []byte) {
		if err := os.WriteFile(filepath.Join(dir, name), data, 0600); err != nil {
			t.Fatal(err)
		}
	}
	base := t.TempDir()
	current := t.TempDir()
	write(base, "geoip.dat", ip)
	write(base, "geosite.dat", site)
	if VerifyGeoPair(base, current) == "ok" {
		t.Fatal("empty pair accepted")
	}
	write(current, "geoip.dat", ip)
	write(current, "geosite.dat", append(site, extra...))
	if v := VerifyGeoPair(base, current); v != "ok" {
		t.Fatal(v)
	}
	for _, bad := range [][]byte{nil, site[:len(site)-1], append(site, site...), {}, {10, 255, 255, 255, 255, 0},
		entry("EXAMPLE", []byte{8, 5}), entry("EXAMPLE", nil),
	} {
		write(current, "geosite.dat", bad)
		if VerifyGeoPair(base, current) != "invalid" {
			t.Error("accepted invalid GeoSite")
		}
	}
	for _, missing := range [][]byte{extra, entry("EXAMPLE", field(2, []byte("example.invalid")))} {
		write(current, "geosite.dat", missing)
		if VerifyGeoPair(base, current) != "incompatible" {
			t.Error("accepted missing code or attribute")
		}
	}
	write(current, "geosite.dat", site)
	for _, bad := range [][]byte{entry("PRIVATE", field(1, []byte{10})), entry("PRIVATE", append(field(1, []byte{10, 0, 0, 0}), 16, 33))} {
		write(current, "geoip.dat", bad)
		if VerifyGeoPair(base, current) != "invalid" {
			t.Error("accepted invalid address or prefix")
		}
	}
}

// Данные скачиваются только отдельно для сверки. Обычный тест не
// обращается к сети и не меняет каталог работающего Xray.
func TestGeoPublicPairOffline(t *testing.T) {
	base := os.Getenv("PVPNASS_TEST_GEO_DIRECTORY")
	current := os.Getenv("PVPNASS_TEST_GEO_UPDATE_DIRECTORY")
	if base == "" || current == "" {
		t.Skip("no public fixture selected")
	}
	raw, err := os.ReadFile(filepath.Join(current, "latest.json"))
	if err != nil {
		t.Fatal(err)
	}
	info := strings.Split(ParseGeoRelease(raw), "|")
	if len(info) != 5 {
		t.Fatal("invalid source")
	}
	for i, name := range []string{"geoip.dat", "geosite.dat"} {
		data, err := os.ReadFile(filepath.Join(current, name))
		if err != nil || fmt.Sprint(len(data)) != info[1+i*2] || fmt.Sprintf("%x", sha256.Sum256(data)) != info[2+i*2] {
			t.Fatal(name)
		}
	}
	if result := VerifyGeoPair(base, current); result != "ok" {
		t.Fatalf("public pair: %s", result)
	}
}
