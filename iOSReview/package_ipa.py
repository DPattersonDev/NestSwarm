#!/usr/bin/env python3
"""Validate and package an unsigned ARM64 iPhoneOS .app. No signing, networking or upload."""
import argparse
import plistlib
import re
import shutil
import subprocess
import tempfile
from pathlib import Path
import zipfile

LANDSCAPE = {"UIInterfaceOrientationLandscapeLeft", "UIInterfaceOrientationLandscapeRight"}
def validate_plist(p):
    if p.get("CFBundlePackageType") != "APPL":
        raise ValueError("Not an application bundle")
    if p.get("CFBundleSupportedPlatforms") != ["iPhoneOS"]:
        raise ValueError("Expected a device iPhoneOS app, not simulator or macOS")
    if p.get("DTPlatformName") != "iphoneos":
        raise ValueError("Expected Xcode iPhoneOS platform metadata")
    if p.get("UIDeviceFamily") != [1]:
        raise ValueError("First native review is iPhone-only")
    if set(p.get("UISupportedInterfaceOrientations", [])) != LANDSCAPE:
        raise ValueError("Expected both landscape orientations, no portrait")
    if p.get("CFBundleIdentifier") != "invalid.nestswarm.personaltest":
        raise ValueError("Expected local-review-only bundle identifier")
    executable = p.get("CFBundleExecutable")
    if not isinstance(executable, str) or not executable or Path(executable).name != executable:
        raise ValueError("Invalid executable name")
    return executable

def verify_ipa(path, app_name, executable):
    with zipfile.ZipFile(path) as z:
        prefix = "Payload/" + app_name + "/"
        names = z.namelist()
        if any(n != "Payload/" and not n.startswith(prefix) for n in names):
            raise ValueError("Unexpected content outside app in Payload")
        if any(".." in Path(n).parts for n in names):
            raise ValueError("Unsafe archive member")
        if not {prefix + "Info.plist", prefix + executable}.issubset(names):
            raise ValueError("Application metadata or executable missing")
        if validate_plist(plistlib.loads(z.read(prefix + "Info.plist"))) != executable:
            raise ValueError("Package executable mismatch")
        if z.testzip() is not None:
            raise ValueError("Corrupt IPA")

def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("app", type=Path)
    ap.add_argument("ipa", type=Path)
    args = ap.parse_args()
    app, ipa = args.app.resolve(), args.ipa.resolve()
    if app.suffix != ".app" or not app.is_dir():
        raise SystemExit("Expected Xcode-built device .app directory")
    if ipa.suffix != ".ipa" or ipa.exists():
        raise SystemExit("Use a fresh .ipa destination, no overwrite")
    if list(app.rglob("embedded.mobileprovision")):
        raise SystemExit("Provisioned app is not an unsigned review package")
    if list(app.rglob("*.appex")):
        raise SystemExit("Unexpected app extension; review provisioning needs separately")
    executable = validate_plist(plistlib.loads((app / "Info.plist").read_bytes()))
    binary = app / executable
    arch = subprocess.check_output(["xcrun", "lipo", "-archs", str(binary)], text=True).strip()
    if arch != "arm64":
        raise SystemExit("Expected ARM64 device-only binary")
    build = subprocess.check_output(["xcrun", "vtool", "-show-build", str(binary)], text=True)
    if not re.search(r"^\s*platform\s+IOS\s*$", build, re.IGNORECASE | re.MULTILINE):
        raise SystemExit("Mach-O is not the iOS device platform")
    if not any(app.rglob("*.pck")):
        raise SystemExit("Godot game resource pack missing")
    with tempfile.TemporaryDirectory() as tmp:
        payload = Path(tmp) / "Payload"
        payload.mkdir()
        # Preserve executable metadata, symlinks, and Apple bundle structure.
        subprocess.run(["ditto", str(app), str(payload / app.name)], check=True)
        subprocess.run(["ditto", "-c", "-k", "--keepParent", str(payload), str(ipa)], check=True)
    verify_ipa(ipa, app.name, executable)
    print("Validated standard Payload device IPA; still requires local personal signing. No upload.")

if __name__ == "__main__":
    main()
