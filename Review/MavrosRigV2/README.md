# Mavros refined articulated movement V2 — review only

Second rig iteration following the first proof at 3850e1117507932fcd5c1555a52a176df355c9c5. Original production remains unchanged (merged main a294eac). V2 is an isolated review only; no new art has been approved for installation.

## Improvements
- Actual 2-bone foot IK locomotion, not a changed sprite frame or a whole-card bob. At normal 84px/s input and slower 63px/s input, stance toes remain stationary in world coordinates as the camera follows the moving hero; the other foot lifts, swings and rolls into contact. Independent knee articulation, longer stride and chest lean/feather response. Start acceleration and braking smoothly blend into ready. Steady run cycle 0.40s, 50% stance; speed drives stride length. The start/brake blend is visually eased rather than claimed to be perfectly motion-captured; the stationary-foot guarantee is specifically measured during steady running.
- More powerful attack anticipation, weight shift and a real lead-foot step. The lead toe lifts and travels forward 34 source pixels during anticipation, plants exactly at the logical .07s release, remains planted through .15s, then returns during .22s recovery. Rear toe stays fixed while the heel rolls. This is a local cosmetic lunge, not a new movement ability, range change or gameplay relocation.
- A genuine alternative rear-three-quarter torso surface cut from the already-approved attack frame 13. Only the torso changes view at a foreshortened transition; shoulders move to match the turned anatomy, with all limb joints and the rigid spear continuously solved. No alternate full-frame sprite or whole-body rotation. This is not yet a fully continuous 3D spin.
- Source-accurate shoulder and knee armor caps overlap rotating cut edges, and the back-thigh mask removes duplicated trailing coat pixels. The 22 joint layers + one alternative torso surface retain the identity, colors, weapon, and original artwork. Narrow hidden areas remain locally inferred as in the previous proof.
- Robust rigid two-hand weapon constraints: analytically project weapon center into the intersection of both arm reach discs. Clamp unreachable spear angles to the last feasible angle, not stretched arms or broken grip. No attack delay, damage, stats, movement speed or range changes.

## Review fixture

The left panel instantiates the real existing Character scene and its production CharacterAnimation controller with Mavros's actual data. The right panel uses only this candidate rig. Both receive the same camera-locked locomotion velocity and logical attack marker; physics/AI/damage are disabled by the standalone fixture. The scrolling ground represents the same real base movement input in both panels; the hero stays centered for comparison, not a live combat match. Each panel includes enlarged figure and 56px arena scale. Normal, 75% and 40% inspection speeds use actual Godot time scaling; .07s release, .22s visual window, .95s base cadence unchanged.

From repository root:
```
godot --headless --editor --path . --import --quit
godot --headless --path . --script res://Review/MavrosRigV2/refined_rig_test.gd
godot --path . res://Review/MavrosRigV2/MavrosRigRefinementPreview.tscn
godot --path . res://Review/MavrosRigV2/MavrosRigRefinementPreview.tscn -- pace75
godot --path . res://Review/MavrosRigV2/MavrosRigRefinementPreview.tscn -- study
```

Tested 221 attack milliseconds, 180 idle samples, 3,202 steady movement samples at 84/63px/s and 362 eased transition samples. Actual transformed endpoint maximum hand error 0.000044 source px, foot error 0.000069 source px, max actual toe error 0.000137 source px, steady stance slip 0.000111 source px, attack planted toe error 0.000063 source px, zero unreachable poses. Tests inspect actual transformed toe positions, not just desired IK positions. Alternate torso activation verified. Graphical review also samples exact release pose at first logical event frame; no damage or fake impact is applied.

## Quality assessment and next milestone

This is a more mechanically convincing direction: planted steps, leg swing, stable spear grip, visible body lean, genuine local lunge and an alternative original torso angle. The existing approved flat attack still has stronger hand-authored silhouette changes in some phases because it has entire body views. V2's source art remains a layered cutout, with approximate occluded anatomy, rigid segment textures, limited out-of-plane turning and visible overlap at enlarged scale. At actual 56px the weapon path/foot movement is readable but not yet studio-grade TFT quality.

For the next art pass, author separately approved side/back, shoulder, upper/lower leg and wing hidden surfaces at high resolution and build mesh deformation at joints, preserving source character identity. Use a small reusable directional rig with precise hand/foot anchors and a full anticipation/release/follow-through/special library. Capture actual 4v4 behavior after approval, and test interruption, death, orientation, UI, mobile GPU/memory before any broad rollout. Do not install or alter production until approved.

Reproduction: `python Review/MavrosRigV2/build_refinements.py` creates only the five refined masks from the exact approved sheet; all other layers come directly from Review/MavrosRig. Pillow, NumPy and SciPy required. Generated assets included for Godot. No production artwork, scripts, scenes or stats are modified.
