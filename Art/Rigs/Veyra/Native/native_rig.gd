extends "res://Art/Rigs/Veyra/rig.gd"
## Editor-authored Bone2D scene and AnimationTree. The old driver is still
## default; this proof is opt-in. Foot targets/IK stay exact procedural math.
var native_tree: AnimationTree
var native_player: AnimationPlayer
var native_clip: AnimationNodeAnimation
var native_enabled:=false
var last_clip: StringName=&""

func _ready()->void:
	origin=_v(DATA.origin)
	arena_scale=70.0/float(DATA.height)
	var keys:Array=DATA.parts.keys()
	for i in range(keys.size()):
		var k:String=keys[i]
		depths[k]=keys.size()-i
		joints[k]=get_node(_bone_path(k))
	native_tree=$AnimationTree
	native_player=$AnimationPlayer
	# Each unit owns its mutable graph node, not a shared clip selector.
	native_tree.tree_root=native_tree.tree_root.duplicate(true)
	var blend:AnimationNodeBlendTree=native_tree.tree_root
	native_clip=blend.get_node(&"Clip")
	native_tree.active=true
	configure_for_battle()
	native_enabled=true
	pose(0.,0.,false)

func is_native_veyra_ready()->bool:
	return native_enabled

func _bone_path(k:String)->String:
	var p:String=DATA.parts[k].parent
	return "Skeleton2D/"+k if p=="root" else _bone_path(p)+"/"+k

func _seek_clip(clip:StringName,t:float)->void:
	if last_clip!=clip:
		native_clip.animation=clip
		last_clip=clip
	native_tree.set("parameters/Seek/seek_request",t)
	native_tree.advance(0.0)

func pose(t:float,idle_clock:float,active:bool)->void:
	if not native_enabled:return
	_reset()
	if active:
		_seek_clip(&"Attack",clampf(t,0.,LENGTH))
		var lead:=Vector2(25.*smoothstep(0.,RELEASE,t)*(1.-smoothstep(.12,LENGTH,t)),0)
		_fit_body_to_feet(lead,Vector2.ZERO)
		_legs(lead,Vector2.ZERO)
	else:
		_seek_clip(&"Idle",fposmod(idle_clock,1.9634954))
		_legs(Vector2.ZERO,Vector2.ZERO)

# Existing damage event, no new state or timer. Original atlas death stays.
func reaction_pose(elapsed:float)->void:
	_reset()
	_seek_clip(&"Hit",clampf(elapsed,0.,.16))
	_fit_body_to_feet(Vector2.ZERO,Vector2.ZERO)
	_legs(Vector2.ZERO,Vector2.ZERO)

# A shield event occurs during idle or walk. Sample editable block curve
# additively so the planted gait and existing attack release stay untouched.
func apply_block(elapsed:float)->void:
	var animation:Animation=native_player.get_animation(&"Block")
	var track:=animation.find_track(NodePath(_bone_path("shield")+":rotation"),Animation.TYPE_VALUE)
	if track>=0:
		joints.shield.rotation+=float(animation.value_track_interpolate(track,clampf(elapsed,0.,.28)))
