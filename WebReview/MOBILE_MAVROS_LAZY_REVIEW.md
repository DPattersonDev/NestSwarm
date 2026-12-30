# Web-only Mavros fallback atlas loading review

The installed approved Mavros articulated rig handles idle, walk and attack, while the full original Mavros fallback sheet is still initialized and ultimately hidden. Avoid decoding the unused 3360×1840 RGBA sheet (~23.6 MiB decoded pixel footprint, not measured device memory) on Web when the rig exists. The original sheet, path, timings, 6×4 grid and art remain unchanged. If rig initialization fails, load fallback as before; if the rig is unexpectedly destroyed before an attack, load fallback during frame pose/attack release. Native ordinary source behavior remains unchanged; the headless debug flag `--web-lazy-mavros` emulates mobile policy.

Godot 4.8 staged verification:
- `mobile_lazy_mavros_smoke`: real battle attack at frame 132 with approved rig visible and fallback sheet absent from resource cache; forcibly removing rig then loaded exact original 3360×1840 sheet, displayed it, and delivered frame 9 release.
- With only staged rig script temporarily unavailable, `mavros_polish_smoke` passed with three real starts/releases/recoveries and 13 distinct frames, zero failures; original rig restored after test.
- `articulated_runtime_smoke`: byte-identical TRACE/RESULT/VISUAL with and without lazy policy at 100% (winner 2/529 frames) and 75% (winner 2/761); live walk and attack both visible. No art changes or combat speed changes.
- Browser and phone performance remain unverified. The original atlas still ships in the PCK as fallback; this does not reduce download size and does not establish sustained FPS.
