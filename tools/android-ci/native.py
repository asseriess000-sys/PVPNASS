"""JVM checks against the Gradle wrapper and HTTP libraries used for the APK."""
import os
from pathlib import Path
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / 'app/android/app/src/main/kotlin/online/pvpnass/client'
GRADLE = Path(os.environ.get('GRADLE_USER_HOME', Path.home() / '.gradle'))
CACHE = GRADLE / 'caches/modules-2/files-2.1'
JVM = Path(os.environ['JAVA_HOME']) / 'bin' / ('java.exe' if os.name == 'nt' else 'java')


def dependency(parent, pattern):
    candidates = sorted(parent.glob(pattern))
    if not candidates:
        raise SystemExit('Build the APK before running JVM checks: ' + pattern)
    return candidates[0]


def run(*args):
    subprocess.run([JVM, '-Xmx1g', *args], cwd=ROOT, timeout=180, check=True)


def main():
    lib = dependency(GRADLE, 'wrapper/dists/gradle-9.5.0-bin/*/gradle-9.5.0/lib')
    stdlib = dependency(lib, 'kotlin-stdlib-*.jar')
    http = dependency(CACHE, 'com.squareup.okhttp3/okhttp/4.12.1/*/okhttp-4.12.1.jar')
    io = dependency(CACHE, 'com.squareup.okio/okio-jvm/3.6.0/*/okio-jvm-3.6.0.jar')
    deps = os.pathsep.join(map(str, (stdlib, http, io)))
    names = """NetworkHandover AndroidSwitch ReleaseVersion InstallPolicy SharePolicy RoutePlan
        SpeedLabel SessionTraffic AutomationPolicy PowerSchedule NetworkFacts
        PairNetworkPolicy StickerSharePolicy LocalDocumentPolicy PermissionRequest
        AndroidWindows ActiveCheckRequest BackgroundPolicy GeoDigest GeoUpdatePolicy
        SubscriptionPlan SubscriptionHttp AndroidSwitchPlan VpnAdmissionPolicy
        ExpiryPolicy RoutingHttp ReserveCheckPolicy TelevisionPolicy""".split()
    sources = [SRC / f'{name}.kt' for name in names]
    tests = sorted((ROOT / 'tools/test').glob('*Test.kt')) + sorted(
        (ROOT / 'app/test/platform').glob('*Test.kt'))
    if len(tests) < 21:
        raise SystemExit('Test sources missing')
    with tempfile.TemporaryDirectory(prefix='pvpnass-jvm-') as out:
        run('-cp', str(lib / '*'), 'org.jetbrains.kotlin.cli.jvm.K2JVMCompiler',
            '-no-stdlib', '-no-reflect', '-jvm-target', '17', '-classpath', deps,
            '-d', out, *sources, *tests)
        for test in tests:
            args = [ROOT / 'app/android/app/src/main/assets'] if test.stem == 'GeoDigestTest' else []
            run('-cp', out + os.pathsep + deps, f'online.pvpnass.client.{test.stem}Kt', *args)
            print('PASS', test.stem, flush=True)
    print(f'Passed {len(tests)} Android JVM test suites')


if __name__ == '__main__':
    main()
