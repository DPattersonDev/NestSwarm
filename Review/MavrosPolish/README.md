# Mavros — focused motion polish (review only)
This is a second-pass **candidate animation study** based on the previous eight-pose Mavros review art. It makes no game modifications. No new alternate character artwork was generated for this pass. All interpolated color/alpha comes from the existing candidate pixels, not copied game artwork or another game's exact animation. The quality target is the clarity and weight expected in polished auto-battler motion.

## What changed
- Annotated head/neck, near/far shoulder and elbow, hips, knees, ankle/toe, wing and costume landmarks; put the two actual grip points on an interpolated rigid spear axis. Head-area and blade-width constraints keep face/weapon detail stable. The drawn body and weapon poses change independently; the approach is not just rotating a card.
- Registered the planted leading toe rather than centering the silhouette by its bounding rectangle. Original planted poses varied approximately 380–403 px horizontally; intended anchors for those poses are 390–392 px. The intentional step in/out is retained. Source art colors and alpha are preserved.
- 23 timed entries: eight key-pose entries (the final ready pose intentionally uses exactly the first image), eleven derived landmark-deformed in-betweens, three deliberate occlusion-safe pose holds, one held impact/release pose. These are not 23 new hand-drawn frames. The first trial piecewise triangle mesh produced visible head/weapon tears; that version was rejected. The accepted smooth constrained field and pose holds remove obvious rubbery artifacts while keeping the original drawn identity. Some subtle deformation and hand/wing continuity still remain.
- Natural easing: preparation is eased; plant→release accelerates; follow-through and return ease out. Release key at logical 0.070 seconds is held through 0.086; exact same ready starts/ends; the original logical 0.22-second pose window and Mavros's actual base 0.95-second cooldown are unchanged. The review forces the release artwork on the first graphical frame crossing .07s before showing the existing approved sweep FX once. The review never applies damage.
- At 60 Hz normal pace there are 14 sampled timeline entries versus 8 for the prior candidate; at 75% pace 18 versus 8. Held entries count as timeline entries, not unique drawings. Judge the movement in the actual 70px sample as well as the enlarged view.

## How to review
    python Review/MavrosPolish/check_motion.py
    godot --path . res://Review/MavrosPolish/MavrosPolishPreview.tscn
    godot --path . res://Review/MavrosPolish/MavrosPolishPreview.tscn -- pace75
    godot --path . res://Review/MavrosPolish/MavrosPolishPreview.tscn -- study

The normal and 75% tests run the actual Godot Sprite2D frame playback and use the existing approved game effect function as a preview-only release marker. The 30% study is solely an enlarged motion inspection. It is not a live match, new spell, or damage simulation. No changes to game code, stats, UI, approved art or scenes. Do not merge/install review assets without David's explicit approval.

## Reusable production quality standard
Use a game-quality target of silhouette clarity and attack readability, not an exact copied animation.
1. Lock identity, armor, weapon type, palette and handedness against approved character art. Retain original source atlas. Keep any new art in a review-only folder.
2. Stage distinct readable anticipation, body weight/foot plant, weapon trajectory with hand grip maintained, release/contact on the actual existing combat event, follow-through/recoil, then a clean return to the ready stance. Maintain responsive run/idle transitions and avoid a flat whole-sprite spin. Use a shared foot baseline and anatomical anchor registration; don't recenter on weapon extents.
3. Key the weapon path and body/limb control points explicitly. Prefer authored poses, rigid weapon and limb layers, or restrained in-betweens. Reject melted faces, stretched blades, detached fingers, doubled limbs and false impact FX; use a deliberate cut/hold when a source image changes occlusion.
4. Validate in Godot at 100% and 75% gameplay pace, enlarged AND actual combat sprite scale. At 60Hz preserve the release pose on the first real event frame, including delayed-render cases; release timing is gameplay-owned. Stop/interrupt/death should reset visual state, and buffs/special effects should only announce real events.
5. Test no stat, navigation, attack timer, collision or damage mutations from visuals. Confirm left/right facing and no ghost hits. Record what parts are actual hand-drawn key poses vs derived samples/experimental art. Send the review to David and wait for new-art approval before installation.
6. For mobile use, keep review sheets large enough for inspection but don't ship a 3360×1840 RGBA texture for all 30 characters by default (about 25 MB uncompressed per sheet). Optimize final approved import size, compression and active battle resource loading; test a real 4v4 match on phone-sized layouts.

## Remaining gap to the quality benchmark
This pass removes much of the frame-to-frame registration wobble and makes anticipation/release/recovery easier to read, but flat art can't correctly reveal hidden shoulder/hand anatomy or a wing behind the body. The big diagonal-recovery occlusion change is still a deliberate cut, not a new articulated key. Current 70px sprites and a .22-second attack window inherently limit visible phases. It is **not** yet studio-quality continuous skeletal animation.

Best next step: use one Mavros production pilot with proper layered source artwork (body, upper/lower arms/hands, front/back wings, legs, and rigid spear), artist-approved hidden surfaces, Skeleton2D or comparable rig with hand IK and weapon constraints; combine **additional authored recovery keys** for the back-turn/weapon occlusion with a mechanically constrained spear layer. Then implement responsive run/idle blending and directional views, and use approved visual proc events for readable specials. Expand faction by faction only after this pilot is approved at arena size. A full rig requires more art than existing flattened sprites provide. Continue daily with one well-polished character/motion rather than broad palette/sway tweaks.

### Reproduce derived frames
The optional build_motion.py uses Python Pillow, NumPy, SciPy, landmarks.json, and the existing reviewed Mavros_review_aligned.png. It builds Mavros_polished_motion.png and its exact timestamp JSON. check_motion.py verifies readiness loop, release hold and timeline boundaries. The rejected triangle prototype and intermediate inspection grids are not shipped.
