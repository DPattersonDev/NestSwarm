# Mobile character atlas loading review

Isolated source follow-up from ea13d4f0. Web-only staging now computes the original walk atlas alpha bounds offline after resizing. A generated GDScript dictionary stores exact path, dimensions and height; the ordinary source table is empty and runtime uses the previous scan if missing or dimensions differ. No native visual assets, mechanics, combat pacing, account, or story changes. The slow path calls `Texture2D.get_image()` and loops sampled pixels during first setup, potentially inducing synchronous image readback/Safari stalls. It is not per-frame and is not a complete solution to persistent gameplay lag.

Validation on Godot 4.8 headless, exact staged source:
- `tests/mobile_walk_height_smoke.gd`: all 30 imported atlas bounds exact; approximately 1,105,920 sampled pixels; 78,892 microseconds original scan vs 1,439 microseconds staged lookup. Native headless timing is not real-device FPS.
- Actual fixed-step mobile combat traces identical at 100% (winner 2, 528 frames) and 75% (winner 2, 760 frames); 0 mobile combat failures with both original empty table and generated table.
- Browser/physical iPhone validation pending. Do not replace current delivered test ZIP or merge this branch before review.
