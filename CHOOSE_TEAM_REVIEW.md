# Opening draft design review

This branch is a **review implementation**, not installed on main. The goal is to bring Choose Your Team into the existing NestSwarm visual language without changing how the draft plays.

- The approved upgrade screen's navy frame, gold selection/timer, and green class crests carry over. Each recruit uses the original actual character battle art, downsampled in memory to avoid aliased thumbnails. No new graphics, no edits to art files or the approved replacement/upgrade scenes.
- Eight available recruit cards remain visible at desktop 1152×760, with existing character identities and base HP, ATK, movement speed, hex range, and cooldown.
- Four clearly numbered slots show selected recruits in pick order; the gold border/badge ties the recruit card to its selected slot. A click on a selected card or occupied slot removes that pick.
- The inspector can be updated by hover, focus or the **i** button without selecting. Both Basic and locked Special names stay visible in tabs; the active tab shows the exact full description, targeting detail and what selecting the candidate would do to the faction/class count.
- The actual selected team counts and 2/4 synergy tiers come from SynergyManager. Active faction bonus name and class tier are shown with explanatory tooltips. Special abilities are visibly marked locked until upgraded.
- A responsive central body stacks on a narrow window; timer and selected slots/continue remain fixed and the inspector is reachable from touch-friendly inspect controls. No mobile device deployment implied.

## Gameplay untouched

Same eight randomly offered distinct characters, max four selections, 30-second timer, timeout auto-fills from the offered roster, and existing GameState/SynergyManager-to-Placement flow. The deterministic example roster exists only in the tests.

```sh
godot --headless --path . --editor --import --quit
godot --headless --path . --script res://tests/choose_team_review_smoke.gd
godot --path . --rendering-method gl_compatibility --script res://tests/choose_team_review_visual.gd -- --output-dir=/path/to/captures
```

The visual test renders two sample desktop picking/ready states and narrow-width picking/detail states using the actual Godot scene. Review the screenshots before approval/merge.
