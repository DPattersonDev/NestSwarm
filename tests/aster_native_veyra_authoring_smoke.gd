extends SceneTree
func _initialize()->void:call_deferred("run")
func run()->void:
	var scene:PackedScene=load("res://Art/Rigs/Veyra/Native/native_veyra.tscn")
	var a=scene.instantiate()
	var b=scene.instantiate()
	root.add_child(a)
	root.add_child(b)
	await process_frame
	var faults:=0
	# Editor preview: switch off runtime AnimationTree, sample AnimationPlayer
	# keyframe directly; the authored/baked leg rotations keep release planted.
	a.native_tree.active=false
	a.native_player.play(&"Attack")
	a.native_player.seek(.07,true)
	a.native_player.pause()
	var preview_error:=0.
	for side in ["near","far"]:
		var endpoint:Vector2=a._v(a.FOOT_ENDS[side])
		var foot:Vector2=a.to_local(a.joints[side+"_lower"].to_global(endpoint-a._v(a.DATA.parts[side+"_lower"].pivot)))
		var shift:=Vector2(25.,0.) if side=="near" else Vector2.ZERO
		preview_error=maxf(preview_error,foot.distance_to(endpoint-a.origin+shift))
	var names:Array=a.native_player.get_animation_list()
	var counts:=[]
	for name in names:
		var clip:Animation=a.native_player.get_animation(name)
		counts.append([name,clip.get_track_count(),clip.track_get_key_count(0)])
	if preview_error>.05 or names.size()!=4:faults+=1
	a.native_tree.active=true
	a.pose(.07,0.,true)
	b.reaction_pose(.08)
	var a_before:float=a.joints.spear.rotation
	b.pose(.035,0.,true)
	# Distinct runtime selector and no cross-instance track mutation.
	var independent:bool=a.native_clip!=b.native_clip and absf(a.joints.spear.rotation-a_before)<.00001
	if not independent:faults+=1
	# Compare warmed, interleaved CPU-only samples. Not renderer timings.
	var old=load("res://Art/Rigs/Veyra/rig.gd").new()
	root.add_child(old)
	await process_frame
	var old_samples:Array[int]=[]
	var native_samples:Array[int]=[]
	for trial in range(8):
		if trial%2==0:
			old_samples.append(timed(old))
			native_samples.append(timed(a))
		else:
			native_samples.append(timed(a))
			old_samples.append(timed(old))
	old_samples.sort()
	native_samples.sort()
	print("AUTHORING clips=",JSON.stringify(counts)," editor_preview_foot_error=",preview_error," independent_instances=",independent," old_221_pose_median_us=",old_samples[3]," native_221_pose_median_us=",native_samples[3]," old_range=",old_samples[0],"/",old_samples[-1]," native_range=",native_samples[0],"/",native_samples[-1])
	a.queue_free()
	b.queue_free()
	old.queue_free()
	await process_frame
	quit(faults)
func timed(rig:Node)->int:
	var start:=Time.get_ticks_usec()
	for i in range(221):rig.pose(i/1000.,0.,true)
	return Time.get_ticks_usec()-start
