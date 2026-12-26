# NestSwarm Play modes and ranked foundation

## Available now in this branch

- Main menu `Play` opens VS AI (Easy, Medium, Hard, Extreme; first to four), casual PvP (private direct Host/Join over ENet, first to three), ranked status, and the previous local custom match.
- Casual PvP retains existing host-authoritative combat and the validated private formation/upgrade flow. It is not a public matchmaking service.
- Store opens with no items, currency balances, checkout, or purchase hooks.
- Ranked opens an honest development-status screen. The queue is disabled until a trusted service exists. Provisional pure Elo calculations in `scripts/ranked_rating.gd` can be unit tested independently; no actual rankings are persisted or shown yet.

## Before enabling public casual or ranked matchmaking

1. Pick a service deployment and account identity strategy; no provider, paid plan, or account has been selected.
2. Introduce a trusted game server or verified authoritative match execution. The existing peer host can alter its own simulation and is appropriate only for friends, not ranked credit. Reuse the existing `pvp_rules.gd` validation and server/guest snapshot split; keep a single battle authority. Public players submit decisions, not stats or results.
3. Keep casual and ranked queues separate. Issue server-owned match/session IDs; match players on compatible builds and, for ranked, rating proximity that widens after waiting. Establish policy for timeout, cancellation, reconnect, forfeit and repeated disconnects before release.
4. On ranked match completion, settle a verified server result in one database transaction, comparing current ratings and marking the match ID settled exactly once. Never trust client-supplied result/rating or award credit for casual/private sessions. Prototype Elo uses 1000 initial rating, K=32 and zero-sum movement; calibrate these parameters and eventual rank divisions before launch.
5. Add real queue states, errors, patience/cancel controls and rank display to the existing Ranked screen after the backend works. Add end-to-end tests with two authenticated players, duplicate result/replay attempts and simultaneous settlement, reconnect, mismatch, and untrusted client inputs.

## Test commands

```sh
godot --headless --path . --editor --import --quit
godot --headless --path . --script res://tests/play_menu_smoke.gd
godot --headless --path . --script res://tests/ranked_rating_smoke.gd
godot --headless --path . --script res://tests/private_pvp_smoke.gd
```

See PRIVATE_PVP_README.md for the existing direct two-peer network test.
