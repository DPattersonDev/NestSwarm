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
const TOES := {"back": Vector2(104,548), "front": Vector2(306,528)}
const CYCLE := .22
const STANCE := .54
var foot_errors := {}
var wanted_toes := {}
var planted := {}
var reach_clamps := 0
var acid_count := 0
var acid_visual_count := 0
var volley_visual_count := 0
var acid_started := -100.0
var volley_started := -100.0

# Detect the real Acid Shot activation counter; every second activation
# qualifies for Corrosive Volley only if the gameplay special is equipped.
func _ability_cues(clock:float) -> void:
	var actor:Node=get_parent().get_parent() if get_parent()!=null else null
	if actor==null or not actor.has_method("get_counter"): return
	var count:int=actor.get_counter("acid_shot_activations")
	if count>acid_count:
		acid_count=count
		acid_visual_count+=1
		acid_started=clock
		if count%2==0 and actor.has_effect("corrosive_volley"):
			volley_visual_count+=1
			volley_started=clock
	var acid:=clock-acid_started
	var volley:=clock-volley_started
	if acid>=0. and acid<.24:
		nodes.rifle.rotation-=.035*sin(PI*acid/.24)
	if volley>=0. and volley<.34:
		nodes.rifle.rotation-=.055*sin(PI*volley/.34)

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
	_r("head",sin(idle_clock*3.2)*.006)
	if not active:
		_ability_cues(idle_clock)
		return
	var aim:=_ease(t/.07) if t<.07 else 1.-_ease((t-.07)/.15)
	var recoil:=_ease((t-.07)/.018) if t>=.07 and t<.088 else (1.-_ease((t-.088)/.132) if t>=.088 else 0.)
	# One rigid rifle and both supporting hands rise together into a deliberate
	# diagonal aim, then shoulder recoil; no stretch or projectile retiming.
	nodes.core.position+=Vector2(-3.0*aim-11.0*recoil,13.0*aim+7.0*recoil)
	_r("rifle",-.21*aim-.065*recoil)
	_r("head",-.04*aim)
	_leg("back",TOES.back)
	_leg("front",TOES.front)
	_ability_cues(idle_clock)

func _stride(phase: float, anchor: Vector2, distance: float) -> Dictionary:
	var p:=fposmod(phase,1.0)
	if p<STANCE:
		return {"toe":anchor+Vector2(distance*(.5-p/STANCE),0),"plant":true}
	var u:=(p-STANCE)/(1.0-STANCE)
	return {"toe":anchor+Vector2(distance*(_ease(u)-.5),-20.0*sin(PI*u)),"plant":false}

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
	nodes.core.position+=Vector2(0.0*w,(35.0+3.0*cos(TAU*cycle*2.0))*w)
	_r("rifle",-.027*w*sin(TAU*cycle))
	for side in TOES:
		var step:=_stride(cycle+(.5 if side=="back" else 0.0),TOES[side],stride)
		var toe:Vector2=TOES[side].lerp(step.toe,w)
		planted[side]=step.plant and w>.999
		_leg(side,toe)
	_ability_cues(idle_clock)
