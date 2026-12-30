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
| Nyzara | Prior preliminary cutout exists; refine next, avoid duplicate claw/tail, planted gait |
| Veltrix | First articulated review candidate: rigid crossbow and solved stance |
| Thesira | Pending injector rig |

## Session 1 — Veltrix

Imported only Veltrix's original cutout from prior roster-B review, then removed duplicated full silhouette behind individual layers (3px overlap at cutout edges). Rigid aim/weapon hierarchy; measured boot points, two-link leg IK and stable crouch during crossbow discharge; exact real attack-release API unchanged. 70px tall rest figure, 56px in hex battle; authored control is cosmetic. No common controller changes. This single-view art still has occluded anatomy/cutout seams and requires actual playback visual inspection, especially weapon edges and shoulder/hip transitions; not a final quality or phone FPS claim.

Godot 4.8 tests:
- `godot --headless --path . --script res://tests/vale_veltrix_ik_smoke.gd` — 10,203 stride samples at 48/78/96 world px/s, 221 attack samples; max solved toe error .000068 source px, adjacent stance slip .000252 source px, zero reach clamps, rigid weapon span error .000046 source px.
- `godot --headless --fixed-fps 60 --path . --script res://tests/vale_veltrix_runtime_smoke.gd -- 100 baseline`; repeat candidate and 75. Baseline removes Veltrix rig only, preserving approved Mavros; actual 4v4 candidate walks/attacks, same sampled HP/attack/position traces and winner 2 at 529/761 frames respectively.
- No rendered playback, dynamic speed/facing-change plant claims or physical mobile test. Next: Nyzara cutout correction and genuine locomotion, then return for Veltrix rendered seam review.

No merge into main.
