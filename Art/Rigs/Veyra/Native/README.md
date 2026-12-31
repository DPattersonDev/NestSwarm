# Veyra native skeletal authoring proof — review only (Dec 31)

Open `res://Art/Rigs/Veyra/Native/native_veyra.tscn` in Godot 4.8. It uses 14 real Bone2D nodes inside Skeleton2D, parented original Veyra cutout Sprite2Ds, manually assigned rest transforms/bone display angles, an editable AnimationPlayer library with four clips and an AnimationTree (Clip → TimeSeek → Output). No new bitmap art, third-party assets, paid plug-in, or gameplay data changes.

Select AnimationPlayer in the scene tree. With AnimationTree inactive in editor, preview Attack, Block, Hit or Idle in the timeline. Select a bone and edit its position/rotation track/key; keep upper-arm/forearm/spear as rigid hierarchy. Attack has 16 intentional time keys (including .069 anticipation and .070 release); Block 7, Hit 6, Idle 9; each has 15 tracks. Leg angles are baked at keys for editor preview only. The battle driver samples the AnimationTree at the existing gameplay-owned attack release time and re-solves exact planted IK after each interpolated pose. Walking stays the incumbent planted-foot solver. Hit uses the existing damage animation action and block adds just the keyed shield angle in idle/walk after actual shield event; it never interrupts attack. The existing original death atlas remains. No timing, stat, skill or FX-launch changes.

Do not use the generator after hand editing the scene unless preserving those edits first. `build_scene.py` is the reproducible one-time conversion from source cutout pivots/curves to the editable scene; the .tscn is the animator's source, not generated every launch.

The incumbent Veyra runtime remains default. To explicitly try the proof, `godot --path . -- --veyra-native-skeleton`. The controller falls back to the incumbent driver if the native opt-in scene cannot load or finish setup.

## Verified results (headless Godot 4.8, not iPhone FPS)
- 14 bones, 4 clips × 15 tracks; direct AnimationPlayer preview at .07 has .0000315 source-px planted toe error; two live instances keep independent graph clip selectors.
- At normal 56 px figure height: 221 attack samples, rigid weapon length error .0000916 source px, release spear tip matches incumbent exactly (84.3475 source-px thrust travel), max inter-key tip delta 3.167 source px (~0.48 battle px), attack foot error .0000483 source px. 4,803 gait samples at 48/64/96 px/s, max intended foot error .0000629, planted slip .0001024. Existing attack timing preserved.
- Actual seeded 4v4 every-frame trace includes HP, shield, attack count, target name, position: incumbent vs native byte-identical at 100% (609 frames) and 75% (789 frames); winner team 2, both actual walk/attack/release and hit events observed, 56px height, native hit visible. Separate actual game shield/damage APIs: HP205→205, shield22, then HP182 and shield0 for both; native bracing shield angle .2333 rad and hit body motion .0878 rad. Block not observed in seeded regular matchup, so tested through explicit real event fixture.
- Interleaved CPU pose samples (8 trials, 221 attacks per trial): median incumbent 2,788µs vs native 4,029µs; ranges 2,255–5,079 and 3,392–7,199µs. Native is slower in this particular headless run, ~.018ms per pose vs .013ms. Not proof of device/render performance. The benefit is editable timeline/keyframe workflow, not faster frame rate.

Recommendation: retain incumbent default. Native Godot tooling is free and gives an animator real editable keyframes/rest bones without writing all curves by hand. This is a bounded proof, not a promise of TFT-level visual fidelity. No GUI renderer/physical mobile test available; seams, hidden anatomy, full-cycle visual evaluation and device profile remain for a future sprint. Do not convert whole roster or activate automatically.

Reproduce:
```
godot --headless -s tests/aster_native_veyra_authoring_smoke.gd
godot --headless -s tests/aster_native_veyra_pose_smoke.gd
godot --headless --fixed-fps 60 -s tests/aster_native_veyra_runtime_smoke.gd -- 100
godot --headless --fixed-fps 60 -s tests/aster_native_veyra_runtime_smoke.gd -- 100 --veyra-native-skeleton
# Repeat 75, compare TRACE and RESULT lines.
godot --headless --fixed-fps 60 -s tests/aster_native_veyra_cues_smoke.gd
godot --headless --fixed-fps 60 -s tests/aster_native_veyra_cues_smoke.gd -- --veyra-native-skeleton
```
