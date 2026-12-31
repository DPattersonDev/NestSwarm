extends Node2D
## Review candidate cutout rig. All visual motion is local; combat controller owns timing.
const CONFIG := {
  "name": "Virex",
  "origin": [
    190,
    480
  ],
  "height": 480,
  "parts": {
    "scythe": {
      "pivot": [
        168,
        111
      ],
      "offset": [
        -164,
        -98
      ],
      "parent": "core",
      "z": 5
    },
    "guard": {
      "pivot": [
        258,
        128
      ],
      "offset": [
        -15,
        -41
      ],
      "parent": "core",
      "z": 4
    },
    "tucked": {
      "pivot": [
        226,
        230
      ],
      "offset": [
        -17,
        -28
      ],
      "parent": "core",
      "z": 1
    },
    "extended": {
      "pivot": [
        196,
        253
      ],
      "offset": [
        -91,
        -12
      ],
      "parent": "core",
      "z": 3
    },
    "core": {
      "pivot": [
        203,
        210
      ],
      "offset": [
        -162,
        -199
      ],
      "parent": "",
      "z": 2
    }
  }
}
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
	var cfg: Dictionary = CONFIG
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


# Airborne assassin: the original pose has a tucked foot and extended
# trailing boot. Do not claim planted-foot IK for an airborne image.
# Both weapon and source grip travel through a single rigid transform.
var shatter_before := 0.0
var shell_before := 0.0
var actual_shatter := false
var actual_shell := false
var slash_strength := 0.0
func _source():
	return get_parent().get_parent() if get_parent() != null else null
func _remember_effects() -> void:
	var unit = _source()
	if is_instance_valid(unit) and unit.has_method("has_effect"):
		shatter_before = float(unit.cooldowns.get("shatterstrike",0.0))
		shell_before = float(unit.cooldowns.get("shellbreaker",0.0))
func _observe_effects() -> void:
	var unit = _source()
	if is_instance_valid(unit) and unit.has_method("has_effect"):
		actual_shatter = float(unit.cooldowns.get("shatterstrike",0.0)) > shatter_before
		actual_shell = float(unit.cooldowns.get("shellbreaker",0.0)) > shell_before

func pose(t: float,idle_clock: float,active: bool) -> void:
	if not built: return
	_reset()
	slash_strength = 0.0
	actual_shatter = false
	actual_shell = false
	if not active:
		_remember_effects()
		var hover := sin(idle_clock*4.5)
		nodes.core.position.y += 3.0*hover
		_r("scythe",.012*hover)
		_r("tucked",-.018*hover)
		_r("extended",.012*hover)
		return
	# Effects can be committed before the projectile/melee release. The
	# previous nonattack pose records their old cooldown; compare only at
	# confirmed release, never activate a gameplay effect here.
	if t >= .07:
		_observe_effects()
	var wind := _ease(t/.035) if t < .035 else 1.0-_ease((t-.035)/.035)
	var cut := 0.0 if t < .07 else 1.0-_ease((t-.07)/.15)
	var gain := 1.18 if actual_shell else 1.0
	if actual_shatter:
		gain = 1.38
	slash_strength = gain*cut
	nodes.core.position += Vector2(7.0*wind-16.0*slash_strength,-7.0*wind+6.0*slash_strength)
	_r("core",.045*wind-.052*slash_strength)
	_r("scythe",.13*wind-.23*slash_strength)
	_r("guard",-.035*wind+.075*slash_strength)
	_r("extended",-.045*wind+.07*slash_strength)
	_r("tucked",.055*wind-.06*slash_strength)

func locomotion_pose(run_clock: float,speed: float,weight: float,idle_clock: float) -> void:
	if not built: return
	pose(0.0,idle_clock,false)
	var w := clampf(weight,0.0,1.0)*clampf(speed/85.0,0.0,1.15)
	var phase := run_clock/.32*TAU
	nodes.core.position += Vector2(2.0*sin(phase)*w,(-9.0+4.5*cos(phase))*w)
	_r("core",.04*w)
	_r("tucked",.058*sin(phase)*w)
	_r("extended",-.04*sin(phase)*w)
	_r("scythe",-.04*w+.025*cos(phase)*w)
	_r("guard",.02*cos(phase)*w)
