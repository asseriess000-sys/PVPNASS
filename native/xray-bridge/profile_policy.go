package bridge

import (
	"encoding/json"
	"io"
	"regexp"
	"strconv"
	"strings"
)

var externalValue = regexp.MustCompile("(?i)(?:^|,)\\s*!*(?:env:|ext(?:-ip|-domain|-site)?:|file://)")
var sessionLength = regexp.MustCompile("^([1-9][0-9]{0,2})(?:-([1-9][0-9]{0,2}))?$")
var sessionTable = regexp.MustCompile("^[!-~]{1,256}$")

// Даже в снимках предыдущих версий нельзя передавать Xray заведомо
// огромную степень или диапазон при разборе XHTTP sessionIDLength.
func boundedLength(v any) bool {
	if n, ok := v.(float64); ok {
		return n >= 1 && n <= 256 && n == float64(int(n))
	}
	s, _ := v.(string)
	pair := sessionLength.FindStringSubmatch(s)
	if pair == nil {
		return false
	}
	lo, _ := strconv.Atoi(pair[1])
	hi := lo
	if pair[2] != "" {
		hi, _ = strconv.Atoi(pair[2])
	}
	return hi >= lo && hi <= 256
}

// Восстановление из зашифрованного снимка и замер в :probe проходят мимо
// генератора текущей версии Flutter. Проверяем JSON до core.LoadConfig:
// при разборе ядро уже может обратиться к окружению и файлам. Потоковый
// декодер видит также повторные ключи, которые Go склеил бы при Unmarshal.
func safeDocument(raw string) bool {
	if len(raw) == 0 || len(raw) > 10<<20 {
		return false
	}
	dec := json.NewDecoder(strings.NewReader(raw))
	head, err := dec.Token()
	if err != nil || head != json.Delim('{') || !safeContainer(dec, '{', "", 0) {
		return false
	}
	_, err = dec.Token()
	return err == io.EOF
}

func safeContainer(d *json.Decoder, kind json.Delim, parent string, depth int) bool {
	if depth > 64 {
		return false
	}
	var seen map[string]bool
	if kind == '{' {
		seen = make(map[string]bool)
	}
	for d.More() {
		key := parent
		if kind == '{' {
			token, err := d.Token()
			name, ok := token.(string)
			if err != nil || !ok || externalValue.MatchString(name) {
				return false
			}
			if depth == 0 {
				switch name {
				case "inbounds", "outbounds", "log", "dns", "routing", "observatory", "burstObservatory", "stats", "policy", "fakedns":
				default:
					return false
				}
			}
			key = strings.ReplaceAll(strings.ToLower(name), "ſ", "s")
			if seen[key] {
				return false
			}
			seen[key] = true
		}
		token, err := d.Token()
		if err != nil {
			return false
		}
		if token != nil {
			switch key {
			case "sessionidlength":
				if !boundedLength(token) {
					return false
				}
			case "sessionidtable":
				s, _ := token.(string)
				if !sessionTable.MatchString(s) {
					return false
				}
			case "script", "masterkeylog", "keyfile", "certificatefile", "interface":
				if token != "" {
					return false
				}
			case "webhook", "reverse", "plugin", "exec", "command", "masquerade":
				return false
			case "sendthrough":
				if token != "0.0.0.0" && token != "::" {
					return false
				}
			case "mark":
				if token != float64(0) {
					return false
				}
			case "tproxy":
				if token != "" && token != "off" {
					return false
				}
			case "customsockopt":
				if token != json.Delim('[') || d.More() {
					return false
				}
			case "allowinsecure", "usebrowserforwarding", "usesystemhosts":
				if token != false {
					return false
				}
			}
		}
		switch v := token.(type) {
		case json.Delim:
			if (v != '{' && v != '[') || !safeContainer(d, v, key, depth+1) {
				return false
			}
		case string:
			credential := (key == "password" || key == "pass" || key == "auth") &&
				(parent == "users" || parent == "accounts" || parent == "servers" || parent == "settings" || parent == "hysteriasettings")
			if !credential && externalValue.MatchString(v) {
				return false
			}
			if (key == "address" || key == "rewriteaddress") && (strings.HasPrefix(v, "/") || strings.HasPrefix(v, "@") || strings.Contains(v, "\\")) {
				return false
			}
		}
	}
	close, err := d.Token()
	return err == nil && (kind == '{' && close == json.Delim('}') || kind == '[' && close == json.Delim(']'))
}
