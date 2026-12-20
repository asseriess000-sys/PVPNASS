package bridge

import (
	"strings"
	"testing"

	"github.com/xtls/xray-core/app/proxyman"
	"github.com/xtls/xray-core/common/serial"
	"google.golang.org/protobuf/proto"
)

func TestWebSocketStreamsAreIndependentWithoutChangingProvider(t *testing.T) {
	const mux = `"mux":{"enabled":true,"concurrency":8,"xudpConcurrency":16,"xudpProxyUDP443":"reject"}`
	raw := strings.Replace(sampleProfile, `"streamSettings":{"security":"tls"`, mux+`,"streamSettings":{"network":"ws","wsSettings":{"path":"/test"},"security":"tls"`, 1)
	profile := Prepare(raw)
	if profile == nil {
		t.Fatal("test profile rejected")
	}
	c := profile.copyConfig()
	if tags := isolateWebSocketTCP(c); len(tags) != 1 || tags[0] != "exit-1" || len(isolateWebSocketTCP(c)) != 0 {
		t.Fatal("wrong number of changed outbounds")
	}
	msg, err := c.Outbound[0].SenderSettings.GetInstance()
	if err != nil {
		t.Fatal(err)
	}
	sender := msg.(*proxyman.SenderConfig)
	settings := sender.GetMultiplexSettings()
	if settings.Concurrency != -1 || !settings.Enabled || settings.XudpConcurrency != 16 || settings.XudpProxyUDP443 != "reject" {
		t.Fatal("UDP or TCP settings")
	}
	settings.Concurrency = 8
	c.Outbound[0].SenderSettings = serial.ToTypedMessage(sender)
	if !proto.Equal(c, profile.config) || !proto.Equal(profile.config, parseFixture(t, raw)) {
		t.Fatal("other fields or persisted profile changed")
	}
	for _, unchanged := range []string{
		sampleProfile,
		strings.Replace(raw, `"enabled":true`, `"enabled":false`, 1),
		strings.Replace(raw, `"concurrency":8`, `"concurrency":-1`, 1),
		strings.Replace(raw, `"xudpConcurrency":16`, `"xudpConcurrency":0`, 1),
		strings.Replace(raw, `"network":"ws"`, `"network":"tcp"`, 1),
		strings.NewReplacer("\"security\":\"tls\"", "\"security\":\"none\"", "192.0.2.1\"", "192.168.0.1\"").Replace(raw),
	} {
		other := parseFixture(t, unchanged)
		if len(isolateWebSocketTCP(other)) != 0 || !proto.Equal(other, parseFixture(t, unchanged)) {
			t.Fatal("unrelated config changed")
		}
	}
}
