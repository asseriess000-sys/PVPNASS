package bridge

import (
	"strings"
	"testing"
)

// Только проверка JSON. Никаких файлов профиля, запуска DNS или экземпляра
// ядра. При перегруженном поле Go объединил бы два объекта в один.
func TestSessionDocumentBeforeCoreLoader(t *testing.T) {
	const log = `{"loglevel":"none","error":"none","access":"none"}`
	for _, extra := range []string{
		`"dns":{"hosts":{"pass":"env:ADDRESS"}}`,
		"\"routing\":{\"rules\":[{\"ip\":\"geoip:private,!!ext-ip:other.dat:en\"}]}",
		"\"dns\":{\"hosts\":{\"!ext-site:other.dat:en\":\"192.0.2.1\"}}",
		`"dns":{"useSystemHosts":true}`,
		`"dns":{"servers":[{"address":"env:HOME"}]}`,
		`"api":{"listen":"127.0.0.1:8080"}`,
		`"METRICS":{"listen":"127.0.0.1:8080"}`,
		`"reverse":{}`, `"env":{}`, `"geodata":{}`,
		`"log":` + log + `,"log":` + log,
		`"dns":{"sCrIPT":"fixture.lua"}`,
		`"dns":{"script":"fixture.lua"},"dns":{}`,
		`"routing":{"rules":[{"webhook":{"url":"https://demo.invalid"}}]}`,
		`"routing":{"rules":[{"domain":"domain:example.invalid,ext:other.dat:en"}]}`,
		`"routing":{"balancers":[{}],"Balancers":[]}`,
		`"routing":{"extension":` + strings.Repeat("[", 70) + "0" + strings.Repeat("]", 70) + "}",
		`"inbounds":[{"settings": {"script":"fixture.lua"}}]`,
	} {
		raw := "{" + extra + `,"outbounds":[{"protocol":"freedom"}]}`
		if safeDocument(raw) {
			t.Fatal("unsafe section")
		}
	}
	for _, option := range []string{
		`"hysteriaSettings":{"masquerade":{"type":"file","dir":"outside"}}`,
		`"sockopt":{"sendThrough":"192.0.2.7"}`,
		`"xhttpSettings":{"sessionIDLength":"6-2000000000"}`,
		`"xhttpSettings":{"extra":{"sessionIDLength":2000000000}}`,
		`"splithttpSettings":{"extra":{"sessionIDTable":"a b"}}`,
		`"xhttpSettings":{"downloadSettings":{"xhttpSettings":{"sessionIDLength":"18-9"}}}`,
		`"xhttpSettings":{"downloadSettings":{"xhttpSettings":{"sessionIDLength":12.5}}}`,
		`"tlsSettings":{"maſterKeyLog":"file"}`,
		`"tlsSettings":{"certificateFile":"file"}`,
		`"sockopt":{"interface":"eth0"}`,
		`"sockopt":{"mark":10}`,
		`"sockopt":{"customSockopt":[{}]}`,
		`"xhttpSettings":{"downloadSettings":{"tlsSettings":{"keyFile":"file"}}}`,
		`"finalmask":{"udp":[{"type":"noise","settings":{"script":"noise.lua"}}]}`,
	} {
		if safeDocument(`{"outbounds":[{"protocol":"freedom","streamSettings":{` + option + "}}]}") {
			t.Fatal("unsafe transport")
		}
	}
	for _, raw := range []string{sampleProfile,
		`{"outbounds":[{"protocol":"trojan","settings":{"password":"env:literal"}}]}`,
		`{"outbounds":[{"protocol":"freedom"}]}`,
		`{"log":` + log + `,"outbounds":[{"protocol":"freedom","streamSettings":{"tlsSettings":{"masterKeyLog":"","allowInsecure":false}}}]}`,
	} {
		if !safeDocument(raw) {
			t.Fatal("valid document rejected")
		}
	}
}

func TestProbeWithoutInputsStillRejectsExtraListeners(t *testing.T) {
	for _, k := range []string{"api", "metrics", "reverse", "env"} {
		raw := `{"` + k + `":{},"outbounds":[{"protocol":"freedom"}]}`
		if Prepare(raw) != nil {
			t.Fatal("invalid probe accepted")
		}
	}
}
