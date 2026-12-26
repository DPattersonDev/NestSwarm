# Approved synergy activation and unique attacks
- All 30 named units have independent anticipation, release, follow-through and recovery key poses, with unique attack silhouette and movement: thrust and fencing lunge, ascending slash, overhead chop, shield ram, rotating/foreshortened spear or chain sweep, ranged recoil, staff cast, etc. These are procedural local sprite transforms on the existing approved 4×2 animation atlases, not newly rendered limb sprites. The actual CharacterBody2D, pathfinding, cooldown, strike/damage callbacks and existing .07s / .12s timing remain unchanged. The transforms restore cleanly after interruption and recovery.
- Approved synergy art is now connected to real events: Bulwark/Fortress one planted brace at round start (no new shield HP), actual Fortress and Last Shell ward gain, actual Lepidra protected hits, new Fighter Momentum stacks, new Steady Aim stacks and actual Deadeye enhanced hit, Hive Mind real healing, actual team Presence ward recipient. Approved related accents are restricted to real Hunter/Precision attacks, actual Scolyra stack growth and living United Colony recipients. Other approved character-specific and class upgrade effects reuse event-bound existing heal, poison, shield, slow, buff and movement cues; no extra gameplay effects or false damage.
- Passive health/attack-speed/damage-reduction effects do not continuously pulse. Capped stacks don't repeat their stack cue. No invented Phantom Bulwark unit; current gameplay only provides the untargetable delay and real movement.
- No new character artwork, upgrade UI/replacement edits, or floating health bars/team markers. Side roster stays unchanged.
- Normal battle uses existing combat speed; graphical QA gallery is deliberately half speed only when explicitly launched as a standalone test process.

## Tests and actual graphical QA
```sh
godot --headless --path . --script res://tests/synergy_choreography_smoke.gd
godot --headless --path . --script res://tests/approved_motion_fx_smoke.gd
godot --headless --path . --script res://tests/roster_motion_smoke.gd
godot --headless --path . --script res://tests/board_combat_smoke.gd
godot --headless --path . --script res://tests/veyra_animation_smoke.gd
godot --headless --path . --script res://tests/combat_usability_smoke.gd
# Graphical QA (real GameState with selected teams and actual game.tscn):
godot --path . --script res://tests/choreography_visual_capture.gd -- faction
godot --path . --script res://tests/choreography_visual_capture.gd -- classes
godot --path . --script res://tests/choreography_visual_capture.gd -- guards
# Enlarged half-speed pose preview, test only:
godot --path . --script res://tests/choreography_gallery_capture.gd
```
