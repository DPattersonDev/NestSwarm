extends SceneTree
# Enlarged actual-Godot pose preview. QA only, not a live battle.
const FX = preload("res://scripts/combat_fx.gd")

func _initialize() -> void:
	call_deferred("run")

func label(stage: Node, text: String, point: Vector2, size: int, color: Color) -> void:
	var node := Label.new()
	node.text = text
	node.position = point
	node.add_theme_font_size_override("font_size", size)
	node.add_theme_color_override("font_color", color)
	stage.add_child(node)

func run() -> void:
	await process_frame
	root.size = Vector2i(1152,760)
	root.position = Vector2i.ZERO
	RenderingServer.set_default_clear_color(Color("111923"))
	var stage := Node2D.new()
	root.add_child(stage)
	label(stage,"NESTSWARM  /  ACTUAL GODOT POSE DEMO",Vector2(35,18),24,Color("eaba38"))
	label(stage,"Enlarged at half speed for visibility • existing art • real animation controller • no simulated damage",Vector2(36,56),14,Color("b8c5d4"))
	var names: Array[String] = ["Veyra","Kharvos","Nyzara","Mavros","Ignivar","Melora"]
	var styles: Array[String] = ["Spear thrust","Overhead hammer","Rotating chain slash","Spinning spear sweep","Heavy cannon recoil","Staff rise / nectar cast"]
	var units: Array[CharacterBody2D] = []
	var targets: Array[Node2D] = []
	for i in range(names.size()):
		var x: float = 30.0 + float(i % 3) * 369.0
		var y: float = 94.0 + float(i / 3) * 316.0
		var panel := ColorRect.new()
		panel.position = Vector2(x,y)
		panel.size = Vector2(350,298)
		panel.color = Color("23313e")
		panel.z_index = -4
		stage.add_child(panel)
		label(stage,names[i],Vector2(x+14,y+10),19,Color.WHITE)
		label(stage,styles[i],Vector2(x+14,y+37),15,Color("eaba38"))
		var unit: CharacterBody2D = load("res://character/Character.tscn").instantiate()
		unit.character_data = load("res://Data/%s.tres"%names[i])
		unit.team_id=1
		unit.debug_combat_logs=false
		unit.position=Vector2(x+156,y+166)
		unit.scale=Vector2(2.5,2.5)
		stage.add_child(unit)
		unit.set_physics_process(false)
		units.append(unit)
		var target:=Node2D.new()
		target.position=Vector2(x+273,y+166)
		stage.add_child(target)
		targets.append(target)
		var mark:=Polygon2D.new()
		mark.polygon=PackedVector2Array([Vector2(-10,-10),Vector2(10,-10),Vector2(10,10),Vector2(-10,10)])
		mark.color=Color("a35c61")
		target.add_child(mark)
		label(stage,"actual weapon pose and visual release",Vector2(x+14,y+271),12,Color("b8c5d4"))
	Engine.time_scale=0.50
	await process_frame
	print("GALLERY_READY")
	for _round in range(8):
		for unit in units:
			unit.character_animation.attack()
		await create_timer(0.07).timeout
		for i in range(units.size()):
			if units[i].character_data.class_role in ["Marksman","Support"]:
				var effect=FX.make_projectile(units[i],targets[i])
				effect.scale=Vector2.ONE*1.5
			else:
				FX.melee(units[i],targets[i])
				stage.get_child(stage.get_child_count()-1).scale=Vector2.ONE*1.5
		await create_timer(0.74).timeout
	Engine.time_scale=1.0
	quit()
