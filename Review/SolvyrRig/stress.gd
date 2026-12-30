extends SceneTree
const GPU=preload("res://Art/Rigs/Solvyr/rig.gd")
const CPU=preload("res://Review/SolvyrRig/cpu_reference.gd")
const GPU_REDUCED=preload("res://Review/SolvyrRig/gpu_reduced.gd")
const TEX=preload("res://Art/Rigs/Solvyr/pose.png")
func _initialize(): call_deferred("run")
func run():
	var args=OS.get_cmdline_user_args()
	var mode=args[0]
	var count=int(args[1])
	var steps=int(args[2])
	root.size=Vector2i(1152,760)
	var bg:=ColorRect.new()
	bg.color=Color("#213141")
	bg.size=Vector2(1152,760)
	root.add_child(bg)
	var actors:Array=[]
	for i in range(count):
		var actor:Node2D
		if mode=="sprite":
			actor=Sprite2D.new()
			actor.texture=TEX
			actor.scale=Vector2.ONE*70.0/420
		else:
			actor=GPU.new() if mode=="gpu" else (GPU_REDUCED.new() if mode=="reduced" else CPU.new())
		root.add_child(actor)
		actor.position=Vector2(270+i%4*190,260+int(i/4)*200)
		actors.append(actor)
	var frame_ms:Array[float]=[]
	var update_us:Array[float]=[]
	for f in range(60+steps):
		var started=Time.get_ticks_usec()
		for i in range(count):
			var t=f/60.0+i*.11
			if mode!="sprite":
				if f%90<45: actors[i].locomotion_pose(t,80.0,1.0,t)
				else: actors[i].pose(fmod(t,.22),t,true)
		var update=Time.get_ticks_usec()-started
		await process_frame
		if DisplayServer.get_name()!="headless": await RenderingServer.frame_post_draw
		if f>=60:
			frame_ms.append((Time.get_ticks_usec()-started)/1000.0)
			update_us.append(float(update))
	frame_ms.sort()
	update_us.sort()
	print("STRESS mode=%s count=%d steps=%d frame_median_ms=%.3f frame_p95_ms=%.3f update_median_us=%.3f" % [mode,count,steps,frame_ms[steps/2],frame_ms[int(steps*.95)],update_us[steps/2]])
	if DisplayServer.get_name()!="headless":
		root.get_texture().get_image().save_png("/tmp/atlas-stress-%s-%d-%s.png"%[mode,count,RenderingServer.get_current_rendering_method()])
	quit()
