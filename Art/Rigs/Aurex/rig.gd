extends Node2D
# Original atlas polygon rig (first 443px cell); no replacement artwork.
const DATA = {
  "origin": [
    265,
    432
  ],
  "height": 414,
  "parts": {
    "near_arm_lower": {
      "pivot": [
        181,
        185
      ],
      "parent": "near_arm_upper",
      "polygon": [
        [
          173,
          175
        ],
        [
          194,
          176
        ],
        [
          200,
          190
        ],
        [
          194,
          212
        ],
        [
          180,
          231
        ],
        [
          174,
          244
        ],
        [
          166,
          268
        ],
        [
          153,
          281
        ],
        [
          144,
          270
        ],
        [
          145,
          249
        ],
        [
          142,
          234
        ],
        [
          155,
          211
        ],
        [
          165,
          192
        ]
      ]
    },
    "near_arm_upper": {
      "pivot": [
        224,
        128
      ],
      "parent": "body",
      "polygon": [
        [
          217,
          99
        ],
        [
          244,
          102
        ],
        [
          253,
          118
        ],
        [
          251,
          136
        ],
        [
          230,
          157
        ],
        [
          203,
          188
        ],
        [
          180,
          197
        ],
        [
          166,
          182
        ],
        [
          168,
          161
        ],
        [
          195,
          132
        ],
        [
          205,
          111
        ]
      ]
    },
    "far_arm": {
      "pivot": [
        281,
        148
      ],
      "parent": "body",
      "polygon": [
        [
          271,
          131
        ],
        [
          291,
          139
        ],
        [
          298,
          167
        ],
        [
          315,
          190
        ],
        [
          330,
          206
        ],
        [
          346,
          222
        ],
        [
          354,
          240
        ],
        [
          348,
          254
        ],
        [
          331,
          251
        ],
        [
          320,
          234
        ],
        [
          312,
          220
        ],
        [
          290,
          198
        ],
        [
          278,
          177
        ]
      ]
    },
    "coat": {
      "pivot": [
        286,
        218
      ],
      "parent": "body",
      "polygon": [
        [
          267,
          183
        ],
        [
          292,
          195
        ],
        [
          308,
          219
        ],
        [
          321,
          261
        ],
        [
          340,
          349
        ],
        [
          326,
          355
        ],
        [
          302,
          324
        ],
        [
          276,
          287
        ],
        [
          258,
          303
        ],
        [
          241,
          356
        ],
        [
          222,
          341
        ],
        [
          216,
          299
        ],
        [
          204,
          310
        ],
        [
          177,
          340
        ],
        [
          159,
          328
        ],
        [
          153,
          301
        ],
        [
          179,
          283
        ],
        [
          184,
          241
        ],
        [
          214,
          215
        ],
        [
          242,
          196
        ]
      ]
    },
    "near_lower": {
      "pivot": [
        305,
        334
      ],
      "parent": "near_upper",
      "polygon": [
        [
          289,
          312
        ],
        [
          315,
          313
        ],
        [
          331,
          342
        ],
        [
          345,
          383
        ],
        [
          360,
          402
        ],
        [
          394,
          411
        ],
        [
          397,
          421
        ],
        [
          374,
          436
        ],
        [
          333,
          438
        ],
        [
          308,
          422
        ],
        [
          306,
          396
        ],
        [
          297,
          367
        ],
        [
          285,
          348
        ]
      ]
    },
    "near_upper": {
      "pivot": [
        265,
        245
      ],
      "parent": "body",
      "polygon": [
        [
          247,
          222
        ],
        [
          281,
          218
        ],
        [
          306,
          240
        ],
        [
          318,
          280
        ],
        [
          321,
          318
        ],
        [
          312,
          343
        ],
        [
          294,
          350
        ],
        [
          278,
          326
        ],
        [
          262,
          289
        ],
        [
          245,
          264
        ]
      ]
    },
    "far_lower": {
      "pivot": [
        175,
        338
      ],
      "parent": "far_upper",
      "polygon": [
        [
          164,
          315
        ],
        [
          193,
          323
        ],
        [
          190,
          354
        ],
        [
          175,
          379
        ],
        [
          164,
          400
        ],
        [
          174,
          418
        ],
        [
          198,
          428
        ],
        [
          197,
          437
        ],
        [
          175,
          439
        ],
        [
          149,
          429
        ],
        [
          132,
          408
        ],
        [
          131,
          389
        ],
        [
          141,
          365
        ],
        [
          153,
          345
        ]
      ]
    },
    "far_upper": {
      "pivot": [
        215,
        244
      ],
      "parent": "body",
      "polygon": [
        [
          191,
          227
        ],
        [
          229,
          228
        ],
        [
          242,
          253
        ],
        [
          227,
          293
        ],
        [
          208,
          330
        ],
        [
          184,
          349
        ],
        [
          161,
          338
        ],
        [
          164,
          313
        ],
        [
          183,
          280
        ],
        [
          190,
          251
        ]
      ]
    },
    "body": {
      "pivot": [
        247,
        230
      ],
      "parent": "root",
      "polygon": [
        [
          89,
          18
        ],
        [
          146,
          42
        ],
        [
          178,
          68
        ],
        [
          203,
          78
        ],
        [
          212,
          59
        ],
        [
          218,
          38
        ],
        [
          239,
          14
        ],
        [
          268,
          23
        ],
        [
          290,
          44
        ],
        [
          310,
          35
        ],
        [
          322,
          51
        ],
        [
          307,
          69
        ],
        [
          300,
          94
        ],
        [
          288,
          110
        ],
        [
          293,
          132
        ],
        [
          280,
          149
        ],
        [
          278,
          179
        ],
        [
          293,
          205
        ],
        [
          290,
          228
        ],
        [
          278,
          250
        ],
        [
          251,
          276
        ],
        [
          228,
          255
        ],
        [
          204,
          251
        ],
        [
          192,
          230
        ],
        [
          165,
          219
        ],
        [
          141,
          239
        ],
        [
          110,
          261
        ],
        [
          24,
          256
        ],
        [
          22,
          241
        ],
        [
          68,
          211
        ],
        [
          111,
          184
        ],
        [
          90,
          164
        ],
        [
          88,
          145
        ],
        [
          92,
          126
        ],
        [
          109,
          111
        ],
        [
          89,
          94
        ],
        [
          87,
          84
        ],
        [
          115,
          85
        ],
        [
          99,
          52
        ]
      ]
    },
    "lower_wing": {
      "pivot": [
        169,
        216
      ],
      "parent": "body",
      "polygon": [
        [
          148,
          216
        ],
        [
          150,
          224
        ],
        [
          141,
          240
        ],
        [
          139,
          268
        ],
        [
          127,
          287
        ],
        [
          97,
          306
        ],
        [
          44,
          324
        ],
        [
          51,
          303
        ],
        [
          74,
          280
        ],
        [
          111,
          250
        ],
        [
          140,
          228
        ]
      ]
    },
    "inner_wing": {
      "pivot": [
        201,
        225
      ],
      "parent": "body",
      "polygon": [
        [
          184,
          214
        ],
        [
          204,
          224
        ],
        [
          208,
          243
        ],
        [
          190,
          273
        ],
        [
          177,
          286
        ],
        [
          144,
          321
        ],
        [
          119,
          335
        ],
        [
          126,
          311
        ],
        [
          149,
          288
        ],
        [
          174,
          282
        ],
        [
          177,
          239
        ]
      ]
    }
  }
}
const HERO = "Aurex"
const TEX = preload("res://Art/Animations/Vesper/Aurex.png")
const FOOT_ENDS = {"near": [393,420], "far": [187,429]}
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
	var poly:=Polygon2D.new()
	poly.name="AtlasCutout"
	poly.texture=TEX
	var points:=PackedVector2Array()
	var uv:=PackedVector2Array()
	for point in part.polygon:
		var source:=_v(point)
		points.append(source-pivot)
		uv.append(source)
	poly.polygon=points
	poly.uv=uv
	node.add_child(poly)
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
func pose(t:float,idle_clock:float,active:bool)->void:
	if joints.is_empty():return
	_reset()
	var body:Node2D=joints.body
	if not active:
		body.position.y+=sin(idle_clock*3.)*.6
		_angle("lower_wing",sin(idle_clock*3.)*.012)
		_angle("inner_wing",-sin(idle_clock*3.)*.016)
		_legs(Vector2.ZERO,Vector2.ZERO)
		return
	# A needle marksman: brace rear foot, bring green needle gauntlet from
	# low carry to a forward punch/shot, recover after real launch.
	var anticipation:=sin(clampf(t/RELEASE,0.,1.)*PI)
	var fire:=smoothstep(0.,RELEASE,t)*(1.-smoothstep(.10,LENGTH,t))
	body.position+=Vector2(-5.*anticipation+14.*fire,9.*fire)
	body.rotation=-.05*anticipation+.055*fire
	_angle("near_arm_upper", .13*anticipation-1.80*fire)
	_angle("near_arm_lower", .10*anticipation-.45*fire)
	_angle("far_arm", .15*anticipation+.18*fire)
	_angle("coat", -.05*fire)
	_angle("lower_wing",.035*anticipation-.04*fire)
	_angle("inner_wing",-.025*anticipation+.045*fire)
	var lead:=Vector2(18.*fire,0.)
	_fit_body_to_feet(lead,Vector2.ZERO)
	_legs(lead,Vector2.ZERO)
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
	body.position+=Vector2(4.*blend,10.*blend+3.*blend*(1.-absf(wave)))
	body.rotation=.035*blend
	_angle("near_arm_upper", .07*wave*blend)
	_angle("near_arm_lower", .025*wave*blend)
	_angle("far_arm", -.07*wave*blend)
	_angle("coat", -.04*wave*blend)
	_angle("lower_wing",.025*wave*blend)
	_angle("inner_wing",-.028*wave*blend)
	var near_shift:=_step(cycle,stride)*blend
	var far_shift:=_step(cycle+.5,stride)*blend
	_fit_body_to_feet(near_shift,far_shift)
	_legs(near_shift,far_shift)
