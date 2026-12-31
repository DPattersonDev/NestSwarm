# Mobile Lite Safari review

Review branch from main `1faa2266a9afadec480234c6a9f7ce74f7f94c18`. This is an offline VS AI preview, not the production iOS build. No account, payment, match logic, or native renderer changes.

## Build

1. Use official Godot 4.8 stable and the matching official nonthreaded Web release template; install Python Pillow.
2. From the checkout: `python WebReview/stage_mobile_preview.py --source . --destination /tmp/nestswarm-mobile-stage`. Destination must not exist; source is never modified. Import the staged project using Godot headless editor, then export preset `Safari VS AI Review` into a fresh external folder as `index.html`.
3. Copy `WebReview/assets/*` next to index.html. `python WebReview/finalize_mobile_preview.py /path/to/export/index.html`.
4. Place the export in `game/` beside the existing Windows launchers and a test README. No public deployment.

## What changed

- Web-only staging resizes 68 selected large art textures without touching source art, fixed-coordinate Mavros rig/attack assets or the original Veyra icon. Relevant decoded texture area drops from 106,198,438 to 22,799,360 texels (-78.5%). Some portrait and background sharpness is traded for lower texture cost.
- Web-only high-DPI rendering disabled. The mobile browser should render at logical CSS pixel density, subject to browser/engine behavior.
- Orientation gate delays the large game download until landscape; portrait is a readable Veyra/title/rotation prompt. The game should remain landscape during matches. Native desktop visual and rules remain unchanged. Larger Web-only Home, Play, and difficulty controls on short viewports.
- Game PCK dropped from 104,091,600 to 29,311,728 bytes (-71.8%); the official engine wasm is unchanged at around 32 MB. These are actual artifact/texture measurements, not a physical iPhone FPS claim.

## Verification

Actual desktop WebKitGTK software rendering at 390x780 portrait showed a readable rotation gate with no PCK request; resizing to 844x340 (landscape with simulated toolbars) fetched the PCK, dismissed the gate, loaded menu and sized canvas to 844x340. DPR was 1 on desktop. Staged Godot headless `play_menu_smoke`, `choose_team_review_smoke`, `board_combat_smoke` (zero failures), and `articulated_runtime_smoke` (live simulation winner 2) passed. Physical Safari FPS, true touch gestures, iOS safe-area behavior, and full browser match need real-device verification. Do not merge merely from these checks.
