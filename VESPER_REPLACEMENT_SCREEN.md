# Sacrifice Screen 3 — reference-based replacement scene

The active scene is `Scene/ReplacementSelect.tscn`, with its implementation in `Scene/replacement_select.gd`. The old script path forwards to the same implementation. Preview runs the active scene.

- `Art/Replacement/sacrifice_screen_3_reference.jpg` is the exact uploaded 1536×864 reference.
- A reference-derived edit removes the four baked-in characters and nameplates. The shader composites only that area over the original, keeping the original altar, header, side frame and bottom artwork.
- Full-body characters and the inspection portrait use the actual `CharacterData.battle_texture`. Stats, abilities, upgrade and targeting text come from actual game data, not the mockup.
- Drag a character to the altar, inspect and confirm explicitly. Back clears an unconfirmed offering; after confirming, back and skip are disabled. The existing recruitment and shared timer logic remain.
- The interface scales as a 16:9 reference canvas without distorting the artwork. Other game scenes and arena art remain untouched.

## Verify
Open `Scene/ReplacementScreenPreview.tscn` and press F6. Check actual artwork, layout, live data and drag/drop on your screen.
Run functional smoke test:
```bash
godot --headless --path . --script res://tests/replacement_screen_smoke.gd
```
