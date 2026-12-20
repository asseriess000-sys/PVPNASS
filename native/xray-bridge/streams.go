package bridge

import (
	"github.com/xtls/xray-core/app/proxyman"
	"github.com/xtls/xray-core/common/serial"
	"github.com/xtls/xray-core/core"
	"github.com/xtls/xray-core/transport/internet/tls"
)

// У Xray 26.11.9 Mux передаёт ответ синхронно в writer соответствующего
// потока. Когда приложение перестаёт читать видео и окно TUN заполняется,
// блокируется общий reader, в том числе для совсем новых TCP-соединений.
// В этой версии даже concurrency=8 становится 128 при создании обработчика.
//
// Разделяем TCP только в рабочей копии VLESS/WS/TLS с отдельным XUDP.
// Отрицательный concurrency выключает TCP Mux. Сам mux.enabled, XUDP,
// политика UDP/443, DNS и все параметры транспорта остаются как в JSON.
func isolateWebSocketTCP(c *core.Config) []string {
	var reusable []string
	for _, out := range c.Outbound {
		if out.GetProxySettings().GetType() != "xray.proxy.vless.outbound.Config" ||
			out.GetSenderSettings().GetType() != serial.GetMessageType(&proxyman.SenderConfig{}) {
			continue
		}
		message, err := out.SenderSettings.GetInstance()
		if err != nil {
			continue
		}
		sender := message.(*proxyman.SenderConfig)
		stream, mux := sender.GetStreamSettings(), sender.GetMultiplexSettings()
		if stream.GetProtocolName() != "websocket" || stream.GetSecurityType() != serial.GetMessageType(&tls.Config{}) ||
			!mux.GetEnabled() || mux.Concurrency < 0 || mux.XudpConcurrency <= 0 {
			continue
		}
		mux.Concurrency = -1
		out.SenderSettings = serial.ToTypedMessage(sender)
		// Если профиль сам запрашивает преобразование назначения,
		// оставляем его целиком внутри штатного Dispatch.
		if out.Tag != "" && !sender.TargetStrategy.HasStrategy() {
			reusable = append(reusable, out.Tag)
		}
	}
	return reusable
}
