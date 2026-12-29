extends SceneTree
var rigs: Array = []
var frame := 0
var status: Label
func _initialize() -> void:
	call_deferred("_make")
func _make() -> void:
	root.size = Vector2i(1152,760)
	RenderingServer.set_default_clear_color(Color("#192539"))
	for row in range(2):
		for col in range(2):
			var parent := Node2D.new()
			root.add_child(parent)
			parent.position = Vector2(320 if col == 0 else 875, 330 + row * 320)
			parent.scale = Vector2.ONE * (3.0 if col == 0 else .8)
			var path := "res://Review/VesperRigBatch/OldVeyra/rig.gd" if row == 0 else "res://Art/Rigs/Veyra/rig.gd"
			var rig = load(path).new()
			parent.add_child(rig)
			rig.position.y = 0
			rigs.append(rig)
		var label := Label.new()
		label.text = "Prior refinement" if row == 0 else "Weighted thrust / source-only elbow and socket"
		label.position = Vector2(35, 48 + row * 320)
		label.add_theme_font_size_override("font_size", 24)
		root.add_child(label)
	var left := Label.new()
	left.text = "Enlarged 210 px"
	left.position = Vector2(270,18)
	root.add_child(left)
	var right := Label.new()
	right.text = "Battle scale 56 px"
	right.position = Vector2(800,18)
	root.add_child(right)
	status = Label.new()
	status.position=Vector2(35,718)
	status.add_theme_font_size_override("font_size",20)
	root.add_child(status)
	process_frame.connect(_advance)
func _advance()->void:
	var t := float(frame)/30.0
	var speed := 1.0 if t < 4.0 else .75
	var phase := fmod(t, 4.) * speed
	var active := phase < .22 or (phase > 1.3 and phase < 1.52)
	var attack_t := phase if phase < .22 else phase-1.3
	status.text = "%d%% speed  |  %s" % [int(speed*100), "Thrust" if active else ("Locomotion" if phase>1.9 else "Idle / recovery")]
	for rig in rigs:
		if phase>1.9:rig.locomotion_pose(phase,64.,1.,t)
		else:rig.pose(attack_t,t,active)
	frame+=1
	if frame >= 240: quit()
