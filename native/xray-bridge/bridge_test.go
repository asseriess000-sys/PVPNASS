package bridge

import "testing"

func TestOffline(t *testing.T) {
	if Version() != "26.11.9" {
		t.Fatal(Version())
	}
	if Test("bad") || !Test(`{"outbounds":[{"protocol":"freedom"}]}`) {
		t.Fatal("parser")
	}
	if QueryStats(true) != -1 || QueryStats(false) != -1 {
		t.Fatal("unexpected session")
	}
	if Stop() != nil {
		t.Fatal("stop without start")
	}
}
