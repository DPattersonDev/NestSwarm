extends Node

const MotionProfile = preload("res://scripts/combat_motion.gd")

# Exact approved Mavros motion sheet + timeline (reference JSON beside the PNG).
# Load only for Mavros; keep the old atlas for his unchanged walk animation.
const MAVROS_ATTACK_TEXTURE := "res://Art/Animations/Lepidra/MavrosAttack/Mavros_polished_motion.png"
const MAVROS_ATTACK_TIMES := [0.0, 0.007333333333333332, 0.014666666666666665, 0.022, 0.03, 0.038, 0.046, 0.054, 0.062, 0.07, 0.086, 0.09466666666666666, 0.10333333333333333, 0.112, 0.12333333333333334, 0.13466666666666666, 0.146, 0.15733333333333333, 0.16866666666666666, 0.18, 0.189, 0.19799999999999998, 0.207]
const MAVROS_ART_HEIGHT := 390.0
const MAVROS_CELL_HEIGHT := 460.0
const MAVROS_FOOT_BASELINE := 430.0
const MAVROS_RELEASE_FRAME := 9


# Each prepared character can reuse these whole-sprite animations.
# Layered art or sprite frames can replace the clips later.
@onready var character = get_parent()
@onready var player: AnimationPlayer = character.get_node("AnimationPlayer")
@onready var pivot: Node2D = character.get_node("VisualPivot")
@onready var sprite: Sprite2D = pivot.get_node("BattleSprite")

# Cache the visible figure height instead of using the whole sprite-cell height.
# Generated animation atlases may have generous transparent margins.
static var visible_height_cache: Dictionary = {}
var articulated_rig: Node2D
var rig_clock := 0.0
var rig_run_clock := 0.0
var rig_weight := 0.0
var rig_released := false
var rig_release_pending := false
var frame_sprite: Sprite2D
var mavros_attack_sprite: Sprite2D
var mavros_release_confirmed: bool = false
var mavros_release_render_pending: bool = false
var pose_time: float = 0.0
var current_pose: StringName = &"idle"

var enabled: bool = false
var action: StringName = &""
var facing: float = 1.0
var arena_scale: float = 1.0
var presentation_turn := 0.0

# Per-character animation signature. Deterministic so clients preview the
# same cadence without affecting movement, targeting, or attack timings.
var stride_frequency: float = 8.0
var stride_height: float = 2.0
var body_sway: float = 0.025
var motion_clock: float = 0.0
var motion_weight: float = 0.0
var forward_lean: float = 0.025
var walk_rhythm: String = "march"
var attack_recoil: float = 2.0
var walk_clock: float = 0.0
var active_brace: float = 0.0
var atlas_scale: Vector2 = Vector2.ONE
var formation_brace_shown: bool = false

func setup() -> void:
	arena_scale = 0.8 if character.hex_battlefield() != null else 1.0
	if character.get_parent().get_meta("horizontal_arena", false):
		presentation_turn = PI * 0.5
		facing = 1.0 if character.team_id == 1 else -1.0
		pivot.rotation = -presentation_turn
	pivot.scale = Vector2(facing, 1.0) * arena_scale
	_setup_motion_signature()

	enabled = (
		character.character_data != null
		and character.character_data.sprite_animations_enabled
		and sprite.texture != null
	)
	if enabled:
		var atlas_path: String = _find_animation_atlas()
		if atlas_path != "":
			frame_sprite = Sprite2D.new()
			frame_sprite.texture = load(atlas_path)
			frame_sprite.hframes = 4
			frame_sprite.vframes = 2
			var visible_height: float = _measure_walk_figure_height(atlas_path, frame_sprite.texture)
			var factor: float = 70.0 / visible_height
			atlas_scale = Vector2(factor, factor)
			frame_sprite.scale = atlas_scale
			frame_sprite.visible = false
			pivot.add_child(frame_sprite)
		if character.character_data.character_name == "Mavros":
			_setup_mavros_attack()
		_setup_articulated_rig()
		player.animation_finished.connect(_on_animation_finished)
		play_pose(&"idle")

# Use the same visible 70px figure height and foot baseline as the approved
# mini preview, relative to the existing centered portrait/walk pivot.
func _setup_mavros_attack() -> void:
	var texture: Texture2D = load(MAVROS_ATTACK_TEXTURE)
	if texture == null:
		push_warning("Mavros approved attack unavailable; retaining original atlas")
		return
	mavros_attack_sprite = Sprite2D.new()
	mavros_attack_sprite.name = "MavrosApprovedAttack"
	mavros_attack_sprite.texture = texture
	mavros_attack_sprite.hframes = 6
	mavros_attack_sprite.vframes = 4
	var factor := 70.0 / MAVROS_ART_HEIGHT
	mavros_attack_sprite.scale = Vector2.ONE * factor
	mavros_attack_sprite.position.y = 35.0 - (MAVROS_FOOT_BASELINE - MAVROS_CELL_HEIGHT * 0.5) * factor
	mavros_attack_sprite.visible = false
	pivot.add_child(mavros_attack_sprite)

# A character-specific visual driver, independent of gameplay. Only complete
# rigs with this API replace the portrait/atlas. Hit/death keep existing clips.
func _setup_articulated_rig() -> void:
	var path := "res://Art/Rigs/%s/rig.gd" % character.character_data.character_name
	if not ResourceLoader.exists(path):
		return
	var script: Script = load(path)
	if script == null or not script.can_instantiate():
		return
	var candidate: Node2D
	# Veyra editor-skeleton proof: explicit opt-in only, original driver fallback.
	if character.character_data.character_name == "Veyra" and OS.get_cmdline_user_args().has("--veyra-native-skeleton"):
		var native_scene: PackedScene = load("res://Art/Rigs/Veyra/Native/native_veyra.tscn")
		if native_scene != null:
			candidate = native_scene.instantiate()
	if candidate != null and (not candidate.has_method("pose") or not candidate.has_method("locomotion_pose")):
		candidate.free()
		candidate = null
	if candidate == null:
		candidate = script.new()
	if not candidate.has_method("pose") or not candidate.has_method("locomotion_pose"):
		candidate.free()
		return
	candidate.name = "ArticulatedRig"
	pivot.add_child(candidate)
	if candidate.has_method("is_native_veyra_ready") and not candidate.is_native_veyra_ready():
		candidate.free()
		candidate = script.new()
		candidate.name = "ArticulatedRig"
		pivot.add_child(candidate)
	if candidate.has_method("configure_for_battle"):
		candidate.configure_for_battle()
	articulated_rig = candidate

func _uses_articulated_rig() -> bool:
	return is_instance_valid(articulated_rig) and (current_pose in [&"idle", &"walk", &"attack"] or (current_pose == &"hit" and articulated_rig.has_method("reaction_pose")))

func _update_articulated_rig(delta: float) -> void:
	if not is_instance_valid(articulated_rig):
		return
	articulated_rig.visible = _uses_articulated_rig()
	if not articulated_rig.visible:
		return
	if is_instance_valid(frame_sprite):
		frame_sprite.visible = false
	if is_instance_valid(mavros_attack_sprite):
		mavros_attack_sprite.visible = false
	sprite.visible = false
	if current_pose == &"hit" and articulated_rig.has_method("reaction_pose"):
		articulated_rig.reaction_pose(pose_time)
	elif current_pose == &"attack":
		var elapsed := minf(pose_time,0.069) if not rig_released else pose_time
		if rig_release_pending:
			elapsed = 0.07
			rig_release_pending = false
		articulated_rig.pose(elapsed,rig_clock,true)
		rig_weight = 0.0
	else:
		var walking: bool = current_pose == &"walk" and character.velocity.length_squared() > 1.0
		rig_weight = move_toward(rig_weight,1.0 if walking else 0.0,delta*9.0)
		if walking or rig_weight > 0.0:
			rig_run_clock += delta
			articulated_rig.locomotion_pose(rig_run_clock,character.velocity.length(),rig_weight,rig_clock)
		else:
			articulated_rig.pose(0.0,rig_clock,false)
		if active_brace > 0.0 and articulated_rig.has_method("apply_block"):
			articulated_rig.apply_block(0.28 - clampf(active_brace,0.0,0.28))

# Called by the actual existing attack release, not a second timer.
# Hold the authored release pose for at least the first rendered update, even
# if a slow frame skips some in-betweens. Never add damage or extend recovery.
func confirm_attack_release() -> void:
	if _uses_articulated_rig() and action == &"attack" and character.is_alive:
		rig_released = true
		rig_release_pending = true
	if not is_instance_valid(mavros_attack_sprite) or action != &"attack" or not character.is_alive:
		return
	mavros_release_confirmed = true
	mavros_release_render_pending = true
	mavros_attack_sprite.frame = MAVROS_RELEASE_FRAME

func _mavros_frame(elapsed: float) -> int:
	var result := 0
	for i in range(MAVROS_ATTACK_TIMES.size()):
		if elapsed + 0.000001 >= float(MAVROS_ATTACK_TIMES[i]):
			result = i
	if not mavros_release_confirmed:
		return mini(result, MAVROS_RELEASE_FRAME - 1)
	if mavros_release_render_pending:
		mavros_release_render_pending = false
		return MAVROS_RELEASE_FRAME
	return result

# Search the character's faction folder first, then support the original
# flat layout so older sprite sheets and new factions both keep working.
func _find_animation_atlas() -> String:
	if character.character_data == null:
		return ""
	var character_name: String = character.character_data.character_name
	var faction: String = character.character_data.faction
	var candidates: Array[String] = [
		"res://Art/Animations/%s/%s.png" % [faction, character_name],
		"res://Art/Animations/%s.png" % character_name
	]
	for path in candidates:
		if ResourceLoader.exists(path):
			return path
	return ""

# Read actual movement without changing targeting, damage, or attack timers.
func _process(_delta: float) -> void:
	pose_time += _delta
	rig_clock += _delta
	_update_frame_pose()
	_update_articulated_rig(_delta)
	if presentation_turn != 0.0:
		pivot.position.x = 0.0
	_update_body_motion(_delta)
	if presentation_turn != 0.0:
		# Project the bob/lean into screen-up while preserving visual action
		# angles, scale and the unchanged CharacterBody2D world transform.
		pivot.position = pivot.position.rotated(-presentation_turn)
		pivot.rotation -= presentation_turn

	if not enabled or not character.is_alive or action != &"":
		return
	face_target()
	if character.velocity.length_squared() > 1.0:
		play_pose(&"walk")
	else:
		play_pose(&"idle")

# This changes visual motion only. The CharacterBody2D position and
# collision shape remain authoritative for navigation and hit detection.
func _setup_motion_signature() -> void:
	if character.character_data == null:
		return
	var profile: Array = MotionProfile.profile(character.character_data.character_name)
	stride_frequency = float(profile[0])
	stride_height = float(profile[1])
	body_sway = float(profile[2])
	forward_lean = float(profile[3])
	walk_rhythm = str(profile[4])
	attack_recoil = float(profile[7])

func _update_body_motion(delta: float) -> void:
	if not enabled or not character.is_alive or action == &"death":
		pivot.position = Vector2.ZERO
		pivot.rotation = 0.0
		active_brace = 0.0
		return
	active_brace = maxf(0.0, active_brace - delta)
	if _uses_articulated_rig():
		pivot.position = Vector2.ZERO
		pivot.rotation = 0.0
		player.speed_scale = 1.0
		return
	if action != &"":
		motion_weight = 0.0
		pivot.position = Vector2.ZERO
		pivot.rotation = 0.0
		player.speed_scale = 1.0
		# Hand-authored local attack poses are independent of the shared
		# BattleSprite tracks. The existing atlas carries the weapon itself;
		# local follow-through never moves a unit or extends its attack window.
		if is_instance_valid(frame_sprite) and action == &"attack":
			var choreo: Vector4 = MotionProfile.attack_pose(character.character_data.character_name, pose_time)
			frame_sprite.position = Vector2(choreo.x, choreo.y)
			frame_sprite.rotation = choreo.z
			frame_sprite.scale = Vector2(atlas_scale.x * choreo.w, atlas_scale.y)
		return
	var walking: bool = character.velocity.length_squared() > 1.0
	var target_weight: float = 1.0 if walking else 0.0
	motion_weight = move_toward(motion_weight, target_weight, delta * 9.0)
	# Visual stride follows real velocity rather than a stat change or a global timer.
	var speed_factor: float = clampf(character.velocity.length() / maxf(1.0, character.character_data.move_speed), 0.45, 1.65) if walking else 1.0
	if walking:
		motion_clock += delta * stride_frequency * speed_factor
		walk_clock += delta * stride_frequency * speed_factor / TAU
	var footfall: float = absf(sin(motion_clock))
	match walk_rhythm:
		"heavy":
			footfall = pow(footfall, 2.4)
		"bound", "spring":
			footfall = pow(footfall, 0.65)
		"glide":
			footfall = 0.3 + 0.25 * sin(motion_clock * 0.5)
		"hover":
			footfall = 0.55 + 0.45 * sin(motion_clock * 0.55)
		"syncopated":
			footfall = absf(sin(motion_clock + sin(motion_clock * 0.5) * 0.45))
		"steady":
			footfall *= 0.65
	pivot.position.y = -stride_height * footfall * motion_weight
	pivot.rotation = (sin(motion_clock * 0.5) * body_sway + forward_lean * facing) * motion_weight
	# A real shield grant/absorption can brace visually, never interrupt combat.
	if active_brace > 0.0:
		pivot.position.y += 1.8 * sin(PI * clampf(active_brace / 0.28, 0.0, 1.0))
		pivot.rotation -= 0.045 * facing * minf(active_brace / 0.1, 1.0)
	if current_pose == &"walk":
		player.speed_scale = clampf(stride_frequency * speed_factor / 8.0, 0.75, 1.4)
	else:
		player.speed_scale = 1.0

func brace(duration: float = 0.28) -> void:
	if enabled and character.is_alive:
		active_brace = maxf(active_brace, duration)

# Match the visual height of the idle portrait (70 px in setup_battle_visual).
# Walk frames are used rather than attack frames because effects and lunges
# should not alter the apparent body size. Ignore low-alpha background residue.
func _measure_walk_figure_height(atlas_path: String, atlas: Texture2D) -> float:
	if visible_height_cache.has(atlas_path):
		return float(visible_height_cache[atlas_path])
	var cell_height: int = maxi(1, atlas.get_height() / 2)
	var cell_width: int = maxi(1, atlas.get_width() / 4)
	var result: float = float(cell_height)
	var img: Image = atlas.get_image()
	if img != null and not img.is_empty():
		var heights: Array[int] = []
		for frame in range(4):
			var top: int = cell_height
			var bottom: int = -1
			for y in range(0, cell_height, 2):
				for x in range(frame * cell_width, mini((frame + 1) * cell_width, img.get_width()), 2):
					if img.get_pixel(x, y).a > 0.80:
						top = mini(top, y)
						bottom = maxi(bottom, y)
			if bottom >= top:
				heights.append(bottom - top + 1)
		if not heights.is_empty():
			# Maximum figure extent prevents unwanted per-frame zooming.
			result = float(heights.max())
	visible_height_cache[atlas_path] = maxf(result, 1.0)
	return float(visible_height_cache[atlas_path])

func face_target() -> void:

	var screen_velocity: Vector2 = character.velocity.rotated(presentation_turn)
	if action == &"" and absf(screen_velocity.x) > 1.0:
		facing = signf(screen_velocity.x)
	elif is_instance_valid(character.target):
		var offset: float = (character.target.global_position - character.global_position).rotated(presentation_turn).x
		if absf(offset) > 1.0:
			facing = signf(offset)
	# The sprite and its local lunge mirror together toward the opponent.
	pivot.scale.x = facing * arena_scale

# Reset every animated property when changing states to avoid leftover flashes
# or a partially completed attack pose after an interruption.
func play_pose(animation: StringName, restart: bool = false) -> void:

	if not restart and player.current_animation == animation and player.is_playing():
		return
	current_pose = animation
	pose_time = 0.0
	rig_released = false
	rig_release_pending = false
	mavros_release_confirmed = false
	mavros_release_render_pending = false
	if is_instance_valid(frame_sprite):
		frame_sprite.position = Vector2.ZERO
		frame_sprite.rotation = 0.0
		frame_sprite.scale = atlas_scale
	if animation == &"walk":
		walk_clock = 0.0
	player.stop()
	player.speed_scale = 1.0
	sprite.position = Vector2.ZERO
	sprite.rotation = 0.0
	sprite.modulate = Color.WHITE
	player.play(animation)
	player.advance(0.0)
	_update_frame_pose()
	_update_articulated_rig(0.0)

func attack() -> void:

	if not enabled or not character.is_alive:
		return
	action = &"attack"
	face_target()
	# Keep the visual shorter than the fastest supported basic attack cooldown.
	player.speed_scale = 1.0
	play_pose(action, true)

func hit() -> void:

	if not enabled or not character.is_alive or action == &"attack":
		return
	action = &"hit"
	play_pose(action, true)

# The caller marks the unit dead immediately; only its removal is delayed.
func death() -> bool:

	if not enabled:
		return false
	action = &"death"
	play_pose(action, true)
	return true

func _on_animation_finished(animation: StringName) -> void:

	if animation == &"death":
		character.queue_free()
	elif animation == action:
		action = &""
		play_pose(&"idle")

# Two prototype atlases: real alternating legs and weapon poses, not a rotated card.
func _update_frame_pose() -> void:
	if not is_instance_valid(frame_sprite):
		return
	var use_frames: bool = current_pose in [&"walk", &"attack"]
	var polished_attack: bool = is_instance_valid(mavros_attack_sprite) and current_pose == &"attack"
	frame_sprite.visible = use_frames and not polished_attack
	sprite.visible = not use_frames
	if is_instance_valid(mavros_attack_sprite):
		mavros_attack_sprite.visible = polished_attack
		if polished_attack:
			mavros_attack_sprite.frame = _mavros_frame(pose_time)
	if current_pose == &"walk":
		frame_sprite.frame = int(walk_clock * 4.0) % 4 if character.velocity.length_squared() > 1.0 else int(pose_time / 0.15) % 4
	elif current_pose == &"attack":
		# Anticipation .07 s and projectile arrival .19 s are gameplay-owned.
		# Map visual poses to those existing release/impact timestamps.
		frame_sprite.frame = 4 if pose_time < 0.07 else 5 if pose_time < 0.12 else 6 if pose_time < 0.19 else 7
