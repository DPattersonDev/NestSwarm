extends Node2D
## REVIEW ONLY. Never referenced by main menu, GameState, or a live fight.
## Proposals are manually triggered to avoid representing unapproved cues
## as live combat functionality. Existing character artwork only.
const CHARACTER_SCENE = preload("res://character/Character.tscn")
const FX = preload("res://scripts/combat_fx.gd")
const EXAMPLES := [
	["Veyra", "Bulwark / Fortress", "Spawn bonus: plant stance; actual Fortress shield only at its HP trigger.", "brace", Color("f2b94e")],
	["Vorren", "Veil of Dust / Lunar Veil", "First two protected hits: violet veil; sprint cue only on Lunar Veil speed buff.", "veil", Color("bdcaff")],
	["Brontis", "Last Shell", "Actual <=30% HP shield gain: chitin hex ward.", "shell", Color("85bcff")],
	["Scyrix", "Battle Momentum / War Machine", "Every actual momentum stack: amber edge pulse; no fake strike.", "momentum", Color("ff9b69")],
	["Veltrix", "Steady Aim / Deadeye", "Stationary real stack/empowered shot: reticle segments, not persistent field clutter.", "aim", Color("9cdb78")],
	["Melora", "Overwhelming Presence / Hive Mind", "Actual ward or heal on recipient; passive speed belongs in real attack cadence.", "support", Color("b1e6b4")],
]
var unit: CharacterBody2D
var status: Label
var index := 0
var age := 2.0
var baseline_position := Vector2(600,380)
var preview_active := false
var pending: String = ""

func _ready() -> void:
	RenderingServer.set_default_clear_color(Color("151e28"))
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := VBoxContainer.new()
	panel.position = Vector2(28,24)
	layer.add_child(panel)
	var title := Label.new()
	title.text = "NESTSWARM • SPECIAL / SYNERGY ANIMATION PROPOSALS"
	title.add_theme_font_size_override("font_size", 24)
	panel.add_child(title)
	var note := Label.new()
	note.text = "REVIEW ONLY — manually triggered, not installed in the working game."
	panel.add_child(note)
	var select := OptionButton.new()
	for example in EXAMPLES:
		select.add_item(example[1])
	select.item_selected.connect(_select)
	panel.add_child(select)
	status = Label.new()
	panel.add_child(status)
	var replay := Button.new()
	replay.text = "Replay proposed activation"
	replay.pressed.connect(_replay)
	panel.add_child(replay)
	_select(0)

func _select(value: int) -> void:
	index = value
	if is_instance_valid(unit):
		remove_child(unit)
		unit.queue_free()
	unit = CHARACTER_SCENE.instantiate()
	unit.character_data = load("res://Data/" + str(EXAMPLES[index][0]) + ".tres")
	unit.debug_combat_logs = false
	unit.team_id = 1
	unit.position = baseline_position
	unit.scale = Vector2(3.4,3.4)
	add_child(unit)
	unit.set_physics_process(false)
	status.text = str(EXAMPLES[index][2])
	_replay()

func _replay() -> void:
	age = 0.0
	pending = str(EXAMPLES[index][3])
	preview_active = true
	if not is_instance_valid(unit):
		return
	unit.position = baseline_position
	unit.velocity = Vector2.ZERO
	unit.character_animation.action = &""
	unit.character_animation.play_pose(&"idle", true)
	if pending == "brace" or pending == "shell":
		unit.character_animation.brace()
	if pending == "aim":
		unit.character_animation.attack()
	queue_redraw()

func _process(delta: float) -> void:
	if not preview_active or not is_instance_valid(unit):
		return
	age += delta
	if pending == "brace":
		var bend: float = sin(PI * clampf(age / 0.8, 0.0, 1.0)) * 9.0
		unit.position = baseline_position + Vector2(0,bend)
	if age >= 1.65:
		preview_active = false
		unit.position = baseline_position
	queue_redraw()

func _draw() -> void:
	var center := baseline_position
	draw_ellipse_outline(center + Vector2(0,105), 115.0, 27.0, Color("536475"))
	if not preview_active:
		return
	var color: Color = EXAMPLES[index][4]
	var t: float = clampf(age / 1.6, 0.0, 1.0)
	var fade: Color = Color(color, 1.0 - t)
	match pending:
		"brace":
			for j in range(3):
				var spread := 32.0 + t * 100.0 + j * 10.0
				draw_arc(center + Vector2(0,104), spread, 0.2, PI - 0.2, 25, fade, 3.0, true)
		"veil":
			for j in range(14):
				var angle := j * TAU / 14.0 + t * 1.5
				draw_circle(center + Vector2.RIGHT.rotated(angle) * (82.0 + 42.0 * t), 4.0, fade)
		"shell":
			var ring: PackedVector2Array = []
			for j in range(7):
				ring.append(center + Vector2.RIGHT.rotated(j * TAU / 6.0) * (120.0 + t * 22.0))
			draw_polyline(ring, fade, 4.0, true)
		"momentum":
			for j in range(3):
				var y := 65.0 - 46.0*t - j * 23.0
				draw_line(center + Vector2(-27,y), center + Vector2(0,y-22), fade, 4, true)
				draw_line(center + Vector2(0,y-22), center + Vector2(27,y), fade, 4, true)
		"aim":
			var target := center + Vector2(140,0)
			for j in range(4):
				var a := j * PI/2.0 - 0.42
				draw_arc(target, 34.0 + t*18.0, a, a+0.60, 12, fade, 3.0, true)
			draw_line(center, target, fade, 2.0, true)
		"support":
			for j in range(4):
				var at := center + Vector2(110-j*50,-28.0-t*80.0)
				draw_line(at - Vector2(9,0), at+Vector2(9,0), fade, 3, true)
				draw_line(at - Vector2(0,9), at+Vector2(0,9), fade, 3, true)

func draw_ellipse_outline(center: Vector2, width: float, height: float, color: Color) -> void:
	var points := PackedVector2Array()
	for i in range(49):
		var angle := i * TAU / 48.0
		points.append(center + Vector2(cos(angle)*width, sin(angle)*height))
	draw_polyline(points,color,1.5,true)
