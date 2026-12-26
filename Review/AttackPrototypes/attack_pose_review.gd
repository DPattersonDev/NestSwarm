extends Node2D
## REVIEW ONLY: comparing actual current CharacterAnimation with candidate
## authored pose artwork. Not referenced from gameplay or the main menu.
const NAMES := ["Veyra","Mavros","Brontis"]
const MOVES := ["SPEAR STAB","SPINNING SWEEP","SHIELD-BRACED RAM"]
const NOTES := [
	"Draw back elbow; plant foot; extend spear; retract behind shield.",
	"Wind shoulders; sweep two-handed spear; turn back/hips; recover.",
	"Load rear knee; turn shield; deliver gauntlet; return to guard."
]
const SOURCE_HEIGHT := [350.0,390.0,412.0]
const SOURCE_CELL_H := 460.0
const BASELINE := 430.0
const ATTACK_END := 0.22
# Candidate 4th pose is the release. Logical timing matches current strike
# release (.07 sec); no game hit or damage is simulated in this review.
const FRAME_START := [0.0,0.018,0.044,0.07,0.104,0.14,0.174,0.205]
var old_units: Array[CharacterBody2D] = []
var candidates: Array[Sprite2D] = []
var pose_labels: Array[Label] = []
var progress_labels: Array[Label] = []
var pace_label: Label
var elapsed: float = 0.95
var active: bool = false
var timeline_pace: float = 0.75
var next_replay: float = 0.0

func _ready() -> void:
	RenderingServer.set_default_clear_color(Color("111923"))
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.has("study"):
		timeline_pace = 0.30
	Engine.time_scale = timeline_pace
	var layer := CanvasLayer.new()
	add_child(layer)
	add_label(layer,"NESTSWARM  /  INDIVIDUAL ATTACK POSE REVIEW",Vector2(25,13),25,Color("eaba38"))
	pace_label = add_label(layer,"",Vector2(25,45),14,Color("c6d1df"))
	update_pace_label()
	add_label(layer,"CURRENT GAME  •  4 attack poses",Vector2(245,72),15,Color("a9bcce"))
	add_label(layer,"CANDIDATE  •  8 newly drawn poses",Vector2(686,72),15,Color("eaba38"))
	for i in range(NAMES.size()):
		var y: float = 94.0 + i * 218.0
		panel(Vector2(240,y),Vector2(408,203),Color("1e2935"))
		panel(Vector2(675,y),Vector2(449,203),Color("222f3a"))
		add_label(layer,NAMES[i],Vector2(25,y+15),24,Color.WHITE)
		add_label(layer,MOVES[i],Vector2(25,y+47),13,Color("eaba38"))
		var notes := add_label(layer,NOTES[i],Vector2(25,y+77),14,Color("bcc8d6"))
		notes.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		notes.custom_minimum_size.x = 200
		notes.size.x = 200
		var base_y: float = y+174.0
		var u: CharacterBody2D = load("res://character/Character.tscn").instantiate()
		u.character_data = load("res://Data/%s.tres"%NAMES[i])
		u.team_id = 1
		u.debug_combat_logs = false
		u.position = Vector2(444.0,base_y-75.0)
		u.scale = Vector2(2.20,2.20)
		add_child(u)
		u.set_physics_process(false)
		u.target = null
		old_units.append(u)
		var candidate := Sprite2D.new()
		candidate.texture = load("res://Review/AttackPrototypes/%s_review_aligned.png"%NAMES[i])
		assert(candidate.texture != null)
		candidate.hframes = 4
		candidate.vframes = 2
		candidate.frame = 0
		var scale_factor: float = 154.0 / SOURCE_HEIGHT[i]
		candidate.scale = Vector2.ONE * scale_factor
		candidate.position = Vector2(900.0,base_y-(BASELINE-SOURCE_CELL_H*0.5)*scale_factor)
		add_child(candidate)
		candidates.append(candidate)
		pose_labels.append(add_label(layer,"READY",Vector2(694,y+178),12,Color("eaba38")))
		progress_labels.append(add_label(layer,"",Vector2(255,y+178),12,Color("a9bcce")))
	var footer := add_label(layer,"REVIEW ONLY — candidate artwork not installed; no damage, stat, replacement or upgrade-screen changes.",Vector2(24,744),11,Color("9eacc0"))
	footer.size.x = 1090
	replay()
	print("ATTACK_POSE_REVIEW_READY ", timeline_pace)

func panel(point: Vector2, extent: Vector2, color: Color) -> void:
	var r := ColorRect.new()
	r.position = point
	r.size = extent
	r.color = color
	r.z_index = -4
	add_child(r)

func add_label(parent: Node,text: String,point: Vector2,size: int,color: Color) -> Label:
	var l := Label.new()
	l.position = point
	l.text = text
	l.add_theme_font_size_override("font_size",size)
	l.add_theme_color_override("font_color",color)
	parent.add_child(l)
	return l

func update_pace_label() -> void:
	pace_label.text = "%d%% pace  •  old and proposed pose art shown side by side  •  release at logical 0.07 s  •  no gameplay hit" % int(timeline_pace*100.0)

func replay() -> void:
	active = true
	elapsed = 0.0
	next_replay = 0.0
	for u in old_units:
		if is_instance_valid(u):
			u.character_animation.attack()

func frame_for_time(t: float) -> int:
	var f := 0
	for i in range(FRAME_START.size()):
		if t + 0.00001 >= FRAME_START[i]:
			f = i
	return f

func _process(delta: float) -> void:
	if candidates.is_empty():
		return
	elapsed += delta
	if active and elapsed >= ATTACK_END:
		active = false
		next_replay = 0.0
	var frame_index: int = frame_for_time(elapsed) if active else 0
	var stage_names := ["READY","WINDUP","PLANT / TURN","RELEASE","FOLLOW THROUGH","RETRACT","RECOVER","READY"]
	for i in range(candidates.size()):
		candidates[i].frame = frame_index
		pose_labels[i].text = "%02d / 08   %s" % [frame_index+1,stage_names[frame_index]]
		progress_labels[i].text = "ATTACK KEY %d / 4" % clampi(old_units[i].character_animation.frame_sprite.frame-3,1,4) if active else "READY"
	if not active:
		next_replay += delta
		if next_replay >= 0.68:
			replay()

func _exit_tree() -> void:
	Engine.time_scale = 1.0
