package bridge

import (
	"bytes"
	"context"
	"crypto/hkdf"
	"crypto/rand"
	"crypto/sha256"
	"crypto/sha512"
	"encoding/base64"
	"encoding/json"
	"net/http"
	"regexp"
	"strings"
	"time"
	"unicode/utf8"

	"github.com/gtank/ristretto255"
	"golang.org/x/crypto/chacha20poly1305"
)

// Отправитель официального формата INCY TV v1. Протокол и контрольный
// вектор: https://docs.incy.cc/tv-relay/ . Параметры, ссылка и ключи
// живут только в рамках операции. HTTP не получает исходный профиль.
const tvDomain = "CPace255-INCY-TVRELAY-v1"
const tvEndpoint = "https://check.incytv.com/pair/"

var tvCode = regexp.MustCompile("^[A-HJ-NP-Z2-9]{8}$")

// Реле принимает только пару строк. Не пропускаем неизвестные и повторные
// имена, в том числе два разных написания одной строки JSON.
func tvFields(raw, first, second string, limit int) ([]byte, []byte) {
	if len(raw) == 0 || len(raw) > limit || !utf8.ValidString(raw) || !json.Valid([]byte(raw)) {
		return nil, nil
	}
	dec := json.NewDecoder(strings.NewReader(raw))
	if delim, err := dec.Token(); err != nil || delim != json.Delim('{') {
		return nil, nil
	}
	fields := make(map[string][]byte, 2)
	for dec.More() {
		key, err := dec.Token()
		name, ok := key.(string)
		if !ok || err != nil || (name != first && name != second) || fields[name] != nil {
			return nil, nil
		}
		var value string
		if dec.Decode(&value) != nil || value == "" {
			return nil, nil
		}
		content, err := base64.RawURLEncoding.Strict().DecodeString(value)
		if err != nil || base64.RawURLEncoding.EncodeToString(content) != value {
			return nil, nil
		}
		fields[name] = content
	}
	if len(fields) != 2 {
		return nil, nil
	}
	return fields[first], fields[second]
}

func tvPoint(data []byte) *ristretto255.Element {
	if len(data) != 32 {
		return nil
	}
	point, err := ristretto255.NewIdentityElement().SetCanonicalBytes(data)
	if err != nil || point.Equal(ristretto255.NewIdentityElement()) == 1 {
		return nil
	}
	return point
}

func tvReceiver(code, parameters string) ([]byte, *ristretto255.Element) {
	if !tvCode.MatchString(code) {
		return nil, nil
	}
	sid, ya := tvFields(parameters, "sid", "ya", 2048)
	if len(sid) != 16 {
		return nil, nil
	}
	return sid, tvPoint(ya)
}

// ValidTelevision проверяет ответ ТВ до чтения адреса из хранилища.
func ValidTelevision(code, parameters string) bool {
	_, peer := tvReceiver(code, parameters)
	return peer != nil
}

func tvGenerator(code string, sid []byte) *ristretto255.Element {
	digest := sha512.New()
	digest.Write([]byte(tvDomain))
	digest.Write([]byte(code))
	digest.Write(sid)
	point, err := ristretto255.NewIdentityElement().SetUniformBytes(digest.Sum(nil))
	if err != nil || point.Equal(ristretto255.NewIdentityElement()) == 1 {
		return nil
	}
	return point
}

// SealTelevision не открывает соединений. Содержимое для конкретного ТВ
// создаётся заново ровно после подтверждения отправки пользователем.
func SealTelevision(code, parameters, link string) string {
	sid, peer := tvReceiver(code, parameters)
	if peer == nil || len(link) > 8192 || !utf8.ValidString(link) || !strings.HasPrefix(link, "https://") {
		return ""
	}
	// Те же ограничения на публичные HTTPS-адреса, что у загрузчика подписок.
	if _, err := subscriptionHTTP(context.Background(), link, "{\"user-agent\":\"PVPNASS\"}"); err != nil {
		return ""
	}
	g := tvGenerator(code, sid)
	if g == nil {
		return ""
	}
	var entropy [64]byte
	rand.Read(entropy[:])
	secret, err := ristretto255.NewScalar().SetUniformBytes(entropy[:])
	clear(entropy[:])
	if err != nil || secret.Equal(ristretto255.NewScalar()) == 1 {
		return ""
	}
	defer secret.Zero()
	sender := ristretto255.NewIdentityElement().ScalarMult(secret, g)
	if sender.Equal(peer) == 1 {
		return ""
	}
	shared := ristretto255.NewIdentityElement().ScalarMult(secret, peer)
	left, right := peer.Bytes(), sender.Bytes()
	if bytes.Compare(left, right) > 0 {
		left, right = right, left
	}
	material := make([]byte, 0, 96)
	material = append(material, shared.Bytes()...)
	shared.Zero()
	material = append(material, left...)
	material = append(material, right...)
	key, err := hkdf.Key(sha256.New, material, sid, tvDomain, chacha20poly1305.KeySize)
	clear(material)
	if err != nil {
		return ""
	}
	cipher, err := chacha20poly1305.New(key)
	clear(key)
	if err != nil {
		return ""
	}
	// Не переносим название провайдера, полный JSON, HWID или записи
	// журнала. Поле name фиксированное для совместимости с получателем.
	raw, err := json.Marshal(map[string]any{"v": 1, "type": "subscription", "url": link, "name": "PVPNASS"})
	if err != nil {
		return ""
	}
	nonce := make([]byte, cipher.NonceSize())
	rand.Read(nonce)
	combined := cipher.Seal(nonce, nonce, raw, nil)
	clear(raw)
	encode := base64.RawURLEncoding.EncodeToString
	out, err := json.Marshal(map[string]string{"yb": encode(sender.Bytes()), "ct": encode(combined)})
	if err != nil || len(out) > 64<<10 {
		return ""
	}
	return string(out)
}

// Два фиксированных пути, без общего HTTP-клиента и перенаправлений.
// Запрещаем повторяемое тело даже при повторном использовании транспорта.
func televisionHTTP(ctx context.Context, code, payload string) *http.Request {
	if !tvCode.MatchString(code) {
		return nil
	}
	address := tvEndpoint + code
	var req *http.Request
	var err error
	if payload == "" {
		req, err = http.NewRequestWithContext(ctx, http.MethodGet, address, nil)
	} else {
		public, ciphertext := tvFields(payload, "yb", "ct", 64<<10)
		if tvPoint(public) == nil || len(ciphertext) <= chacha20poly1305.NonceSize+chacha20poly1305.Overhead {
			return nil
		}
		// В транспорт передаём только каноническую оболочку, без лишних полей.
		encode := base64.RawURLEncoding.EncodeToString
		expected, _ := json.Marshal(map[string]string{"yb": encode(public), "ct": encode(ciphertext)})
		if payload != string(expected) {
			return nil
		}
		req, err = http.NewRequestWithContext(ctx, http.MethodPost, address+"/send", strings.NewReader(payload))
	}
	if err != nil {
		return nil
	}
	req.GetBody = nil
	if payload != "" {
		req.Header.Set("Content-Type", "application/json")
	}
	req.Header.Set("Accept", "application/json")
	req.Header.Set("Cache-Control", "no-store")
	req.Header.Set("Accept-Encoding", "identity")
	req.Header.Set("User-Agent", "PVPNASS")
	return req
}

// PrepareTelevision не имеет пути в системную сеть в обход профиля.
// Привязка к экземпляру Xray, лимиты и отмена общие с загрузкой обновлений.
func PrepareTelevision(code, payload string) *UpdateRequest {
	ctx, cancel := context.WithTimeout(context.Background(), 20*time.Second)
	req := televisionHTTP(ctx, code, payload)
	if req == nil {
		cancel()
		return nil
	}
	return bindTransfer(req, cancel)
}
