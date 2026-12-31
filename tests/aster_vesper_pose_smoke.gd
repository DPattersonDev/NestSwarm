extends SceneTree
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var failures:=0
	for hero in ["Melora","Tharos"]:
		var pivot:=Node2D.new()
		root.add_child(pivot)
		pivot.scale=Vector2.ONE*.8
		var rig=load("res://Art/Rigs/%s/rig.gd"%hero).new()
		pivot.add_child(rig)
		await process_frame
		var max_slip:=0.0
		var max_error:=0.0
		var max_attack_error:=0.0
		var weapon_anchor_error:=0.0
		var cast_extension:=0.0
		var weapon:= "staff" if hero=="Melora" else "near_hook"
		var arm:="near_arm"
		var anchor:Vector2=rig.joints[weapon].position
		var action_joint:="far_arm" if hero=="Melora" else "near_arm"
		var hand_local:=Vector2(27,91) if hero=="Melora" else Vector2(-21,105)
		var initial_hand:Vector2=rig.to_local(rig.joints[action_joint].to_global(hand_local))
		for i in range(221):
			var t:=i/1000.0
			rig.pose(t,0.,true)
			var actual:Vector2=rig.to_local(rig.joints[action_joint].to_global(hand_local))
			if i==70:cast_extension=actual.x-initial_hand.x
			var h:=smoothstep(0.,rig.RELEASE,t)*(1.-smoothstep(0.10,rig.LENGTH,t))
			for side in ["near","far"]:
				var endpoint:Vector2=rig._v(rig.FOOT_ENDS[side])
				var foot:Vector2=rig.to_local(rig.joints[side+"_lower"].to_global(endpoint-rig._v(rig.DATA.parts[side+"_lower"].pivot)))
				var shift:=Vector2((19.0 if hero=="Melora" else 22.0)*h,0) if side=="near" else Vector2.ZERO
				max_attack_error=maxf(max_attack_error,foot.distance_to(endpoint-rig.origin+shift))
			var weapon_world:Vector2=rig.joints[weapon].global_position
			weapon_anchor_error=maxf(weapon_anchor_error,weapon_world.distance_to(rig.joints[arm].to_global(anchor)))
		for speed in [48.,70.,96.]:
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
		print("VESPER ",hero," slip=",max_slip," error=",max_error," attack_foot=",max_attack_error," grip=",weapon_anchor_error," forward_hand=",cast_extension," reach=",rig.max_reach_error)
		if max_slip>.05 or max_error>.05 or max_attack_error>.05 or weapon_anchor_error>.05 or cast_extension<25.:failures+=1
		pivot.queue_free()
		await process_frame
	quit(failures)
