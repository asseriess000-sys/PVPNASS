package bridge

import (
	"bytes"
	"context"
	"crypto/hkdf"
	"crypto/rand"
	"crypto/sha256"
	"encoding/base64"
	"encoding/hex"
	"encoding/json"
	"io"
	"net/http"
	"slices"
	"strings"
	"testing"

	"github.com/gtank/ristretto255"
	"golang.org/x/crypto/chacha20poly1305"
)

const sampleTVCode = "QWER2345"
const sampleTVLink = "https://example.org/sub/example?lang=ru&version=2"

// Опубликованная самопроверка https://docs.incy.cc/tv-relay/.
// Пример содержит O, допустимую только в самом контрольном векторе.
func TestTelevisionOfficialVector(t *testing.T) {
	sid := make([]byte, 16)
	for i := range sid {
		sid[i] = byte(i)
	}
	if got := hex.EncodeToString(tvGenerator("TESTCODE", sid).Bytes()); got != "def51453cb5cfdb7d78e667cf7575060841474e063f5e39ea28f14fd9340042f" {
		t.Fatal("INCY reference vector mismatch")
	}
}

func televisionFixture(t *testing.T) (string, []byte, *ristretto255.Scalar, []byte) {
	t.Helper()
	salt := make([]byte, 16)
	random := make([]byte, 64)
	rand.Read(salt)
	rand.Read(random)
	scalar, err := ristretto255.NewScalar().SetUniformBytes(random)
	if err != nil {
		t.Fatal(err)
	}
	public := ristretto255.NewIdentityElement().ScalarMult(scalar, tvGenerator(sampleTVCode, salt)).Bytes()
	enc := base64.RawURLEncoding.EncodeToString
	parameters, _ := json.Marshal(map[string]string{"sid": enc(salt), "ya": enc(public)})
	return string(parameters), salt, scalar, public
}

func TestTelevisionOpenAtReceiver(t *testing.T) {
	parameters, sid, receiver, ya := televisionFixture(t)
	if !ValidTelevision(sampleTVCode, parameters) {
		t.Fatal("valid response rejected")
	}
	payload := SealTelevision(sampleTVCode, parameters, sampleTVLink)
	if payload == "" || strings.Contains(payload, "example") || payload == SealTelevision(sampleTVCode, parameters, sampleTVLink) {
		t.Fatal("invalid outgoing envelope")
	}
	var fields map[string]string
	if json.Unmarshal([]byte(payload), &fields) != nil || len(fields) != 2 {
		t.Fatal("unexpected message")
	}
	public, err := base64.RawURLEncoding.DecodeString(fields["yb"])
	if err != nil {
		t.Fatal("bad yb")
	}
	peer, err := ristretto255.NewIdentityElement().SetCanonicalBytes(public)
	if err != nil {
		t.Fatal(err)
	}
	pair := [][]byte{ya, public}
	slices.SortFunc(pair, bytes.Compare)
	joined := ristretto255.NewIdentityElement().ScalarMult(receiver, peer).Bytes()
	key, err := hkdf.Key(sha256.New, bytes.Join([][]byte{joined, pair[0], pair[1]}, nil), sid, "CPace255-INCY-TVRELAY-v1", 32)
	if err != nil {
		t.Fatal(err)
	}
	aead, err := chacha20poly1305.New(key)
	if err != nil {
		t.Fatal(err)
	}
	ct, err := base64.RawURLEncoding.DecodeString(fields["ct"])
	if err != nil || len(ct) < 28 {
		t.Fatal("bad combined layout")
	}
	plain, err := aead.Open(nil, ct[:12], ct[12:], nil)
	if err != nil {
		t.Fatal("receiver cannot open")
	}
	var entry map[string]any
	if json.Unmarshal(plain, &entry) != nil || len(entry) != 4 || entry["url"] != sampleTVLink || entry["type"] != "subscription" || entry["v"] != float64(1) || entry["name"] != "PVPNASS" {
		t.Fatal("unexpected TV data")
	}
}

func TestTelevisionInvalidParameters(t *testing.T) {
	good, sid, _, ya := televisionFixture(t)
	for _, code := range []string{"", "TESTCODE", "12345678", "1234567", "QWER23450", "qwer2345", "ABCDEFG/", "QWER2345\n"} {
		if ValidTelevision(code, good) || SealTelevision(code, good, sampleTVLink) != "" || televisionHTTP(context.Background(), code, "") != nil {
			t.Fatal("unsafe code")
		}
	}
	enc := base64.RawURLEncoding.EncodeToString
	for _, p := range []string{"", "null", "{}", good + good, strings.Repeat(" ", 2049) + good,
		strings.Replace(good, enc(ya), enc(make([]byte, 32)), 1),
		strings.Replace(good, enc(ya), enc(bytes.Repeat([]byte{255}, 32)), 1),
		strings.Replace(good, enc(sid), enc(sid[:15]), 1),
		strings.Replace(good, enc(ya), enc(ya)+"=", 1),
		"{\"sid\":\"duplicate\"," + good[1:], "{\"debug\":\"field\"," + good[1:],
	} {
		if ValidTelevision(sampleTVCode, p) || SealTelevision(sampleTVCode, p, sampleTVLink) != "" {
			t.Fatal("bad parameters accepted")
		}
	}
	for _, link := range []string{"http://example.org/a", "https://guest@example.org", "https://localhost/a", "https://127.0.0.1/a", "https://192.168.1.1/a",
		"https://[::1]/a", sampleTVLink + "#second", sampleTVLink + "%0D", sampleTVLink + strings.Repeat("x", 8192), "vless://example.org", "https://example.org:0/s"} {
		if SealTelevision(sampleTVCode, good, link) != "" {
			t.Fatal("unsupported subscription")
		}
	}
}

func TestTelevisionOnlySealedPayloadToOneHost(t *testing.T) {
	parameters, _, _, _ := televisionFixture(t)
	payload := SealTelevision(sampleTVCode, parameters, sampleTVLink)
	ctx := context.Background()
	get := televisionHTTP(ctx, sampleTVCode, "")
	post := televisionHTTP(ctx, sampleTVCode, payload)
	if get == nil || post == nil || get.Method != http.MethodGet || post.Method != http.MethodPost ||
		get.URL.String() != "https://check.incytv.com/pair/"+sampleTVCode || post.URL.String() != get.URL.String()+"/send" ||
		get.Body != nil || post.GetBody != nil || post.Header.Get("Content-Type") != "application/json" {
		t.Fatal("wrong endpoint or replayable POST")
	}
	b, err := io.ReadAll(post.Body)
	if err != nil || string(b) != payload {
		t.Fatal("POST changed")
	}
	for _, body := range []string{"{}", parameters, sampleTVLink, payload + payload, strings.Repeat(" ", 65536) + payload, "{\"url\":\"extra\"," + payload[1:]} {
		if televisionHTTP(ctx, sampleTVCode, body) != nil {
			t.Fatal("not a sealed envelope")
		}
	}
	for _, content := range []string{"", payload} {
		if req := PrepareTelevision(sampleTVCode, content); req != nil {
			req.Cancel()
			t.Fatal("no session should be available")
		}
	}
}
