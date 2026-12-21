# Windows Release dependency verification. Keep the Beta 1 ZIP path separate.
param([Parameter(Mandatory = $true)][string]$Payload)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$Payload = (Resolve-Path -LiteralPath $Payload).Path
$installer = Join-Path $root 'native\windows-installer\setup.iss'
$script = Get-Content -LiteralPath $installer -Raw -Encoding UTF8
$group = [regex]::Match($script, '(?s)#ifndef LegacyBeta1\s+(.*?)#endif')
if (!$group.Success) { throw 'Missing video bundle in setup.iss' }
$plugin = 'ffmpeg_kit_flutter_new_video_plugin.dll'
$licDir = 'licenses\ffmpeg_kit_flutter_new_video'
$notice = Join-Path $Payload $licDir
if (!$group.Value.Contains('Source: "{#Payload}\' + $licDir + '\*"; DestDir: "{app}\' + $licDir + '"; Flags: recursesubdirs ignoreversion')) {
    throw 'FFmpegKit licenses are missing from the installer'
}
$all = [regex]::Matches($script, 'ClientFile\("([^"]+\.dll)"\)') | ForEach-Object { $_.Groups[1].Value }
foreach ($file in Get-ChildItem -LiteralPath $Payload -Filter '*.dll' -File -Force) {
    if ($file.Name -notin $all -and $file.Name -notin 'msvcp140.dll','vcruntime140.dll','vcruntime140_1.dll') {
        throw "Unlisted library in Windows Release: $($file.Name). Verify the installer list and use a clean release directory."
    }
}
$parts = @([regex]::Matches($group.Value, 'ClientFile\("([^"]+\.dll)"\)') | ForEach-Object { $_.Groups[1].Value })
if ($plugin -notin $parts -or !(Test-Path -LiteralPath (Join-Path $Payload $plugin) -PathType Leaf)) {
    throw 'Missing FFmpegKit Flutter plugin'
}
# The plugin is built from source locally, so only the vendor files are byte-pinned.
$relative = @($parts | Where-Object { $_ -ne $plugin })
foreach ($item in Get-ChildItem -LiteralPath $notice -File -Recurse -Force) {
    $relative += $item.FullName.Substring($Payload.Length + 1)
}
[string[]]$paths = $relative
[Array]::Sort($paths, [StringComparer]::Ordinal)
$manifest = foreach ($path in $paths) {
    $hash = (Get-FileHash -LiteralPath (Join-Path $Payload $path) -Algorithm SHA256).Hash.ToLowerInvariant()
    $hash + '  ' + $path.Replace('\','/')
}
$sha = [Security.Cryptography.SHA256]::Create()
try {
    $bytes = [Text.Encoding]::UTF8.GetBytes(($manifest -join "`n") + "`n")
    $actual = [BitConverter]::ToString($sha.ComputeHash($bytes)).Replace('-', '').ToLowerInvariant()
} finally {
    $sha.Dispose()
}
# ffmpeg_kit_flutter_new_video 4.0.0, native 9.1-video (Windows x64).
# 44 unmodified DLLs and 53 license files from the SHA-256 pinned archive.
$expected = 'b6a13e5e28f11c3f60832274e6bd6c637e43f6e9080cc610b39360ca23cfd28e'
if ($actual -ne $expected) {
    throw "Unexpected FFmpegKit Windows content ($actual). Check the upstream release, DLL list and all licenses."
}
Write-Host "FFmpegKit Windows: plugin and $($paths.Count) vendor files verified."
