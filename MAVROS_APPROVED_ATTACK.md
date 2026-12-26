# Approved Mavros attack polish

David approved the exact Mavros study at 4bc65d0584ba6098c4950978053baba73d9a28de for installation. The PNG and 23-entry timing JSON are unchanged copies of that review (blob hashes 8ba015995e94abc13ca20e51ab1b6d8309383b5b and e953b0ddd89d7d9bc8b51eaf41f37e67c7ecbf3b).

Only Mavros's basic attack draws the new sprite sheet. Existing idle, movement, hit/death, faction/class effects, targeting and all other art are unchanged. The atlas is loaded only for Mavros, and the old motion remains available as a fallback. The new attack inherits existing 70px figure height, foot baseline and arena scale/facing; it does not use the hidden old sprite's whole-body transforms. The actual existing melee release calls a cosmetic confirmation, so an authored impact pose is displayed at the actual attack event and is not fabricated after an aborted attack. Damage, attack timer, .07s delay, .22s recovery and .95s base cooldown are unchanged. No new sounds, effects, other characters' art or UI changes.

Run the actual 4v4 scene fixture:
```
godot --headless --fixed-fps 60 --path . --script res://tests/mavros_polish_smoke.gd -- normal
godot --headless --fixed-fps 60 --path . --script res://tests/mavros_polish_smoke.gd -- pace75
```

Both normal and 75% passed in headless and graphical Godot: three starts/releases/recoveries each. Headless sampled release visible on .0833s (normal) and .075s (75%) logical frame, at zero-based approved frame 9; 13 and 17 distinct timeline indices respectively. Actual scripted damage logs confirmed three Mavros attacks dealing normal damage. Graphics capture sampled 15 and 20 distinct entries respectively on variable frame rate. The graphics driver reported unsupported V-Sync but no game error. The full suite additionally passed roster, faction paths, synergy, approved motion/FX, Veyra, full art, board, pace, usability, balance, replacement, upgrade and Extreme AI regression tests. Two unrelated pre-existing failures reproduced using original base scripts: obsolete flat Anttalope atlas paths and Brontis routing revisiting a hex.

Limitations: 23 timed entries contain 8 key-pose entries, 11 derived in-betweens and 4 intentional holds, not 23 individually authored drawings. Existing flat source still has occlusion cuts and a visible idle/attack silhouette handoff; at actual arena scale and short .22s pose window not all frames are visible per attack. This is not yet studio-grade articulated animation; future review can add layered source art and approved hand/weapon key poses. Current single lossless sheet is ~25 MB uncompressed; sharing across Mavros instances and only loading for Mavros limits the initial pilot's cost. Mobile profiling remains a separate task.
