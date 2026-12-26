# Approved basic-motion, attack and combat-readability pass
- 30 explicit per-character visual profiles in combat_motion.gd, from David's approved Art & motion review: existing portraits and 4×2 sprite-frame atlases only. No new character artwork or game rules.
- Movement cadence follows actual velocity; attack animation starts at the real attack event. Actual 0.07 s windup, 0.12 s projectile wait, attack cooldown calculation, damage, range, targeting and pathfinding are unchanged. Each weapon has its own effect profile.
- When inspecting one combatant, the selected unit's reachable hexes are outlined, with additional range amber. Ledger shows natural reach, effective reach, cooldown and attacks/sec. Clear by selecting empty space.
- Approved character activation effects occur only on real affected targets: buff recipients, shield grants and absorption, mark/corrosion/debuff, real dash/leap endpoints, actual secondary impacts. No new class/faction activation designs are enabled in live combat.
- Existing generic heal/shield/poison/hit effects remain truthful, including when those underlying events come from a class or faction synergy.
- Phantom Bulwark currently delays targeting instead of spawning the nominal phantom. Do not invent a phantom visual or imply a new unit exists.

Open Scene/AllCharactersAnimationPreview.tscn (F6) for existing roster pose review.
Open Scene/SynergyAnimationReview.tscn (F6) for six stand-alone *review-only* synergy activation proposals. This scene is not reachable from the game and never alters gameplay. Do not wire its novel cues into live combat before approval.
