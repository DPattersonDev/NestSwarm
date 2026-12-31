# Orion — December 30 evening playtest

Main SHA `1faa2266a9afadec480234c6a9f7ce74f7f94c18`, verified remote; Godot 4.8, headless actual navigation/buttons with fixed 60 FPS and isolated local profiles. This is a scripted playtest, not rendered or physical phone play. No source/game settings changed.

## Reproduction
Import with `godot --headless --editor --path . --import --quit`, use fresh XDG directories for each run; run `godot --headless --path . --fixed-fps 60 --script res://tests/orion_daily_local.gd` (add `-- --defensive` for second lineup). Seed 301226 immediately before Extreme difficulty press. There is no in-app seed selector. Seeded offers/card choices repeated; frame-level combat timing differed in repeated normal formation, so not claiming deterministic combat.

Both runs: offered Kaelor, Ignivar, Mordrax, Melora, Mavros, Vorren, Thesira, Noctren. Selected Mordrax, Ignivar, Melora, Kaelor. AI seed 1000556087, offered Zekrin, Scyrix, Syrra, Myraxa, Velkara, Aurex, Solvyr, Mavros; searched 70 legal quartets; drafted Aurex, Scyrix, Syrra, Zekrin. AI formation Scyrix(2,3) Aurex(1,1) Syrra(0,3) Zekrin(3,3) in its own cells.

| Formation | Mordrax | Ignivar | Melora | Kaelor/Vorren | Result |
|---|---|---|---|---|---|
| Front screen | (1,3) | (1,0) | (2,0) | (2,2)/(2,3) | 0–4 loss |
| Rear guard | (1,0) | (1,1) | (2,1) | (2,3) | 0–4 loss |

After round 1, sacrificed Kaelor in actual replacement altar handler, offered Vorren, Tarsik, Zekrin, Tharos; chose Vorren (two legal catch-up picks: Up-Armored, Reactive Exoframe). Both runs clicked actual 3-card offers:
- R1 aftermath: Mordrax Retaliation Protocol; Ignivar Ricochet Round; Melora Emergency Aid.
- R2 aftermath: Mordrax Guardian's Reach; Ignivar Entrenched Position; Melora Purifying Pulse; Vorren Long Barrel Conversion.
- R3 aftermath: Mordrax Quantum Thrusters; Ignivar Siege Cannon; Melora Long Barrel Conversion; Vorren Phantom Bulwark.
AI won all rounds and retained its four after each; 4 actual three-card picks per between-round phase, no AI sacrifice was expected or observed. The recorded picks and diagnostic seeds are preserved in the QA output logs.

Front-screen repeat: 695/790/671/610 frames; surviving enemy count 3/2/4/4. Initial front-screen run 710/790/671/709 frames, same score. Rear guard: 562/1401/889/598 frames; survivors 4/1/2/4. Rear guard R2 only Aurex (95 HP) survived vs front screen repeat Aurex (230 HP) and Scyrix (39 HP). Other rounds varied; do not infer universal formation superiority. Aurex survived every round of both measured layouts: an enemy damage carry worth protecting or disrupting in a future test. Backline assassin pressure persists even with two tanks. No AI/stat change recommended from this narrow sample.

Each fresh local profile earned one completed-match award, 100 XP and 20 Nectar. Zero harness failures; no script errors/warnings observed in the two recorded QA runs.

## Potential design question (not changed)
Player sacrifice offer included enemy-team Zekrin. `Scene/replacement_select.gd:522–538` excludes only current own roster and retired player names; `scripts/ai_opponent.gd:567–575` excludes both teams and both retired lists for Extreme recruitment. Does the design permit player/AI character overlap after a round, or should both use the same exclusion rule? Ask before changing either. Selected Vorren, so no mirrored team tested.

Files on this QA branch are non-production review/test only, with no merge to main.
