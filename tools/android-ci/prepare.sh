#!/usr/bin/env bash
set -euo pipefail
test "$(git rev-parse HEAD)" = "$GITHUB_SHA"
sudo apt-get update
sudo apt-get install -y --no-install-recommends clang pkg-config libgtk-3-dev libx11-dev libxi-dev
mkdir -p artifacts
printf '%s\n' "$GITHUB_SHA" > artifacts/commit.txt
p=tools/android-ci/pins.json
v=$(jq -er .flutter.version "$p")
curl -fsSL --retry 3 "https://storage.googleapis.com/flutter_infra_release/releases/stable/linux/flutter_linux_${v}-stable.tar.xz" -o "$RUNNER_TEMP/sdk.tar.xz"
echo "$(jq -er .flutter.sha256 "$p")  $RUNNER_TEMP/sdk.tar.xz" | sha256sum -c -
tar xf "$RUNNER_TEMP/sdk.tar.xz" -C "$RUNNER_TEMP"
sdk="$RUNNER_TEMP/flutter"
git config --global --add safe.directory "$sdk"
test "$(git -C "$sdk" rev-parse HEAD)" = "$(jq -er .flutter.revision "$p")"
echo "$sdk/bin" >> "$GITHUB_PATH"
"$sdk/bin/flutter" config --no-analytics
"$sdk/bin/flutter" precache --android
packages=("ndk;28.2.13676358")
if [[ ! -s "$ANDROID_HOME/platforms/android-37.0/android.jar" ]]; then
  packages+=("platforms;android-37.0")
fi
if [[ ! -x "$ANDROID_HOME/build-tools/36.1.0/aapt" ]]; then
  packages+=("build-tools;36.1.0")
fi
"$ANDROID_HOME/cmdline-tools/latest/bin/sdkmanager" "${packages[@]}"
test -s "$ANDROID_HOME/platforms/android-37.0/android.jar"
test -x "$ANDROID_HOME/build-tools/36.1.0/apksigner"
test -d "$ANDROID_HOME/ndk/28.2.13676358"
echo "ANDROID_NDK_HOME=$ANDROID_HOME/ndk/28.2.13676358" >> "$GITHUB_ENV"
echo "$ANDROID_HOME/build-tools/36.1.0" >> "$GITHUB_PATH"
pin=tools/xray-pin.json
url="https://github.com/XTLS/Xray-core/releases/download/$(jq -er .tag "$pin")/$(jq -er .xray.archive "$p")"
curl -fsSL --retry 3 "$url" -o "$RUNNER_TEMP/xray.zip"
echo "$(jq -er .xray.sha256 "$p")  $RUNNER_TEMP/xray.zip" | sha256sum -c -
assets=app/android/app/src/main/assets
mkdir -p "$assets"
for name in geoip.dat geosite.dat; do
  unzip -p "$RUNNER_TEMP/xray.zip" "$name" > "$assets/$name"
  echo "$(jq -er --arg n "$name" '.assets["windows-64"].contents[$n]' "$pin")  $assets/$name" | sha256sum -c -
done
unzip -p "$RUNNER_TEMP/xray.zip" xray > "$RUNNER_TEMP/xray"
echo "$(jq -er .xray.contents.xray "$p")  $RUNNER_TEMP/xray" | sha256sum -c -
chmod 700 "$RUNNER_TEMP/xray"
pb="$RUNNER_TEMP/pb"
mkdir -p "$pb"
for name in first other changed; do
  XRAY_LOCATION_ASSET="$PWD/$assets" "$RUNNER_TEMP/xray" convert pb \
    -outpbfile "$pb/$name.pb" "app/test/golden/routes/$name.json"
  test -s "$pb/$name.pb"
done
echo "PVPNASS_ROUTE_PROTOBUFS=$pb" >> "$GITHUB_ENV"
