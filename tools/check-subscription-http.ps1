# Pure JVM test with dependencies from the local Android build cache.
# No server, DNS, HTTP requests or Gradle downloads.
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$gradle = if ($env:GRADLE_USER_HOME) { $env:GRADLE_USER_HOME } else { Join-Path $env:USERPROFILE '.gradle' }
$lib = Get-ChildItem "$gradle\wrapper\dists\gradle-9.5.0-bin\*\gradle-9.5.0\lib" -Directory | Select-Object -First 1 -ExpandProperty FullName
if (!$lib) { throw 'Build Android first to install the Gradle wrapper.' }
$stdlib = Get-ChildItem "$lib\kotlin-stdlib-*.jar" | Select-Object -First 1 -ExpandProperty FullName
$cache = Join-Path $gradle 'caches\modules-2\files-2.1'
$okhttp = Get-ChildItem "$cache\com.squareup.okhttp3\okhttp\4.12.1\*\okhttp-4.12.1.jar" | Select-Object -First 1 -ExpandProperty FullName
$okio = Get-ChildItem "$cache\com.squareup.okio\okio-jvm\3.6.0\*\okio-jvm-3.6.0.jar" | Select-Object -First 1 -ExpandProperty FullName
if (!$okhttp -or !$okio) { throw 'Build Android first to cache OkHttp and Okio.' }
$deps = "$stdlib;$okhttp;$okio"
$output = Join-Path $root 'app\build\subscription-http'
New-Item -ItemType Directory -Force -Path $output | Out-Null
$source = Join-Path $root 'app\android\app\src\main\kotlin\online\pvpnass\client\SubscriptionHttp.kt'
$test = Join-Path $root 'tools\test\SubscriptionHttpTest.kt'
$routing = Join-Path (Split-Path -Parent $source) 'RoutingHttp.kt'
$routingTest = Join-Path $root 'tools\test\RoutingHttpTest.kt'
$java = Join-Path $env:JAVA_HOME 'bin\java.exe'
& $java -cp "$lib\*" org.jetbrains.kotlin.cli.jvm.K2JVMCompiler -no-stdlib -no-reflect -jvm-target 17 -classpath $deps -d $output $source $test $routing $routingTest
if ($LASTEXITCODE) { throw 'Subscription HTTP Kotlin compilation failed' }
& $java -cp "$output;$deps" online.pvpnass.client.SubscriptionHttpTestKt
if ($LASTEXITCODE) { throw 'Subscription HTTP test failed' }
& $java -cp "$output;$deps" online.pvpnass.client.RoutingHttpTestKt
if ($LASTEXITCODE) { throw 'Routing HTTP test failed' }
