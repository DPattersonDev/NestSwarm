# Mobile Lite placement review

Independent review from Mobile Lite base de94bfa8fb9964e1b7f0b774e0a090ceb3d0691c.
Web short-landscape viewport only; native desktop uses the original placement UI.
The player half is cropped directly from the existing arena texture and the original 16 calibrated polygons are mapped through the same crop transform. Logical cell positions, timer, auto-placement, drag/drop and combat use the same code. No balancing or combat changes.

Four teammate buttons, tap-select/tap-place/move, pause/start, trait and previous-formation overview and scrollable character details are available. Resizing in landscape rebuilds only the UI and preserves placements, selection, pause and last inspected character. Portrait remains handled by Mobile Lite's rotate gate.

Regression: run on a GUI display:
```
godot --rendering-method gl_compatibility --resolution 844x340 --fixed-fps 60 --script res://tests/mobile_placement_smoke.gd -- --mobile-placement-test
godot --headless --fixed-fps 60 --script res://tests/board_combat_smoke.gd
```
The native debug test simulates real mouse and screen touch events. Physical iPhone Safari performance/touch/safe areas still require device testing.
