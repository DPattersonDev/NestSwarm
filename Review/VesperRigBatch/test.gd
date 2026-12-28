extends SceneTree
func _initialize()->void:
	call_deferred("_test")
func _test()->void:
	for name in ["Veyra","Melora","Tharos"]:
		var rig: Node2D = load("res://Art/Rigs/"+name+"/rig.gd").new()
		root.add_child(rig)
		await process_frame
		for i in range(221):
			rig.pose(i/1000.,0.,true)
		var attack_error:float=rig.max_reach_error
		rig.max_reach_error=0.
		for speed in [64.,77.,48.]:
			for i in range(400):
				rig.locomotion_pose(i/1000.,speed,1.,0.)
		print(name, " joints=",rig.joints.size()," attack reach clamp px=",attack_error," run reach clamp px=",rig.max_reach_error)
		rig.queue_free()
	quit()
