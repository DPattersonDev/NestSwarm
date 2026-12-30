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
