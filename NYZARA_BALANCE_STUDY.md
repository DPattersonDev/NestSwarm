# Nyzara balance study — 26 Dec 2026

Integrated study base: c234ca64559dbdd8ef367817e5fc70e2c0e75d90, Godot 4.8, separate isolated checkout. **58 actual 4v4 rounds completed, no timeouts, all side mirrors complete. No production stat, AI rule, upgrade, or art changes.**

## What David observed

The match logs showed Extreme won three best-of-seven matches 4–0, with Nyzara in all three opening rosters. She recorded 173 printed basic-hit entries totaling 4,394 logged attack damage (not necessarily applied HP damage: shield absorption, overkill, mitigation and timing can alter actual impact). She led raw logged attack damage in matches 1 and 3 and was second behind Syrra in match 2. First match's two Up-Armored stacks brought her base 105 HP to 305. That's a reasonable MVP impression, not proof she is independently overpowered.

All three AI opening drafts had **two separate faction bonuses plus two Assassins**, including a Scolyra ally (Mordrax twice, Veltrix once). Match 1 uses Caraphex2/Scolyra2; matches 2/3 Anttalope2/Scolyra2. Scolyra2 adds +1 damage per sustained-target venom stack, up to five, while Assassin2 improves mobility and new-target damage. Armor extends time alive to use this cadence. Contrast previous faction tests: two standard seeds saw Caraphex four-role drafts 20/20, Vesper 2/10 and Lepidra 0/10 in first full matrix. David's match 2 had three Lepidra (only the two-unit tier), match 3 three Fighters and one Marksman, no Vanguard/Support. Draft construction, equipment and faction balance merit attention before a Nyzara-specific nerf.

## Character mechanics

| Assassin | HP | Damage | Attack interval (s) | Nominal base damage/s | Move speed |
| --- | ---: | ---: | ---: | ---: | ---: |
| Nyzara | 105 | 19 | 0.80 | 23.75 | 105 |
| Syrra | 110 | 21 | 0.92 | 22.83 | 97 |
| Noctren | 115 | 18 | 0.88 | 20.45 | 105 |
| Zekrin | 120 | 17 | 0.84 | 20.24 | 98 |
| Virex | 140 | 18 | 0.98 | 18.37 | 85 |
| Vexira | 130 | 16 | 0.95 | 16.84 | 90 |

Nyzara is the fastest nominal base attacker (only ~4% above Syrra's nominal DPS) with the lowest HP. Natural attack range is 1 hex, like other melee. Flashstep at combat start dashes toward a low-HP enemy in the back rows and shortens the first recovery by 20%. Her unique Special, Venom Flash, assists once after a target dies when acquired. Her character instinct prioritizes opposing Scolyra, which can redirect her away from an accessible backline target; the board still applies actual movement, pathing and targeting.

Two legal Up-Armored copies add a flat 200 HP (+190%, 105→305). Two Kinetic Overcharge copies instead raise her ATK 19→35; two Rapid Cycle copies reduce interval 0.80→0.40s (still only 105 HP). More damage/attack speed is not useful if a melee attacker dies before landing attacks.

### Extreme upgrade diagnostics

Called the real Extreme scoring and upgrade selection functions with the same opponent fixtures (no proprietary hidden information or simulated damage). For both fixtures, all five tested assassins chose **Up-Armored first**, not only Nyzara. Current model values durability logarithmically; low HP makes the flat +100 very valuable. First armor score for Nyzara 20.08, compared with Syrra 19.40, Noctren 18.78, Zekrin 18.19 and Vexira 17.12.

Four sequential picks on both tested drafts:
- Nyzara and Noctren: Armor → Kinetic Overcharge → Targeting System → Armor.
- Syrra: Armor → Targeting System → Kinetic Overcharge → Armor.
- Zekrin and Vexira: Armor → Kinetic Overcharge → Targeting System → Kinetic Overcharge.

Targeting System executes enemies at or below 15% HP following a valid damaging attack. The score doesn't uniquely favor Nyzara; durability, finishing power and actual team synergies make her attractive. Variety belongs with the AI team; no draft-specific ban recommended.

## Controlled actual-game findings

The fixture takes the current `game.tscn` combat engine, seeded mirrored formation, real BattleStats, ability code and actual equipment. Records use the existing **attributed actual HP damage + effective healing** contributor metric (not raw outputs, shields or overkill). Attack starts are observed initiations; target sample share reflects frames while candidate alive, not number of hits. Full results in NYZARA_STUDY_RESULTS.csv.

A fixed core of Brontis / Ignivar / Virex is used with each candidate assassin. This preserves 2-Assassin and 2-Caraphex bonuses for each substitution and uses no Scolyra ally, avoiding giving Nyzara a special faction advantage in the isolated comparison. Two opposition teams are used: Mordrax/Kaelor/Myraxa/Solvyr ("rival tank": one opposing Scolyra tank) and Droven/Kaelor/Nyxis/Velkara ("Anttalope counter"). All geared comparisons give A's candidate two cards and B's Marksman two damage cards. The bare comparisons give neither side equipment.

### Bare comparison (12 rounds)

| Candidate | Rival tank wins / 2 | Avg attributed HP | Anttalope wins / 2 | Avg attributed HP |
| --- | ---: | ---: | ---: | ---: |
| Nyzara | 2 | 30.5 | 0 | 129.5 |
| Syrra | 2 | 100.5 | 0 | 77.5 |
| Noctren | 2 | 107.0 | 0 | 69.0 |

Nyzara never led ally contribution in the four bare rounds; against Mordrax she sampled him as target 86% of alive frames, with one side delivering zero attack starts before defeat. This is actual matchup vulnerability rather than an unbeatable assassin. Team wins versus rival tank were secured by the fixed core regardless of assassin.

### Identical armor budget (20 rounds)

| Candidate | Rival tank wins / 2 | Avg attributed HP | Anttalope wins / 2 | Avg attributed HP |
| --- | ---: | ---: | ---: | ---: |
| Nyzara | 1 | 123.0 | 2 | 253.5 |
| Syrra | 2 | 183.0 | 0 | 129.0 |
| Zekrin | 2 | 156.5 | 2 | 256.0 |
| Noctren | 2 | 153.0 | 0 | 123.0 |
| Vexira | 2 | 144.0 | 0 | 186.5 |

Nyzara was strong when her armor protected her against Anttalope, but Zekrin with equal armor was equally successful and contributed slightly more HP. All other assassins won both rival-tank mirrors; Nyzara split them and contributed less than the alternatives. Therefore her output advantage is matchup-dependent. Two armor copies also extend Nyzara mean alive time against rival tank from 4.28s (bare; enemy unupgraded) to 11.17s (geared battle), versus 2.45s or 2.41s using damage/rapid cards with the same geared opposing team.

### Equal-budget offense comparison (16 rounds)

| Candidate | Item ×2 | Rival tank wins / 2, avg HP | Anttalope wins / 2, avg HP |
| --- | --- | --- | --- |
| Nyzara | Damage | 0, 37.0 | 0, 181.0 |
| Nyzara | Rapid Cycle | 0, 30.5 | 0, 177.0 |
| Syrra | Damage | 0, 98.5 | 0, 116.0 |
| Syrra | Rapid Cycle | 0, 111.0 | 0, 109.0 |

All eight pairs lost to same-budget opponents in these particular drafts. Armor is a meaningful survival investment for melee; reducing Nyzara's base damage or fire rate without testing durability would miss this observed mechanism. Earlier equal-budget Marksman study showed armor was not universally better than damage/cooldown either.

### David's exact M1 opening rosters (10 more rounds)

A original: Ignivar/Mordrax/Virex/Nyzara; alternatives replace only Nyzara with Syrra/Noctren. B: Droven/Veyra/Nyxis/Tarsik. Same seeded role-based formation for each mirror, **controlled rather than reconstructed** actual player gear and placement. At two-item budget A candidate gets two armor, B Nyxis gets two damage; at four-item budget candidate and Nyxis each receive two armor, one damage, one execute. Nyzara gets an extra Scolyra2 faction bonus from Mordrax, unlike the Syrra/Noctren alternatives; this reproduces the actual draft synergy rather than pretending to compare equal faction bonuses.

| Candidate / budget | A wins / 2 | Avg attributed HP contribution | Ally top contributor |
| --- | ---: | ---: | ---: |
| Nyzara, 2 cards | 0 | 242.0 | 2/2 |
| Syrra, 2 cards | 0 | 176.5 | 1/2 |
| Noctren, 2 cards | 0 | 152.0 | 0/2 |
| Nyzara, 4 cards | 0 | 357.5 | 2/2 |
| Syrra, 4 cards | 0 | 269.5 | 2/2 |

Nyzara really can be the highest contributor in the logged-type lineup, confirming David's observation. But the controlled player draft beat it in every mirror, even at four matching cards; high personal contribution is not equivalent to winning. Nyzara's observed contributions increased with gear and Scolyra synergy but don't support a global stat nerf.

## Recommendation

Do **not** change Nyzara's base stats or reduce every Assassin based on these sweeps. Current evidence supports preserving her fast glass-cannon identity, meaningful opponent-side faction counterplay, and AI roster variety. Give David a practical option: try the tested opening M1 roster again with damage investment on Nyxis (two Kinetic Overcharge in the controlled two-card fixture) and deliberate formation; or consider Mordrax to draw Nyzara's rival priority and deny the AI that teammate. None is a guaranteed win in a real draft.

Next balance iteration should address prior measured Caraphex durability and poor Vesper/Lepidra outcomes on independent seeds and mixed lineups, then compare armor investment across all melee classes and late-round item distributions before changing item caps. All conclusions here are fixture-specific; one seed per mirrored opponent and small fixed rosters cannot prove universal balance. Additional independent seeds would be required before implementing any numerical candidate (the harness supports opt-in isolated `--nyzara-interval=0.84` for such a future test; no permanent resource was changed).

## Repeat

```sh
godot --headless --path . --script res://tests/nyzara_balance_study.gd -- --profile=ai_diagnostics
godot --headless --path . --script res://tests/nyzara_balance_study.gd -- --profile=variants --seed=904
godot --headless --path . --script res://tests/nyzara_balance_study.gd -- --profile=base --seed=904
godot --headless --path . --script res://tests/nyzara_balance_study.gd -- --profile=gear --seed=904
godot --headless --path . --script res://tests/nyzara_balance_study.gd -- --profile=logged --seed=904
godot --headless --path . --script res://tests/nyzara_balance_study.gd -- --profile=late --seed=904
python tools/summarize_nyzara_study.py study-*.log
```

Use `--shard=0/2` and `--shard=1/2` for separate complete mirrored fixtures. Avoid combining duplicate copies of the same run; the summary tool flags duplicate or incomplete mirror records.
