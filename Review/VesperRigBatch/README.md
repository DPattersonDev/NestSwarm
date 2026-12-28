# Vesper articulated motion review
Three source-art cutout prototypes from the approved existing atlas first frames.
Veyra uses spear/forearm articulation and shield response; Melora staff-cast and gown response; Tharos twin hook arcs and independent arms. Each has separate head, wing and upper/lower leg joints; leg solver constrains targets. Body root is centered at visual pivot and presents nominal 70px standing height. Source paths unchanged.
Run: godot --headless --path . --script res://Review/VesperRigBatch/test.gd
Gallery: godot --path . --script res://Review/VesperRigBatch/gallery.gd (standalone poses, not live combat).
Attack .07s release, .22s recovery. At source scale max attack reach clamp Veyra 0.136px, Melora 0.589px, Tharos 0; max locomotion clamp Veyra 1.346px, other zero. Not proof of exact planted foot timing, full articulated turns or combat validation. Some mask seams remain; review-only, no art installation.
