# NestSwarm — deeper attack-art review (not installed)
This review-only branch is based on c234ca64559dbdd8ef367817e5fc70e2c0e75d90. It does not change anything in the live game. The existing attack animations use the approved four-pose row and local sprite transforms; users found those still basic. These three **candidate** pose sheets are newly generated, using the approved character portraits and existing atlas art as identity/style references. They show individual body/limb/weapon changes in eight different drawn poses, not just a flat sprite translating or rotating.

- **Veyra:** shield-led windup, bent elbow, plant front foot, full horizontal spear extension, retract and recover. Closest identity match.
- **Mavros:** spear held through shoulder/hip rotation, visible three-quarter back turn, wider sweep, return to ready. Strongest new action, but watch hand placement and wing consistency before any use.
- **Brontis:** actual knee flex and shoulder loading, shield rotates, heavy gauntlet extends and retracts, weight re-centers. Strong clean heavy action.

The art is **candidate artwork**. It must be explicitly reviewed before production use. No character resource, approved replacement/upgrade scene, HUD, or combat timing has been modified. No version of this review branch is meant to be merged into main automatically. No gameplay hit, damage, new move or extra target is simulated in the review scene.

## Review in Godot
Open Review/AttackPrototypes/AttackPoseReview.tscn and press F6. The left panel instantiates the actual current Character scene and animation controller; the right panel plays the eight separately drawn candidate poses on the same existing logical release timing (0.07 s; recovery .22 s). At 75% display pace the clips loop side-by-side; use this for realistic readability. A 30% slowed study allows inspection of individual poses:
```sh
godot --path . res://Review/AttackPrototypes/AttackPoseReview.tscn
godot --path . res://Review/AttackPrototypes/AttackPoseReview.tscn -- study
```
The raw candidate atlases are kept unchanged. slice_atlas.py is an optional reproducible export tool using Python Pillow, NumPy and SciPy to extract eight complete isolated silhouettes per sheet, preserve source colors and normalize their feet to a baseline without zooming or invented fill, remove stray neighboring-cell fragments. The *_review_aligned.png outputs are standalone review assets. See frame_extraction.json.

This is a key-pose improvement, **not** a full skeletal rig. At the in-game 70 px scale and 0.22 s visual action window, some of the new intermediate poses still pass quickly, especially at full speed. For truly fluid production animation, the next step after approval should be a phased layered rig or purpose-drawn 12–16 pose attack atlas: isolate body segments and weapon silhouette, establish shoulder/elbow/hip/ankle anchors, create a clean eight-pose attack with in-betweens, test at small battle scale, verify weapon grip and silhouette, then connect to actual combat event and preserve damage release timing. No new assets are installed before review.
