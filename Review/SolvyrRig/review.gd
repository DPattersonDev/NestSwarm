extends SceneTree
func _initialize()->void:
	call_deferred("run")
func run()->void:
	var world:=Node2D.new()
	root.add_child(world)
	var b:=ColorRect.new()
	b.color=Color("#213141")
	b.size=Vector2(1152,760)
	world.add_child(b)
	var n=0
	for name in ["Solvyr"]:
		for t in [0.0,0.035,0.07,0.14]:
			for factor in [0.8,3.0]:
				var rig:Node2D=load("res://Art/Rigs/%s/rig.gd"%name).new()
				world.add_child(rig)
				rig.scale=Vector2.ONE*factor
				rig.position=Vector2(148+int(n/2)%4*270, 80 + int(n/8)*370 + (0 if factor<1 else 150))
				rig.pose(t,0.1,true)
				n+=1
				assert(rig.mesh.polygon.size()==rig.rest.size())
				for p in rig.mesh.polygon: assert(p.is_finite())
	await process_frame
	await process_frame
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("/tmp/rig-c/solvyr-review.png")
	print("Roster C rig authored pose test PASS")
	quit()
