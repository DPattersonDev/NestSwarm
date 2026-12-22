# Vesper replacement screen — approved layout implementation

This screen follows the user-approved expanded replacement mockup.

## Visual composition
- The existing `Art/Arenas/Vesper/vesper_hex_arena.png` is the full-screen background. The screen no longer paints a replacement blue hexagon background.
- Four full-body characters appear in a horizontal lineup, each on an individual low-profile pedestal.
- The existing central bee platform in the arena artwork is the sacrifice target. The transparent drop zone is positioned over that platform; no second altar panel is drawn.
- A right-side inspection panel displays the selected character's actual faction/class, stats, basic ability, signature ability, and owned upgrades.
- The round timer remains in the header; Skip Replacement and Confirm Sacrifice remain at the bottom.
- Character portraits use the `battle_texture` assigned by each actual CharacterData resource.

## Interaction
- Clicking/tapping a pedestal selects the character and populates the inspection panel.
- Dragging a full-body avatar to the central platform arms the sacrifice.
- The player must still press Confirm Sacrifice.
- Replacement candidates use the same avatar/pedestal presentation and can be inspected before recruitment.

## Test
Open `Scene/ReplacementScreenPreview.tscn` in Godot 4.4 and press F6. Then run the headless smoke test:
```bash
godot --headless --path . --script res://tests/replacement_screen_smoke.gd
```
Godot runtime validation must be completed locally; the engine was not available while authoring this branch.
