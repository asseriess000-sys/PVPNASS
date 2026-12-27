# Phone only, run with an active PVPNASS session. Up to 4 MiB per round.
# No settings are changed. All HTTP clients run inside adb shell.
param([ValidateRange(1, 5)][int]$Rounds = 2)
$ErrorActionPreference = 'Stop'
if ((adb get-state) -ne 'device') { throw 'Connect one authorized Android device.' }
$test = @'
check_vpn() {
  dumpsys activity services online.pvpnass.client | grep 'ServiceRecord.*PvpnVpnService' >/dev/null &&
  dumpsys connectivity | grep '^  NetworkAgentInfo.*ni{VPN CONNECTED' >/dev/null
}
request() {
  kind="$1"
  shift
  data=$(curl --silent --output /dev/null --write-out "%{http_code} %{exitcode} %{size_download} %{time_starttransfer} %{time_total} %{local_ip}" "$@")
  case "$data" in
    *" 172.19.0.1"|*" fdfe:dcba:9876::1") route=tun ;;
    *) route=unknown ;;
  esac
  echo "$kind ${data% *} $route"
}
page() {
  if ! check_vpn; then echo 'stopped'; return 1; fi
  request "$1" --connect-timeout 4 --max-time 5 --max-filesize 8192 "$2"
}
if ! check_vpn || ! command -v curl >/dev/null; then echo 'no VPN or Android curl'; exit 2; fi
warm=$(request warm --connect-timeout 5 --max-time 8 --max-filesize 8192 https://www.gstatic.com/generate_204)
echo "$warm"
case "$warm" in "warm 204 0 "*" tun") ;; *) exit 3 ;; esac
request slow --connect-timeout 5 --max-time 25 --limit-rate 12k --max-filesize 5000000 "https://speed.cloudflare.com/__down?bytes=4194304" &
job=$!
sleep 4
for i in 1 2 3 4 5 6; do
  if [ $((i%2)) -eq 1 ]; then
    page page204 https://www.gstatic.com/generate_204 || break
  else
    page page200 https://example.com || break
  fi
  sleep 1
done
wait "$job"
page recovery https://www.gstatic.com/generate_204
'@
$test = $test.Replace([string][char]13, '')
$failed = 0
for ($n = 1; $n -le $Rounds; $n++) {
    Write-Output "Round $n. Columns are check, HTTP, curl exit, bytes, first byte (s), total (s), route."
    $rows = @(adb shell $test)
    $code = $LASTEXITCODE
    $rows | Write-Output
    if ($code -ne 0 -or $rows -contains 'stopped') { throw 'Verify active PVPNASS, Android curl and shell route.' }
    # A monotonic deadline may be reported just before 25.000 (e.g. 24.999).
    $slow = @($rows -match '^slow 200 28 [0-9]+ [0-9.]+ (24\.9[0-9]*|25\.[0-9]+) tun$')
    if ($slow.Count -ne 1 -or [int]($slow[0].Split(' ')[3]) -lt 196608) {
        throw 'Slow reader did not sustain the intended load. Result is inconclusive.'
    }
    # The explicit timeout is expected only on the artificially throttled stream.
    $ok = @($rows -match '^(page204 204|page200 200) 0 .* tun$').Count
    $recover = @($rows -match '^recovery 204 0 .* tun$').Count
    Write-Output "Pages $ok/6, after cancellation $recover/1."
    if ($ok -ne 6 -or $recover -ne 1) { $failed++ }
}
if ($failed) { throw "Failed rounds: $failed" }
