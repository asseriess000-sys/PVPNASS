package bridge

import (
	"bufio"
	"bytes"
	"encoding/binary"
	"encoding/json"
	"fmt"
	"io"
	"os"
	"path/filepath"
	"regexp"
	"strings"
	"time"
	"unicode/utf8"

	"github.com/xtls/xray-core/common/geodata"
	"google.golang.org/protobuf/encoding/protowire"
	"google.golang.org/protobuf/proto"
)

const geoMaxSize = 24 << 20
const geoReleaseBase = "https://github.com/XTLS/Xray-rules-dat/releases/"

var geoDigest = regexp.MustCompile("^sha256:[0-9a-f]{64}$")
var geoCode = regexp.MustCompile("^[A-Za-z0-9_!@.-]{1,96}$")

// encoding/json иначе объединяет повторные ключи и не различает регистр
// имён при распаковке в структуру. Не принимаем двусмысленные метаданные.
func geoUnique(d *json.Decoder, depth int) bool {
	if depth > 16 {
		return false
	}
	value, err := d.Token()
	if err != nil {
		return false
	}
	kind, container := value.(json.Delim)
	if !container {
		return true
	}
	if kind != '{' && kind != '[' {
		return false
	}
	seen := make(map[string]bool)
	for d.More() {
		if kind == '{' {
			key, err := d.Token()
			name, ok := key.(string)
			if !ok || err != nil {
				return false
			}
			name = strings.ToLower(name)
			if seen[name] {
				return false
			}
			seen[name] = true
		}
		if !geoUnique(d, depth+1) {
			return false
		}
	}
	_, err = d.Token()
	return err == nil
}

// ParseGeoRelease возвращает только версию, размеры и контрольные суммы.
// Никакие URL, описания и имена файлов из ответа в приложение не проходят.
func ParseGeoRelease(raw []byte) string {
	if len(raw) == 0 || len(raw) > 512<<10 || !utf8.Valid(raw) || !json.Valid(raw) ||
		!geoUnique(json.NewDecoder(bytes.NewReader(raw)), 0) {
		return ""
	}
	var release struct {
		Draft   *bool  `json:"draft"`
		Preview *bool  `json:"prerelease"`
		Tag     string `json:"tag_name"`
		Link    string `json:"html_url"`
		Assets  []struct {
			Name   string `json:"name"`
			State  string `json:"state"`
			Size   int64  `json:"size"`
			Digest string `json:"digest"`
			Link   string `json:"browser_download_url"`
		} `json:"assets"`
	}
	if json.Unmarshal(raw, &release) != nil || release.Draft == nil || *release.Draft ||
		release.Preview == nil || *release.Preview || len(release.Assets) > 256 {
		return ""
	}
	tag := release.Tag
	// Встроенная версия ядра вышла 09.11.2026. Старые и произвольные
	// теги не даём использовать даже при первом ручном обновлении.
	if _, err := time.Parse("20060102150405", tag); err != nil || len(tag) != 14 ||
		tag < "20261109000000" || release.Link != geoReleaseBase+"tag/"+tag {
		return ""
	}
	result := tag
	for _, want := range []string{"geoip-lite.dat", "geosite.dat"} {
		found := false
		for _, asset := range release.Assets {
			if asset.Name != want {
				continue
			}
			if found || asset.State != "uploaded" || asset.Size <= 0 || asset.Size > geoMaxSize ||
				asset.Link != geoReleaseBase+"download/"+tag+"/"+want || !geoDigest.MatchString(asset.Digest) {
				return ""
			}
			found = true
			result += fmt.Sprintf("|%d|%s", asset.Size, strings.TrimPrefix(asset.Digest, "sha256:"))
		}
		if !found {
			return ""
		}
	}
	return result
}

// VerifyGeoPair сверяет временную пару с комплектом APK. Не меняет
// переменные процесса и не загружает конфигурацию, DNS или ядро Xray.
func VerifyGeoPair(bundled, staged string) string {
	for _, name := range []string{"geoip.dat", "geosite.dat"} {
		before := geoIndex(filepath.Join(bundled, name), name == "geosite.dat")
		after := geoIndex(filepath.Join(staged, name), name == "geosite.dat")
		if len(before) == 0 || len(after) == 0 {
			return "invalid"
		}
		for tag := range before {
			if !after[tag] {
				return "incompatible"
			}
		}
	}
	return "ok"
}

// Читаем по одной категории. Полная распаковка GeoSiteList в память
// создаёт сотни тысяч объектов одновременно с работающей службой VPN.
func geoIndex(path string, site bool) map[string]bool {
	info, err := os.Lstat(path)
	if err != nil || !info.Mode().IsRegular() || info.Size() <= 0 || info.Size() > geoMaxSize {
		return nil
	}
	f, err := os.Open(path)
	if err != nil {
		return nil
	}
	defer f.Close()
	input := bufio.NewReaderSize(io.LimitReader(f, info.Size()), 64<<10)
	index := make(map[string]bool)
	var row []byte
	for {
		key, err := input.ReadByte()
		if err == io.EOF {
			return index
		}
		if err != nil || key != 0x0a {
			return nil
		}
		size, err := binary.ReadUvarint(input)
		if err != nil || size == 0 || size > uint64(info.Size()) {
			return nil
		}
		if int(size) > cap(row) {
			row = make([]byte, size)
		}
		row = row[:size]
		if _, err = io.ReadFull(input, row); err != nil || !geoCategory(row, index, site) || len(index) > 32768 {
			return nil
		}
	}
}

func geoCategory(row []byte, index map[string]bool, site bool) bool {
	// Загрузчик закреплённого Xray ищет код первым полем записи.
	if len(row) < 3 || row[0] != 0x0a || row[1] >= 128 {
		return false
	}
	code, n := protowire.ConsumeBytes(row[1:])
	if n < 0 || !geoCode.Match(code) {
		return false
	}
	key := string(code)
	if index[key] {
		return false
	}
	index[key] = true
	row = row[1+n:]
	records := 0
	decode := proto.UnmarshalOptions{RecursionLimit: 16}
	var ip geodata.CIDR
	var domain geodata.Domain
	for len(row) > 0 {
		// GeoIP.reverse_match по умолчанию отсутствует или выключен.
		// Изменять смысл уже сохранённых правил обновлением нельзя.
		if !site && row[0] == 0x18 && len(row) >= 2 && row[1] == 0 {
			row = row[2:]
			continue
		}
		if row[0] != 0x12 {
			return false
		}
		record, n := protowire.ConsumeBytes(row[1:])
		if n < 0 || len(record) == 0 || len(record) > 64<<10 {
			return false
		}
		row = row[1+n:]
		records++
		if !site {
			if decode.Unmarshal(record, &ip) != nil || len(ip.Ip) != 4 && len(ip.Ip) != 16 ||
				ip.Prefix > uint32(8*len(ip.Ip)) {
				return false
			}
			continue
		}
		if decode.Unmarshal(record, &domain) != nil || domain.Type < 0 || domain.Type > 3 ||
			domain.Value == "" || strings.IndexByte(domain.Value, 0) >= 0 {
			return false
		}
		if domain.Type == geodata.Domain_Regex {
			if _, err := regexp.Compile(domain.Value); err != nil {
				return false
			}
		}
		for _, label := range domain.Attribute {
			if !geoCode.MatchString(label.Key) {
				return false
			}
			index[key+"@"+label.Key] = true
		}
	}
	return records > 0
}
