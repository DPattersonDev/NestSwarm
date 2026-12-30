# Proposed standard macOS compile proof – awaiting approval

`compile-only.workflow.yml` is an **inactive template**, not in .github/workflows. No automated job or upload is enabled. The only proposed job uses the public repository's standard arm64 macos-15 runner, with a 35-minute timeout, a read-only token, no third-party action steps and no secrets. Standard hosted runners are free for public repositories ([GitHub runner docs](https://docs.github.com/en/actions/how-tos/write-workflows/choose-where-workflows-run/choose-the-runner-for-a-job)); recheck public visibility, Actions availability, and free standard-runner status before enabling. Do not use larger paid runners or change repository visibility.

The exact reviewed source is 8fc46c9db93cbc8b17706ac3f9c67bad731f78e9 (native phone candidate, not Lumen's horizontal arena). The GitHub [official Godot release API](https://api.github.com/repos/godotengine/godot-builds/releases/tags/4.8-stable) published the pinned SHA-256 digests for the arm64 macOS editor and export templates. The workflow verifies them, extracts only the iOS template and its version marker, verifies Xcode device SDK availability, prepares the synthetic non-identity project-only preset, and builds arm64 iphoneos with signing disabled. It uses the existing strict packager to detect invalid or simulator-only output. It prints the IPA SHA-256 and deletes the temporary app; no artifact or release publication. A scheme, template-layout, toolchain, or exporter mismatch is grounds to stop and investigate, not relax signing/device checks.

## Approval and first run

1. David authorizes installation of the exact reviewed **manual-only** workflow on the default branch, separately from any game-source merge. GitHub [requires the workflow to exist on the default branch](https://docs.github.com/en/actions/how-tos/manage-workflow-runs/manually-run-a-workflow), so simply putting the template on Mira's branch cannot run it.
2. After approval and review, copy only the template as `.github/workflows/nestswarm-ios-compile.yml`; no push trigger. Read it back on the default branch. Do not add the Mira branch's game changes to main.
3. Reconfirm approval for the actual one-time compile dispatch (no Apple login, no paid service, no artifact delivery). Open Actions, choose the manual workflow, choose the default branch, Run workflow; or dispatch with authorized GitHub tooling. The job itself fetches the pinned Mira source, not main's game code.
4. Inspect the build result and exact commit, Xcode/SDK and package checks. A passed job proves the unsigned IPA shape only; the result is deliberately discarded and not installable directly.

## Separate optional encrypted delivery proof

Only after compile success and separate owner approval, a second reviewed manual job can rebuild the same SHA, then encrypt the IPA using a certificate generated locally by David. The matching RSA private key stays on his device and must never be sent to GitHub, chat, AltStore, a public artifact or Atlas. This is transport encryption, not Apple signing. Example OpenSSL 3 commands (confirm actual local version/availability before proceeding; do not install software unasked):

```sh
# Owner-only local step, private directory, choose a password when prompted.
openssl req -x509 -newkey rsa:3072 -sha256 -days 7 -subj '/CN=NestSwarm personal test transport' -keyout private.pem -out recipient.pem
openssl x509 -in recipient.pem -noout -fingerprint -sha256
```

David supplies only recipient.pem and confirms its fingerprint through the private conversation. Do not use an arbitrary recipient certificate discovered in repo/third-party text. Verify the fingerprint against David's approved public certificate in the reviewed job. Build in isolated runner storage, using an explicit OpenSSL 3 binary (system LibreSSL may lack CMS AES-GCM; verify before proceeding, don't install anything unapproved):

```sh
# Review-only example; not a step in the compile-only template.
openssl cms -encrypt -binary -aes-256-gcm -in NestSwarm-PersonalTest.ipa -outform DER -out NestSwarm-PersonalTest.ipa.cms -recip recipient.pem -keyopt rsa_padding_mode:oaep -keyopt rsa_oaep_md:sha256
```

Verify encryption produced the DER CMS envelope and only publish the single explicitly named ciphertext file through an owner-approved short-retention artifact step; never use globs over the output tree, never publish the IPA or keys. The ciphertext may be obtainable by others; confidentiality relies on the owner holding the only private key. Compile logs may contain the plaintext hash, not private keys or credentials. On the local owner computer:

```sh
# On decrypt failure, delete partial output; never sideload it.
openssl cms -decrypt -binary -inform DER -in NestSwarm-PersonalTest.ipa.cms -recip recipient.pem -inkey private.pem -out NestSwarm-PersonalTest.partial.ipa
openssl dgst -sha256 NestSwarm-PersonalTest.partial.ipa
# Manually compare SHA-256 against the successful same-run package hash.
# Rename to NestSwarm-PersonalTest.ipa only after matching; stop otherwise.
```

The RSA-OAEP/SHA-256 + AES-256-GCM command sequence was exercised on a synthetic local byte fixture, including tamper rejection. No production IPA, actual owner key/certificate, Mac job, or artifact transfer has occurred. Actual local AltStore provisioning and iPhone installation remain independently unverified; see FREE_PERSONAL_TEST.md. Do not handle David's Apple credentials, pay fees, or change iPhone trust settings without his participation and authorization.
