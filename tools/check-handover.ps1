# Offline JVM test using the compiler bundled with the Android Gradle wrapper.
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$dist = Join-Path $env:USERPROFILE '.gradle\wrapper\dists\gradle-9.5.0-bin'
$lib = Get-ChildItem "$dist\*\gradle-9.5.0\lib" -Directory | Select-Object -First 1 -ExpandProperty FullName
if (!$lib) { throw 'Build Android first to install the Gradle wrapper.' }
$stdlib = Get-ChildItem "$lib\kotlin-stdlib-*.jar" | Select-Object -First 1 -ExpandProperty FullName
$output = Join-Path $root 'app\build\handover'
New-Item -ItemType Directory -Force -Path $output | Out-Null
$source = Join-Path $root 'app\android\app\src\main\kotlin\online\pvpnass\client\NetworkHandover.kt'
$test = Join-Path $root 'tools\test\NetworkHandoverTest.kt'
$java = Join-Path $env:JAVA_HOME 'bin\java.exe'
$releaseVersion = Join-Path (Split-Path -Parent $source) 'ReleaseVersion.kt'
$releaseTest = Join-Path $root 'tools\test\ReleaseVersionTest.kt'
$policy = Join-Path (Split-Path -Parent $source) 'InstallPolicy.kt'
$policyTest = Join-Path $root 'tools\test\InstallPolicyTest.kt'
$share = Join-Path (Split-Path -Parent $source) 'SharePolicy.kt'
$shareTest = Join-Path $root 'tools\test\SharePolicyTest.kt'
$portsTest = Join-Path $root 'tools\test\ProxyPortsTest.kt'
$networkTest = Join-Path $root 'tools\test\NetworkFactsTest.kt'
$stickerTest = Join-Path $root 'tools\test\StickerSharePolicyTest.kt'
$documentTest = Join-Path $root 'tools\test\LocalDocumentTest.kt'
$nativeFiles = @('RoutePlan.kt','SpeedLabel.kt','SessionTraffic.kt','AutomationPolicy.kt','PowerSchedule.kt','NetworkFacts.kt','PairNetworkPolicy.kt','StickerSharePolicy.kt','LocalDocumentPolicy.kt','PermissionRequest.kt','AndroidWindows.kt','ActiveCheckRequest.kt') | ForEach-Object {
    Join-Path (Split-Path -Parent $source) $_
}
$nativeTest = Join-Path $root 'tools\test\AndroidNativeTest.kt'
$nativeFiles += Join-Path (Split-Path -Parent $source) 'BackgroundPolicy.kt'
$nativeFiles += Join-Path $root 'tools\test\BackgroundPolicyTest.kt'
$nativeFiles += Join-Path (Split-Path -Parent $source) 'AndroidSwitch.kt'
$nativeFiles += Join-Path $root 'tools\test\AndroidSwitchTest.kt'
$nativeFiles += Join-Path (Split-Path -Parent $source) 'AndroidSwitchPlan.kt'
$nativeFiles += Join-Path $root 'tools\test\AndroidSwitchPlanTest.kt'
$nativeFiles += Join-Path (Split-Path -Parent $source) 'ReserveCheckPolicy.kt'
$nativeFiles += Join-Path $root 'tools\test\ReserveCheckPolicyTest.kt'
$nativeFiles += Join-Path (Split-Path -Parent $source) 'VpnAdmissionPolicy.kt'
$nativeFiles += Join-Path $root 'tools\test\VpnAdmissionTest.kt'
$nativeFiles += Join-Path (Split-Path -Parent $source) 'ExpiryPolicy.kt'
$nativeFiles += Join-Path $root 'tools\test\ExpiryPolicyTest.kt'
$nativeFiles += Join-Path (Split-Path -Parent $source) 'GeoDigest.kt'
$nativeFiles += Join-Path (Split-Path -Parent $source) 'GeoUpdatePolicy.kt'
$nativeFiles += Join-Path $root 'tools\test\GeoUpdatePolicyTest.kt'
$nativeFiles += Join-Path (Split-Path -Parent $source) 'TelevisionPolicy.kt'
$nativeFiles += Join-Path $root 'tools\test\TelevisionPolicyTest.kt'
& $java -cp "$lib\*" org.jetbrains.kotlin.cli.jvm.K2JVMCompiler -no-stdlib -no-reflect -classpath $stdlib -d $output $source $test $releaseVersion $releaseTest $policy $policyTest $share $shareTest $portsTest @nativeFiles $nativeTest $networkTest $stickerTest $documentTest
if ($LASTEXITCODE) {throw 'Kotlin compilation failed'}
& $java -cp "$output;$stdlib" online.pvpnass.client.AndroidNativeTestKt
if ($LASTEXITCODE) {throw 'Android native policy failed'}
& $java -cp "$output;$stdlib" online.pvpnass.client.BackgroundPolicyTestKt
if ($LASTEXITCODE) {throw 'Android background policy failed'}
& $java -cp "$output;$stdlib" online.pvpnass.client.AndroidSwitchTestKt
if ($LASTEXITCODE) {throw 'Android VPN switch failed'}
& $java -cp "$output;$stdlib" online.pvpnass.client.AndroidSwitchPlanTestKt
if ($LASTEXITCODE) {throw 'Android session switch plan failed'}
& $java -cp "$output;$stdlib" online.pvpnass.client.ReserveCheckPolicyTestKt
if ($LASTEXITCODE) {throw 'Android reserve health policy failed'}
& $java -cp "$output;$stdlib" online.pvpnass.client.VpnAdmissionTestKt
if ($LASTEXITCODE) {throw 'Android VPN admission failed'}
& $java -cp "$output;$stdlib" online.pvpnass.client.ExpiryPolicyTestKt
if ($LASTEXITCODE) {throw 'Android expiry reminder policy failed'}
& $java -cp "$output;$stdlib" online.pvpnass.client.GeoUpdatePolicyTestKt
if ($LASTEXITCODE) {throw 'Android geo update policy failed'}
& $java -cp "$output;$stdlib" online.pvpnass.client.TelevisionPolicyTestKt
if ($LASTEXITCODE) {throw 'Android TV relay policy failed'}
& $java -cp "$output;$stdlib" online.pvpnass.client.SharePolicyTestKt
if ($LASTEXITCODE) {throw 'Wi-Fi share policy failed'}
& $java -cp "$output;$stdlib" online.pvpnass.client.ProxyPortsTestKt
if ($LASTEXITCODE) {throw 'Authenticated proxy ports failed'}
& $java -cp "$output;$stdlib" online.pvpnass.client.NetworkFactsTestKt
if ($LASTEXITCODE) {throw 'Network selection failed'}
& $java -cp "$output;$stdlib" online.pvpnass.client.StickerSharePolicyTestKt
if ($LASTEXITCODE) {throw 'Sticker share policy failed'}
& $java -cp "$output;$stdlib" online.pvpnass.client.LocalDocumentTestKt
if ($LASTEXITCODE) {throw 'Android document policy failed'}
& $java -cp "$output;$stdlib" online.pvpnass.client.NetworkHandoverTestKt
if ($LASTEXITCODE) {throw 'Handover test failed'}
& $java -cp "$output;$stdlib" online.pvpnass.client.ReleaseVersionTestKt
if ($LASTEXITCODE) {throw 'Release version test failed'}
& $java -cp "$output;$stdlib" online.pvpnass.client.InstallPolicyTestKt
if ($LASTEXITCODE) {throw 'Installer policy test failed'}

# Changing the launcher icon must leave a start target on Android TV too.
$main = Join-Path $root 'app\android\app\src\main'
[xml]$manifest = Get-Content -LiteralPath (Join-Path $main 'AndroidManifest.xml') -Encoding UTF8 -Raw
$ns = 'http://schemas.android.com/apk/res/android'
$app = $manifest.manifest.application
$vpn = @($app.service | Where-Object { $_.GetAttribute('name', $ns) -eq '.PvpnVpnService' })
$permissions = @($manifest.manifest.'uses-permission' | ForEach-Object { $_.GetAttribute('name', $ns) })
if ($vpn.Count -ne 1 -or $vpn[0].GetAttribute('permission', $ns) -ne 'android.permission.BIND_VPN_SERVICE' -or
    $vpn[0].GetAttribute('stopWithTask', $ns) -ne 'false' -or
    $vpn[0].GetAttribute('foregroundServiceType', $ns) -ne 'systemExempted' -or
    'android.permission.FOREGROUND_SERVICE' -notin $permissions -or
    'android.permission.FOREGROUND_SERVICE_SYSTEM_EXEMPTED' -notin $permissions -or
    'android.permission.POST_NOTIFICATIONS' -notin $permissions -or
    'android.permission.REQUEST_IGNORE_BATTERY_OPTIMIZATIONS' -in $permissions) {
    throw 'Unsafe VPN foreground service, permission or background configuration'
}
Write-Output 'Android VPN permission, foreground service type and task independence OK'
# A JobScheduler slot is unique across services in an application UID.
$slots = @{}
$jobClasses = @('SubscriptionJob','GeoJob','ExpiryReminderJob','ReleaseJob')
foreach ($jobClass in $jobClasses) {
    $jobEntry = @($app.service | Where-Object { $_.GetAttribute('name', $ns) -eq ".$jobClass" })
    if ($jobEntry.Count -ne 1 -or $jobEntry[0].GetAttribute('permission', $ns) -ne 'android.permission.BIND_JOB_SERVICE' -or
        $jobEntry[0].GetAttribute('exported', $ns) -ne 'false') {
        throw "JobService $jobClass must be declared once and require BIND_JOB_SERVICE"
    }
    $jobFile = Join-Path (Split-Path -Parent $source) "$jobClass.kt"
    $jobSource = Get-Content -LiteralPath $jobFile -Raw -Encoding UTF8
    $numbers = [regex]::Matches($jobSource, '(?m)^\s*private const val (?:ROUTING_)?(?:JOB|FIRST|SECOND)\s*=\s*(\d+)\s*$')
    if (!$numbers.Count) { throw "Missing job identifiers in $jobClass" }
    if ($jobClass -eq 'SubscriptionJob' -and $numbers.Count -ne 4) {
        throw 'Missing independent subscription or routing job identifiers'
    }
    foreach ($number in $numbers) {
        $id = $number.Groups[1].Value
        if ($slots.ContainsKey($id)) { throw "Job ID $id reused by $jobClass and $($slots[$id])" }
        $slots[$id] = $jobClass
    }
}
Write-Output "Android JobScheduler services and $($slots.Count) unique job identifiers OK"
$aliases = @($app.'activity-alias')
if (!$aliases.Count -or $app.GetAttribute('banner',$ns) -ne '@drawable/tv_banner') {
    throw 'Missing launcher aliases or TV banner'
}
foreach ($alias in $aliases) {
    $launcher = @($alias.'intent-filter' | Where-Object {
        $categories = @($_.category | ForEach-Object { $_.GetAttribute('name',$ns) })
        'android.intent.category.LAUNCHER' -in $categories -and
        'android.intent.category.LEANBACK_LAUNCHER' -in $categories -and
        $_.action.GetAttribute('name',$ns) -eq 'android.intent.action.MAIN'
    })
    if (!$launcher.Count) { throw 'Launcher alias does not support TV' }
}
$optional = @($manifest.manifest.'uses-feature' | Where-Object {
    $_.GetAttribute('required',$ns) -eq 'false'
} | ForEach-Object { $_.GetAttribute('name',$ns) })
foreach ($feature in 'android.software.leanback','android.hardware.touchscreen','android.hardware.camera','android.hardware.camera.autofocus') {
    if ($feature -notin $optional) { throw 'Required hardware would exclude devices' }
}
[xml]$banner = Get-Content -LiteralPath (Join-Path $main 'res\drawable\tv_banner.xml') -Encoding UTF8 -Raw
$size = $banner.'layer-list'.item[0].shape.size
if ($size.GetAttribute('width',$ns) -ne '160dp' -or $size.GetAttribute('height',$ns) -ne '90dp') {
    throw 'Android TV banner must be 320 by 180 at xhdpi'
}
Write-Output 'Android TV aliases, optional features and 16:9 banner OK'
