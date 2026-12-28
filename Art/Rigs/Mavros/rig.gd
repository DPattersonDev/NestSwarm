extends Node2D
## Approved runtime articulated rig: continuous locomotion and alternate torso angle.
## Source art remains unchanged in production. Two-bone IK, common rigid spear,
## and stationary foot anchors are cosmetic only.
const LAYERS_PATH := "res://Art/Rigs/Mavros/layers/"
const LAYER_METADATA := {
  "wing_back": {
    "file": "wing_back.png",
    "pivot": [
      247,
      132
    ],
    "offset": [
      -69,
      -59
    ],
    "size": [
      82,
      176
    ],
    "distal": null
  },
  "wing_front": {
    "file": "wing_front.png",
    "pivot": [
      309,
      161
    ],
    "offset": [
      -8,
      -39
    ],
    "size": [
      37,
      70
    ],
    "distal": null
  },
  "coat_back": {
    "file": "coat_back.png",
    "pivot": [
      270,
      219
    ],
    "offset": [
      -134,
      -31
    ],
    "size": [
      153,
      213
    ],
    "distal": null
  },
  "coat_front": {
    "file": "coat_front.png",
    "pivot": [
      271,
      247
    ],
    "offset": [
      -21,
      45
    ],
    "size": [
      50,
      118
    ],
    "distal": null
  },
  "head": {
    "file": "head.png",
    "pivot": [
      281,
      124
    ],
    "offset": [
      -41,
      -107
    ],
    "size": [
      79,
      111
    ],
    "distal": null
  },
  "torso": {
    "file": "torso.png",
    "pivot": [
      276,
      226
    ],
    "offset": [
      -33,
      -109
    ],
    "size": [
      80,
      134
    ],
    "distal": null
  },
  "arm_near_upper": {
    "file": "arm_near_upper.png",
    "pivot": [
      264,
      132
    ],
    "offset": [
      -35,
      -10
    ],
    "size": [
      49,
      38
    ],
    "distal": [
      247,
      150
    ]
  },
  "arm_near_lower": {
    "file": "arm_near_lower.png",
    "pivot": [
      247,
      150
    ],
    "offset": [
      -35,
      -9
    ],
    "size": [
      44,
      32
    ],
    "distal": [
      221,
      161
    ]
  },
  "hand_near": {
    "file": "hand_near.png",
    "pivot": [
      221,
      161
    ],
    "offset": [
      -15,
      -13
    ],
    "size": [
      32,
      29
    ],
    "distal": null
  },
  "arm_far_upper": {
    "file": "arm_far_upper.png",
    "pivot": [
      306,
      175
    ],
    "offset": [
      -9,
      -7
    ],
    "size": [
      27,
      52
    ],
    "distal": [
      315,
      207
    ]
  },
  "arm_far_lower": {
    "file": "arm_far_lower.png",
    "pivot": [
      315,
      207
    ],
    "offset": [
      -11,
      -8
    ],
    "size": [
      38,
      60
    ],
    "distal": [
      333,
      251
    ]
  },
  "hand_far": {
    "file": "hand_far.png",
    "pivot": [
      333,
      251
    ],
    "offset": [
      -14,
      -17
    ],
    "size": [
      27,
      34
    ],
    "distal": null
  },
  "leg_back_upper": {
    "file": "leg_back_upper.png",
    "path": "res://Art/Rigs/Mavros/refined_layers/leg_back_upper.png",
    "pivot": [
      267,
      245
    ],
    "offset": [
      -28,
      -12
    ],
    "size": [
      46,
      89
    ],
    "distal": [
      253,
      309
    ]
  },
  "leg_back_lower": {
    "file": "leg_back_lower.png",
    "pivot": [
      253,
      309
    ],
    "offset": [
      -45,
      -10
    ],
    "size": [
      62,
      101
    ],
    "distal": [
      223,
      389
    ]
  },
  "foot_back": {
    "file": "foot_back.png",
    "pivot": [
      223,
      389
    ],
    "offset": [
      -19,
      -12
    ],
    "size": [
      49,
      45
    ],
    "distal": [
      246,
      418
    ]
  },
  "leg_front_upper": {
    "file": "leg_front_upper.png",
    "pivot": [
      291,
      241
    ],
    "offset": [
      -25,
      -15
    ],
    "size": [
      61,
      89
    ],
    "distal": [
      316,
      304
    ]
  },
  "leg_front_lower": {
    "file": "leg_front_lower.png",
    "pivot": [
      316,
      304
    ],
    "offset": [
      -15,
      -12
    ],
    "size": [
      51,
      108
    ],
    "distal": [
      340,
      387
    ]
  },
  "foot_front": {
    "file": "foot_front.png",
    "pivot": [
      340,
      387
    ],
    "offset": [
      -15,
      -11
    ],
    "size": [
      56,
      52
    ],
    "distal": [
      374,
      424
    ]
  },
  "weapon": {
    "file": "weapon.png",
    "pivot": [
      278,
      210
    ],
    "offset": [
      -175,
      -158
    ],
    "size": [
      328,
      290
    ],
    "distal": null
  },
  "shoulder_near": {
    "file": "shoulder_near.png",
    "path": "res://Art/Rigs/Mavros/refined_layers/shoulder_near.png",
    "pivot": [
      264,
      132
    ],
    "offset": [
      -19,
      -14
    ],
    "size": [
      34,
      33
    ],
    "distal": null
  },
  "knee_front": {
    "file": "knee_front.png",
    "path": "res://Art/Rigs/Mavros/refined_layers/knee_front.png",
    "pivot": [
      316,
      304
    ],
    "offset": [
      -16,
      -15
    ],
    "size": [
      29,
      28
    ],
    "distal": null
  },
  "knee_back": {
    "file": "knee_back.png",
    "path": "res://Art/Rigs/Mavros/refined_layers/knee_back.png",
    "pivot": [
      253,
      309
    ],
    "offset": [
      -17,
      -12
    ],
    "size": [
      31,
      28
    ],
    "distal": null
  },
  "torso_turn": {
    "file": "torso_turn.png",
    "path": "res://Art/Rigs/Mavros/refined_layers/torso_turn.png",
    "pivot": [
      276,
      221
    ],
    "offset": [
      -31,
      -76
    ],
    "size": [
      75,
      87
    ],
    "distal": null
  }
}
const RUN_CYCLE := 0.40
const STANCE_FRACTION := 0.50
const ARENA_SCALE := 56.0 / 390.0
var flexible_parts: Dictionary = {}
var turn_sprite: Sprite2D
var base_torso_sprite: Sprite2D
var max_stance_slip := 0.0
var rear_toe_world := Vector2.ZERO
var front_toe_world := Vector2.ZERO
var rear_planted := false
var front_planted := false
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
	meta = LAYER_METADATA
	rig = Node2D.new()
	rig.name = "RigRoot"
	add_child(rig)
	body = _make_joint("torso",rig,7)
	base_torso_sprite=body.get_child(0)
	turn_sprite=Sprite2D.new()
	turn_sprite.texture=load(str(meta.torso_turn.path))
	turn_sprite.centered=false
	turn_sprite.scale=Vector2(1.03,1.20)
	turn_sprite.position=_v(meta.torso_turn.offset)*turn_sprite.scale
	turn_sprite.visible=false
	body.add_child(turn_sprite)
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
	_make_joint("shoulder_near",rig,13)
	_make_joint("knee_back",rig,6)
	_make_joint("knee_front",rig,11)
	for key in ["wing_back","wing_front","coat_back"]:
		_build_soft_mesh(key)
	pose(0.0,0.0,false)


# Texture-backed quad strips formed from source art. The base pivot stays
# stationary while the outer feather edges flex, instead of rigidly rotating
# the entire wing or coat. This is cosmetics only and leaves limb IK intact.
func _build_soft_mesh(key:String)->void:
	var joint:Node2D=joints[key]
	var spr:Sprite2D=joint.get_child(0)
	var p:=Polygon2D.new()
	p.texture=spr.texture
	p.antialiased=false
	var sz:=spr.texture.get_size()
	var vertices:=PackedVector2Array()
	var uv:=PackedVector2Array()
	var quads:Array[PackedInt32Array]=[]
	const GRID:=8
	for y in range(GRID+1):
		for x in range(GRID+1):
			var point:=sz*Vector2(float(x)/GRID,float(y)/GRID)
			uv.append(point)
			vertices.append(spr.position+point)
	for y in range(GRID):
		for x in range(GRID):
			var i:=y*(GRID+1)+x
			quads.append(PackedInt32Array([i,i+1,i+GRID+2,i+GRID+1]))
	p.polygon=vertices
	p.uv=uv
	p.polygons=quads
	spr.visible=false
	joint.add_child(p)
	flexible_parts[key]={"mesh":p,"rest":vertices}

func _flex(key:String,blade:float,fold:float)->void:
	var mesh:Polygon2D=flexible_parts[key].mesh
	var rest:PackedVector2Array=flexible_parts[key].rest
	var out:=PackedVector2Array()
	# Rotate local feather tip progressively, taper deformation toward the
	# joint anchor and fold its width toward the camera on the body turn.
	var radius:=140.0 if key=="wing_back" else 45.0 if key=="wing_front" else 170.0
	for v in rest:
		var w:=clampf(v.length()/radius,0.0,1.0)
		var f:=w*w
		var shape:=v.rotated(blade*f)
		shape.x*=1.0-fold*f
		out.append(shape)
	mesh.polygon=out

func _make_joint(key: String,parent: Node2D,depth: int) -> Node2D:
	var j := Node2D.new()
	j.name = key
	j.z_as_relative = false
	j.z_index = depth
	parent.add_child(j)
	var spr := Sprite2D.new()
	spr.texture = load(str(meta[key].get("path",LAYERS_PATH+str(meta[key].file))))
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
func _weapon_angle_feasible(theta:float,near_shoulder:Vector2,far_shoulder:Vector2)->bool:
	var a:=near_shoulder-NEAR_GRIP.rotated(theta)
	var b:=far_shoulder-FAR_GRIP.rotated(theta)
	var reach:=_chain_length("arm_near_upper","arm_near_lower")+_chain_length("arm_far_upper","arm_far_lower")-.6
	return a.distance_to(b)<=reach

func _clamp_weapon_angle(theta:float,near_shoulder:Vector2,far_shoulder:Vector2)->float:
	if _weapon_angle_feasible(theta,near_shoulder,far_shoulder):return theta
	var low:=0.0
	var high:=1.0
	for i in range(18):
		var mid:=(low+high)*.5
		if _weapon_angle_feasible(theta*mid,near_shoulder,far_shoulder):low=mid
		else:high=mid
	return theta*low

func _constrain_weapon(center:Vector2,theta:float,near_shoulder:Vector2,far_shoulder:Vector2)->Vector2:
	var a:=near_shoulder-NEAR_GRIP.rotated(theta)
	var b:=far_shoulder-FAR_GRIP.rotated(theta)
	var ra:=_chain_length("arm_near_upper","arm_near_lower")-.03
	var rb:=_chain_length("arm_far_upper","arm_far_lower")-.03
	if center.distance_to(a)<=ra and center.distance_to(b)<=rb:return center
	var candidates:Array[Vector2]=[]
	var pa:=a+(center-a).normalized()*ra
	var pb:=b+(center-b).normalized()*rb
	if pa.distance_to(b)<=rb:candidates.append(pa)
	if pb.distance_to(a)<=ra:candidates.append(pb)
	var dist:=a.distance_to(b)
	if dist>0.0001 and dist<=ra+rb and dist>=absf(ra-rb):
		var direction:=(b-a)/dist
		var along:=(ra*ra-rb*rb+dist*dist)/(2.0*dist)
		var height:=sqrt(maxf(0.0,ra*ra-along*along))
		var perpendicular:=Vector2(-direction.y,direction.x)
		candidates.append(a+direction*along+perpendicular*height)
		candidates.append(a+direction*along-perpendicular*height)
	if not candidates.is_empty():
		var closest:=candidates[0]
		for candidate in candidates:
			if candidate.distance_squared_to(center)<closest.distance_squared_to(center):closest=candidate
		return closest
	# Degenerate nested-disc case: project onto the smaller reach disc.
	var inner:=a if ra<rb else b
	var radius:=minf(ra,rb)
	return inner+(center-inner).limit_length(radius)

# [waist shift, torso lean, weapon center, rigid weapon angle, wing sweep,
#  rear heel lift, head counter-rotation]. Every articulated joint is solved
# at render rate, not chosen from a flat raster sequence.
const KEYS := [
	[0.0,Vector2(0,0),0.0,Vector2(278,210),0.0,0.0,0.0,0.0,0.0],
	[0.028,Vector2(-12,7),-0.10,Vector2(259,180),0.36,-0.18,0.0,0.04,0.0],
	[0.048,Vector2(-15,12),-0.12,Vector2(269,164),0.52,-0.24,0.0,0.06,0.06],
	[0.07,Vector2(16,4),0.13,Vector2(307,162),-0.74,0.22,1.5,-0.055,0.38],
	[0.100,Vector2(20,1),0.16,Vector2(315,153),-1.02,0.25,7.0,-0.075,1.0],
	[0.132,Vector2(12,4),0.11,Vector2(301,168),-0.65,0.14,5.0,-0.03,0.82],
	[0.160,Vector2(4,4),0.02,Vector2(291,186),-0.35,0.07,2.0,-0.02,0.23],
	[0.190,Vector2(-1,1),-0.02,Vector2(282,201),-0.07,-0.04,0.0,0.01,0.0],
	[0.22,Vector2(0,0),0.0,Vector2(278,210),0.0,0.0,0.0,0.0,0.0],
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
	var turn := lerpf(state_a[8],state_b[8],blend)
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
	var front_toe:=_end("foot_front")
	# A short real articulated lead-foot step: lift during anticipation,
	# land on the logical release, hold the lunge, then return in recovery.
	if active:
		var step_progress:=0.0
		var step_lift:=0.0
		if t<ATTACK_RELEASE:
			var u:=clampf(t/ATTACK_RELEASE,0.0,1.0)
			step_progress=u*u*(3.0-2.0*u)
			step_lift=8.0*sin(PI*u)
		elif t<=.15:
			step_progress=1.0
		else:
			var u:=clampf((t-.15)/(.22-.15),0.0,1.0)
			step_progress=1.0-u*u*(3.0-2.0*u)
			step_lift=6.0*sin(PI*u)
		front_toe+=Vector2(34.0*step_progress,-step_lift)
	var heel_angle:=clampf(heel*.016,0.0,.11)
	_apply_pose(waist,lean,weapon,theta,wing,head_turn,turn,rear_toe,front_toe,heel_angle,0.0)

# Movement-driven continuous foot trajectory: exact ground-relative toe
# stationarity during the stance phase, then a smooth lifted swing. Input
# velocity is presentation-only, with the current 84px/s base move speed.
func _foot(phase_value:float, center_x:float,baseline:float,stride:float)->Dictionary:
	var step:=fposmod(phase_value,1.0)
	var half:=stride*.5
	if step<STANCE_FRACTION:
		var u:=step/STANCE_FRACTION
		return {"toe":Vector2(center_x+half-stride*u,baseline),"angle":lerpf(-.10,.12,u),"planted":true}
	var u:float=(step-STANCE_FRACTION)/(1.0-STANCE_FRACTION)
	var ease:=u*u*(3.0-2.0*u)
	return {"toe":Vector2(center_x-half+stride*ease,baseline-32.0*pow(sin(PI*u),1.25)),"angle":lerpf(.12,-.10,ease)+.16*sin(TAU*u),"planted":false}

func locomotion_pose(run_clock:float,speed:float,weight:float,idle_clock:float)->void:
	if rig==null:return
	bone_lines.clear()
	var blend:=clampf(weight,0.0,1.0)
	var cycle:=run_clock/RUN_CYCLE
	var stride:=maxf(speed,0.0)/ARENA_SCALE*RUN_CYCLE*STANCE_FRACTION
	var rear:=_foot(cycle+.5,275.0,_end("foot_back").y,stride)
	var front:=_foot(cycle,290.0,_end("foot_front").y,stride)
	var bob:=sin(TAU*cycle*2.0)
	var chest:=Vector2(7.5,10.0-4.0*bob)*blend + Vector2(0,sin(idle_clock*3.2)*.65)*(1.0-blend)
	var lean:=.16*blend+.028*sin(TAU*cycle)*blend
	var wing:float=(.06+.10*sin(TAU*cycle+.9))*blend
	var weapon:=REST_WEAPON+Vector2(10.0,-16.0+5.0*sin(TAU*cycle))*blend
	var angle:=(-.11+.11*sin(TAU*cycle))*blend
	var rear_toe:=_end("foot_back").lerp(rear.toe,blend)
	var front_toe:=_end("foot_front").lerp(front.toe,blend)
	var rear_angle:float=float(rear.angle)*blend
	var front_angle:float=float(front.angle)*blend
	rear_planted=bool(rear.planted) and blend>.999
	front_planted=bool(front.planted) and blend>.999
	rear_toe_world=rear_toe+Vector2(run_clock*speed/ARENA_SCALE,0)
	front_toe_world=front_toe+Vector2(run_clock*speed/ARENA_SCALE,0)
	phase="RUN / PLANT & SWING" if blend>.95 else "START / BRAKE TRANSITION" if blend>.01 else "READY / BREATH"
	_apply_pose(chest,lean,weapon,angle,wing,-.055*blend,0.0,rear_toe,front_toe,rear_angle,front_angle)

func _apply_pose(waist:Vector2,lean:float,weapon:Vector2,theta:float,wing:float,head_turn:float,turn:float,rear_toe:Vector2,front_toe:Vector2,heel_angle:float,front_angle:float)->void:
	var rear_ankle:=_p("foot_back")
	var rear_end:=rear_toe+(rear_ankle-_end("foot_back")).rotated(heel_angle)
	var front_end:=front_toe+(_p("foot_front")-_end("foot_front")).rotated(front_angle)
	var center:=REST_WAIST+waist
	var hip_origins: Array = [rear_end-(_p("leg_back_upper")-REST_WAIST).rotated(lean),front_end-(_p("leg_front_upper")-REST_WAIST).rotated(lean)]
	var hip_radii: Array = [_chain_length("leg_back_upper","leg_back_lower")-.03,_chain_length("leg_front_upper","leg_front_lower")-.03]
	for iteration in range(16):
		for i in range(2):
			var d: Vector2=center-hip_origins[i]
			if d.length()>hip_radii[i]:
				center=hip_origins[i]+d.normalized()*hip_radii[i]
	body.position=center
	body.rotation=lean
	# Only the torso switches to the exact approved turned anatomy at an
	# edge-on transition. Independent limbs and weapon remain continuous.
	var use_turn:=turn>=.55
	base_torso_sprite.visible=not use_turn
	turn_sprite.visible=use_turn
	var narrow:=1.0-.22*pow(sin(PI*clampf(turn,0.0,1.0)),2.0)
	base_torso_sprite.scale.x=narrow
	base_torso_sprite.position.x=float(meta.torso.offset[0])*narrow
	turn_sprite.scale.x=1.03*narrow
	turn_sprite.position.x=float(meta.torso_turn.offset[0])*turn_sprite.scale.x
	_set_body_part("wing_back",-wing-turn*.10)
	_set_body_part("wing_front",wing*.63+turn*.11)
	_set_body_part("coat_back",wing*.35-lean*.25)
	_set_body_part("coat_front",-wing*.24)
	# Torso roll folds the forward wing and opens the rear silhouette.
	# A flexible tip follows the body through wind-up, acceleration and recovery.
	_flex("wing_back", -wing*1.25+turn*.22, turn*.18)
	_flex("wing_front", wing*1.4-turn*.38, turn*.36)
	_flex("coat_back", wing*.95+lean*.9, turn*.12)
	_set_body_part("head",head_turn)
	joints.head.position.y+=turn*9.0
	joints.head.position.x+=turn*3.0
	# Move the shoulder pivots with the approved alternate back anatomy,
	# not merely the torso surface texture. IK keeps grip attached.
	var near_shoulder:=_body_point(_p("arm_near_upper").lerp(Vector2(259,143),turn))
	var far_shoulder:=_body_point(_p("arm_far_upper").lerp(Vector2(305,153),turn))
	theta=_clamp_weapon_angle(theta,near_shoulder,far_shoulder)
	weapon=_constrain_weapon(weapon,theta,near_shoulder,far_shoulder)
	var weapon_joint: Node2D=joints.weapon
	weapon_joint.position=weapon
	weapon_joint.rotation=theta
	_solve("arm_near_upper","arm_near_lower","hand_near",near_shoulder,weapon+NEAR_GRIP.rotated(theta),theta,false)
	_solve("arm_far_upper","arm_far_lower","hand_far",far_shoulder,weapon+FAR_GRIP.rotated(theta),theta,false)
	# Front planted foot stays on baseline. Back heel pivots during the stroke
	# around a stationary toe, rather than sliding the entire character.
	_solve("leg_back_upper","leg_back_lower","foot_back",_body_point(_p("leg_back_upper")),rear_end,heel_angle,true)
	_solve("leg_front_upper","leg_front_lower","foot_front",_body_point(_p("leg_front_upper")),front_end,front_angle,true)
	# Actual source shoulder and knee guards cover rotating segment seams.
	var shoulder:Node2D=joints.shoulder_near
	shoulder.position=near_shoulder
	shoulder.rotation=joints.arm_near_upper.rotation*.48
	var kn:Node2D=joints.knee_front
	kn.position=rig.to_local(joints.leg_front_lower.global_position)
	kn.rotation=joints.leg_front_upper.rotation+joints.leg_front_lower.rotation*.5
	var kb:Node2D=joints.knee_back
	kb.position=rig.to_local(joints.leg_back_lower.global_position)
	kb.rotation=joints.leg_back_upper.rotation+joints.leg_back_lower.rotation*.5
	if debug_bones:
		queue_redraw()

func _draw() -> void:
	if debug_bones:
		for line in bone_lines:
			draw_polyline(line,Color(0.4,1.0,0.7,0.9),2.0,true)
			for v in line:
				draw_circle(v,3.0,Color(0.99,0.8,0.25))

# Position in the same 70px local visual pivot as the original atlas.
func configure_for_battle() -> void:
	var factor := 70.0 / ART_HEIGHT
	scale = Vector2.ONE * factor
	position = Vector2(0.0,35.0) - Vector2(280.0,430.0) * factor
