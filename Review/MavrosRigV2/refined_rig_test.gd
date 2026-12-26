extends SceneTree
const RIG=preload("res://Review/MavrosRigV2/mavros_rig_v2.gd")
func _initialize()->void:
	call_deferred("run")
func run()->void:
	var r=RIG.new()
	root.add_child(r)
	await process_frame
	var turned:=false
	var max_attack_plant_error:=0.0
	for i in range(221):
		r.pose(float(i)/1000.0,0.0,true)
		turned=turned or r.turn_sprite.visible
		var rear:Vector2=r.rig.to_local(r.joints.foot_back.to_global(r._end("foot_back")-r._p("foot_back")))
		max_attack_plant_error=maxf(max_attack_plant_error,rear.distance_to(r._end("foot_back")))
		if i>=70 and i<=150:
			var front:Vector2=r.rig.to_local(r.joints.foot_front.to_global(r._end("foot_front")-r._p("foot_front")))
			max_attack_plant_error=maxf(max_attack_plant_error,front.distance_to(r._end("foot_front")+Vector2(34,0)))
	for i in range(180):
		r.pose(0.0,float(i)/60.0,false)
	var max_slip:=0.0
	var max_actual_toe:=0.0
	for speed in [84.0,63.0]:
		var old_r:=Vector2.ZERO
		var old_f:=Vector2.ZERO
		var prev_r:=false
		var prev_f:=false
		for i in range(1601):
			var t:=float(i)/1000.0
			r.locomotion_pose(t,speed,1.0,t)
			var world_shift:=Vector2(t*speed/r.ARENA_SCALE,0)
			var rear_local:Vector2=r.rig.to_local(r.joints.foot_back.to_global(r._end("foot_back")-r._p("foot_back")))
			var front_local:Vector2=r.rig.to_local(r.joints.foot_front.to_global(r._end("foot_front")-r._p("foot_front")))
			var rear_world:=rear_local+world_shift
			var front_world:=front_local+world_shift
			max_actual_toe=maxf(max_actual_toe,maxf(rear_world.distance_to(r.rear_toe_world),front_world.distance_to(r.front_toe_world)))
			if prev_r and r.rear_planted:max_slip=maxf(max_slip,rear_world.distance_to(old_r))
			if prev_f and r.front_planted:max_slip=maxf(max_slip,front_world.distance_to(old_f))
			old_r=rear_world;old_f=front_world;prev_r=r.rear_planted;prev_f=r.front_planted
	for i in range(181):
		var t:=float(i)/180.0
		r.locomotion_pose(t*.18,84*t,t,t)
		r.locomotion_pose(t*.18,84*(1-t),1-t,t)
	print("RIG_REFINED turned=",turned," grip=",r.max_grip_error," foot=",r.max_foot_error," reach=",r.max_reach_error," actual_toe=",max_actual_toe," stance_slip=",max_slip," attack_plant=",max_attack_plant_error)
	var ok:bool=turned and r.joints.size()==22 and r.max_grip_error<.1 and r.max_foot_error<.1 and max_actual_toe<.1 and max_slip<.1 and max_attack_plant_error<.1
	print("MAVROS_REFINEMENT ", "PASS" if ok else "FAIL")
	quit(0 if ok else 1)
