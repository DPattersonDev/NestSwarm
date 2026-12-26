# Balance lab — iteration 2

Base: integrated `atlas/dec26-playtest-build` at ebf957699b1fb6df62573e440d619491d966510a, tested in a separate Godot 4.8 checkout. No runtime code, animations, upgrade definitions or roster values are changed by this lab.

## Repeat the matrix

Import once as in BALANCE_LAB.md, then:

```sh
godot --headless --path . --script res://tests/balance_round2_benchmark.gd -- --profile=factions --seed=620
godot --headless --path . --script res://tests/balance_round2_benchmark.gd -- --profile=roles --seed=620
godot --headless --path . --script res://tests/balance_round2_benchmark.gd -- --profile=builds --seed=620
```

Use `--shard=0/3`, `1/3`, `2/3` in distinct processes/logs to split all complete mirrored pairs (not individual rounds); combine using:

```sh
python tools/summarize_balance_round2.py factions-*.log roles-*.log builds-*.log
```

The tool flags incomplete pairs, duplicates, and separates timeouts rather than counting a stalled battle as a win. Each faction draft includes its Vanguard, Fighter, Marksman and Support; every pair uses the same lane permutation (seeded per pair) and swaps sides. The roles profile tests one four-Assassin draft versus each of these faction drafts. Builds profile gives Veltrix and Nyxis **equal two-copy upgrade budgets** (each owns two armor, two damage, or two cooldown items), all other actors unchanged. All build conditions use the same seed. `BALANCE2_ROUND` records actual combat totals, winners, observed attack starts, effective starting HP/ATK/range/cooldown, duration and remaining HP. Repeating seeds explores additional formations/timing; it is not strict deterministic replay.

## Initial complete matrix: 60 rounds

All 60 rounds completed, no timeout or missing side mirror. Measured outcomes are in BALANCE_LAB_ROUND2_BASELINE.csv; the round seed includes its stable pair offset. This represents 30 faction, 12 role, 18 equal-budget build rounds.

### Factions

| Draft faction | Wins / 10 | Result |
| --- | ---: | --- |
| Caraphex | 10/10 | Beat every other faction on both sides |
| Anttalope | 8/10 | Lost both to Caraphex |
| Scolyra | 5/10 | Beat Vesper/Lepidra, split Formicara |
| Formicara | 5/10 | Beat Vesper/Lepidra, split Scolyra |
| Vesper | 2/10 | Beat only Lepidra |
| Lepidra | 0/10 | Lost both mirrors to every faction |

Mean round duration 19.88s; side wins 16 vs 14. This is meaningful across all matchups, but only one roster and formation seed per opponent. Not a universal faction win-rate estimate. Caraphex is the clear investigation priority.

The tested Caraphex four has 760 base HP across the lineup, already more than Vesper (655), Anttalope (630), Scolyra (605), Formicara (690) and Lepidra (635). Four-Caraphex Last Shell raises effective starting HP to approximately 951 (rounded per unit) **before** low-health shields; up to another 20% individual max HP shield can appear. This is a plausible contributor to its measured dominance, not proof that a single unit causes the imbalance. The Vesper matchup had 363.5 average remaining Caraphex HP, Lepidra 490, Formicara 232, Anttalope 177.5, Scolyra 87. It will take more than a cosmetic change to close the largest gaps.

### Role concentration

Assassins: Zekrin, Syrra, Nyzara, Vexira.

| Opposing four-role faction | Assassin wins / 2 |
| --- | ---: |
| Vesper | 2 |
| Anttalope | 0 |
| Caraphex | 0 |
| Scolyra | 2 |
| Formicara | 2 |
| Lepidra | 2 |

Mean duration 10.36s; Assassins 8/12, sides 6/6. Anttalope and Caraphex survive the burst and beat this draft on both sides, so a universal assassin nerf would remove meaningful counterplay. Further test mixed Assassin drafts, other assassin lineups, placement and targeted counters.

### Equipment: equal budgets, not unequal stress test

A is Mordrax/Thesira/Tharos/Veltrix; B is Brontis/Kaelor/Melora/Nyxis. A and B receive exactly two of the stated item on their respective Marksman.

| Veltrix \ Nyxis | Armor x2 | Damage x2 | Rapid Cycle x2 |
| --- | ---: | ---: | ---: |
| Armor x2 | 0–2 | 0–2 | 0–2 |
| Damage x2 | 2–0 | 0–2 | 1–1 |
| Rapid Cycle x2 | 1–1 | 0–2 | 0–2 |

Cells show A–B wins. Mean duration 16.64s; side wins 7 vs 11. Draft B often wins when upgraded equally; item effectiveness depends on the character/draft matchup. Armor changes Veltrix 115→315 max HP, but armor-only did not dominate equally funded damage or cooldown. **No armor cap or stat nerf recommended based on this evidence.** Rapid-cycle changes 0.90s base attack interval to 0.50s (80% theoretical extra attack starts); its value also varies with matchup, movement, hit timing and whether the unit survives. Actual observed whole-round attack-start rates corroborate the fire-rate change: Veltrix averaged 1.77 starts/s with Rapid Cycle versus 1.08 with Armor and 1.07 with Damage; Nyxis 1.40 versus 0.94 and 0.92 respectively. These are attempted starts per wall second including movement/death time, not landed hits. Examine damage and cooldown budgets across units/roles with additional seeds.

### Controlled Caraphex follow-up

The lab permits a narrow isolated data override without changing the live roster:

```sh
# Same seed and all Caraphex pairs, one candidate variable changed:
godot --headless --path . --script res://tests/balance_round2_benchmark.gd -- --profile=factions --seed=620 --caraphex-only --brontis-hp=220
# A different independent formation seed, baseline HP:
godot --headless --path . --script res://tests/balance_round2_benchmark.gd -- --profile=factions --seed=621 --caraphex-only
```

Brontis trial HP 240→220 means effective starting HP in the four-faction draft 300→275. The resource is duplicated and the real combat actor applies the candidate; cached/official CharacterData stays unchanged. Both follow-ups completed: ten candidate rounds and ten independent-seed standard rounds, no timeouts and every mirrored pair complete. All 20 were Caraphex wins. Together with the initial full matrix, the standard Caraphex lineup won 20/20 across two seeds. The trial lineup still won 10/10. Signed winning margin means Caraphex's remaining unshielded HP since it won every trial.

| Opponent | Original 240 HP, seed620 mean margin | Trial 220 HP, same seed mean margin | Original 240 HP, independent seed621 |
| --- | ---: | ---: | ---: |
| Vesper | 363.5 | 338.0 | 328.0 |
| Anttalope | 177.5 | 123.0 | 116.0 |
| Scolyra | 87.0 | 62.0 | 82.0 |
| Formicara | 232.0 | 156.0 | 232.0 |
| Lepidra | 490.0 | 465.0 | 477.5 |
| Overall | 270.0 | 228.8 | 247.1 |

The 20 HP trial decreased average same-seed winning margin by 41.2 HP (~15%), but **did not change any match winner**. The independent seed also changed average winning margin by 22.9 HP without any stat change. Therefore the broad Caraphex advantage is real in this fixture, yet a Brontis-only nerf is not sufficient and could weaken Brontis in mixed lineups (not tested here). Leave official data unchanged pending broader mixed-team and faction-bonus testing. See BALANCE_LAB_ROUND2_CARAPHEX_TRIAL.csv for the individual outcomes.

**Iteration 2 final total: 80 completed real rounds (60 initial + 20 follow-up), no timeouts, no missing side swaps.** No permanent adjustments have been made.

## Next iteration

Prioritize diagnosing Caraphex's max-HP multiplier and shield endurance, and Vesper/Lepidra weakness; retain distinct faction identities. A possible next controlled trial would test the four-member Caraphex health multiplier from 25% to 20%, keeping their two-member 15% and shield identity intact. Measure across full and mixed teams before choosing whether to install. Then test a separate Lepidra/Vesper compensation candidate. Do not reduce every unit or change animation timing to balance combat speed.
