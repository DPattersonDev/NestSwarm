extends SceneTree
func _initialize():
	call_deferred("run")
func run():
	var rig = load("res://Art/Rigs/Brontis/rig.gd").new()
	root.add_child(rig)
	await process_frame
	var max_error := 0.0
	var clamps := 0
	for i in range(221):
		rig.pose(i*.001,0.0,true)
		for e in rig.foot_errors: max_error=maxf(max_error,e)
		clamps += rig.reach_clamps
	print("BRONTIS_ATTACK max_error ",max_error," clamps ",clamps)
	var walk_error := 0.0
	var walk_clamps := 0
	for speed in [35.0,55.0,70.0]:
		for i in range(1200):
			rig.locomotion_pose(i*.001,speed,1.0,0.0)
			for e in rig.foot_errors: walk_error=maxf(walk_error,e)
			walk_clamps += rig.reach_clamps
	print("BRONTIS_WALK max_error ",walk_error," clamps ",walk_clamps)
	quit(0 if max_error < 0.01 and walk_error < 0.01 and clamps == 0 and walk_clamps == 0 else 1)
