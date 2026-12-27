#!/usr/bin/env bash
set -euo pipefail
root=$PWD
mkdir -p "$root/app/android/app/libs"
cd native/xray-bridge
go mod verify
rev=$(jq -er .commit "$root/tools/xray-pin.json")
go list -m github.com/xtls/xray-core | grep -F "$rev"
go test -count=1 ./... | tee "$root/artifacts/bridge-tests.txt"
go vet ./...
export GOBIN="$RUNNER_TEMP/mobile"
mkdir -p "$GOBIN"
export PATH="$GOBIN:$PATH"
go install golang.org/x/mobile/cmd/gomobile golang.org/x/mobile/cmd/gobind
gomobile bind -target=android/arm64,android/arm,android/amd64 -androidapi 24 \
  -trimpath -ldflags '-checklinkname=0 -s -w -buildid= -extldflags=-Wl,-z,max-page-size=16384' \
  -o "$root/app/android/app/libs/bridge.aar" .
