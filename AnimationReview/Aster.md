# Aster — Vesper and Lepidra animation lane

Single persistent review branch: atlas/animation-aster. Main and approved sprites are untouched. Candidate rigs are cumulative, not individually approved; existing atlas remains for hit/death and unavailable rigs. No gameplay/stat changes.

| Faction | Character | Status / next pass |
|---|---|---|
| Vesper | Veyra | Recovered weighted spear and planted stride from f3841cf; seam/feather and changing cadence remain |
| Vesper | Melora | Prior cutout study exists; refine staff/arm joints and weight shifting |
| Vesper | Tharos | Prior cutout study exists; hook attack articulation and planted stance |
| Vesper | Aurex | Original atlas only; inspect body/weapon before authoring |
| Vesper | Zekrin | Original atlas only; inspect body/weapon before authoring |
| Lepidra | Mavros | Approved V3 remains unchanged; further polish after unrigged roster |
| Lepidra | Solvyr | Recovered 576-vertex shader variant from 75315aa; silhouette fidelity and planted stance still pending |
| Lepidra | Lunara | Original atlas only; inspect art and attack identity |
| Lepidra | Noctren | Original atlas only; inspect art and attack identity |
| Lepidra | Vorren | Original atlas only; inspect art and attack identity |

Recovered Veyra and reduced Solvyr only; no unrelated changes from older branches. First joint seeded combat test disables Veyra/Solvyr only in baseline mode, keeps approved Mavros, and compares TRACE/RESULT at 100%/75%. Geometry-only prior results do not establish rendered quality or phone performance. Shader vertex density reduction from 2116 to 576 measured previously in software renderer; no physical device FPS claim.

## First batch verified — December 30
Godot 4.8 import no script errors. Veyra leg-fit exits once both legs are already reachable, instead of unconditional 12 passes. 4803 samples max planted slip 0.0001024 source px, intended foot error 0.0000629, reach clamp 0. Attack rear/lead errors .0000464/.0000381, spear forward 84.3475 source px. Both candidate rigs visible walking and attacking in live headless combat; Veyra release observed, 56px battle height. Combined baseline/candidate TRACE/RESULT byte-identical 100% 609 frames and 75% 789 frames, team 2 winner. No rendered GPU or physical mobile verification this session. Next: Melora cutout refinement, then Tharos, then first unrigged Aurex. Keep working independent of approval; no main merge.
