extends SceneTree
func _initialize()->void:
	call_deferred("run")
func run()->void:
	var pivot:=Node2D.new()
	pivot.scale=Vector2.ONE*.8
	root.add_child(pivot)
	var rig=load("res://Art/Rigs/Droven/rig.gd").new()
	pivot.add_child(rig)
	var error:=0.0
	var slip:=0.0
	var clamps:=0
	var rigid_error:=0.0
	for speed in [40.,63.,90.]:
		var prev: Dictionary={}
		var previous_plant: Dictionary={}
		for i in range(2801):
			var t:=i*.001
			rig.locomotion_pose(t,speed,1.,0.)
			clamps+=rig.reach_clamps
			for side in rig.TOES:
				error=maxf(error,rig.foot_errors[side])
				var point:Vector2=rig.artwork.to_local(rig.nodes[side+"_lower"].to_global(rig.TOES[side]-rig._point(side+"_lower")))+Vector2(t*speed/(.8*rig.baseline_scale),0)
				if rig.planted[side] and previous_plant.get(side,false):
					slip=maxf(slip,point.distance_to(prev[side]))
				prev[side]=point
				previous_plant[side]=rig.planted[side]
	for i in range(221):
		rig.pose(i*.001,0.,true)
		clamps+=rig.reach_clamps
		for key in ["left_gauntlet","right_gauntlet"]:
			var weapon:Node2D=rig.nodes[key]
			var span:float=rig.artwork.to_local(weapon.to_global(Vector2(-135,290))).distance_to(rig.artwork.to_local(weapon.to_global(Vector2.ZERO)))
			rigid_error=maxf(rigid_error,absf(span-Vector2(-135,290).length()))
		for side in rig.TOES:
			error=maxf(error,rig.foot_errors[side])
	print("VALE_IK samples=8403+221 error=",error," actual_plant_slip=",slip," clamp=",clamps," rigid_error=",rigid_error)
	quit(0 if error<.01 and slip<.01 and clamps==0 and rigid_error<.01 else 1)
