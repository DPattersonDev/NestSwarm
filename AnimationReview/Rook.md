# Rook animation lane
Dedicated cumulative review branch: atlas/animation-rook. No gameplay edits.

- [ ] Aurelia
- [x] Brontis: first original cutout shield-bash and planted stance/stride review. Fine art seam/GUI review still pending.
- [ ] Ignivar
- [ ] Kharvos
- [ ] Virex
- [ ] Karnyx
- [ ] Myraxa
- [ ] Raxen
- [ ] Tarsik
- [ ] Vexira

Brontis source-cutout study from 82c14458 (character-specific only). New visual driver uses held shield anticipation/release, weighted body motion, planted boot targets and two-link leg solves. Existing atlas remains fallback; no stats/timers changed. Physical iPhone and actual rendered visual polish remain outstanding. Next: verify seams and support transitions in real battle, then Ignivar.

## First review batch (Brontis)
Godot 4.8 staged headless: 221 attack samples and 3,600 locomotion samples (35/55/70 px/s). Actual transformed boot contact targets max error 0.00009651 source px, zero reach clamps. Full 4v4 Brontis walk + attack observed; baseline vs rig traces byte-identical at 100% (winner 2, 600 frames; SHA256 472e16224565adb6a61d5110717e5abbaf17366538d337ab8a2a9476b20cb524) and 75% (winner 2, 789 frames; SHA256 e9bfe72e1623c90584979a6848f3f3868157bd757f29d05d05a2d677cefe8af3). Geometry checks verify target error, not optical seam quality. Variable-speed transitions and rendered visual QA pending. No new art style or gameplay changes.

## Ignivar work in progress
Original source-derived cannon/armor layer partition, recoil cue synchronized to authoritative release, planted boot goals. Shared visual-only Marksman/Support release callback at existing projectile launch (equivalent work also exists on Aster; reconcile once during batch integration). Not yet verified on this exact recovered source; do not install/merge. Existing atlas remains fallback. Need pose and 100/75 real 4v4 tests, then rendered seam/physical phone QA.
