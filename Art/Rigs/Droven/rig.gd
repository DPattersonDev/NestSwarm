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
const TOES := {"back": Vector2(139,557), "front": Vector2(438,537)}
const CYCLE := .26
const STANCE := .58
var foot_errors := {}
var wanted_toes := {}
var planted := {}
var reach_clamps := 0
var last_leading_left:=true
var guard_visual_active:=false
var territory_visual_active:=false
var guard_count:=0
var territory_count:=0
var guard_started:=-100.0
var territory_started:=-100.0
var last_guard_deadline:=0.0

func _actor()->Node:
	return get_parent().get_parent() if get_parent()!=null else null

# Trigger only from the existing real cooldown or one-shot special flag.
# The two rigid armour blades flare; simulation and all hit events are untouched.
func _ability_cues(clock:float)->void:
	var actor:=_actor()
	guard_visual_active=false
	territory_visual_active=false
	if actor==null or not actor.has_method("flag_used"):return
	var deadline:=float(actor.cooldowns.get("territorial_guard",0.0))
	if deadline>0.0 and deadline!=last_guard_deadline:
		guard_count+=1
		guard_started=clock
	last_guard_deadline=deadline
	if actor.flag_used("dominant_territory_used") and territory_count==0:
		territory_count=1
		territory_started=clock
	var g:=clock-guard_started
	var d:=clock-territory_started
	guard_visual_active=g>=0.0 and g<.24
	territory_visual_active=d>=0.0 and d<.42
	var flare:=0.0
	if guard_visual_active:flare+=.12*sin(PI*g/.24)
	if territory_visual_active:flare+=.20*sin(PI*d/.42)
	nodes.left_gauntlet.rotation+=flare
	nodes.right_gauntlet.rotation-=flare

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

func pose(t:float,idle_clock:float,active:bool)->void:
	if not built:return
	_reset()
	reach_clamps=0
	_r("head",sin(idle_clock*3.1)*.006)
	if not active:
		_ability_cues(idle_clock)
		return
	var coil:=_ease(t/.04) if t<.04 else 1.0-_ease((t-.04)/.03)
	var chop:=_ease((t-.04)/.03) if t<.07 else 1.0-_ease((t-.07)/.15)
	# Heavy vanguard alternates the leading scythe gauntlet, with a grounded
	# weight shift. The supporting blade stays near guard, no mesh deformation.
	var actor:=_actor()
	var leading_left:=true
	if actor!=null and actor.has_method("flag_used"):
		leading_left=int(actor.attack_count)%2!=0
	last_leading_left=leading_left
	nodes.core.position+=Vector2(-6.0*coil+12.0*chop,18.0*coil+25.0*chop)
	if leading_left:
		_r("left_gauntlet",.16*coil-.30*chop)
		_r("right_gauntlet",-.055*coil+.06*chop)
	else:
		_r("right_gauntlet",-.16*coil+.28*chop)
		_r("left_gauntlet",.055*coil-.06*chop)
	_r("head",-.018*coil+.016*chop)
	for side in TOES:_leg(side,TOES[side])
	_ability_cues(idle_clock)

func _stride(phase: float, anchor: Vector2, distance: float) -> Dictionary:
	var p:=fposmod(phase,1.0)
	if p<STANCE:
		return {"toe":anchor+Vector2(distance*(.5-p/STANCE),0),"plant":true}
	var u:=(p-STANCE)/(1.0-STANCE)
	return {"toe":anchor+Vector2(distance*(_ease(u)-.5),-17.0*sin(PI*u)),"plant":false}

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
	nodes.core.position+=Vector2(0,(43.0+2.2*cos(TAU*cycle*2.0))*w)
	_r("left_gauntlet",-.035*w*sin(TAU*cycle))
	_r("right_gauntlet",.025*w*sin(TAU*cycle))
	for side in TOES:
		var step:=_stride(cycle+(.5 if side=="back" else 0.0),TOES[side],stride)
		var toe:Vector2=TOES[side].lerp(step.toe,w)
		planted[side]=step.plant and w>.999
		_leg(side,toe)
	_ability_cues(idle_clock)
