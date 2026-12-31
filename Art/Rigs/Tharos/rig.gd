extends Node2D
# Review-only original atlas cutout, per-character authored joints.
const DATA = {
  "origin": [
    252,
    418
  ],
  "height": 402,
  "parts": {
    "near_hook": {
      "pivot": [
        168,
        250
      ],
      "offset": [
        -85,
        -23
      ],
      "parent": "near_arm"
    },
    "far_hook": {
      "pivot": [
        300,
        236
      ],
      "offset": [
        -14,
        -26
      ],
      "parent": "far_arm"
    },
    "near_arm": {
      "pivot": [
        189,
        145
      ],
      "offset": [
        -44,
        -23
      ],
      "parent": "body"
    },
    "far_arm": {
      "pivot": [
        269,
        154
      ],
      "offset": [
        -7,
        -18
      ],
      "parent": "body"
    },
    "head": {
      "pivot": [
        252,
        118
      ],
      "offset": [
        -54,
        -100
      ],
      "parent": "body"
    },
    "near_lower": {
      "pivot": [
        246,
        329
      ],
      "offset": [
        -31,
        -23
      ],
      "parent": "near_upper"
    },
    "near_upper": {
      "pivot": [
        242,
        235
      ],
      "offset": [
        -32,
        -29
      ],
      "parent": "body"
    },
    "far_lower": {
      "pivot": [
        203,
        327
      ],
      "offset": [
        -29,
        -19
      ],
      "parent": "far_upper"
    },
    "far_upper": {
      "pivot": [
        222,
        227
      ],
      "offset": [
        -53,
        -19
      ],
      "parent": "body"
    },
    "wing_upper": {
      "pivot": [
        174,
        136
      ],
      "offset": [
        -94,
        -67
      ],
      "parent": "body"
    },
    "wing_lower": {
      "pivot": [
        174,
        162
      ],
      "offset": [
        -107,
        -8
      ],
      "parent": "body"
    },
    "body": {
      "pivot": [
        245,
        215
      ],
      "offset": [
        -178,
        -191
      ],
      "parent": "root"
    }
  }
}
const HERO = "Tharos"
const FOOT_ENDS = {"near": [247, 410], "far": [193, 389]}
const RELEASE = 0.07
const LENGTH = 0.22
var joints: Dictionary = {}
var depths: Dictionary = {}
var origin: Vector2
var arena_scale: float
var max_reach_error := 0.0
func _v(a: Array) -> Vector2:
	return Vector2(float(a[0]),float(a[1]))
func _ready() -> void:
	origin = _v(DATA.origin)
	arena_scale = 70.0 / float(DATA.height)
	var keys: Array = DATA.parts.keys()
	for i in range(keys.size()):
		depths[keys[i]] = keys.size() - i
	for key in keys:
		_joint(str(key))
	configure_for_battle()
	pose(0.0, 0.0, false)
func configure_for_battle() -> void:
	scale=Vector2.ONE*arena_scale
	position.y=35.0
func _joint(key: String) -> Node2D:
	if joints.has(key): return joints[key]
	var part: Dictionary = DATA.parts[key]
	var parent: Node2D = self if part.parent=="root" else _joint(str(part.parent))
	var pivot: Vector2 = _v(part.pivot)
	var base: Vector2 = origin if parent==self else _v(DATA.parts[part.parent].pivot)
	var node:=Node2D.new()
	node.name=key
	parent.add_child(node)
	node.position=pivot-base
	node.z_index=int(depths[key]) - (0 if parent==self else int(depths[part.parent]))
	var sprite:=Sprite2D.new()
	sprite.texture=load("res://Art/Rigs/"+HERO+"/"+key+".png")
	sprite.centered=false
	sprite.position=_v(part.offset)
	if key=="body":
		var mask:=ShaderMaterial.new()
		mask.shader=preload("res://Art/Rigs/Tharos/body_clip.gdshader")
		sprite.material=mask
	node.add_child(sprite)
	joints[key]=node
	return node
func _angle(key: String, a: float) -> void:
	if joints.has(key):
		joints[key].rotation=a
func _reset() -> void:
	for key in joints:
		joints[key].rotation=0.0
	joints.body.position=_v(DATA.parts.body.pivot)-origin
func _leg(side: String, target: Vector2) -> void:
	var upper_key:=side+"_upper"
	var lower_key:=side+"_lower"
	var upper: Node2D=joints[upper_key]
	var lower: Node2D=joints[lower_key]
	var bend_vec:=_v(DATA.parts[lower_key].pivot)-_v(DATA.parts[upper_key].pivot)
	var end_vec:=_v(FOOT_ENDS[side])-_v(DATA.parts[lower_key].pivot)
	var total:=target - upper.position
	var a:=bend_vec.length()
	var b:=end_vec.length()
	var distance:=total.length()
	var r:=clampf(distance,absf(a-b)+0.001,a+b-0.001)
	max_reach_error=maxf(max_reach_error,absf(distance-r))
	var direction:=total.normalized()
	var cos_a:=clampf((a*a+r*r-b*b)/(2.0*a*r),-1.,1.)
	var side_sign:=signf((bend_vec+end_vec).cross(bend_vec))
	var knee:=direction.rotated(acos(cos_a)*side_sign)*a
	upper.rotation=knee.angle()-bend_vec.angle()
	var second:=direction*r-knee
	lower.rotation=second.angle()-end_vec.angle()-upper.rotation
func _target(side: String, shift: Vector2) -> Vector2:
	var at:=_v(FOOT_ENDS[side])-origin+shift
	return (joints.body as Node2D).transform.affine_inverse()*at
func _legs(a: Vector2,b: Vector2) -> void:
	_leg("near",_target("near",a))
	_leg("far",_target("far",b))
func pose(t: float,idle_clock: float,active: bool) -> void:
	if joints.is_empty(): return
	_reset()
	var breath:=sin(idle_clock*3.2)
	var body:Node2D=joints.body
	if not active:
		body.position.y+=breath*0.6
		_angle("wing_upper",breath*0.018)
		_angle("wing_lower",-breath*0.022)
		_angle("head",breath*0.009)
		_legs(Vector2.ZERO,Vector2.ZERO)
		return
	var anticipation:=sin(clampf(t/RELEASE,0.,1.)*PI)
	var hit:=smoothstep(0.,RELEASE,t)*(1.-smoothstep(0.10,LENGTH,t))
	var follow:=sin(clampf((t-RELEASE)/(LENGTH-RELEASE),0.,1.)*PI)
	# Twin-hook slash: retract both arms in anticipation, then sweep
	# the near hook and follow through with the far hook at real release.
	body.position += Vector2(-7.0*anticipation+20.0*hit, 12.0*hit)
	body.rotation = -0.08*anticipation+0.08*hit
	_angle("near_arm", 0.23*anticipation-0.64*hit)
	_angle("near_hook", 0.10*anticipation-0.24*hit)
	_angle("far_arm", -0.15*anticipation-0.28*hit-0.22*follow)
	_angle("far_hook", -0.08*anticipation+0.21*hit)
	_angle("wing_upper", -0.04*anticipation+0.09*follow)
	_angle("wing_lower", 0.085*anticipation-0.08*follow)
	_angle("head", -body.rotation*0.7)
	var lead_step:=Vector2(22.0*hit,0)
	_fit_body_to_feet(lead_step,Vector2.ZERO)
	_legs(lead_step,Vector2.ZERO)
func _fit_body_to_feet(near_shift:Vector2,far_shift:Vector2)->void:
	var body:Node2D=joints.body
	for iteration in range(12):
		var adjusted:=false
		for pair in [["near",near_shift],["far",far_shift]]:
			var side:String=pair[0]
			var shift:Vector2=pair[1]
			var upper:Node2D=joints[side+"_upper"]
			var lower:Node2D=joints[side+"_lower"]
			var endpoint:=_v(FOOT_ENDS[side])
			var hip_local:=upper.position.rotated(body.rotation)
			var target:=endpoint-origin+shift
			var max_leg:=lower.position.length()+(endpoint-_v(DATA.parts[side+"_lower"].pivot)).length()-0.01
			var center:=target-hip_local
			var distance:=body.position.distance_to(center)
			if distance>max_leg:
				body.position=center+(body.position-center).normalized()*max_leg
				adjusted=true
		if not adjusted:
			break

func _step(phase:float,stride:float)->Vector2:
	var p:=fposmod(phase,1.0)
	if p<0.5: return Vector2(lerpf(stride/2.,-stride/2.,p*2.),0.)
	var u:float=(p-.5)*2.
	return Vector2(lerpf(-stride/2.,stride/2.,smoothstep(0.,1.,u)),-10.*sin(u*PI))
func locomotion_pose(run_clock:float,speed:float,weight:float,idle_clock:float)->void:
	if joints.is_empty():return
	_reset()
	var blend:=clampf(weight,0.,1.)
	var effective_scale:=maxf(absf(global_scale.x),.001)
	var cycle_seconds:=minf(.40,70.*effective_scale*2./maxf(speed,.001))
	var cycle:=run_clock/cycle_seconds
	var stride:=speed/effective_scale*cycle_seconds*.5
	var wave:=sin(cycle*TAU)
	var body:Node2D=joints.body
	body.position+=Vector2(5.*blend,10.*blend+4.*blend*(1.-absf(wave)))
	body.rotation=.045*blend
	_angle("head",-body.rotation)
	_angle("wing_upper",.045*blend*wave)
	_angle("wing_lower",-.06*blend*wave)
	_angle("near_arm", .075*wave*blend)
	_angle("far_arm", -.075*wave*blend)
	var near_shift:=_step(cycle,stride)*blend
	var far_shift:=_step(cycle+.5,stride)*blend
	_fit_body_to_feet(near_shift,far_shift)
	_legs(near_shift,far_shift)
