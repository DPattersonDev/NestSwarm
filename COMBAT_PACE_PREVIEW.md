# Offline combat pace preview

In **Play → Play vs AI**, choose Combat Pace (Preview) before selecting an AI difficulty. **100% Normal** is always the default on entering this menu. 85% and 75% deliberately slow only the live offline battle. They do **not** reduce damage, health, class/synergy effects, move speed or cooldown resource values, and do not slow the draft, placement timer, replacement/upgrade timer, menus, or the battle result phase. The scope restores its prior engine scale before transitioning to results/planning or when a battle scene exits early. Standard and network/PvP play are explicitly excluded.

## Why not simply increase all attack cooldowns?

Changing all attack intervals relative to movement, healing and timed abilities changes competitive power; a slow-moving Vanguard may react differently to fast ranged units. This preview scales physics, movement, attacks, timers and VFX together. The combat-only timestamp also follows scaled physics steps rather than unscaled wall time so temporary buffs, internal cooldowns and debuffs last their intended game-time duration. 100% without a preview leaves existing timing unchanged. This is an experimental feel setting; it is not a final balance patch or online match rule.

## Actual match measurements

Godot 4.8, integrated base ebf9576, two disjoint drafts, mirrored sides, same seed(s) at each pace, 16 complete 4v4 rounds, no timeouts. Attack starts count last observed actor attack initiations (not landed damage), aggregated per wall second across all eight characters. This is a small sample, not a proof of perfect deterministic equivalence.

| Pace | Mean wall time | Attack starts/wall second | Winner agreement with original |
| --- | ---: | ---: | ---: |
| Original normal | 14.78s | 5.60 | 4/4 |
| Explicit 100% preview | 14.78s | 5.60 | 4/4 |
| 85% | 16.46s | 4.86 | 3/4 |
| 75% | 18.77s | 4.14 | 4/4 |

Mixed draft round times at original pace: 19.33–20.16s; at 75%: 25.16–26.72s. The 75% preview showed about **26% fewer attack starts per real second** and all four winners agreed in this sample. One 85% match flipped winner; frame scheduling, physics/idle timer ordering, targeting and ability effects can change close outcomes. We should not claim this preview has identical competitive outcomes under all matches, and should keep it offline.

**Recommendation:** try 75% first (it clearly feels less frantic), then 85% if it drags. Keep normal as the default until the owner selects their preference after actual play.

## Repeat tests

```sh
godot --headless --path . --script res://tests/combat_pace_smoke.gd
godot --headless --path . --script res://tests/combat_pace_benchmark.gd -- --pace=0 --seed=420
godot --headless --path . --script res://tests/combat_pace_benchmark.gd -- --pace=1 --seed=420
godot --headless --path . --script res://tests/combat_pace_benchmark.gd -- --pace=0.85 --seed=420
godot --headless --path . --script res://tests/combat_pace_benchmark.gd -- --pace=0.75 --seed=420
```

The scope smoke passed: actual menu opens with 100% selected, 75% selection persisted to draft and battle, planning time remained normal, Standard reset the choice, scaled physics timestamps advanced, result and early-exit restored engine scale, wrong-owner scope could not reset, PvP-derived scene refused pace, active planning timer refused pace.

For visual comparison in a debug build, the fixed draft fixture can be opened with `godot --path . --script res://tests/combat_pace_visual.gd -- --combat-pace=0.75`. Two actual Godot 12-second graphical recordings were rendered at matched 30fps with the same fixed initial draft and labeled side by side (100% vs 75%). This is real render footage, not post-retimed footage or a different animation asset. No music or new art was added.
