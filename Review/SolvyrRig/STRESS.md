# Solvyr multi-actor review (not runtime installation)

Eight independent Solvyr instances, 1152×760 viewport, 60 warm-up iterations + 120 measured iterations, mixed walking/attack pose samples at fixed animation clock. Godot 4.8, OpenGL Compatibility on Mesa llvmpipe virtual display, no discrete GPU, no Vulkan ICD. Each interval includes presentation/draw synchronization and unrelated shared-cloud scheduling; these numbers are a comparative single run, not physical-device FPS or full combat performance.

| Variant | Vertices/actor | Median frame interval ms | P95 ms | Median total script update ms (8 actors) |
|---|---:|---:|---:|---:|
| Static sprite (lower bound) | 4 | 30.797 | 72.024 | .004 |
| CPU reference | 2116 | 86.357 | 120.405 | 35.144 |
| Dense shader | 2116 | 253.592 | 580.374 | .058 |
| Reduced shader | 576 | 42.615 | 86.645 | .045 |

The dense shader saves CPU pose cost, but its actual software-rendered frame time is worse than CPU mesh in this run. Reduced tessellation saves 72.8% vertices; frame interval was 83.2% lower vs dense shader (not architectural guarantee). At the final captured frame, dense CPU vs GPU actor union mean absolute channel error was .000172/255, max 1; reduced vs dense 1.687/255, 12.79% of actor-union pixels with max-channel error >3, max 138 at changed pixels. Static screenshots at 70px silhouette are comparable but reduced is not pixel-identical. Review required, no claim of improved foot planting or full visual equivalence.

Run with Godot on an authenticated local display, e.g. `godot --path . --rendering-method gl_compatibility --disable-vsync --max-fps 0 -s Review/SolvyrRig/stress.gd -- reduced 8 120`. Substitute sprite, cpu, gpu, reduced. Screenshots saved in /tmp. Run several interleaved repeats on physical mobile hardware before selecting LOD; require animation fidelity review covering full cycle and renderer capabilities. Mobile renderer not available in this environment. All added files are under Review and no production rig or gameplay code modified.

Runtime trace harness copied from accepted runtime commit 5561736; test in a separate temporary checkout of that commit, copy shader/texture from Art/Rigs/Solvyr and reduced rig script into Art/Rigs/Solvyr/rig.gd, copy runtime_trace_test.gd to tests/solvyr_reduced_runtime_smoke.gd, import and use `godot --headless --fixed-fps 60 --rendering-method gl_compatibility -s tests/solvyr_reduced_runtime_smoke.gd -- 100 baseline` vs candidate (also run 75). Compare TRACE/RESULT lines; baseline removes Solvyr only, keeps Mavros runtime. No gameplay changes.

Actual fixed-step result: both 100% runs winner 2 at frame 529 and byte-identical TRACE/RESULT hash 815ee0011c9c6eb90befa37b31e58272734d196405b85ae66016a1d36985ad34. Both 75% runs winner 2 frame 761, hash a077b88951a8098e72b7b45f73cf23ca94be40a5943c29a26ac99989d7b53d7a. Candidate observed rig visible on both attack and walk. All four exited zero. One seeded 4v4 matchup, not exhaustive; no claim of physical mobile performance.
