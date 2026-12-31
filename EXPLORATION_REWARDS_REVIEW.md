# Guest-local exploration rewards (review only)
Open existing Characters from Home; read an Overview or Story and scroll to the
bottom to explicitly acknowledge it. Mark read grants +10 local Nectar once;
the button then shows Claimed. Tab changes, swipes, clan filters and browsing do
not grant awards. This is a self-attested exploration reward, not verified
reading; no forced timer, quiz or personal tracking. The source lore is unchanged.

The profile keeps a separate bounded catalog-key claim ledger, validates loaded
IDs and exact amounts, and commits each claim atomically. Older profiles without
the optional ledger load normally. Rewarding exploration does not grant XP,
rank, benefits in combat or any online/premium currency. The existing local
review trial can consume local Nectar regardless of whether it was earned by
matches or exploring. This is not a trusted economy; the user owns local files.
Do not import these guest claims into a future server wallet.

Rates are prototype constants in player_profile.gd: 10 per overview or story.
Thirty characters with two rewards each = 600 one-time total, equivalent to 12
full 50-Nectar wins or 30 minimum 20-Nectar losses. Consider a 300 total cap
via 5+5, or 10 per character across both pages. Neither a final rate nor final
store pricing is approved. If rates change after review claims have been saved,
migrate claims or retain explicit historical reward generations; do not simply
change validation rates. Keep the review candidate on separate test profiles;
returning a profile with exploration-funded entitlements to old main may reject it.

Headless Godot 4.8 checks:
- tests/exploration_rewards_smoke.gd and a second process with -- --reload
- tests/character_browser_smoke.gd
- existing store and progression regression scripts
Physical touch/browser layout and device frame performance are not verified.
