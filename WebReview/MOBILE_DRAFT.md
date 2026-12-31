# Narrow-landscape browser opening draft

Review-only follow-up to Mobile Lite (`de94bfa8fb9964e1b7f0b774e0a090ceb3d0691c`).

- Activates only in a short Web viewport. Native desktop and the existing wide layout remain unchanged.
- The same eight randomly supplied recruits, four selections, 30-second draft timer, actual faction/class synergy rules, ability data and confirm/timeout paths remain. No changes to roster balance or game rules.
- Uses compact horizontal recruit cards with larger name/HP/ATK/range/cooldown type, original character art, faction/class identity, full card selection and an independent roughly 43 CSS pixel info control at 844×340. Full speed and exact abilities remain available in the inspector.
- The details/synergy panel replaces only the scrolling central region when explicitly opened; timer, chosen slots, return-to-recruits and placement confirmation stay visible. The narrow grid scrolls if the viewport cannot fit both rows. The existing desktop card and layout are preserved.
- This is not a physical iPhone validation or complete mobile redesign. Placement, battle, upgrades and replacement need their own mobile ergonomics review; no claim of iPhone FPS.

## Verification

Godot 4.8 staged project imported and exported with no parse errors; native-path `choose_team_review_smoke` passed. Actual desktop WebKitGTK at 844×340 rendered all eight cards with names, roles and headline stats visible. Synthetic browser `touchstart`/`touchend` events (not physical hardware) successfully opened a recruit inspector with 0/4 selected, returned to recruits, selected four from both rows, enabled the gold confirm action and entered Placement with those same four characters. The legacy Placement layout is still small and left-aligned, addressed separately. Physical Safari latency and real touch behavior remain unverified.
