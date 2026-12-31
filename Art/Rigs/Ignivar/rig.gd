extends Node2D
## Review candidate cutout rig. All visual motion is local; combat controller owns timing.
const CONFIG := {
  "name": "Ignivar",
  "origin": [
    207,
    496
  ],
  "height": 495,
  "parts": {
    "cannon": {
      "pivot": [
        157,
        135
      ],
      "offset": [
        -157,
        -134
      ],
      "parent": "core",
      "z": 5
    },
    "front_upper": {
      "pivot": [
        163,
        272
      ],
      "offset": [
        -62,
        -14
      ],
      "parent": "core",
      "z": 3
    },
    "front_lower": {
      "pivot": [
        167,
        342
      ],
      "offset": [
        -146,
        6
      ],
      "parent": "front_upper",
      "z": 3
    },
    "back_upper": {
      "pivot": [
        223,
        267
      ],
      "offset": [
        -30,
        -29
      ],
      "parent": "core",
      "z": 1
    },
    "back_lower": {
      "pivot": [
        267,
        346
      ],
      "offset": [
        -31,
        -22
      ],
      "parent": "back_upper",
      "z": 1
    },
    "core": {
      "pivot": [
        189,
        223
      ],
      "offset": [
        -171,
        -167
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

# Endpoints are the original boot contact centers in source-art coordinates.
const FRONT_FOOT := Vector2(143, 480)
const BACK_FOOT := Vector2(314, 490)
const PERIOD := 0.22
const STANCE := 0.62
var foot_errors: Array[float] = []
var reach_clamps := 0

# Solve each leg in the parent artwork's coordinate system. The core only
# shifts, so joint positions and both segment lengths stay authored.
func _leg(upper: String, lower: String, rest_foot: Vector2, target: Vector2) -> void:
	var hip: Vector2 = _v(parts[upper].pivot) + (nodes.core.position - rest.core)
	var knee := _v(parts[lower].pivot)
	var femur := knee - _v(parts[upper].pivot)
	var shin := rest_foot - knee
	var a := femur.length()
	var b := shin.length()
	var direction: Vector2 = target - hip
	var dist: float = direction.length()
	var bounded := clampf(dist,absf(a-b)+0.001,a+b-0.001)
	if absf(bounded-dist) > 0.001:
		reach_clamps += 1
	var bend := signf(femur.cross(shin))
	if bend == 0.0: bend = 1.0
	var upper_angle := direction.angle() - bend * acos(clampf((a*a+bounded*bounded-b*b)/(2.0*a*bounded),-1.0,1.0))
	var knee_pos: Vector2 = hip + Vector2.from_angle(upper_angle)*a
	var goal: Vector2 = hip + direction.normalized()*bounded
	var lower_angle: float = (goal-knee_pos).angle()
	_r(upper,upper_angle-femur.angle())
	_r(lower,lower_angle-shin.angle()-nodes[upper].rotation)
	foot_errors.append(artwork.to_local(nodes[lower].to_global(shin)).distance_to(target))

func _plant(front: Vector2, back: Vector2) -> void:
	foot_errors.clear()
	reach_clamps = 0
	_leg("front_upper","front_lower",FRONT_FOOT,front)
	_leg("back_upper","back_lower",BACK_FOOT,back)

# The game already owns Siege Cannon FX; read only its authoritative
# counter and effect at the confirmed visual release, not a second timer.
var recoil_strength := 0.0
func _heavy_release() -> bool:
	var unit = get_parent().get_parent() if get_parent() != null else null
	return is_instance_valid(unit) and unit.has_method("has_effect") and unit.has_effect("siege_cannon") and unit.attack_count > 0 and unit.attack_count % 10 == 0

func pose(t: float,idle_clock: float,active: bool) -> void:
	if not built: return
	_reset()
	recoil_strength = 0.0
	if not active:
		_r("cannon",sin(idle_clock*3.0)*.007)
		_plant(FRONT_FOOT,BACK_FOOT)
		return
	var aim := _ease(t/.045) if t < .045 else 1.0-_ease((t-.045)/.025)
	var recoil := 0.0 if t < .07 else 1.0-_ease((t-.07)/.15)
	var heavy := 1.30 if t >= .07 and _heavy_release() else 1.0
	recoil_strength = recoil*heavy
	nodes.core.position += Vector2(2.0*aim+7.0*recoil_strength,9.0*maxf(aim,recoil_strength))
	nodes.cannon.position += Vector2(-5.0*aim+17.0*recoil_strength,-3.0*aim+7.0*recoil_strength)
	_r("cannon",-.038*aim+.075*recoil_strength)
	_plant(FRONT_FOOT,BACK_FOOT)

func _stride(clock: float, offset: float, speed: float, w: float) -> Vector2:
	var phase := fposmod(clock/PERIOD+offset,1.0)
	var travel := minf(speed,70.0)*PERIOD*STANCE/(baseline_scale*.8)
	var x: float
	var y := 0.0
	if phase < STANCE:
		x = travel*(0.5-phase/STANCE)
	else:
		var swing := (phase-STANCE)/(1.0-STANCE)
		x = travel*(-0.5+_ease(swing))
		y = -sin(swing*PI)*13.0
	return Vector2(x,y)*w

func locomotion_pose(run_clock: float,speed: float,weight: float,idle_clock: float) -> void:
	if not built: return
	pose(0.0,idle_clock,false)
	var w := clampf(weight,0.0,1.0)
	var step := sin(run_clock/PERIOD*TAU)
	nodes.core.position += Vector2(0.0,(27.0+2.0*absf(step))*w)
	_r("cannon",-.022*step*w)
	_plant(FRONT_FOOT+_stride(run_clock,0.0,speed,w),BACK_FOOT+_stride(run_clock,.5,speed,w))
