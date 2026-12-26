extends SceneTree
const RIG = preload("res://Review/MavrosRig/mavros_rig.gd")
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var r = RIG.new()
	root.add_child(r)
	await process_frame
	for i in range(221):
		r.pose(float(i)/1000.0,0.0,true)
	for i in range(200):
		r.pose(0.0,float(i)/60.0,false)
	print("RIG_IK_CHECK max_grip_error=",r.max_grip_error," max_foot_error=",r.max_foot_error," max_reach_error=",r.max_reach_error)
	var ok: bool = r.joints.size()==19 and r.max_grip_error<1.0 and r.max_foot_error<1.0
	print("MAVROS_ARTICULATED_RIG ", "PASS" if ok else "FAIL")
	quit(0 if ok else 1)
