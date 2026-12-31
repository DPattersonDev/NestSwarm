# Horizontal arena live review — opt-in only

Based on verified native phone-touch source e6954d844dc0dc2b47bc86b3af7224921167b3e0.
No new or repainted artwork. The existing Vesper arena texture is rotated and
reframed with the existing 32 calibrated stone coordinates. The logical board,
AI, world positions, path reservations, targeting rules, health, attacks,
move speed, timers, and original asset files are unchanged. Original desktop
and normal mobile layouts remain default. The debug-only review flag
`--horizontal-arena-review` requires short/mobile battle mode.

The canvas transform is a uniform +90-degree rotation and scale. Allies
begin on left, enemy on right. Character visual pivots counterrotate so
original sprites/rigs stay upright; facing uses projected movement/target
x direction. Directional projectile, hit, beam and dash visuals remain on
true world vectors. Unit-local status effects/text counterrotate, and leap
arcs/lift use screen-up. Side-only HP rosters flank the arena, round score is
centered above it, and inspection opens a closeable panel while retaining
underlying real range indication. Match results use the existing scrollable
overlay. Placement layout stays unchanged (no logical move/placement changes).

## Tests (Godot 4.8 Linux, native debug simulation)

`tests/horizontal_arena_smoke.gd` runs actual seeded 4v4 in the existing battle
scene and checks every-frame character identity/target/HP/shield/attack count/
position/velocity, all 32 polygon bounds and inverse coordinates, live upright
character pivots, directional projectile screen vector, upright status caption,
side HUD/44px controls, real mouse roster inspection and touch-emulated
battlefield selection, close overlay and actual match result safe bounds.

At 844x340 the active 56-world-pixel figure projects 34.0106 -> 48.6316 px,
about +43.0%. Tharos actual active atlas measured visible-height basis agrees
(48.6317 px horizontal). 844x390 with the existing modeled native safe frame
projects 36.9161 -> 51.6538 px (+39.9%). These are measured Godot transform
projections of actual visual size; not GPU screenshot pixels or device FPS.

For both 844x340 mobile test and 844x390 native-safe-area simulation, both
100% and 75% had zero test failures and byte-identical every-frame baseline/
horizontal trace. Winner team 2, 528 or 760 frames. The screen projection is
therefore separate from deterministic gameplay in these sampled matches.

Commands (Linux example):
```sh
godot --headless --fixed-fps 60 --script res://tests/horizontal_arena_smoke.gd -- --mobile-battle-test 100
godot --headless --fixed-fps 60 --script res://tests/horizontal_arena_smoke.gd -- --mobile-battle-test --horizontal-arena-review 100
# repeat at 75 and swap --mobile-battle-test for --native-phone-test
```

## Actual GUI captures for approval (Windows, fresh review checkout)

Use installed Godot 4.8 editor executable (debug build), not export template.
Create fresh output path; run from the root of this exact review checkout
after importing source. Replace the Godot path with an installed executable.

```powershell
$godot = 'C:\path\to\Godot_v4.8-stable_win64_console.exe'
$captures = Join-Path $PWD 'horizontal-review-captures'
New-Item -ItemType Directory -Path $captures -Force
& $godot --headless --editor --import --quit
& $godot --rendering-method gl_compatibility --resolution 844x340 --fixed-fps 60 --script res://tests/horizontal_arena_smoke.gd -- --mobile-battle-test "--capture-horizontal=$captures" 100
& $godot --rendering-method gl_compatibility --resolution 844x340 --fixed-fps 60 --script res://tests/horizontal_arena_smoke.gd -- --mobile-battle-test --horizontal-arena-review "--capture-horizontal=$captures" 100
Get-ChildItem -LiteralPath $captures
```

Each run captures actual Godot GUI frames 2, 180 and 300 as PNG
(`arena-vertical-1-2.png`, `arena-horizontal-1-2.png`, etc.). Frame 2 shows
the original formation, frames 180 and 300 active combat. These captures
are the visual approval input before locking the redesign; do not assume
the earlier concept or trace-derived reconstruction is a real screenshot.
This cloud environment denied Xvfb's local Unix display socket; headless
Godot cannot provide a reliable visual capture. Actual GPU render, physical
device performance/safe-area, and visual evaluation remain pending.

### Portable graphical capture runner

Use `WebReview/capture_horizontal.ps1` on a **fresh review checkout**, not the
main working tree. It accepts the installed Godot 4.8 console executable,
creates a new output directory, performs only a local import and two GUI
battle runs, checks all six expected PNGs are nonempty, and compares the
every-frame gameplay trace. No networking, server, upload or overwrite.
For example:

```powershell
.\WebReview\capture_horizontal.ps1 -GodotConsoleExe 'C:\Godot\Godot_v4.8-stable_win64_console.exe'
```

The script is intentionally a graphical run; a headless dummy renderer cannot
produce approval evidence. Linux cloud capture was attempted using the real
X11/Compatibility entry point, but no X11 or Wayland display was available.
There is no local installed Web export template or Chromium executable on
this cloud session. No screenshot was produced; visual approval still waits
for a graphical computer.

### Compact phone responsive review (Lumen)

At 568×260 landscape, the old live candidate's side buttons were only
34.2 display px tall (8 out of 8 failed the 44px test). The review now chooses
minimum target height from available CSS/native display points, independent
of framebuffer DPI, and ensures a minimum readable side-label font. The
side panels widen only when the labels require it; the current 844×340 board
scale remains 48.63px per nominal 56 world-px figure. Inspection close and
scrollable result actions receive the same minimum targets; no gameplay,
underlying board, arena art, sprite, placement, desktop or default vertical
changes.

`--compact-phone` exercises 568×260 modeled Web and 667×320 modeled native.
The real Godot fixed-step battle and read-only inspection tests now also
check that all 32 hex polygon bounds are unobstructed by side panels/score,
the close action reaches 44px, and result buttons scroll completely into
view. All eight baseline/horizontal pairs at 100% and 75%, across
844×340 Web / 568×260 Web / 844×390 native-safe / 667×320 native-safe passed
with zero failures, byte-identical every-frame target, HP, shield, attack,
position and velocity traces, 528 / 760 frames and winner team 2. The
compact figures projected 26.00 → 37.19px (Web) and 30.28 → 40.12px
(native-safe); physical iPhone and real font/FX rendering remain unverified.

The PowerShell capture runner was source-reviewed only because Windows
and the graphical display are not available to this cloud session.
