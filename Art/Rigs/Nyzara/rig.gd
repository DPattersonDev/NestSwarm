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

# Toe anchors are measured from the actual opaque boot sole in the source art.
const TOES := {"back": Vector2(209,414), "front": Vector2(259,418)}
const CYCLE := .28
const STANCE := .52
var foot_errors := {}
var wanted_toes := {}
var planted := {}
var reach_clamps := 0

func _point(key: String) -> Vector2:
	return _v(parts[key].pivot)

# Solve both rigid pieces in artwork coordinates. The art's boot stays
# attached to the shin; no vertex scaling or weapon bending occurs.
func _leg(side: String, target: Vector2) -> void:
	var upper: Node2D = nodes[side+"_upper"]
	var lower: Node2D = nodes[side+"_lower"]
	var h := artwork.to_local(upper.global_position)
	var a := _point(side+"_lower")-_point(side+"_upper")
	var b: Vector2 = TOES[side]-_point(side+"_lower")
	var d := target-h
	var length := d.length()
	var max_reach := a.length()+b.length()-.001
	if length>max_reach: reach_clamps+=1
	var r := clampf(length,absf(a.length()-b.length())+.001,max_reach)
	var sign_rest := 1.0 if a.cross(b)>=0.0 else -1.0
	# Preserve the source silhouette's knee bend direction.
	var theta := d.angle()-sign_rest*acos(clampf((a.length_squared()+r*r-b.length_squared())/(2.0*a.length()*r),-1.0,1.0))
	upper.rotation = theta-a.angle()-nodes.core.rotation
	var knee := h+Vector2.from_angle(theta)*a.length()
	var desired := (h+d.normalized()*r-knee).angle()
	lower.rotation=desired-b.angle()-theta+a.angle()
	var actual:=artwork.to_local(lower.to_global(b))
	wanted_toes[side]=target
	foot_errors[side]=actual.distance_to(target)

func pose(t: float,idle_clock: float,active: bool) -> void:
	if not built: return
	_reset()
	reach_clamps=0
	var breath:=sin(idle_clock*5.0)
	_r("head",breath*.012)
	_r("tail",breath*.012)
	if not active: return
	var wind:=_ease(t/.04) if t<.04 else 1.0-_ease((t-.04)/.03)
	var cut:=_ease((t-.04)/.03) if t<.07 else 1.0-_ease((t-.07)/.15)
	# A quick low coil then a rising claw cut, with an independently lifted
	# front boot. Hands, claw and chain keep original rigid cutout geometry.
	nodes.core.position+=Vector2(-7.0*wind+12.0*cut,12.0*wind+14.0*cut)
	_r("near_arm",-.06*wind+.24*cut)
	_r("claw",.10*wind-.34*cut)
	_r("tail",.06*wind-.07*cut)
	_r("head",-.035*wind+.02*cut)
	_leg("back",TOES.back)
	_leg("front",TOES.front+Vector2(22.0*cut,-8.0*sin(PI*cut)))

func _stride(phase: float, anchor: Vector2, distance: float) -> Dictionary:
	var p:=fposmod(phase,1.0)
	if p<STANCE:
		return {"toe":anchor+Vector2(distance*(.5-p/STANCE),0),"plant":true}
	var u:=(p-STANCE)/(1.0-STANCE)
	return {"toe":anchor+Vector2(distance*(_ease(u)-.5),-26.0*sin(PI*u)),"plant":false}

func locomotion_pose(run_clock: float,speed: float,weight: float,idle_clock: float) -> void:
	if not built: return
	pose(0.0,idle_clock,false)
	var w:=clampf(weight,0.0,1.0)
	var cycle:=run_clock/CYCLE
	# Character controller movement is in battlefield pixels; the VisualPivot
	# scales to .8 there. Parent scale includes direction, so use magnitude.
	var world_scale:=absf(get_parent().scale.x)*baseline_scale
	var stride:=speed/maxf(world_scale,.01)*CYCLE*STANCE
	# Keep hips below the extended-stance reach; length clamp remains measurable.
	nodes.core.position+=Vector2(0,(26.0+3.5*cos(TAU*cycle*2.0))*w)
	_r("tail",w*(.035+.025*sin(TAU*cycle)))
	_r("near_arm",-.075*w*sin(TAU*cycle))
	_r("claw",.035*w*sin(TAU*cycle))
	for side in TOES:
		var step:=_stride(cycle+(.5 if side=="back" else 0.0),TOES[side],stride)
		var toe:Vector2=TOES[side].lerp(step.toe,w)
		planted[side]=step.plant and w>.999
		_leg(side,toe)
