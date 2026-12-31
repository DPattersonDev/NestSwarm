extends SceneTree
func _initialize() -> void:
	call_deferred("run")
func run()->void:
	var failures:=0
	var pivot:=Node2D.new()
	root.add_child(pivot)
	pivot.scale=Vector2.ONE*.8
	var rig=load("res://Art/Rigs/Aurex/rig.gd").new()
	pivot.add_child(rig)
	await process_frame
	for key in rig.joints:
		var poly:Polygon2D=rig.joints[key].get_node("AtlasCutout")
		if Geometry2D.triangulate_polygon(poly.polygon).is_empty():push_error("Invalid polygon "+key);failures+=1
		for point in poly.uv:
			if point.x<0 or point.x>=443 or point.y<0 or point.y>=443:failures+=1
	var max_slip:=0.
	var max_error:=0.
	var max_attack_error:=0.
	var initial_tip:=Vector2.ZERO
	var release_tip:=Vector2.ZERO
	for i in range(221):
		var t:=i/1000.
		rig.pose(t,0.,true)
		var tip:Vector2=rig.to_local(rig.joints.near_arm_lower.to_global(Vector2(151,279)-Vector2(181,185)))
		if i==0:initial_tip=tip
		if i==70:release_tip=tip
		var h:=smoothstep(0.,rig.RELEASE,t)*(1.-smoothstep(.10,rig.LENGTH,t))
		for side in ["near","far"]:
			var endpoint:Vector2=rig._v(rig.FOOT_ENDS[side])
			var foot:Vector2=rig.to_local(rig.joints[side+"_lower"].to_global(endpoint-rig._v(rig.DATA.parts[side+"_lower"].pivot)))
			var shift:=Vector2(18.*h,0.) if side=="near" else Vector2.ZERO
			max_attack_error=maxf(max_attack_error,foot.distance_to(endpoint-rig.origin+shift))
	for speed in [48.,72.,96.]:
		var last:Dictionary={}
		var previous:Dictionary={}
		var factor:float=absf(rig.global_scale.x)
		var cycle_seconds:=minf(.4,70.*factor*2./speed)
		for i in range(1601):
			var t:=i/1000.
			rig.locomotion_pose(t,speed,1.,t)
			for side in ["near","far"]:
				var phase:=fposmod(t/cycle_seconds+(.5 if side=="far" else 0.),1.)
				var endpoint:Vector2=rig._v(rig.FOOT_ENDS[side])
				var actual:Vector2=rig.to_local(rig.joints[side+"_lower"].to_global(endpoint-rig._v(rig.DATA.parts[side+"_lower"].pivot)))
				var expected:Vector2=endpoint-rig.origin+rig._step(phase,speed/factor*cycle_seconds*.5)
				max_error=maxf(max_error,actual.distance_to(expected))
				var world:=actual+Vector2(t*speed/factor,0.)
				var planted:=phase>.001 and phase<.499
				if previous.get(side,false) and planted:max_slip=maxf(max_slip,world.distance_to(last[side]))
				previous[side]=planted
				last[side]=world
	print("AUREX cutouts=",rig.joints.size()," slip=",max_slip," endpoint=",max_error," attack_foot=",max_attack_error," launch_extension=",release_tip.x-initial_tip.x," reach=",rig.max_reach_error)
	if max_slip>.05 or max_error>.05 or max_attack_error>.05 or release_tip.x-initial_tip.x<90.:failures+=1
	quit(failures)
