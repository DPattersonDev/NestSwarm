# Vale: Anttalope + Scolyra animation lane

Long-lived branch `atlas/animation-vale`. Review only; original gameplay data and fallbacks retained. All characters have existing named motion profiles; checklist refers to articulated upgrades, not basic motion availability.

| Character | Work |
|---|---|
| Droven | Pending grounded chop rig |
| Kaelor | Pending dual-blade rig |
| Nyxis | Pending rigid rifle/aim rig |
| Syrra | Pending rigid blade reconstruction (earlier warped-blade study rejected) |
| Velkara | Pending crescent caster rig |
| Mordrax | Pending heavy punch rig |
| Scyrix | Pending cleaver rig |
| Nyzara | Second articulated review: fast low coil, rigid claw cut and raised front boot |
| Veltrix | First articulated review candidate: rigid crossbow and solved stance |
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
- Dynamic direction changes, alpha seam playback, and physical mobile FPS still need visual/device QA. Next Syrra original rigid blade, then remaining Anttalope/Scolyra roster.
