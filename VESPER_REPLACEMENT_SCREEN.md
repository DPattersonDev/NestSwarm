# NESTSWARM replacement screen — Sacrifice Screen 3

The user-provided image **Sacrifice Screen 3.webp** is the visual authority for this screen. Preserve its 16:9 composition and do not introduce alternate layouts.

## Composition
- Top-left Vesper bee emblem, REPLACEMENT title, and the exact instruction: “Select a character to inspect their stats, then drag them to the altar to sacrifice them.”
- Top-right round number and remaining decision time.
- Four full-body characters in one horizontal lineup across the left and center, each on an individual low gold-edged pedestal. Use each selected `CharacterData.battle_texture` directly.
- A broad, low, flattened hexagonal offering platform at the lower center, integrated with the arena floor and marked with a bee emblem. The altar is the only sacrifice drop target.
- Right-side dark inspection panel with selected character portrait, name, faction/class, current HP/Attack/Speed/Range/Cooldown, basic and signature abilities, and active faction/class synergy information.
- Bottom row: Back (left), Skip Replacement (center), Confirm Sacrifice (right).

## Data and interaction
- Character art, stats, basic abilities, and signature abilities come from existing `CharacterData` resources and `UpgradeDatabase`; owned stat upgrades and permanent faction/class stat effects are included in displayed current stats.
- Trait details use actual faction/class identity and the active synergy tiers from `SynergyManager`; no invented character traits are added.
- Clicking/tapping a character selects it for inspection only.
- Dragging its full-body avatar to the central bee altar arms the sacrifice.
- Confirm Sacrifice explicitly retires that character and moves to replacement selection.
- Replacement candidates use the same pedestal lineup and inspection panel, but cannot be dragged as another sacrifice.
- Skip Replacement bypasses sacrifice and continues to the upgrade screen.

## Preview and validation
Open `Scene/ReplacementScreenPreview.tscn` in Godot 4.4 and press F6. The preview seeds Raxen, Karnyx, Scyrix, and Aurex, selects Aurex for the inspection panel, and sets the timer to 53 seconds.

Run:
```bash
godot --headless --path . --script res://tests/replacement_screen_smoke.gd
```

The smoke test checks the composition anchors, timer, actual character PNGs, ability data, upgrade-adjusted stats, trait/synergy data, drag-to-altar confirmation, sacrifice retirement, and replacement eligibility.

The repository currently contains `Art/Arenas/Vesper/vesper_arena_placeholder.png` as the landscape arena source. The approved reference image is more detailed than that repository background; the screen layout and altar are built to match the reference, while the existing Vesper arena asset is retained rather than introducing a substitute generated background.
