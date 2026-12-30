extends SceneTree
func _initialize()->void:
	call_deferred("run")
func run()->void:
	var pivot:=Node2D.new()
	root.add_child(pivot)
	pivot.scale=Vector2.ONE*.8
	var rig=load("res://Art/Rigs/Veyra/rig.gd").new()
	pivot.add_child(rig)
	await process_frame
	var max_slip:=0.0
	var max_error:=0.0
	var max_reach:=0.0
	for speed in [48.,64.,96.]:
		var last:Dictionary={}
		var previous_planted:Dictionary={}
		var scale_factor:float=absf(rig.global_scale.x)
		var cycle_seconds:=minf(.4,88.*scale_factor*2./speed)
		for i in range(1601):
			var t:=i/1000.
			rig.locomotion_pose(t,speed,1.,t)
			for side in ["near","far"]:
				var phase:=fposmod(t/cycle_seconds+(.5 if side=="far" else 0.),1.)
				var endpoint:Vector2=rig._v(rig.FOOT_ENDS[side])
				var actual:Vector2=rig.to_local(rig.joints[side+"_lower"].to_global(endpoint-rig._v(rig.DATA.parts[side+"_lower"].pivot)))
				var expected:Vector2=endpoint-rig.origin+rig._step(phase,speed/scale_factor*cycle_seconds*.5)
				max_error=maxf(max_error,actual.distance_to(expected))
				var world:=actual+Vector2(t*speed/scale_factor,0.)
				var planted:=phase>.001 and phase<.499
				if previous_planted.get(side,false) and planted:
					max_slip=maxf(max_slip,world.distance_to(last[side]))
				previous_planted[side]=planted
				last[side]=world
			max_reach=maxf(max_reach,rig.max_reach_error)
	print("VEYRA_STANCE slip=",max_slip," error=",max_error," reach=",max_reach)
	quit(0 if max_slip<.05 and max_error<.05 else 1)
