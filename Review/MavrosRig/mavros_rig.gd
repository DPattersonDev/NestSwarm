extends Node2D
## Review-only cutout rig. Each visible layer is an independent joint.
## Source art remains unchanged in production. Two-bone IK, common rigid spear,
## and stationary foot anchors are cosmetic only.
const LAYERS_PATH := "res://Review/MavrosRig/layers/"
const META_PATH := "res://Review/MavrosRig/layers.json"
const REST_WAIST := Vector2(276.0,226.0)
const REST_WEAPON := Vector2(278.0,210.0)
const NEAR_GRIP := Vector2(-57.0,-49.0)
const FAR_GRIP := Vector2(55.0,41.0)
const ATTACK_RELEASE := 0.07
const ATTACK_LENGTH := 0.22
const COOLDOWN := 0.95
const ART_HEIGHT := 390.0
var meta: Dictionary
var joints: Dictionary = {}
var rig: Node2D
var body: Node2D
var max_grip_error := 0.0
var max_foot_error := 0.0
var max_reach_error := 0.0
var phase := "READY"
var debug_bones := false
var bone_lines: Array[PackedVector2Array] = []

func _ready() -> void:
	meta = JSON.parse_string(FileAccess.get_file_as_string(META_PATH))
	rig = Node2D.new()
	rig.name = "RigRoot"
	add_child(rig)
	body = _make_joint("torso",rig,7)
	_make_joint("wing_back",body,0)
	_make_joint("wing_front",body,1)
	_make_joint("coat_back",body,2)
	_make_chain("leg_back_upper","leg_back_lower","foot_back",rig,3,4,5)
	_make_joint("coat_front",body,6)
	_make_chain("leg_front_upper","leg_front_lower","foot_front",rig,8,9,10)
	_make_chain("arm_far_upper","arm_far_lower","hand_far",rig,5,6,15)
	_make_chain("arm_near_upper","arm_near_lower","hand_near",rig,11,12,16)
	_make_joint("head",body,13)
	_make_joint("weapon",rig,14)
	pose(0.0,0.0,false)

func _make_joint(key: String,parent: Node2D,depth: int) -> Node2D:
	var j := Node2D.new()
	j.name = key
	j.z_as_relative = false
	j.z_index = depth
	parent.add_child(j)
	var spr := Sprite2D.new()
	spr.texture = load(LAYERS_PATH + str(meta[key].file))
	spr.centered = false
	spr.position = _v(meta[key].offset)
	j.add_child(spr)
	joints[key] = j
	return j

func _make_chain(a: String,b: String,c: String,parent: Node2D,za: int,zb: int,zc: int) -> void:
	var upper := _make_joint(a,parent,za)
	var lower := _make_joint(b,upper,zb)
	_make_joint(c,lower,zc)

func _v(a: Array) -> Vector2:
	return Vector2(float(a[0]),float(a[1]))

func _p(key: String) -> Vector2:
	return _v(meta[key].pivot)

func _end(key: String) -> Vector2:
	return _v(meta[key].distal)

func _body_point(p: Vector2) -> Vector2:
	return body.position + (p - REST_WAIST).rotated(body.rotation)

func _set_body_part(key: String,rotation: float) -> void:
	var joint: Node2D = joints[key]
	joint.position = _p(key)-REST_WAIST
	joint.rotation = rotation

func _chain_length(a: String,b: String) -> float:
	return _p(a).distance_to(_end(a)) + _p(b).distance_to(_end(b))

# Analytic two-bone inverse kinematics. The elbow/knee bend direction is
# derived from the actual original authored rest pose, preserving handedness.
func _solve(a: String,b: String,c: String,start: Vector2,end: Vector2,end_rotation: float, is_leg: bool) -> void:
	var rest_a := _p(a)
	var rest_b := _end(a)
	var rest_c := _end(b)
	var v1 := rest_b-rest_a
	var v2 := rest_c-rest_b
	var l1 := v1.length()
	var l2 := v2.length()
	var raw := end-start
	var dist := clampf(raw.length(),absf(l1-l2)+0.01,l1+l2-0.01)
	var direction := raw.normalized() if raw.length() > 0.001 else Vector2.RIGHT
	var along := (l1*l1+dist*dist-l2*l2)/(2.0*dist)
	var side := sqrt(maxf(0.0,l1*l1-along*along))
	var bend := signf((rest_c-rest_a).cross(rest_b-rest_a))
	if is_zero_approx(bend):
		bend = 1.0
	var elbow := start + direction*along + Vector2(-direction.y,direction.x)*side*bend
	var adjusted_end := start+direction*dist
	var upper: Node2D = joints[a]
	var lower: Node2D = joints[b]
	var hand: Node2D = joints[c]
	upper.position = start
	upper.rotation = (elbow-start).angle()-v1.angle()
	lower.position = v1
	lower.rotation = (adjusted_end-elbow).angle() - v2.angle() - upper.rotation
	hand.position = v2
	hand.rotation = end_rotation - upper.rotation - lower.rotation
	var endpoint := rig.to_local(hand.global_position)
	var err := endpoint.distance_to(end)
	if is_leg:
		max_foot_error = maxf(max_foot_error,err)
	else:
		max_grip_error = maxf(max_grip_error,err)
	max_reach_error = maxf(max_reach_error,absf(raw.length()-dist))
	if debug_bones:
		bone_lines.append(PackedVector2Array([start,elbow,end]))

# Keep both grip points rigidly fixed to the original spear. Project the
# animated center into both arm-reach discs so hands cannot detach or stretch.
func _constrain_weapon(center: Vector2,theta: float,near_shoulder: Vector2,far_shoulder: Vector2) -> Vector2:
	var origins: Array = [near_shoulder-NEAR_GRIP.rotated(theta),far_shoulder-FAR_GRIP.rotated(theta)]
	var radii: Array = [_chain_length("arm_near_upper","arm_near_lower")-0.03,_chain_length("arm_far_upper","arm_far_lower")-0.03]
	for iteration in range(16):
		for i in range(2):
			var d: Vector2 = center-origins[i]
			if d.length()>radii[i]:
				center = origins[i] + d.normalized()*radii[i]
	return center

# [waist shift, torso lean, weapon center, rigid weapon angle, wing sweep,
#  rear heel lift, head counter-rotation]. Every articulated joint is solved
# at render rate, not chosen from a flat raster sequence.
const KEYS := [
	[0.0,Vector2(0,0),0.0,Vector2(278,210),0.0,0.0,0.0,0.0],
	[0.026,Vector2(-7,5),-0.065,Vector2(268,184),0.22,-0.10,0.0,0.035],
	[0.048,Vector2(-11,8),-0.09,Vector2(276,174),0.42,-0.18,0.0,0.06],
	[0.07,Vector2(10,0),0.075,Vector2(302,163),-0.66,0.13,0.0,-0.045],
	[0.103,Vector2(13,-3),0.095,Vector2(309,155),-0.94,0.18,5.0,-0.055],
	[0.143,Vector2(5,3),0.035,Vector2(297,182),-0.48,0.06,2.0,-0.02],
	[0.185,Vector2(-1,2),-0.025,Vector2(283,200),-0.08,-0.03,0.0,0.015],
	[0.22,Vector2(0,0),0.0,Vector2(278,210),0.0,0.0,0.0,0.0],
]
func pose(t: float,idle_clock: float,active: bool) -> void:
	if rig==null:
		return
	bone_lines.clear()
	var state_a: Array = KEYS[0]
	var state_b: Array = KEYS[0]
	var blend := 0.0
	if active:
		for i in range(KEYS.size()-1):
			if t>=float(KEYS[i][0]):
				state_a=KEYS[i]
				state_b=KEYS[i+1]
		var ratio := clampf((t-float(state_a[0]))/(float(state_b[0])-float(state_a[0])),0.0,1.0)
		# Smooth in/out on most poses; accelerate preparation into release.
		blend = pow(ratio,1.65) if is_equal_approx(float(state_b[0]),ATTACK_RELEASE) else ratio*ratio*(3.0-2.0*ratio)
	var waist: Vector2 = state_a[1].lerp(state_b[1],blend)
	var lean := lerpf(state_a[2],state_b[2],blend)
	var weapon: Vector2 = state_a[3].lerp(state_b[3],blend)
	var theta := lerpf(state_a[4],state_b[4],blend)
	var wing := lerpf(state_a[5],state_b[5],blend)
	var heel := lerpf(state_a[6],state_b[6],blend)
	var head_turn := lerpf(state_a[7],state_b[7],blend)
	if not active:
		var breath:=sin(idle_clock*3.2)
		waist.y=breath*0.85
		lean=breath*.008
		weapon.y+=breath*.85
		wing=sin(idle_clock*4.0)*.025
		head_turn=-lean*.5
	phase="READY / BREATH" if not active else "ANTICIPATION" if t<ATTACK_RELEASE else "WEAPON RELEASE" if t<0.095 else "FOLLOW THROUGH" if t<0.15 else "RECOVERY"
	# Constrain the hips as well: planted front foot and stationary rear toe
	# must remain reachable without lengthening either leg.
	var rear_toe:=_end("foot_back")
	var rear_ankle:=_p("foot_back")
	var heel_angle:=clampf(heel*.016,0.0,.08)
	var rear_end:=rear_toe+(rear_ankle-rear_toe).rotated(heel_angle)
	var center:=REST_WAIST+waist
	var hip_origins: Array = [rear_end-(_p("leg_back_upper")-REST_WAIST).rotated(lean),_p("foot_front")-(_p("leg_front_upper")-REST_WAIST).rotated(lean)]
	var hip_radii: Array = [_chain_length("leg_back_upper","leg_back_lower")-.03,_chain_length("leg_front_upper","leg_front_lower")-.03]
	for iteration in range(16):
		for i in range(2):
			var d: Vector2=center-hip_origins[i]
			if d.length()>hip_radii[i]:
				center=hip_origins[i]+d.normalized()*hip_radii[i]
	body.position=center
	body.rotation=lean
	_set_body_part("wing_back",-wing)
	_set_body_part("wing_front",wing*.63)
	_set_body_part("coat_back",wing*.35-lean*.25)
	_set_body_part("coat_front",-wing*.24)
	_set_body_part("head",head_turn)
	var near_shoulder:=_body_point(_p("arm_near_upper"))
	var far_shoulder:=_body_point(_p("arm_far_upper"))
	weapon=_constrain_weapon(weapon,theta,near_shoulder,far_shoulder)
	var weapon_joint: Node2D=joints.weapon
	weapon_joint.position=weapon
	weapon_joint.rotation=theta
	_solve("arm_near_upper","arm_near_lower","hand_near",near_shoulder,weapon+NEAR_GRIP.rotated(theta),theta,false)
	_solve("arm_far_upper","arm_far_lower","hand_far",far_shoulder,weapon+FAR_GRIP.rotated(theta),theta,false)
	# Front planted foot stays on baseline. Back heel pivots during the stroke
	# around a stationary toe, rather than sliding the entire character.
	_solve("leg_back_upper","leg_back_lower","foot_back",_body_point(_p("leg_back_upper")),rear_end,heel_angle,true)
	_solve("leg_front_upper","leg_front_lower","foot_front",_body_point(_p("leg_front_upper")),_p("foot_front"),0.0,true)
	if debug_bones:
		queue_redraw()

func _draw() -> void:
	if debug_bones:
		for line in bone_lines:
			draw_polyline(line,Color(0.4,1.0,0.7,0.9),2.0,true)
			for v in line:
				draw_circle(v,3.0,Color(0.99,0.8,0.25))
