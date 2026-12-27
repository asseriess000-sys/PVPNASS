"""Verify the exact Android artifacts. Does not publish or install anything."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import zipfile

ROOT = Path(__file__).resolve().parents[2]
ABIS = {"armeabi-v7a": 1000, "arm64-v8a": 2000, "x86_64": 4000}


def check(condition, message):
    if not condition:
        raise SystemExit(message)


def tool(name, *args):
    suffix = ".bat" if os.name == "nt" and name == "apksigner" else (".exe" if os.name == "nt" else "")
    exe = Path(os.environ["ANDROID_HOME"]) / "build-tools/36.1.0" / (name + suffix)
    return subprocess.check_output([exe, *args], text=True, errors="replace")


def signer(file):
    output = tool("apksigner", "verify", "--print-certs", file)
    digests = re.findall(r"^Signer #[0-9]+ certificate SHA-256 digest: ([0-9a-f]{64})$", output, re.M)
    check(len(digests) == 1, "Expected one verified APK signer")
    return digests[0], "CN=Android Debug" in output


def version():
    value = (ROOT / "app/pubspec.yaml").read_text("utf8")
    match = re.search(r"^version: (\d+\.\d+\.\d+(?:-beta\.[1-9]\d*)?)\+([1-9]\d{0,2})$", value, re.M)
    check(match, "Missing or out-of-range version")
    return match[1], int(match[2])


def validate(file, abi, v, number, cert, test):
    actual, debug = signer(file)
    check(debug == test and actual == cert, "Unexpected signing key")
    manifest = tool("aapt", "dump", "badging", file)
    pkg = re.search(r"^package: name='([^']+)' versionCode='(\d+)' versionName='([^']+)'", manifest, re.M)
    check(pkg and pkg[1] == "online.pvpnass.client", "Invalid applicationId")
    check(int(pkg[2]) == ABIS[abi] + number and pkg[3] == v, "Unexpected APK version")
    check("sdkVersion:'24'" in manifest and "targetSdkVersion:'35'" in manifest, "Check SDK changes")
    check(0 < file.stat().st_size <= 128 * 1024 * 1024, "Size outside updater limits")
    with zipfile.ZipFile(file) as package:
        libs = {x.split("/")[1] for x in package.namelist() if x.startswith("lib/") and x.endswith(".so")}
        check(libs == {abi}, "Wrong embedded architectures")
        for lib in ("libapp.so", "libflutter.so", "libgojni.so"):
            check(f"lib/{abi}/{lib}" in package.namelist(), f"Missing {lib}")
        for basename in ("geoip.dat", "geosite.dat"):
            pin = json.loads((ROOT / "tools/xray-pin.json").read_text("utf-8-sig"))
            check(hashlib.sha256(package.read("assets/"+basename)).hexdigest() ==
                  pin["assets"]["windows-64"]["contents"][basename], "Geodata mismatch")
        notes = package.read(f"assets/flutter_assets/assets/releases/{v}.md")
        check(notes == (ROOT / "app/assets/releases" / f"{v}.md").read_bytes(), "Release notes differ")
        for header in ("## Новое", "## Улучшения", "## Исправления", "## New", "## Improvements", "## Fixes"):
            check(header in notes.decode("utf8").splitlines(), "Missing change log section")
    return hashlib.sha256(file.read_bytes()).hexdigest()


def main():
    parser = argparse.ArgumentParser()
    group = parser.add_mutually_exclusive_group(required=True)
    group.add_argument("--test", action="store_true")
    group.add_argument("--previous", type=Path, help="Known good signed APK of preceding release")
    parser.add_argument("--output", type=Path, default=ROOT / "artifacts")
    args = parser.parse_args()
    version_name, number = version()
    src = ROOT / "app/build/app/outputs/flutter-apk"
    cert, _ = signer(args.previous or src / "app-arm64-v8a-release.apk")
    if args.previous:
        previous = tool("aapt", "dump", "badging", args.previous)
        check("package: name='online.pvpnass.client'" in previous, "Unexpected base APK")
        code = int(re.search(r"versionCode='(\d+)'", previous)[1])
        check(number > code % 1000, "Version code must increase on both channels")
    out = args.output
    out.mkdir(parents=True, exist_ok=True)
    lines = []
    for abi in ABIS:
        apk = src / f"app-{abi}-release.apk"
        digest = validate(apk, abi, version_name, number, cert, args.test)
        prefix = "TEST-ONLY-" if args.test else ""
        name = f"{prefix}PVPNASS-{version_name}-android-{abi}.apk"
        shutil.copyfile(apk, out / name)
        check(hashlib.sha256((out / name).read_bytes()).hexdigest() == digest, "Copy changed")
        lines.append(f"{digest}  {name}\n")
    (out / "SHA256SUMS.txt").write_text("".join(lines), "ascii", newline="\n")
    shutil.copyfile(ROOT / "app/assets/releases" / f"{version_name}.md", out / "notes.md")
    print("Verified", len(lines), "APKs", version_name, "test-only" if args.test else "local signed candidate")


if __name__ == "__main__":
    main()
