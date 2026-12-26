# NestSwarm balance lab

This lab runs actual `game.tscn` combat, not a simplified damage formula. It does not alter the live roster, equipment balance, artwork, AI decisions, replacement screen, or game modes.

## Run

From the Godot project root, import assets once:

```sh
godot --headless --editor --import --path .
godot --headless --path . --script res://tests/balance_stat_smoke.gd
godot --headless --path . --script res://tests/balance_benchmark.gd -- --profile=baseline
godot --headless --path . --script res://tests/balance_benchmark.gd -- --profile=equipment
godot --headless --path . --script res://tests/balance_benchmark.gd -- --profile=reach
godot --headless --path . --script res://tests/balance_benchmark.gd -- --profile=sample --seed=421
```

**Baseline**: four selected draft contrasts, each with both sides swapped.
**Equipment**: identical mixed drafts, control then double armor, damage and rapid-cycle equipment on Veltrix.
**Reach**: identical mixed drafts and seed, control then temporary longer/shorter natural reach on Veltrix and Thesira, without modifying cached resources.
**Sample**: eight seeded disjoint randomly selected draft pairs, each side swapped. Change seed to expand sample.

The benchmark uses the real game winner logic, role-based formation, real combat actors, abilities, synergies and upgrade pipeline. `BALANCE_ROUND` JSON reports both rosters, actual stats, winner, seconds, survivors, remaining unshielded HP and last observed attack-start counts (not landed attacks or applied damage). `BALANCE_SUMMARY` counts outcomes by side, draft and unit. Timeout/no winner is explicitly recorded, not a victory. Use `--timeout=90` to investigate stalled rounds. Seed controls drafts and game randomness but elapsed wall-clock effects and scheduling prevent strict determinism; repeat paired trials, not one lucky match.

## Initial evidence (Godot 4.8, 26 Dec 2026)

Tested separate temporary clones at main b557109c and the optional-reach candidate. 22 complete 4v4 rounds, zero timeouts. Stat smoke passed all 30 base character HP/damage/cooldown checks, existing class range, equipment copy limits, actual hex reach, and damage falloff.

### Base draft comparisons

| Draft A | Draft B | A wins | B wins | Winning teams' remaining HP in both side-swaps |
| --- | --- | ---: | ---: | --- |
| Mordrax, Thesira, Tharos, Veltrix | Brontis, Kaelor, Melora, Nyxis | 0 | 2 | 36, 58 |
| Aurex, Ignivar, Solvyr, Tarsik | Veyra, Droven, Karnyx, Vorren | 2 | 0 | 30, 55 |
| Zekrin, Syrra, Nyzara, Vexira | Veyra, Aurex, Melora, Tharos | 2 | 0 | 205, 146 |
| Mordrax, Scyrix, Veltrix, Thesira | Brontis, Kharvos, Ignivar, Aurelia | 0 | 2 | 46, 46 |

The assassin team is a promising candidate for additional testing, not sufficient evidence that every assassin should be nerfed. Check assassin counters, frontline durability, compositions featuring shields/taunts, and multiple placement patterns.

### Equipment stress test

Same two mixed drafts (first row above). Only draft A's Veltrix receives equipment; draft B gets none. In this exploratory first pass the condition seeds varied (420–423); the final harness now fixes one seed across equipment conditions per run.

| Veltrix loadout | A wins | B wins | Winning teams' remaining HP |
| --- | ---: | ---: | --- |
| Control | 1 | 1 | 36 (B), 43 (A) |
| 2x Up-Armored | 2 | 0 | 199, 166 |
| 2x Kinetic Overcharge | 2 | 0 | 188, 132 |
| 2x Rapid Cycle Mechanism | 2 | 0 | 156, 139 |

Two armor upgrades increase Veltrix from 115 to 315 HP (+174%); two rapid-cycle upgrades reduce 0.9 s to 0.5 s (80% more potential launches per second). Both effects and pool limits were verified in the live combat actor. All three stacked items are potent with unequal equipment. The data does not establish that armor alone is too strong, or that equal-loadout matches would be as lopsided. Next compare equal upgrade counts across opposing teams, multiple characters and seeds, plus one vs two copies, before choosing a nerf.

### Natural attack reach trial

Current grid combat uses class-fixed natural reach (melee 1 / support 2 / marksman 3 hexes). Legacy values like Nyxis 250 vs Veltrix 275 vs Solvyr 290 therefore do not distinguish their base hex reach, despite different displayed pixel stats.

The new optional `CharacterData.attack_reach_hexes` gives a real designer-controlled per-unit value (0 means retain the class default). `get_natural_attack_hexes()` can be shared with roster UI; live actors retain the existing temporary and equipment bonuses and extended-hit falloff. Pixel reach is still used in previews and abilities where appropriate.

Same mixed drafts, same seed 420, role-based placements, no equipment on either team:

| Trial (Veltrix / Thesira) | A wins | B wins | Winner's remaining HP |
| --- | ---: | ---: | --- |
| 3 / 2 (current) | 0 | 2 | B: 36, 58 |
| 4 / 3 (longer) | 2 | 0 | A: 79, 18 |
| 2 / 1 (shorter) | 0 | 2 | B: 172, 113 |

Reach materially affects combat outcomes. This trial is not a recommendation to buff both characters; their permanent resources remain unchanged. Test each change separately and against diverse opponents before authoring nonzero reach.

Existing board-combat smoke's 0.22 s projectile arrival check failed on both main and the candidate on Godot 4.8, but passed with more scheduling margin; the combat UI team's change handles that test independently. This is not a reach regression.

## Repeatable tuning loop

1. Use mirrored round pairs with disjoint drafts, multiple seeds and formations; track class and faction matchups with equal loadout budgets.
2. Compare baseline vs one small candidate change at a time (damage, interval, authored reach, movement, health or effect amount).
3. Inspect round length, side bias, winning HP, attack starts and win rates; do not balance every unit to 50% across deliberately favorable/unfavorable matchups.
4. Prefer robust improvements across several independent pairs; run fast stat smoke and existing gameplay/UI smoke after each confirmed change.
5. Keep actual roster updates separate from experimental data overrides. Review visual/animation changes with the owner before installation.

Initial evidence is a small sample, not final competitive balance. Human PvP playtests remain necessary.
