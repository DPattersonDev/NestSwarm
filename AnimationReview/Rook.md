# Rook animation lane
Dedicated cumulative review branch: atlas/animation-rook. No gameplay edits.

- [ ] Aurelia
- [x] Brontis: first original cutout shield-bash and planted stance/stride review. Fine art seam/GUI review still pending.
- [x] Ignivar: source-derived cannon recoil, weighted planted gait, upgraded release cue; rendered seam/device QA pending.
- [x] Kharvos: rigid two-handed hammer sweep, grounded stride, actual Seismic Breaker cue; rendered seam/device QA pending.
- [ ] Virex
- [ ] Karnyx
- [ ] Myraxa
- [ ] Raxen
- [ ] Tarsik
- [ ] Vexira

Brontis source-cutout study from 82c14458 (character-specific only). New visual driver uses held shield anticipation/release, weighted body motion, planted boot targets and two-link leg solves. Existing atlas remains fallback; no stats/timers changed. Physical iPhone and actual rendered visual polish remain outstanding. Next: verify seams and support transitions in real battle, then Ignivar.

## First review batch (Brontis)
Godot 4.8 staged headless: 221 attack samples and 3,600 locomotion samples (35/55/70 px/s). Actual transformed boot contact targets max error 0.00009651 source px, zero reach clamps. Full 4v4 Brontis walk + attack observed; baseline vs rig traces byte-identical at 100% (winner 2, 600 frames; SHA256 472e16224565adb6a61d5110717e5abbaf17366538d337ab8a2a9476b20cb524) and 75% (winner 2, 789 frames; SHA256 e9bfe72e1623c90584979a6848f3f3868157bd757f29d05d05a2d677cefe8af3). Geometry checks verify target error, not optical seam quality. Variable-speed transitions and rendered visual QA pending. No new art style or gameplay changes.

## Ignivar second review batch
Original source portrait partitioned into overlapping cannon + body + four leg layers. Reproducible build_layers.py and profile retained, runtime config embedded. Short, measured boot-controlled stride; anticipation then release-locked recoil. A genuinely equipped Siege Cannon on its authoritative tenth attack uses stronger local recoil; existing special FX/gameplay authoritative. Shared visual-only Marksman/Support release callback immediately before existing projectile await (parallel Aster equivalent; reconcile once).
- Exact Godot 4.8 source import exit 0. 221 attack and 10,800 locomotion samples at 35/60/70px/s and .25/.5/1.0 blend: actual transformed max boot errors .00009282/.00006824 source px respectively, zero clamps; no early recoil, ordinary and equipped tenth attack predicate tests pass.
- Actual 4v4 walk, attack and release observed. 100% winner 2/600 frames and 75% winner 2/789 frames trace-identical with Ignivar rig removed (identical SHA256 to prior Brontis batch).
- Actual upgraded Siege Cannon fixture uses existing database upgrade and seeds starting attack count 9 in both runs: stronger recoil seen on actual tenth release in candidate. Paired traces byte-identical 100% winner 2/600 frames SHA256 7c6c7a1119db0a59aacd230e40f671dfdb74c998881684cebcc64e5040b4a1a0 and 75% winner 2/790 frames SHA256 b72060222f421300a8d561b1d9f10e274e25c69ae80a47a3bee016958d1e6dce. This is a controlled special fixture, not a natural ten-attack playthrough.
- Inspected enlarged reconstruction from actual headless transforms: no detached lower armor strips after revised layer partition; still visible overlap/seams at some thigh joints; not a Godot graphical capture, not finished quality. Native phone performance and variable speed/transition visual QA remain pending. Existing atlas fallback maintained. Next: Kharvos.

## Kharvos third review batch
Original hammer/upper body and both grips remain one rigid assembly through weighted sweep; hip/legs and central skirt separated from original art. Stronger groundbreaker/seismic motions observe the actual activation counter/cooldown change after release; no predicted proc, no extra gameplay. No shared code changes in this batch.
- Exact Godot 4.8 import exit 0. 221 attack and 10,800 locomotion samples at 35/65/75px/s and .25/.5/1.0 blend: max actual transformed boot error .00011003 source px; hammer grip-space point-distance error .00006104 source px; zero reach clamps, no early slam and no false special.
- Actual 4v4 walk, attack and release observed; Kharvos-only rig removal baseline/candidate trace-identical 100% winner2/642 frames SHA256 e42e27a2cd6fec25814c861790eaef8571440912b4442365011f327766fee873 and 75% winner2/845 frames SHA256 843293bddbbe2e1220c9ebdf7ebdb76cffcf3c49ed1a797196ed2eecd969f0ba.
- Upgraded actual special fixture uses existing database Seismic Breaker upgrade and seeds attack count7 and groundbreaker counter1 in both runs. Actual eighth hit starts cooldown, stronger cue seen. Paired traces identical 100% winner2/642 frames SHA256 2273dacc4cdb45d0e176f88b3c22c6f4e079f7b2c1ced1b0158fdca872dbe0e1; 75% winner2/845 frames SHA256 afcaf6f523bfda06c8c7acd5d2a53c7407980a9e269017f0da51581575ad4f16. Controlled fixture, not natural eight-attack run.
- Headless transform-derived enlarged preview inspected and cloth repartition retained center skirt rather than moving it across knees. Grips remain intact; thigh/waist overlap still needs graphical seam review, faster direction changes and physical phone validation. No actual Godot graphical capture. Existing atlas fallback maintained. Next: Virex.

## Virex work in progress
Source-derived airborne scythe/guard/leg articulation. Attack cue follows actual release and compares existing Shatterstrike/Shellbreaker cooldown markers, no gameplay changes. Airborne gliding original pose does not claim planted feet. Pending exact geometry, visual silhouette and paired actual 4v4 tests; not ready for integration.
