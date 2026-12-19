package main

import (
	"testing"
	"time"
)

func TestStableNetworkChange(t *testing.T) {
	now := time.Unix(100, 0)
	m := networkMonitor{current: "wifi", last: now}
	for i, s := range []string{"", "lan", "lan", "wifi", "lan", "", "lan", "lan", "lan", "lan", "lan"} {
		now = now.Add(2 * time.Second)
		if m.changed(s, now) != (i == 8) {
			t.Fatalf("tick %d", i)
		}
	}
	now = now.Add(time.Minute)
	for i := range 4 {
		if m.changed("lan", now.Add(time.Duration(i)*time.Second)) != (i == 2) {
			t.Fatalf("resume %d", i)
		}
	}
}
