# NestSwarm native iPhone build readiness (review, not an installable app)

Snapshot based on approved main 1faa2266a9afadec480234c6a9f7ce74f7f94c18. This branch adds a native build preparation tool, sensor-landscape setting, and a feature-specific VS AI-only Play menu guard. It does not change combat, the desktop menu, account gates, currency or existing Web export preset. No signing credentials, real Apple identifiers, active workflow, IPA, TestFlight upload, release, or artifact publication are included.

## Choose a route

- Recommended: a standard GitHub-hosted macOS runner with Xcode for build automation; standard runners are free on this repository while it remains public. Before enabling CI, review its logs and security: use a manual-only workflow, read-only repository permissions, no account secrets or signing during the initial compile-only run, no uploads/artifacts. Workflow dispatch requires an approved workflow on the default branch; the commands below are intentionally not installed or triggered by this review.
- Actual phone install: the owner completes Apple Developer Program enrollment (currently $99/year in the US), registers the bundle ID and app record in App Store Connect, and configures distribution signing securely. Then build/sign on a Mac runner and use internal TestFlight for the owner. External tester invitations and review are separate. No public app launch required.
- Free Apple Account + Personal Team is an alternative if the iPhone can be connected to a physical Mac with Xcode. It does not enable TestFlight; free provisioning has periodic renewal/limits. A hosted runner cannot directly pair with David's physical iPhone.

## Compile-only runbook

Use a clean disposable checkout of this reviewed commit, not the development checkout. On a Mac or approved macOS CI job, install the **official Godot 4.8 stable** macOS editor and matching iOS export template from the official release (verify matching versions and release checksums). Keep downloads outside the project; install official templates via Godot's Manage Export Templates (or place extracted templates in the version-specific Godot export_templates directory). Run `xcodebuild -version`, `xcode-select -p`, and `xcrun --sdk iphoneos --show-sdk-path`. Select a current Xcode meeting Apple's SDK requirements. Do not run CI yet.

For official signing/Apple distribution use a real Apple Team ID and Bundle ID. For the separate credential-free personal sideloading experiment, see FREE_PERSONAL_TEST.md; synthetic identifiers must never be used in Apple provisioning or submissions. Set the actual authorized values in the build environment as `APPLE_TEAM_ID` and `APPLE_BUNDLE_ID` (never in source or public logs). Export credentials and private keys must never appear in the repository. This script does not need or handle signing keys.

In the disposable checkout root:
```sh
# Use the exact downloaded official editor executable.
GODOT=/path/to/Godot.app/Contents/MacOS/Godot
"$GODOT" --version
# Preserve the approved exact Veyra crop; resize for Apple icon requirements.
sips -z 1024 1024 WebReview/assets/icon-512.png --out iOSReview/generated-icon.png
python3 iOSReview/prepare_preset.py --disposable-project . --build 1
"$GODOT" --headless --editor --import --quit
# Fresh output OUTSIDE the checkout; no previous generated project is deleted.
OUT="$(mktemp -d)"
"$GODOT" --headless --export-debug "NestSwarm iOS Compile Review" "$OUT/NestSwarm.xcodeproj"
test -d "$OUT/NestSwarm.xcodeproj"
xcodebuild -list -project "$OUT/NestSwarm.xcodeproj"
# Confirm the target/scheme shown by -list; replace NestSwarm below if necessary.
xcodebuild -project "$OUT/NestSwarm.xcodeproj" -scheme NestSwarm \
  -configuration Debug -sdk iphoneos -destination 'generic/platform=iOS' \
  -derivedDataPath "$OUT/DerivedData" CODE_SIGNING_ALLOWED=NO build
```
Godot 4.8 project-only export selects the .xcodeproj extension; it deliberately skips archive/IPA generation. **An unsigned successful compile cannot be installed on an iPhone.** The actual export and Xcode compile remain unverified until a real macOS run. If export options differ, inspect the official 4.8 editor's iOS preset and deliberately adjust; never remove signing guards to force a successful result. Do not expose output from a public workflow.

## Next approvals and native test gates

1. Owner confirms enrollment path, real App ID, and bundle display name NestSwarm. The existing native project name remains unchanged here, to avoid desktop save-path changes; check generated Info.plist display name and adjust iOS-only if needed. Verify generated icon is opaque 1024x1024 RGB derived from existing original artwork, not new art. Verify generated Info.plist supports both landscape orientations, no portrait; check iPhone target family.
2. Approve manual unsigned Mac compile. Keep base mobile renderer for actual hardware; simulator needs Compatibility and is not a device performance proxy. Review SDK/target minimum version and privacy manifests. Local/guest mode only, no live signup, payments, outside telemetry, or public multiplayer. Do not commit generated identifiers, Xcode projects, secrets or artifacts.
3. After signed distribution setup is explicitly authorized, create reproducible private signing and TestFlight internal-only path. Never place signing secrets in a public workflow. Apple account owner completes identity verification and payment. Verify install on David's actual iPhone, not merely Xcode linking.
4. First-run physical QA: force landscape both directions, compare safe areas, character visibility, controls, home/draft/placement/combat/sacrifice/upgrades, app interruption/resume and local profile persistence. Native mobile layouts must separately use appropriate device viewport sizing (the Web-only CSS fixes in other review branches do not automatically apply to native iOS). Compare actual FPS and loading; don't claim lag resolved until measured on phone.

## Official references

- Godot 4.8 iOS export: https://docs.godotengine.org/en/4.8/tutorials/export/exporting_for_ios.html
- iOS export options: https://docs.godotengine.org/en/4.8/classes/class_editorexportplatformios.html
- GitHub runners: https://docs.github.com/en/actions/how-tos/write-workflows/choose-where-workflows-run/choose-the-runner-for-a-job
- Apple enrollment: https://developer.apple.com/help/account/membership/program-enrollment
- TestFlight internal testers: https://developer.apple.com/help/app-store-connect/test-a-beta-version/add-internal-testers
