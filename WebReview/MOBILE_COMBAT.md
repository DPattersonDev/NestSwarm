# Mobile combat presentation review

Base: atlas/iphone-mobile-integrated-review, 79920acb92f3a9db75986d26ff82b124f68a8211.

On a short Web window, the battlefield uses a scoped uniform canvas magnification (760/560 = 1.357 at the 844×340 reference window), centered inside the left 45% of the view. The native battle's world coordinates, stone geometry, unit collision/range, simulation and animation timing are unchanged. The HUD is a screen-space CanvasLayer; the side roster has 100 logical-pixel rows (~44.7 physical px at the reference window), two-line name/HP, larger readable headings/inspection text, and scrollable existing match results. No battlefield health bars or new health system. Camera restoration on exit prevents layout leakage into other scenes. Desktop builds remain on the existing layout; the only debug opt-in is --mobile-battle-test.

Run smoke test:
```
godot --headless --resolution 844x340 --fixed-fps 60 --script res://tests/mobile_battle_smoke.gd -- 100
godot --headless --resolution 844x340 --fixed-fps 60 --script res://tests/mobile_battle_smoke.gd -- 100 --mobile-battle-test
# repeat with 75 in place of 100
```
Compare TRACE and RESULT lines. At both paces, mobile/desktop baseline were identical with winner team 2 (528 and 760 frames respectively), and gate, HUD bounds, touch target height, roster selection, battlefield pointer selection, and canvas restoration checks passed. The native GUI test accepts --capture-battle=/absolute/output/folder and writes actual live screenshots, not mockups. Physical iPhone testing remains necessary; no claimed FPS improvement. Other between-round panels have not been modified.
