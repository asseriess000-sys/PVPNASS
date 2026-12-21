# Package either the published Beta 1 ZIP or a fresh tools\build.ps1 release.
param([string]$BetaZip, [string]$RuntimeDir, [string]$ReleaseSuffix = '')

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$out = Join-Path $root 'app\build\installer'
New-Item -ItemType Directory -Force -Path $out | Out-Null
$payload = Join-Path $root 'app\build\windows\x64\runner\Release'
$packageOptions = @()
if ($BetaZip) {
    $approved = '9f0ebcac746ed12b82b2fab6eb2f01af3ba103c90f4f0555fa783a933840d311'
    if ((Get-FileHash -LiteralPath $BetaZip).Hash -ne $approved) { throw 'Unexpected Beta 1 ZIP' }
    $stage = Join-Path $out ([guid]::NewGuid().ToString('N'))
    Expand-Archive -LiteralPath $BetaZip -DestinationPath $stage
    $payload = Join-Path $stage 'PVPNASS'
    $ReleaseSuffix = 'beta.1'
    $packageOptions += '/DLegacyBeta1=1'
} else {
    $flutterBin = Split-Path -Parent (Get-Command flutter -CommandType Application | Select-Object -First 1).Source
    $engine = Join-Path $flutterBin 'cache\artifacts\engine\windows-x64-release\flutter_windows.dll'
    if ((Get-FileHash -LiteralPath $engine).Hash -ne (Get-FileHash -LiteralPath "$payload\flutter_windows.dll").Hash) {
        throw 'Expected a Flutter release build'
    }
    & (Join-Path $PSScriptRoot 'check-media-bundle.ps1') -Payload $payload
}

$version = (Get-Item -LiteralPath "$payload\pvpnass.exe").VersionInfo.ProductVersion
if ($version -notmatch '^(\d+\.\d+\.\d+)\+(\d+)$') { throw 'Invalid app version' }
$release = $Matches[1]
$fileVersion = $version.Replace('+', '.')
if ($ReleaseSuffix) {
    if ($ReleaseSuffix -notmatch '^[a-z0-9][a-z0-9.-]*$') { throw 'Invalid release suffix' }
    $release += "-$ReleaseSuffix"
}
$pin = Get-Content -LiteralPath "$PSScriptRoot\xray-pin.json" -Raw -Encoding UTF8 | ConvertFrom-Json
foreach ($file in $pin.assets.'windows-64'.contents.PSObject.Properties) {
    if ((Get-FileHash -LiteralPath "$payload\core\$($file.Name)").Hash -ne $file.Value) {
        throw "Unexpected core file: $($file.Name)"
    }
}

# Use the x64 redistributable files from Visual Studio, never a System32 copy.
if (!$RuntimeDir) {
    $vswhere = Join-Path ([Environment]::GetFolderPath('ProgramFilesX86')) 'Microsoft Visual Studio\Installer\vswhere.exe'
    $vs = & $vswhere -latest -products '*' -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath
    if (!$vs) { throw 'Install Visual Studio C++ Build Tools or provide -RuntimeDir' }
    $RuntimeDir = Get-ChildItem "$vs\VC\Redist\MSVC\*\x64\Microsoft.VC*.CRT" -Directory |
        Sort-Object { [version]$_.Parent.Parent.Name } -Descending | Select-Object -First 1 -ExpandProperty FullName
}
if (!$RuntimeDir) { throw 'Missing x64 C++ runtime. Provide -RuntimeDir' }
$RuntimeDir = (Resolve-Path -LiteralPath $RuntimeDir).Path
foreach ($name in 'msvcp140.dll','vcruntime140.dll','vcruntime140_1.dll') {
    $path = Join-Path $RuntimeDir $name
    $signature = Get-AuthenticodeSignature -LiteralPath $path
    if ($signature.Status -ne 'Valid' -or $signature.SignerCertificate.Subject -notmatch 'O=Microsoft Corporation,') {
        throw "Invalid Microsoft signature: $name"
    }
    $bytes = [IO.File]::ReadAllBytes($path)
    if ([BitConverter]::ToUInt16($bytes, [BitConverter]::ToInt32($bytes, 60) + 4) -ne 0x8664) {
        throw "Expected x64 runtime: $name"
    }
}

$compiler = Get-Command ISCC.exe -ErrorAction SilentlyContinue
$iscc = if ($compiler) { $compiler.Source } else { Join-Path $env:USERPROFILE 'AppData\Local\Programs\Inno Setup 6\ISCC.exe' }
$tunHash = (Get-FileHash -LiteralPath "$payload\pvpnass-tun-setup.exe" -Algorithm SHA256).Hash
& $iscc /Q @packageOptions "/DPayload=$payload" "/DTunSHA256=$tunHash" "/DCRT=$RuntimeDir" "/DAppRelease=$release" "/DFileVersion=$fileVersion" "/O$out" "$root\native\windows-installer\setup.iss"
if ($LASTEXITCODE -ne 0) { throw 'Inno Setup failed' }
$name = "PVPNASS-$release-windows-x64-setup.exe"
if ((Get-Item -LiteralPath "$out\$name").Length -gt 128MB) {
    throw 'Windows installer exceeds the download limit in deployed PVPNASS clients (128 MiB)'
}
$hash = (Get-FileHash -LiteralPath "$out\$name").Hash.ToLowerInvariant()
Set-Content -LiteralPath "$out\$name.sha256" -Encoding ASCII -Value "$hash  $name"
Write-Host "$out\$name"
Write-Host "SHA-256 $hash"
