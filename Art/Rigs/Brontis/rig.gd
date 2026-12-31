extends Node2D
## Review candidate cutout rig. All visual motion is local; combat controller owns timing.
const CONFIG := {
  "name": "Brontis",
  "origin": [
    217,
    425
  ],
  "height": 428,
  "parts": {
    "shield": {
      "pivot": [
        323,
        229
      ],
      "offset": [
        -22,
        -148
      ],
      "parent": "core",
      "z": 6
    },
    "fist": {
      "pivot": [
        134,
        177
      ],
      "offset": [
        -76,
        -27
      ],
      "parent": "core",
      "z": 5
    },
    "head": {
      "pivot": [
        237,
        116
      ],
      "offset": [
        -50,
        -108
      ],
      "parent": "core",
      "z": 4
    },
    "front_lower": {
      "pivot": [
        269,
        339
      ],
      "offset": [
        -45,
        -25
      ],
      "parent": "front_upper",
      "z": 3
    },
    "back_lower": {
      "pivot": [
        130,
        339
      ],
      "offset": [
        -41,
        -24
      ],
      "parent": "back_upper",
      "z": 1
    },
    "front_upper": {
      "pivot": [
        269,
        258
      ],
      "offset": [
        -31,
        -23
      ],
      "parent": "core",
      "z": 3
    },
    "back_upper": {
      "pivot": [
        187,
        254
      ],
      "offset": [
        -76,
        -17
      ],
      "parent": "core",
      "z": 1
    },
    "core": {
      "pivot": [
        233,
        224
      ],
      "offset": [
        -182,
        -218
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
const FRONT_FOOT := Vector2(284, 414)
const BACK_FOOT := Vector2(133, 422)
const PERIOD := 0.36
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

func pose(t: float,idle_clock: float,active: bool) -> void:
	if not built: return
	_reset()
	_r("head",sin(idle_clock*3.0)*.008)
	if not active:
		_plant(FRONT_FOOT,BACK_FOOT)
		return
	# Heavy shell bash: gather behind the shield, transfer weight at the
	# existing .070 release, then settle into the guard. No damage timer.
	var wind := _ease(t/.035) if t < .035 else 1.0-_ease((t-.035)/.035)
	var hit := _ease((t-.035)/.035) if t < .07 else 1.0-_ease((t-.07)/.15)
	nodes.core.position += Vector2(-6.0*wind+10.0*hit,7.0*maxf(wind,hit))
	nodes.shield.position += Vector2(-4.0*wind+17.0*hit,-4.0*hit)
	_r("shield",-.045*wind+.10*hit)
	_r("fist",-.04*wind+.11*hit)
	nodes.fist.position += Vector2(3.0*hit,-3.0*hit)
	_r("head",-.018*wind+.02*hit)
	_plant(FRONT_FOOT,BACK_FOOT)

func _stride(clock: float, offset: float, speed: float, w: float) -> Vector2:
	var phase := fposmod(clock/PERIOD+offset,1.0)
	# Use authored world-to-art scale (arena scales to .8), so stance
	# velocity cancels the body's constant translation at full blend.
	var travel := minf(speed,70.0)*PERIOD*STANCE/(baseline_scale*.8)
	var x: float
	var y := 0.0
	if phase < STANCE:
		x = travel*(0.5-phase/STANCE)
	else:
		var swing := (phase-STANCE)/(1.0-STANCE)
		x = travel*(-0.5+_ease(swing))
		y = -sin(swing*PI)*12.0
	return Vector2(x,y)*w

func locomotion_pose(run_clock: float,speed: float,weight: float,idle_clock: float) -> void:
	if not built: return
	pose(0.0,idle_clock,false)
	var w := clampf(weight,0.0,1.0)
	var step := sin(run_clock/PERIOD*TAU)
	nodes.core.position += Vector2(0.0,(27.0+2.0*absf(step))*w)
	_r("fist",-.022*step*w)
	_r("shield",.017*step*w)
	_plant(FRONT_FOOT+_stride(run_clock,0.0,speed,w),BACK_FOOT+_stride(run_clock,.5,speed,w))
