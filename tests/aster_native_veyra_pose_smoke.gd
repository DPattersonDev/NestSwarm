extends SceneTree
func _initialize()->void:call_deferred("run")
func run()->void:
	var pivot:=Node2D.new()
	root.add_child(pivot)
	pivot.scale=Vector2.ONE*.8
	var old=load("res://Art/Rigs/Veyra/rig.gd").new()
	var native=load("res://Art/Rigs/Veyra/Native/native_veyra.tscn").instantiate()
	pivot.add_child(old)
	pivot.add_child(native)
	await process_frame
	var skeleton:Skeleton2D=native.get_node("Skeleton2D")
	var failures:=0
	if skeleton.get_bone_count()!=native.joints.size():failures+=1
	var max_foot_error:=0.
	var max_tip_error:=0.
	var release_error:=0.
	var max_angle_delta:=0.
	var spear_initial:=Vector2.ZERO
	var spear_release:=Vector2.ZERO
	var weapon_length_error:=0.
	var old_start:=Time.get_ticks_usec()
	for i in range(221):
		old.pose(i/1000.,0.,true)
	var old_us:=Time.get_ticks_usec()-old_start
	var native_start:=Time.get_ticks_usec()
	for i in range(221):
		native.pose(i/1000.,0.,true)
	var native_us:=Time.get_ticks_usec()-native_start
	for i in range(221):
		var t:=i/1000.
		old.pose(t,0.,true)
		native.pose(t,0.,true)
		var tip:Vector2=native.to_local(native.joints.spear.to_global(Vector2(436,141)-Vector2(184,235)))
		var old_tip:Vector2=old.to_local(old.joints.spear.to_global(Vector2(436,141)-Vector2(184,235)))
		max_tip_error=maxf(max_tip_error,tip.distance_to(old_tip))
		if i==0:spear_initial=tip
		if i==70:spear_release=tip;release_error=tip.distance_to(old_tip)
		for key in ["body","upper_arm","forearm","spear","shield","wing_upper"]:
			max_angle_delta=maxf(max_angle_delta,absf(old.joints[key].rotation-native.joints[key].rotation))
		var anchor:Vector2=native.to_local(native.joints.spear.global_position)
		weapon_length_error=maxf(weapon_length_error,absf(anchor.distance_to(tip)-Vector2(252,-94).length()))
		for side in ["near","far"]:
			var endpoint:Vector2=native._v(native.FOOT_ENDS[side])
			var foot:Vector2=native.to_local(native.joints[side+"_lower"].to_global(endpoint-native._v(native.DATA.parts[side+"_lower"].pivot)))
			var shift:=Vector2(25.*smoothstep(0.,native.RELEASE,t)*(1.-smoothstep(.12,native.LENGTH,t)),0.) if side=="near" else Vector2.ZERO
			max_foot_error=maxf(max_foot_error,foot.distance_to(endpoint-native.origin+shift))
	var max_walk_error:=0.
	var max_walk_slip:=0.
	for speed in [48.,64.,96.]:
		var factor:float=absf(native.global_scale.x)
		var cycle_seconds:=minf(.4,88.*factor*2./speed)
		var last:Dictionary={}
		var prev:Dictionary={}
		for i in range(1601):
			var t:=i/1000.
			native.locomotion_pose(t,speed,1.,t)
			for side in ["near","far"]:
				var phase:=fposmod(t/cycle_seconds+(.5 if side=="far" else 0.),1.)
				var endpoint:Vector2=native._v(native.FOOT_ENDS[side])
				var actual:Vector2=native.to_local(native.joints[side+"_lower"].to_global(endpoint-native._v(native.DATA.parts[side+"_lower"].pivot)))
				var expected:Vector2=endpoint-native.origin+native._step(phase,speed/factor*cycle_seconds*.5)
				max_walk_error=maxf(max_walk_error,actual.distance_to(expected))
				var world:=actual+Vector2(t*speed/factor,0.)
				var planted:=phase>.001 and phase<.499
				if prev.get(side,false) and planted:max_walk_slip=maxf(max_walk_slip,world.distance_to(last[side]))
				prev[side]=planted
				last[side]=world
	native.pose(0.,.491,false)
	var idle_wing:float=absf(native.joints.wing_upper.rotation)
	native.pose(0.,0.,false)
	native.apply_block(.14)
	var block:float=absf(native.joints.shield.rotation)
	native.reaction_pose(.08)
	var hit:float=absf(native.joints.body.rotation)
	print("NATIVE bones=",skeleton.get_bone_count()," tip_err=",max_tip_error," release_err=",release_error," angle_err=",max_angle_delta," weapon_err=",weapon_length_error," foot_err=",max_foot_error," reach=",spear_release.x-spear_initial.x," stance=",max_walk_error," slip=",max_walk_slip," idle=",idle_wing," block=",block," hit=",hit," old_us=",old_us," native_us=",native_us)
	if max_foot_error>.05 or max_walk_error>.05 or max_walk_slip>.05 or weapon_length_error>.05 or release_error>.5 or max_tip_error>8.0 or spear_release.x-spear_initial.x<70. or idle_wing<.01 or block<.15 or hit<.06:
		failures+=1
	pivot.queue_free()
	await process_frame
	quit(failures)
