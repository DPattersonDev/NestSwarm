# Local player progression preview

Local profile only, no authentication or server-authoritative account. All characters, stats, upgrade/recruit offers, and ranked/casual/custom play are unchanged. No cash balance, purchases, or catalog items yet.

- Start level 1; reach level 2 at 250 XP. Each subsequent level needs 50 additional XP; level cap 25 while lifetime XP and earned Nectar continue to accrue.
- Completed VS AI matches are best-of-seven / first to four. XP = 100 + round wins × (20/25/30/35 for Easy/Medium/Hard/Extreme) + match win bonus (40/50/60/70).
- Nectar = 20 + 5 per round won + 10 for a match win. Medium 4–2 win = 250 XP and 50 Nectar; 2–4 loss = 150 XP and 30 Nectar.
- Only confirmed VS AI drafts receive a random match ID; a normal terminal score is required. Leaving the game early, local custom, casual PvP, ranked, and diagnostic direct battle fixtures earn nothing. The same result ID cannot settle twice, including after reload.
- Local versioned JSON save is at `user://nest_swarm_profile_v1.json`. Single writer, same-directory temporary file with flush/rename and validated ledger totals. Invalid/unknown save versions are left untouched; no silent overwrite. Not an anti-cheat mechanism or power-loss/database guarantee.
- Main menu and empty store display level, next-level XP progress and earned Nectar. Results show XP/Nectar acquired. Store explicitly says real-money purchases are unavailable; no fake wallet or payment hooks.
- Future real accounts, cross-device persistence and cash purchases require a trusted server, separate entitlements/receipts and applicable platform purchase policies. Offline ledger is not trustworthy as an online currency source.

Smoke (isolated data directory):
```sh
XDG_DATA_HOME=/tmp/nestswarm-profile-test godot --headless --fixed-fps 60 --path . --script res://tests/player_profile_smoke.gd
XDG_DATA_HOME=/tmp/nestswarm-profile-test godot --headless --path . --script res://tests/player_profile_smoke.gd -- --reload
```
The first opens actual Play → VS AI → Medium → draft → placement → combat, abandons one natural 4v4 after a round, then runs a real best-of-seven using timeout paths between rounds. It verifies rewards exactly once, menu/store labels, duplicate and conflicting results across reload, custom mode exclusion, and threshold formula. The second is a separate process and checks persisted results.
