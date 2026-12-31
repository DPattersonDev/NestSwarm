# Aster — Vesper and Lepidra animation lane

Single persistent review branch: atlas/animation-aster. Main and approved sprites are untouched. Candidate rigs are cumulative, not individually approved; existing atlas remains for hit/death and unavailable rigs. No gameplay/stat changes.

| Faction | Character | Status / next pass |
|---|---|---|
| Vesper | Veyra | Recovered weighted spear and planted stride from f3841cf; seam/feather and changing cadence remain |
| Vesper | Melora | Second batch: attached staff, forward cast, planted stride, torso clipping; seam/real renderer review pending |
| Vesper | Tharos | Second batch: twin hook sweep, planted stride, torso clipping; seam/real renderer review pending |
| Vesper | Aurex | Third batch: 11 original-atlas polygon joints, needle extension, planted stride and wing cues; rendered seam review pending |
| Vesper | Zekrin | Original atlas only; inspect body/weapon before authoring |
| Lepidra | Mavros | Approved V3 remains unchanged; further polish after unrigged roster |
| Lepidra | Solvyr | Recovered 576-vertex shader variant from 75315aa; silhouette fidelity and planted stance still pending |
| Lepidra | Lunara | Original atlas only; inspect art and attack identity |
| Lepidra | Noctren | Original atlas only; inspect art and attack identity |
| Lepidra | Vorren | Original atlas only; inspect art and attack identity |

Recovered Veyra and reduced Solvyr only; no unrelated changes from older branches. First joint seeded combat test disables Veyra/Solvyr only in baseline mode, keeps approved Mavros, and compares TRACE/RESULT at 100%/75%. Geometry-only prior results do not establish rendered quality or phone performance. Shader vertex density reduction from 2116 to 576 measured previously in software renderer; no physical device FPS claim.

## First batch verified — December 30
Godot 4.8 import no script errors. Veyra leg-fit exits once both legs are already reachable, instead of unconditional 12 passes. 4803 samples max planted slip 0.0001024 source px, intended foot error 0.0000629, reach clamp 0. Attack rear/lead errors .0000464/.0000381, spear forward 84.3475 source px. Both candidate rigs visible walking and attacking in live headless combat; Veyra release observed, 56px battle height. Combined baseline/candidate TRACE/RESULT byte-identical 100% 609 frames and 75% 789 frames, team 2 winner. No rendered GPU or physical mobile verification this session. Next: Melora cutout refinement, then Tharos, then first unrigged Aurex. Keep working independent of approval; no main merge.


## Second batch — December 30 afternoon
Melora and Tharos build on the original cutout study (72c64b8), not substituted art. Melora's staff is parented to the carrying arm, and the other arm extends for the existing ranged launch. Tharos retracts then sweeps both hooks with a lead step. Existing specials, damage, projectile wait, and hit/death fallback remain unchanged. Body-only shaders clip leftover disconnected idle outlines/hooks without editing source PNGs; an analytical reconstruction of actual node transforms showed fewer ghost fragments, but real Godot rendering, GPU mask compilation/performance and remaining seams are not verified.

- Both rigs: 4,803 stride samples (48, 70, 96 px/s) plus 221 attack samples each. Worst planted slip .0001304 source px; endpoint error Melora .0000596/Tharos .0000519; attack foot error .0000767/.0000496; staff/hook pivot error zero; forward hand movement 60.80/84.76 source px. This is geometry, not render quality.
- Shared release fix: the old melee-only confirmation left ranged articulated rigs at .069 forever. Move the exact confirmation immediately after the existing .07 wait/validity guard, before projectile/melee dispatch. No new timer, callback, damage, or stats; separate commit for clean integration. Verified actual Melora/Tharos both walk, attack and release; prior-release baseline vs new candidate traces match byte-for-byte at 100% (530 frames) and 75% (715 frames), same winner 2.
- Prior cumulative Veyra/Solvyr 100% 609 and 75% 789 frames traces unchanged, observed walking/attacking, Veyra release. Approved Mavros articulated smoke PASS. Fresh import finished; earlier cloud disconnected so rebuilt and retested exact working source. Headless renderer cannot verify actual shader visuals/FPS.
- Reproduce: `godot --headless -s tests/aster_vesper_pose_smoke.gd`; `godot --headless --fixed-fps 60 -s tests/aster_vesper_runtime_smoke.gd -- 100 baseline` vs candidate; repeat 75. Earlier comparison additionally restored previous-release scripts/character.gd in baseline then restored candidate before tests.
- Next: Aurex original atlas and distinct motion, then Zekrin/Lunara; revisit Melora/Tharos visual seams at actual rendered battle scale. Keep moving; no main merge.


## Third batch — December 30 afternoon
Aurex is a new original-atlas 11-part polygon rig authored from the existing first atlas cell, with no modified/new raster textures. Two arm joints carry the actual green-needle gauntlet from low rest to forward launch; he braces the rear foot, leans into the shot then recovers, while lower wing and cloth joints respond subtly. Cutout polygons retain the lower-wing silhouette and avoid overlapping the original green needle region as far as possible. Existing original atlas remains hit/death/fallback, and the shared melee/ranged release fix from the preceding commit supplies real FX timing.

- 11 valid triangulated source polygons; no UV outside first cell. 4,803 stance samples at 48,72,96 px/s plus 221 attack samples: planted slip .0001365 source px, endpoint .0000738, attack foot .0000629, forward needle tip movement 250.04 source px, reach clamp zero. This is mechanical endpoint validation, not rendered fidelity.
- Actual seeded 4v4 shows Aurex walk, attack, real release and follow-through after .12, figure 56px high. At 100% 609 frames and 75% 789 frames, both team2 and byte-identical TRACE/RESULT without/with Aurex. Original stats and all other candidate rigs unchanged.
- Reviewed a non-rendered reconstruction of exact joint transforms and original pixels for the silhouette; not a Godot screenshot. Remaining minor polygon overlap/occluded seam refinement and actual mobile renderer performance must be reviewed. No claim of finished-quality graphics, no main merge.
- Tests: `tests/aster_aurex_pose_smoke.gd` and `tests/aster_aurex_runtime_smoke.gd` at 100/75 baseline/candidate. Prior joint test counts updated for Aurex; other roster rigs keep their own tests. Next: Zekrin then Lunara, with visual revision of Aurex/Melora/Tharos when actual renderer available.

## Final December 31 sprint — native Godot tooling
Fast-forwarded only this lane to approved main 0d1c97f (confirmed ancestor). Bounded Veyra-only editable Skeleton2D/Bone2D/AnimationPlayer/AnimationTree proof under `Art/Rigs/Veyra/Native`; original driver remains default, explicit `--veyra-native-skeleton` opt-in with fallback. 14 bones, 4 editable clips, baked editor leg keys, original texture cutouts. Direct editor-preview sampling .0000315 source px foot error, runtime attack .0000483, walking .0000629 / slip .0001024, exact release spear tip and rigid weapon. Actual 100/75 matches every-frame HP/shield/target/positions/attacks traces byte-identical 609/789; actual hit plus explicit shield/damage fixture same gameplay values and visible pose cue. CPU-only medians 2788/4029µs for 221 old/native pose samples; native did not win speed, editor workflow is the practical gain. Real GPU/device & visual refinement remain unverified. Read Native/README.md for editor workflow, decision and tests. Keep stable incumbent for portfolio handoff; no wholesale conversion/main merge.
