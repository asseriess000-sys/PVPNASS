package main

import (
	"encoding/json"
	"reflect"
	"testing"
)

func TestTunMuxOnlyAllowsMinusOneForXUDP(t *testing.T) {
	c := fixture(t, "vmess-raw-mux")
	mux := c["outbounds"].([]any)[0].(object)["mux"].(object)
	data, err := tunConfig(params(t, c))
	if err != nil {
		t.Fatal(err)
	}
	var got object
	if err := json.Unmarshal(data, &got); err != nil {
		t.Fatal(err)
	}
	if mux["xudpConcurrency"] != float64(-1) || !reflect.DeepEqual(got["outbounds"].([]any)[0].(object)["mux"], mux) {
		t.Fatal("TCP mux settings not preserved")
	}
	for _, invalid := range []any{-2, -1.5, "-1", nil} {
		mux["xudpConcurrency"] = invalid
		if _, err := tunConfig(params(t, c)); err == nil {
			t.Fatalf("accepted invalid xudpConcurrency %v", invalid)
		}
	}
	mux["xudpConcurrency"] = -1
	mux["concurrency"] = -1
	if _, err := tunConfig(params(t, c)); err == nil {
		t.Fatal("negative TCP concurrency accepted")
	}
}
