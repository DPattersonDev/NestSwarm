# Vale: Anttalope + Scolyra animation lane

Long-lived branch `atlas/animation-vale`. Review only; original gameplay data and fallbacks retained. All characters have existing named motion profiles; checklist refers to articulated upgrades, not basic motion availability.

| Character | Work |
|---|---|
| Droven | Fourth articulated review: alternating rigid gauntlet chop, Territorial Guard and Dominant Territory cues |
| Kaelor | Pending dual-blade rig |
| Nyxis | Fifth articulated review: rigid rifle, steady aim and recoil, actual Acid Shot/Corrosive Volley cues |
| Syrra | Third articulated review: rigid mantis weapon, rapid grounded recovery, actual Ambush/Apex cues |
| Velkara | Pending crescent caster rig |
| Mordrax | Pending heavy punch rig |
| Scyrix | Pending cleaver rig |
| Nyzara | Second articulated review: fast low coil, rigid claw cut and raised front boot |
| Veltrix | First articulated review, third-session residual alpha reassignment, rigid crossbow and solved stance |
| Thesira | Pending injector rig |

## Session 1 — Veltrix

Imported only Veltrix's original cutout from prior roster-B review, then trimmed residual overlapping alpha behind individual layers, retaining a 3px edge overlap (prior core was already largely segmented). Rigid aim/weapon hierarchy; measured boot points, two-link leg IK and stable crouch during crossbow discharge; exact real attack-release API unchanged. 70px tall rest figure, 56px in hex battle; authored control is cosmetic. No common controller changes. This single-view art still has occluded anatomy/cutout seams and requires actual playback visual inspection, especially weapon edges and shoulder/hip transitions; not a final quality or phone FPS claim.

Godot 4.8 tests:
- `godot --headless --path . --script res://tests/vale_veltrix_ik_smoke.gd` — 10,203 stride samples at 48/78/96 world px/s, 221 attack samples; max solved toe error .000068 source px, adjacent stance slip .000252 source px, zero reach clamps, rigid weapon span error .000046 source px.
- `godot --headless --fixed-fps 60 --path . --script res://tests/vale_veltrix_runtime_smoke.gd -- 100 baseline`; repeat candidate and 75. Baseline removes Veltrix rig only, preserving approved Mavros; actual 4v4 candidate walks/attacks, same sampled HP/attack/position traces and winner 2 at 529/761 frames respectively.
- No rendered playback, dynamic speed/facing-change plant claims or physical mobile test. Next after Nyzara: Syrra rigid blade and return for Veltrix rendered seam review.

No merge into main.


## Session 2 — Nyzara

Refined original preliminary segmented layers rather than replacing the character. Distinct fast stride, low anticipatory coil, rising rigid claw, front boot lift at release and replant during recovery. Tail/chain is a modest rigid secondary sway, not a segmented flexible chain yet. Source art retains hidden-anatomy/contour limitations; no finished-level visual claim. No common controller changes.

- `godot --headless --path . --script res://tests/vale_nyzara_ik_smoke.gd` passed 8,403 stride samples at 64/105/125 world px/s, 221 attack samples; solved toe error .000063 source px, stance slip .000252, no reach clamp, rigid claw span .000046.
- `godot --headless --fixed-fps 60 --path . --script res://tests/vale_nyzara_runtime_smoke.gd -- 100 baseline walk`, repeat candidate, 75, and attack trial. Two separate real battles exercise visible walk (before being defeated) and visible attack (after an assassin dash). Candidate/baseline trace samples exactly equal, walk trial winner2 474/634 frames, attack trial winner1 662/889. Baseline removes Nyzara only; Veltrix and Mavros remain enabled.
- Dynamic direction changes, alpha seam playback, and physical mobile FPS still need visual/device QA. Then Syrra original rigid blade and remaining Anttalope/Scolyra roster.


## Session 3 — Syrra + Veltrix seam polish

Syrra uses eight exclusive source-portrait layers from the original art at 373×560; generator `AnimationReview/vale_syrra_cut.py` preserves exactly the rest alpha and visible RGB on recomposition. The entire large mantis blade/forearm uses a rigid joint, not a mesh warp. Unique low coil, rising body weight shift, high lifted front boot during the real released slash, and quick 0.19s stride (not simulation speed). Read-only actual Ambush Leap pending-hit flag holds a compact blade stance; actual Apex Pounce used flag triggers one short visual blade/claw flourish, without extra damage, movement, flags, timing or common controller changes. Fresh headless transform inspection used existing layers on a neutral background; silhouette and blade remain coherent at seven sampled poses, but source-view hip/shoulder seams need continued refinement, full GPU playback and phone/device verification.

- `godot --headless --path . --script res://tests/vale_syrra_ik_smoke.gd` — 8,403 stride samples at 60/97/127 world px/s plus 221 attack samples passed. Solved toe max .0000864 source px, adjacent nominal constant-speed stance actual slip max .000489 source px, zero reach clamps, rigid blade span error .000092 source px.
- `godot --headless --fixed-fps 60 --path . --script res://tests/vale_syrra_runtime_smoke.gd -- 100 baseline walk`; repeat candidate, 75; repeat with `attack` and `attack apex`. Actual 4v4, complete per-frame HP/shield/attack count/target/alive/positions/velocities/ability flags and winner traces identical across 12 runs. Walk trial winner2 513/687 frames, attack trial winner1 610/893, Apex trial (legitimate special upgrade against original backline characters) winner2 858/1130. Candidate observed visible walk, attack, confirmed release for both speeds in all trials; rush cue matched real flag in walk + Apex trial, actual Apex flag and blade cue observed in upgraded trial at both speeds. False legacy status for baseline visual rig intentionally removed.
- Veltrix: reassign four residual core alpha islands to existing rigid crossbow, front thigh and coat (no source art replacement). Rest recompose changes only five of 89,310 nontransparent RGBA pixels; sampled neutral-background headless transform reconstruction no longer shows prior stray thigh sliver. Existing IK check passed (10,203 +221 samples, same numerical error bounds), prior actual 4v4 candidate/baseline traces repeated identical at 100/75, winner2 529/761 frames. This does not prove confirmed ranged release on current base: shared runtime only confirms the melee branch. Aster is evaluating that minimal independent shared fix; do not duplicate on Vale. Re-check Veltrix after shared integration.
- No GPU clip, no claim of dynamic-facing exact stance planting or physical FPS, no main merge. Next: Nyxis rigid aim/rifle or Droven grounded chop, then refine Syrra seams and Nyzara chain.



## Session 4 — Droven

New eight-part cutout directly from the original 467×560 armoured portrait, with reproducible `AnimationReview/vale_droven_cut.py`. Rest alpha and visible RGB reconstruct exactly. Both huge gauntlet/arm silhouettes are individual rigid pieces; alternate leading left/right heavy chop based on the existing attack count, braced supporting arm, compact grounded weight shift, shorter 0.26s cosmetic stride. Read-only actual Territorial Guard cooldown start triggers brief outward blade flare, and the real Dominant Territory one-shot flag triggers a longer two-blade brace. No shared controller or combat logic modifications. An isolated neutral-background reconstruction of actual headless transforms at seven sampled poses showed the revised pixel ownership removed the earlier detached toe fragment; source-view shoulder/elbow and behind-skirt seams remain subject to actual GPU and mobile visual QA.

- `godot --headless --path . --script res://tests/vale_droven_ik_smoke.gd` — 8,403 stride samples at 40/63/90 world px/s +221 attack, solved toe error max .000126 source px, adjacent constant-speed plant slip .000489, zero reach clamps, both rigid gauntlet span error .000061 source px.
- `godot --headless --fixed-fps 60 --path . --script res://tests/vale_droven_runtime_smoke.gd -- 100 baseline regular`; repeat candidate/75 and territory. All eight actual 4v4 runs pass. Full per-frame HP, shields, attack counts, alive status, targets, position, velocity, actual guard activation count and special flag traces byte-identical baseline/candidate. Regular winner2 876/1161 frames; legitimate Dominant Territory-upgraded trial winner2 876/1167 frames. Candidate visibly walked and both left/right confirmed chop releases occurred at both speeds; one actual guard activation and visual cue observed, actual Territory flag and brace observed in upgraded matches.
- During exploratory testing a single 75% cooldown-ready boolean differed at exact expiry frame 542, despite identical HP/targets/positions/velocity/outcome. Combat timestamps initialize to system ticks, so equality at decimal boundary can differ. The final rig detects new actual cooldown deadline (read-only, never adjusts it), and final traces compare the actual activation count rather than the raw readiness sample. No gameplay drift claim beyond tested scenarios.
- Next: Nyxis rigid rifle or Kaelor dual blade, further seam/limb and device QA. Keep active branch cumulative, review only; no main merge.

## Session 5 — Nyxis (Dec31 final sprint)

Parent main `0d1c97ff1b1a3dae1ae1dcaed68ba0cc1a9ae493` already contains Vale session 4, so this lane safely fast-forwards to it before adding this one new candidate. Main already includes the shared real ranged release callback; this change does not modify it. Original 373×560 portrait split into seven exclusive parts, using reproducible `AnimationReview/vale_nyxis_cut.py`; rest source alpha and visible RGB reconstruct exactly. Integral rifle, support grip and near arm use a single rigid pivot; measured toe anchors and two-link legs keep the gait grounded while aim rises, holds through the actual confirmed release, and recoils. Read-only actual Acid Shot activation counter triggers a short rifle accent; an equipped Corrosive Volley adds a longer accent every second actual activation. No gameplay changes, no balance changes, no shared file modifications beyond this checklist.
- `godot --headless --path . --script res://tests/vale_nyxis_ik_smoke.gd`: 8,403 constant-speed stride samples at 40/70/90 world px/s and 221 attack samples. Max toe error .0001223 source px, stance slip .0002517, zero reach clamps, rigid rifle span error .0000611.
- `godot --headless --fixed-fps 60 --path . --script res://tests/vale_nyxis_runtime_smoke.gd -- 100 baseline regular`; repeat candidate and 75, and both modes with volley. All eight actual game scene 4v4 runs exit 0, complete frame traces byte-identical baseline/candidate for HP, shield, attack count, alive, targets, position, velocity, acid counter and equipped special. Winner1 frame592 at 100% and frame784 at 75% for both regular and legitimately special-equipped battles. Candidate rig observed visible walk, actual ranged release, both Acid Shot cues and one volley cue in upgraded matches at both speeds; other integrated rigs retained.
- Neutral-background reconstruction of eight actual Godot headless transforms (not GPU video) showed coherent rifle placement, improved toe/shoulder component ownership and stable silhouette. Some narrow inner skirt cuts and arm/chest seams remain exposed on moved single-view illustration; visual polish/device performance and variable-speed/facing plant remain unverified. Not TFT-level quality, not a replacement for full animation QA.
- Five of ten articulated candidates complete. On future resumption, Kaelor dual-blade next, then remaining four and seam/deformation polish. No further roster work this sprint; no merge.
