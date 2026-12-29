# Faction trial — review concept only

No production store inventory or price has been selected. No payment, network request, online account entitlement, competitive advantage, or guest-to-online transfer is implemented.

From Home → Store, unlock the Vesper vs Caraphex trial with 100 **guest/local Nectar**, then launch the actual placement and combat scenes. Choose a formation for Veyra, Melora, Tharos and Aurex. The opposing roster and formation are preset (Brontis/Kharvos forward, Aurelia/Ignivar behind). The one-round trial ends with the standard results panel; Play Again returns to placement and costs nothing. Normal VS AI still earns local reward and remains available to all. No reward from the trial. Difficulty, pricing and commercial content remain undecided. The trial is not a deterministic simulation; combat abilities may include randomness.

The existing local save uses its gross earned Nectar to reconcile match records. A single review-only entitlement records the 100 cost atomically and the displayed balance is gross less owned entitlement. Opening pre-existing v1 profiles works. Older branch builds may display gross earnings rather than subtract the review entitlement, but preserve the unknown field on save; this is intentionally not a launch economy and accepts no online conversion.

A future real-money option could be a permanent, restorable scenario pack, not a premium-wallet prototype. Do not add purchases until platform support, transaction ownership, entitlement restore/revocation and deletion/privacy handling have been designed and tested against actual platform requirements. Neither a paid purchase nor local spending should give combat or ranked advantages.

## Verification
Run in a dedicated XDG_DATA_HOME:
```
godot --headless --path . --fixed-fps 60 --script tests/store_contract_smoke.gd
godot --headless --path . --fixed-fps 60 --script tests/store_contract_smoke.gd -- --reload
godot --headless --path . --fixed-fps 60 --script tests/play_menu_smoke.gd
```
The first smoke uses fixture-earned local match rewards (two Medium wins) rather than playing two full matches, then uses the real Store → Placement → natural 4v4 → Results → free replay flow. The free sacrifice teaching scenario is intentionally not included yet. No balance tuning or physical-device testing performed.
