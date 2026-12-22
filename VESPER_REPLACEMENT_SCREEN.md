# Vesper replacement screen — approved layout

The replacement screen follows the approved expanded mockup: a full arena scene, four full-body characters on individual pedestals, the central bee-marked floor platform as the offering target, and a right-side character inspection panel.

## Composition
- Full-screen landscape Vesper arena artwork from `Art/Arenas/Vesper/vesper_arena_placeholder.png`. This is the wide arena asset, not the portrait combat-board texture.
- Four full-body character portraits across the arena's left/center area. Each uses the real `CharacterData.battle_texture` PNG and stands on a small low-profile Vesper-style plinth.
- The center bee medallion/platform is the sacrifice destination. The drop zone is transparent and only shows a subtle gold ring while dragging over it; no separate rectangular altar is drawn.
- The selected character's real portrait, faction, class, current stats, basic ability, signature ability, traits, and earned upgrades appear in the right-side inspection panel.
- Replacement title and round countdown remain at the top; Skip Replacement and Confirm Sacrifice remain along the bottom.

## Interaction
- Clicking/tapping a current-team character selects and inspects them.
- Dragging their full-body avatar onto the central bee platform arms the sacrifice.
- The player must press Confirm Sacrifice to proceed.
- The replacement candidates use the same portrait/pedestal layout and inspection panel, but cannot be dragged to sacrifice again.

## Preview and validation
Open `Scene/ReplacementScreenPreview.tscn` in Godot 4.4 and press F6. This seeds a sample team and sample Aurex upgrades in memory only.

Run the smoke test:
```bash
godot --headless --path . --script res://tests/replacement_screen_smoke.gd
```

The smoke test covers actual character texture references, ability data, upgrade-adjusted stats, click-versus-drag behavior, sacrifice confirmation, retirement, and replacement eligibility. Godot runtime validation must still be completed locally; the engine is not installed in the authoring environment.
