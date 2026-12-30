#!/usr/bin/env python3
"""Prepare an iOS project-only export in a DISPOSABLE checkout. No signing/CI/upload."""
import argparse
import os
from pathlib import Path
import re

PRESET = """[preset.{n}]
name="NestSwarm iOS Compile Review"
platform="iOS"
runnable=false
dedicated_server=false
custom_features="ios_compile_review"
export_filter="all_resources"
include_filter=""
exclude_filter="tests/*,*.md,*.csv,*.translation,iOSReview/*"
export_path=""
script_export_mode=2

[preset.{n}.options]
architectures/arm64=true
application/app_store_team_id="{team}"
application/bundle_identifier="{bundle}"
application/short_version="0.1.0"
application/version="{build}"
application/targeted_device_family=0
application/export_project_only=true
application/export_method_debug=1
application/code_sign_identity_debug=""
application/code_sign_identity_release=""
application/delete_old_export_files_unconditionally=false
icons/icon_1024x1024="res://iOSReview/generated-icon.png"
icons/app_store_1024x1024="res://iOSReview/generated-icon.png"
"""

def render(existing, team, bundle, build, unsigned_local_only=False):
    if unsigned_local_only:
        # Non-identity project-generation markers, never provisioning values.
        team, bundle = "UNSIGNABLE", "invalid.nestswarm.personaltest"
    elif team == "UNSIGNABLE" or bundle.startswith("invalid."):
        raise ValueError("Synthetic identifiers are restricted to --unsigned-local-only.")
    if not re.fullmatch(r"[A-Z0-9]{10}", team):
        raise ValueError("Set the actual Apple Team ID (10 uppercase letters/digits).")
    if not re.fullmatch(r"[A-Za-z0-9-]+(?:\.[A-Za-z0-9-]+)+", bundle):
        raise ValueError("Set your actual registered reverse-DNS App ID.")
    if not re.fullmatch(r"[1-9][0-9]*(?:\.[0-9]+){0,2}", build):
        raise ValueError("Use a unique numeric build number.")
    if "NestSwarm iOS Compile Review" in existing:
        raise ValueError("Preset already exists; use a fresh disposable checkout.")
    nums = [int(n) for n in re.findall(r"^\[preset\.(\d+)\]$", existing, re.M)]
    return existing.rstrip() + "\n\n" + PRESET.format(n=max(nums, default=-1)+1, team=team, bundle=bundle, build=build)

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--disposable-project", type=Path, required=True)
    parser.add_argument("--build", required=True)
    parser.add_argument("--unsigned-local-only", action="store_true", help="Use synthetic markers; generate project only, no Apple account/signing")
    args = parser.parse_args()
    root = args.disposable_project.resolve()
    project = (root / "project.godot").read_text()
    if "window/handheld/orientation=4" not in project:
        raise SystemExit("Missing landscape-only review setting")
    if not all(s in project for s in ("account_requests_enabled=false", "account_recovery_enabled=false")):
        raise SystemExit("Account gates must remain disabled")
    if not (root / "WebReview/assets/icon-512.png").is_file():
        raise SystemExit("Approved original Veyra icon missing")
    icon = root / "iOSReview/generated-icon.png"
    if not icon.is_file():
        raise SystemExit("Generate opaque 1024x1024 icon from approved Veyra crop as documented")
    header = icon.read_bytes()[:29]
    if len(header) != 29 or header[:8] != b"\x89PNG\r\n\x1a\n" or int.from_bytes(header[16:20], "big") != 1024 or int.from_bytes(header[20:24], "big") != 1024 or header[25] != 2:
        raise SystemExit("Generated icon must be a 1024x1024 RGB PNG without alpha")
    path = root / "export_presets.cfg"
    try:
        output = render(path.read_text(), os.environ.get("APPLE_TEAM_ID", ""), os.environ.get("APPLE_BUNDLE_ID", ""), args.build, args.unsigned_local_only)
    except ValueError as err:
        raise SystemExit(str(err)) from None
    path.write_text(output)
    print("Prepared iOS project-only export preset; no signing or distribution.")
    if args.unsigned_local_only:
        print("Synthetic identifiers are NOT valid Apple provisioning credentials; compile only with CODE_SIGNING_ALLOWED=NO.")

if __name__ == "__main__":
    main()
