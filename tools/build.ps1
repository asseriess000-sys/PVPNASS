# Сборка приложения (план 1.9).
#
#   powershell -ExecutionPolicy Bypass -File tools\build.ps1                 # Windows, release
#   powershell -ExecutionPolicy Bypass -File tools\build.ps1 -Mode debug
#   powershell -ExecutionPolicy Bypass -File tools\build.ps1 -Platform android   # ⏸ после Windows (D22)
#
# Windows: собирает Flutter-приложение и кладёт рядом ядро в подпапку core\
# (xray.exe, wintun.dll, geoip.dat, geosite.dat из закреплённого релиза — ADR 0001).
# Ядро НЕ запускается — только копируется (D20).

param(
    [ValidateSet('release', 'debug', 'profile')][string]$Mode = 'release',
    [ValidateSet('windows', 'android')][string]$Platform = 'windows'
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$app = Join-Path $root 'app'
$env:Path = [Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' +
            [Environment]::GetEnvironmentVariable('Path', 'User')

function Run([string]$exe, [string[]]$arguments) {
    $old = $ErrorActionPreference; $ErrorActionPreference = 'Continue'
    & $exe @arguments 2>&1 | ForEach-Object { "$_" }
    $ErrorActionPreference = $old
    if ($LASTEXITCODE -ne 0) { throw "$exe $($arguments -join ' ') завершился с кодом $LASTEXITCODE" }
}

if ($Platform -eq 'android') {
    # Android-сборка отложена до Android-этапа (D22): не приняты лицензии SDK.
    # Когда дойдём: flutter doctor --android-licenses, затем flutter build apk --split-per-abi.
    Write-Host 'Android-сборка отложена до Android-этапа (решение D22).' -ForegroundColor Yellow
    exit 2
}

# 1) Ядро: скачать (если ещё нет) и проверить SHA-256.
powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $PSScriptRoot 'fetch-xray.ps1')
if ($LASTEXITCODE -ne 0) { throw 'fetch-xray.ps1 не прошёл проверку' }
$pin = Get-Content (Join-Path $PSScriptRoot 'xray-pin.json') -Raw -Encoding UTF8 | ConvertFrom-Json
$coreSrc = Join-Path $root "native\third_party\xray\$($pin.tag)\bin"

# 2) Приложение.
Push-Location $app
try {
    Run flutter @('pub', 'get')
    # Ожидаемые хэши вшиваются в приложение, чтобы замена файлов рядом с ним
    # не позволяла подменить и сами хэши при запуске ядра.
    $hashes = $pin.assets.'windows-64'.contents
    Run flutter @('build', 'windows', '--no-pub', "--$Mode",
        "--dart-define=PVPNASS_XRAY_VERSION=$($pin.version)",
        "--dart-define=PVPNASS_XRAY_COMMIT=$($pin.commit)",
        "--dart-define=PVPNASS_XRAY_SHA256=$($hashes.'xray.exe')",
        "--dart-define=PVPNASS_WINTUN_SHA256=$($hashes.'wintun.dll')")
} finally { Pop-Location }

$outDir = Join-Path $app ("build\windows\x64\runner\" + (Get-Culture).TextInfo.ToTitleCase($Mode))
# Интеграционный тест и Flutter-сборка используют общую папку ephemeral.
# Если они пересеклись, CMake может скопировать отладочную DLL в Release.
if ($Mode -eq 'release') {
    $flutterBin = Split-Path -Parent (Get-Command flutter -CommandType Application | Select-Object -First 1).Source
    $engine = Join-Path $flutterBin 'cache\artifacts\engine\windows-x64-release\flutter_windows.dll'
    $bundled = Join-Path $outDir 'flutter_windows.dll'
    if ((Get-FileHash -LiteralPath $engine).Hash -ne (Get-FileHash -LiteralPath $bundled).Hash) {
        throw 'В Release попала другая библиотека Flutter. Дождитесь окончания тестов и повторите сборку.'
    }
}
$coreDst = Join-Path $outDir 'core'
New-Item -ItemType Directory -Force $coreDst | Out-Null

# 3) Ядро рядом с приложением + повторная сверка хэшей уже в папке сборки.
foreach ($name in 'xray.exe', 'wintun.dll', 'geoip.dat', 'geosite.dat') {
    Copy-Item (Join-Path $coreSrc $name) $coreDst -Force
}
foreach ($name in $pin.assets.'windows-64'.contents.PSObject.Properties.Name) {
    $actual = (Get-FileHash (Join-Path $coreDst $name) -Algorithm SHA256).Hash.ToLower()
    if ($actual -ne $pin.assets.'windows-64'.contents.$name) { throw "SHA-256 $name в сборке не совпал" }
}
Copy-Item (Join-Path $root 'native\third_party\xray\LICENSE-*.txt') $coreDst -Force
Copy-Item (Join-Path $app 'assets\licenses\LICENSE-Go.txt'), (Join-Path $app 'assets\licenses\LICENSE-go-winio.txt') $coreDst -Force

$helper = Join-Path $root 'native\windows-helper'
Push-Location $helper
try {
    $flags = "-H=windowsgui -X main.exeHash=$($hashes.'xray.exe') -X main.dllHash=$($hashes.'wintun.dll')" +
             " -X main.geoIPHash=$($hashes.'geoip.dat') -X main.geositeHash=$($hashes.'geosite.dat')"
    Run go @('build', '-trimpath', '-ldflags', $flags, '-o', (Join-Path $outDir 'pvpnass-helper.exe'), '.')
    Run (Join-Path $outDir 'pvpnass-helper.exe') @('verify-files')
    Run dart @((Join-Path $app 'tool\check_windows_bundle.dart'), (Join-Path $outDir 'pvpnass-helper.exe'), $hashes.'xray.exe')
    $compiler = Get-Command ISCC.exe -ErrorAction SilentlyContinue
    $iscc = if ($compiler) { $compiler.Source } else { Join-Path ([Environment]::GetFolderPath('LocalApplicationData')) 'Programs\Inno Setup 6\ISCC.exe' }
    Run $iscc @('/Qp', "/DPayload=$outDir", "/O$outDir", 'setup.iss')
} finally { Pop-Location }

Write-Host "`nГотово: $outDir\pvpnass.exe (ядро — в core\, хэши проверены)" -ForegroundColor Green
