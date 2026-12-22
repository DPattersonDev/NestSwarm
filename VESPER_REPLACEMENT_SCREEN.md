# Vesper replacement screen preview

The between-round replacement screen has been rebuilt around a Vesper hive altar.

## What changed
- Four current-team avatars use each character resource's actual `battle_texture` PNG. No generated character placeholders are used.
- Avatars show the full transparent character artwork and can be inspected with a click/tap.
- Desktop and touch drag-and-drop onto the altar arms the sacrifice. A click by itself only opens character details.
- The inspection panel reads the character's configured basic and signature abilities from `UpgradeDatabase`, plus earned upgrades from `GameState.character_upgrades`.
- Displayed stats include base values and recognized owned equipment bonuses.
- Confirming the offering retires the character, removes their upgrades and placement, then displays four eligible recruits using the same actual-art avatar cards.
- Selecting a recruit opens its details before the player confirms recruitment.
- Skip and the shared between-round timer preserve the existing replacement flow.

## Test in Godot 4.4
1. Fetch this branch in GitHub Desktop.
2. In Godot, open `Scene/ReplacementScreenPreview.tscn` and press F6 to launch the screen immediately with a sample Raxen/Karnyx/Scyrix/Aurex team and a couple of Aurex upgrades. This only seeds in-memory preview state.
3. To test the real game flow, run the main scene and play through a round until the between-round replacement screen appears.
4. Open `project.godot` in Godot 4.4.
5. Click a character to inspect stats, basic ability, signature ability, and earned upgrades.
6. Drag the character avatar onto the Vesper altar and confirm the sacrifice.
7. Inspect a replacement candidate, then recruit them.
8. Repeat on a touch device to check drag/drop behavior and layout scaling.

To run the automated smoke test:

```bash
godot --headless --path . --script res://tests/replacement_screen_smoke.gd
```

The test verifies actual texture references, ability data, upgrade-adjusted stats, click-versus-drag behavior, retirement, and replacement eligibility. It has not been run in this environment because the Godot engine is unavailable here; please run it in your local Godot 4.4 installation.
