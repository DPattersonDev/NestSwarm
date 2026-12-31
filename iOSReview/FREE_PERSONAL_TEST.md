# Free personal iPhone testing experiment (not TestFlight)
Owner has no paid Apple membership. This review prepares a device IPA for local personal provisioning, not App Store distribution. Native iOS only; no Mac purchase, payment, Apple enrollment, real signing identity, account credentials, or automatic workflow. No macOS job executed yet; IPA or successful install has not been verified.

## Why the unsigned mode can be attempted
The exact official Godot 4.8-stable Apple embedded exporter source, [editor_export_platform_apple_embedded.cpp](https://github.com/godotengine/godot/blob/4.8-stable/editor/export/editor_export_platform_apple_embedded.cpp#L1745-L1753), checks that the Team ID is nonempty. It inserts the value into the generated project at lines 445–446 and returns in project-only mode before its archive/provisioning call at lines 2234–2255. This is a source inspection, not execution on a Mac. The [header](https://github.com/godotengine/godot/blob/4.8-stable/editor/export/editor_export_platform_apple_embedded.h#L283-L290) specifies xcodeproj when project-only. Godot may still process/sign existing dylibs during generation at lines 2213–2226; this project has no configured custom native plugin in the reviewed preset. If it needs a real identity, stop and report rather than inventing one.

The explicit `--unsigned-local-only` mode uses two **non-identity markers**, UNSIGNABLE and invalid.nestswarm.personaltest. They are never to be used for an Apple portal, registration, provisioning, real code signing, or App Store submission. They are not someone's actual Team ID or App ID. Xcode signing must be disabled. The script rejects synthetic identifiers on the official real-ID route.

## Compile/pack only after David approves the Mac job
Use a disposable project checkout on a standard GitHub macOS runner with official Godot 4.8 stable, matching iOS templates, and current Xcode. Follow the toolchain checks in README.md (including release download checksums), then:
```sh
set -e
# GODOT is the official Godot 4.8 macOS editor executable.
sips -z 1024 1024 WebReview/assets/icon-512.png --out iOSReview/generated-icon.png
python3 iOSReview/prepare_preset.py --disposable-project . --build 1 --unsigned-local-only
"$GODOT" --headless --editor --import --quit
OUT="$(mktemp -d)"
"$GODOT" --headless --export-release "NestSwarm iOS Compile Review" "$OUT/NestSwarm.xcodeproj"
test -d "$OUT/NestSwarm.xcodeproj"
xcodebuild -list -project "$OUT/NestSwarm.xcodeproj"
# Confirm scheme before this command. No -allowProvisioningUpdates or account login.
xcodebuild -project "$OUT/NestSwarm.xcodeproj" -scheme NestSwarm \
  -configuration Release -sdk iphoneos -destination 'generic/platform=iOS' \
  -derivedDataPath "$OUT/DerivedData" ARCHS=arm64 ONLY_ACTIVE_ARCH=NO \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY="" \
  DEVELOPMENT_TEAM="" PROVISIONING_PROFILE_SPECIFIER="" build
# Confirm app basename from Xcode output, then validate exact device product.
python3 iOSReview/package_ipa.py "$OUT/DerivedData/Build/Products/Release-iphoneos/NestSwarm.app" "$OUT/NestSwarm-PersonalTest.ipa"
shasum -a 256 "$OUT/NestSwarm-PersonalTest.ipa"
```
Package script verifies native device metadata, ARM64 iOS Mach-O platform (not simulator), landscape-only and iPhone family, local-review bundle ID, embedded PCK, absence of embedded provisioning profiles/unexpected extensions, and standard ZIP layout Payload/NestSwarm.app with Info.plist and executable. No app upload or networking. If strict checks fail, inspect the generated build; do not relax them silently. No Apple account secrets are needed for this job. The output is unsigned and **cannot be installed directly**.

### Transfer guard
Public GitHub logs/artifacts can be accessible to people other than David. For now do not upload the binary, generate signing credentials, or dispatch a job. A future manual-only job may after explicit approval encrypt the IPA to a David-controlled public encryption certificate/key and upload ONLY ciphertext (never plaintext, keys or IPA to public artifacts/releases). The matching private key stays local and off GitHub; review exact encryption and decryption/checksum procedure with David before enabling artifact delivery. Alternative use a private Mac build environment with access-controlled transfer. Neither artifact delivery mechanism is implemented or run here.

## Local free-account signing
[AltStore Classic official Windows guide](https://faq.altstore.io/altstore-classic/how-to-install-altstore-windows) describes iTunes, AltServer, USB/Wi-Fi pairing, local sign-in, and enabling Developer Mode on iOS 16+. [AltStore release notes](https://github.com/altstoreio/FAQ/blob/main/release-notes/altserver.md) describe opening a standard local .ipa through AltServer's Sideload IPA menu. [AltStore Classic Getting Started](https://faq.altstore.io/altstore-classic/your-altstore) documents seven-day expiry/refresh and Apple's three active sideloaded apps limit (AltStore uses one slot); [error codes](https://faq.altstore.io/altstore-classic/error-codes) distinguish malformed IPA vs signing failure.

Only after separate approval for installation, David can install AltServer from the official source on his MSI, connect/trust his iPhone, sign in personally when prompted, enable Developer Mode himself, and locally select the verified NestSwarm IPA through AltStore/AltServer. No Apple password, verification code, pairing record, provisioning profile or private key should be sent in chat, uploaded to GitHub, or shared with Atlas. Do not disable iOS security protections beyond the platform-supported Developer Mode and user-approved device trust. Free provisioning expires in seven days; refresh through AltStore with AltServer running.

No promise that a truly unsigned Mach-O will be accepted by AltStore; upstream [issue #1034](https://github.com/altstoreio/AltStore/issues/1034) records unsigned binary signing failures. If needed, a separate test may use local credential-free ad-hoc Mach-O signatures via Apple's codesign sign-minus, without any provisioning or false entitlements, then repackage. This is a possible compatibility aid, NOT an Apple developer signature or install permission, and not executed or guaranteed. Stop on failure rather than importing unknown certificates or bypassing protections. AltStore is third-party, not Apple TestFlight.

Physical test remains necessary: native layouts do not inherit CSS-responsive web sizing automatically. Check iPhone model/iOS version, both landscape directions, safe area, character visibility, touch and battle performance before declaring the issue resolved. No public multiplayer or payments; existing account gates OFF.
