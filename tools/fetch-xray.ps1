# Скачивает закреплённую версию Xray-core для Windows и проверяет SHA-256.
# Почему так: бинарники в репозиторий не кладём (они большие и их легко подменить),
# а скачиваем с официального GitHub и сверяем хэш с tools/xray-pin.json.
# Если хэш не совпал — файл удаляется, скрипт падает: лучше не собрать, чем собрать с чужим ядром.
#
# Запуск:  powershell -ExecutionPolicy Bypass -File tools\fetch-xray.ps1
# Сеть не меняет: только HTTPS-загрузка файла.

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$pin = Get-Content (Join-Path $PSScriptRoot 'xray-pin.json') -Raw -Encoding UTF8 | ConvertFrom-Json
$asset = $pin.assets.'windows-64'

$dir = Join-Path $root "native\third_party\xray\$($pin.tag)"
$zip = Join-Path $dir $asset.file
$bin = Join-Path $dir 'bin'
New-Item -ItemType Directory -Force $dir | Out-Null

function Test-Sha256([string]$path, [string]$expected) {
    $actual = (Get-FileHash $path -Algorithm SHA256).Hash.ToLower()
    return $actual -eq $expected.ToLower()
}

if (-not (Test-Path $zip) -or -not (Test-Sha256 $zip $asset.sha256)) {
    $url = "https://github.com/XTLS/Xray-core/releases/download/$($pin.tag)/$($asset.file)"
    Write-Host "Скачиваю $url"
    Invoke-WebRequest $url -OutFile $zip -UseBasicParsing
}

if (-not (Test-Sha256 $zip $asset.sha256)) {
    Remove-Item $zip -Force
    throw "SHA-256 архива не совпадает с tools/xray-pin.json — файл удалён."
}

Expand-Archive $zip -DestinationPath $bin -Force

# Проверяем и то, что внутри архива: на случай, если архив подменили вместе с хэшем в релизе.
foreach ($name in $asset.contents.PSObject.Properties.Name) {
    $file = Join-Path $bin $name
    if (-not (Test-Sha256 $file $asset.contents.$name)) {
        throw "SHA-256 файла $name не совпадает с tools/xray-pin.json."
    }
}

$sig = Get-AuthenticodeSignature (Join-Path $bin 'wintun.dll')
if ($sig.Status -ne 'Valid') { throw "Подпись wintun.dll недействительна: $($sig.Status)" }

& (Join-Path $bin 'xray.exe') version | Select-Object -First 1
Write-Host "OK: Xray $($pin.version) в $bin (хэши и подпись wintun проверены)"
