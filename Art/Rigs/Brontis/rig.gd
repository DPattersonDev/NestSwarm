extends Node2D
## Review candidate cutout rig. All visual motion is local; combat controller owns timing.
var hero: String
var parts: Dictionary
var nodes: Dictionary = {}
var rest: Dictionary = {}
var artwork: Node2D
var baseline_scale := 1.0
var built := false

func _ready() -> void:
	hero = get_script().resource_path.get_base_dir().get_file()
	var base: String = get_script().resource_path.get_base_dir()
	var cfg: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(base + "/profile.json"))
	parts = cfg.parts
	baseline_scale = 70.0 / float(cfg.height)
	artwork = Node2D.new()
	add_child(artwork)
	artwork.scale = Vector2.ONE * baseline_scale
	artwork.position = -_v(cfg.origin)*baseline_scale
	_make("core",base)
	for key in parts:
		_make(key,base)
	built = true
	pose(0.0,0.0,false)

func _v(a: Array) -> Vector2:
	return Vector2(float(a[0]),float(a[1]))

func _make(key: String,base: String) -> Node2D:
	if nodes.has(key):
		return nodes[key]
	var d: Dictionary = parts[key]
	var parent: Node2D = artwork
	var pivot := _v(d.pivot)
	if str(d.parent) != "":
		parent = _make(str(d.parent),base)
		pivot -= _v(parts[d.parent].pivot)
	var joint := Node2D.new()
	parent.add_child(joint)
	joint.position = pivot
	rest[key] = pivot
	nodes[key] = joint
	var spr := Sprite2D.new()
	joint.add_child(spr)
	spr.texture = load(base+"/"+key+".png")
	spr.centered = false
	spr.position = _v(d.offset)
	# Relative depth is inherited from the unit, not absolute scene depth.
	joint.z_index = int(d.z) - (int(parts[d.parent].z) if str(d.parent)!="" else 0)
	return joint

func configure_for_battle() -> void:
	pass # Authored at 70 pixels, foot-centred origin.

func _r(key: String,angle: float) -> void:
	if nodes.has(key):
		nodes[key].rotation = angle

func _reset() -> void:
	for key in nodes:
		nodes[key].rotation = 0.0
		nodes[key].position = rest[key]

func _ease(x: float) -> float:
	var a := clampf(x,0.0,1.0)
	return a*a*(3.0-2.0*a)

func pose(t: float,idle_clock: float,active: bool) -> void:
	if not built: return
	_reset()
	var breath := sin(idle_clock * 4.0)
	_r("head",breath*.015)
	_r("tail",breath*.02)
	_r("coat",breath*.018)
	if not active: return
	var wind := _ease(t/.035) if t < .035 else 1.0-_ease((t-.035)/.035)
	var hit := _ease((t-.035)/.035) if t < .07 else 1.0-_ease((t-.07)/.15)
	match hero:
		"Nyzara":
			_r("claw",wind*.09-hit*.34)
			_r("near_arm",wind*-.18+hit*.32)
			_r("tail",wind*.12-hit*.10)
			_r("head",hit*.02)
		"Veltrix":
			# Cock aim upwards on anticipation, recoil backward after release.
			_r("aim",-wind*.055-hit*.09)
			nodes.aim.position += Vector2(-6.0*hit,0)
			_r("coat",hit*.045)
			_r("head",-hit*.025)
		"Brontis":
			_r("shield",-wind*.08+hit*.18)
			_r("fist",-wind*.12+hit*.19)
			nodes.fist.position += Vector2(13.0*hit,-8.0*hit)
			_r("head",-wind*.04+hit*.035)

func locomotion_pose(run_clock: float,speed: float,weight: float,idle_clock: float) -> void:
	if not built: return
	pose(0.0,idle_clock,false)
	var w := clampf(weight,0.0,1.0)
	var cycle := run_clock / (.52 if hero=="Brontis" else .40)
	var a := sin(cycle*TAU)
	var amplitude := .095 if hero=="Brontis" else .13
	amplitude *= clampf(speed/90.0,.4,1.3)*w
	_r("front_upper",a*amplitude)
	_r("back_upper",-a*amplitude)
	_r("front_lower",maxf(0.0,-a)*amplitude*.65)
	_r("back_lower",maxf(0.0,a)*amplitude*.65)
	_r("tail",w*(.05+.06*a))
	_r("coat",w*(.06+.035*a))
	_r("aim",-w*.027*a)
	_r("near_arm",-w*.08*a)
	_r("fist",-w*.045*a)
	_r("shield",w*.025*a)
