extends SceneTree
func _initialize()->void:
	call_deferred("_make")
func _make()->void:
	root.size=Vector2i(1152,760)
	RenderingServer.set_default_clear_color(Color("#1a263b"))
	for row in range(3):
		var n:String=["Veyra","Melora","Tharos"][row]
		for col in range(4):
			var parent:=Node2D.new()
			parent.position=Vector2(150+col*285,190+row*245)
			root.add_child(parent)
			parent.scale=Vector2.ONE*2.2
			var rig:Node2D=load("res://Art/Rigs/"+n+"/rig.gd").new()
			parent.add_child(rig)
			rig.position.y=0
			if col==0: rig.pose(0.,0.,false)
			if col==1: rig.pose(.035,0.,true)
			if col==2: rig.pose(.07,0.,true)
			if col==3: rig.locomotion_pose(.11,70.,1.,0.)
			var label:=Label.new()
			label.text=n+" / "+ ["ready","anticipate","release","stride"][col]
			label.position=parent.position+Vector2(-85,5)
			root.add_child(label)
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("/tmp/atlas-roster-a/gallery.png")
	quit()
