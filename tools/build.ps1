# Сборка приложения (план 1.9).
#
#   powershell -ExecutionPolicy Bypass -File tools\build.ps1                 # Windows, release
#   powershell -ExecutionPolicy Bypass -File tools\build.ps1 -Mode debug
#   powershell -ExecutionPolicy Bypass -File tools\build.ps1 -Platform android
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

# 1) Ядро: скачать (если ещё нет) и проверить SHA-256.
powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $PSScriptRoot 'fetch-xray.ps1')
if ($LASTEXITCODE -ne 0) { throw 'fetch-xray.ps1 не прошёл проверку' }
$pin = Get-Content (Join-Path $PSScriptRoot 'xray-pin.json') -Raw -Encoding UTF8 | ConvertFrom-Json
$coreSrc = Join-Path $root "native\third_party\xray\$($pin.tag)\bin"

if ($Platform -eq 'android') {
    $dev = Join-Path $env:USERPROFILE '.pvpnass-dev'
    if ($Mode -eq 'release' -and (!(Test-Path "$dev\android-release.p12") -or !(Test-Path "$dev\android-release.pass"))) {
        throw 'Нет ключа подписи вне проекта. См. docs/learn/stage-4.md. Не заменяйте существующий ключ.'
    }
    $env:ANDROID_NDK_HOME = Join-Path $env:ANDROID_HOME 'ndk\28.2.13676358'
    $env:Path = "$env:JAVA_HOME\bin;" + $env:Path
    $libs = Join-Path $app 'android\app\libs'
    $assets = Join-Path $app 'android\app\src\main\assets'
    New-Item -ItemType Directory -Force $assets, $libs | Out-Null
    foreach ($name in 'geoip.dat','geosite.dat') {
        Copy-Item (Join-Path $coreSrc $name) $assets -Force
        if ((Get-FileHash (Join-Path $assets $name)).Hash -ne $pin.assets.'windows-64'.contents.$name) {
            throw "SHA-256 $name"
        }
    }
    Push-Location (Join-Path $root 'native\xray-bridge')
    try {
        $revision = go list -m github.com/xtls/xray-core
        if (!$revision.Contains($pin.commit)) { throw "Android Xray pin: $revision" }
        Run go @('mod','verify')
        $env:GOBIN = Join-Path $PWD 'bin'
        $env:Path = "$env:GOBIN;" + $env:Path
        Run go @('install','golang.org/x/mobile/cmd/gomobile','golang.org/x/mobile/cmd/gobind')
        # Параметры из build/app/android.py закреплённого libXray (anet, страницы 16 КиБ).
        Run gomobile @('bind','-target=android/arm64,android/arm,android/amd64','-androidapi','24',
            '-trimpath','-ldflags=-checklinkname=0 -s -w -buildid= -extldflags=-Wl,-z,max-page-size=16384',
            '-o',(Join-Path $libs 'bridge.aar'),'.')
    } finally { Pop-Location }
    Push-Location $app
    try {
        $params = @('build','apk',"--$Mode","--dart-define=PVPNASS_XRAY_VERSION=$($pin.version)",
            "--dart-define=PVPNASS_XRAY_COMMIT=$($pin.commit)")
        if ($Mode -eq 'release') { $params += '--split-per-abi' }
        Run flutter $params
        if ($Mode -eq 'release') {
            foreach ($abi in 'arm64-v8a','armeabi-v7a','x86_64') {
                $apk = "build\app\outputs\flutter-apk\app-$abi-release.apk"
                if ((Get-Item -LiteralPath $apk).Length -gt 128MB) {
                    throw "APK exceeds the download limit in deployed PVPNASS clients (128 MiB): $abi"
                }
                Run (Join-Path $env:ANDROID_HOME 'build-tools\36.1.0\apksigner.bat') @('verify',$apk)
                Get-FileHash $apk
            }
        }
    } finally { Pop-Location }
    return
}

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
    & (Join-Path $PSScriptRoot 'check-media-bundle.ps1') -Payload $outDir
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
