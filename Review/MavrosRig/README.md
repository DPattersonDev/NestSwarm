# Mavros articulated cutout rig proof (review-only)

A genuine procedural 2D rig candidate, based on merged main a294eac8a18e085fcd8822270ea50c867f98b4d9 and the exact approved Mavros attack ready frame. The game remains unchanged: do not integrate this candidate art or replace the approved existing animations until David reviews it.

## What is actually rigged

19 raster layers manually separated from the approved 560x460 ready cell: head, torso, back/front wing, two coat/feather tails, near/far upper arm, lower arm and hand, front/back upper leg, lower leg and foot, rigid double-ended spear. The face, armor patterns, feather colors and blade tips are the original approved pixels. Narrow occluded shaft/gauntlet regions use locally sampled underpainting, with small conservative joint overlaps; the hidden shaft has a continuous hand-painted metal line behind the hands. No new generated alternative character or copied other-game assets. The underpaint is an approximation, not production-ready hidden anatomy.

`build_layers.py` contains all hand-authored masks and joint positions. `layers.json` stores bounding boxes, source pivots and distal positions. PNGs retain original pixels, each scaled only when shown. The Godot hierarchy uses named Node2D joints with Sprite2D children: chest carries head/wings/coat; each upper arm/leg carries its lower segment and distal hand/foot; spear is separately rigid. Analytic two-bone IK rotates upper/lower segments at render rate. The weapon center is projected into the two grip-reach discs, keeping both hands attached without stretching limbs. Hips are similarly constrained to planted feet; rear heel rotates about the toe and front foot stays planted. Body, head and feather/wing recovery are separately keyed. No whole-card rotation and not a sequence of new flattened poses.

## Actual timing and review

The idle breath uses independent head/wing/chest movement. The strike has a compact low anticipation, body weight shift, real sweep trajectory, follow-through, and a smooth return to ready. The rig strikes toward the same existing in-game timing: .07 seconds logical release, .22 seconds total attack pose window, .95 seconds base cooldown. Existing game release, cooldown, damage and collision are untouched; this standalone scene only labels the logical review release and never applies damage or creates a false impact. It samples the exact authored release at the first render crossing .07, then follows the unmodified review clock. The preview shows both 100% and 75% and a 30% old-vs-rig study; the 56px mini is actual 70px figure height * 0.8 arena scale.

Run from repository root:
```
godot --headless --editor --path . --import --quit
godot --headless --path . --script res://Review/MavrosRig/rig_test.gd
godot --path . res://Review/MavrosRig/MavrosRigPreview.tscn
godot --path . res://Review/MavrosRig/MavrosRigPreview.tscn -- study
```

Test sampled 221 attack milliseconds and 200 idle poses; maximum hand error 0.000044 source px, foot error 0.000035 source px; no unreachable poses. Real graphical Godot previews verified normal, 75% and 30% clocks, exact release sample, stable foot baseline and visible weapon/limb movement. The cloud virtual display driver cannot set V-Sync; there were no game/rig script errors.

## Quality judgment and reusable production pipeline

The rig adds continuous independent weapon/arm, hip/knee/ankle, feather, and head motion with mathematically fixed grip/feet, avoiding the prior raster-frame popping. It is an actual animation rig rather than visual whole-sprite sway. The previous approved sprite sheet still depicts a more dramatic torso turn in a few authored poses; this single-view cutout rig deliberately uses a controlled diagonal-to-horizontal sweep rather than claiming a full 3D spin. Some overlapping joints and inferred hidden surfaces remain visible at enlarged scale; at live 56px the outline/weapon stroke are clearer than anatomy details. No claim of TFT-level production quality yet.

For the next pass:
1. Preserve the approved identity and palette. Extract/author layers at high resolution with cleaned overlapping surfaces; full back/side view variants and actual hidden arm, shoulder, wing, and thigh art require separate visual approval.
2. Use consistent pivots/foot baseline, joint overlap/underpainting, real rigid weapon grip points, documented shoulder/hip/end anchors and deformation bounds. Reject duplicated gloves/legs or weapon drift.
3. Key anticipation, release on the real gameplay event, follow-through, recovery, and directional run/idle. Keep physical combat timing untouched. Use procedural IK or a Godot Skeleton2D with mesh deformers for smoother shoulders/hips and artist-authored alternate views to achieve a real spin.
4. Validate at 100%/75%, enlarged and actual battle size, including directional mirroring, interrupted/death state and specials. Test no game-state mutations and profile mobile/low-memory hardware before mass rollout.
5. Obtain David's approval for each revised art layer/rig use before instantiating it in production. Begin with one polished hero rather than 30 shallow variations.

Reproduction: `python Review/MavrosRig/build_layers.py` requires Pillow, NumPy and SciPy. The supplied layers are already ready for Godot import. Review-only sources are intentionally isolated; no production nodes, scenes, artwork, or gameplay files are modified.
