extends SceneTree
## Approved Mavros exact frame mapping and real in-game attack release.
var failures := 0
var pace := 1.0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func run() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	if args.has("pace75"):
		pace = 0.75
	var state = root.get_node("GameState")
	state.configure_ai_challenge("easy", pace)
	state.reset_match()
	seed(129)
	var friends := ["Tharos","Scyrix","Mavros","Raxen"]
	var rivals := ["Veltrix","Aurex","Solvyr","Ignivar"]
	for i in range(4):
		var f: String = friends[i]
		var r: String = rivals[i]
		state.selected_team.append(load("res://Data/%s.tres" % f))
		state.enemy_team.append(load("res://Data/%s.tres" % r))
		state.player_placements[f] = Vector2i(i,3)
		state.enemy_placements[r] = Vector2i(i,2)
	var battle = load("res://game.tscn").instantiate()
	root.add_child(battle)
	await process_frame
	var mavros: CharacterBody2D
	for u in get_nodes_in_group("Characters"):
		if u.character_data.character_name == "Mavros":
			mavros = u
		else:
			check(u.character_animation.mavros_attack_sprite == null, "Other character got Mavros art")
	check(is_instance_valid(mavros), "Mavros missing from real battle")
	if not is_instance_valid(mavros):
		quit(1)
		return
	var anim = mavros.character_animation
	check(is_instance_valid(anim.mavros_attack_sprite), "Approved sprite did not load")
	if not is_instance_valid(anim.mavros_attack_sprite):
		quit(1)
		return
	check(anim.mavros_attack_sprite.texture.resource_path == anim.MAVROS_ATTACK_TEXTURE, "Wrong approved texture")
	check(anim.mavros_attack_sprite.hframes == 6 and anim.mavros_attack_sprite.vframes == 4, "Wrong grid")
	check(is_equal_approx(mavros.character_data.attack_cooldown,0.95), "Base cooldown altered")
	check(is_equal_approx(anim.player.get_animation(&"attack").length,0.22), "Recovery altered")
	check(is_equal_approx(Engine.time_scale,pace), "Wrong game pace")
	# Verify exact 23 timestamps against approval JSON without mutating combat.
	var json := FileAccess.get_file_as_string("res://Art/Animations/Lepidra/MavrosAttack/Mavros_polished_timeline.json")
	var timeline: Dictionary = JSON.parse_string(json)
	check(timeline.frames.size() == 23 and anim.MAVROS_ATTACK_TIMES.size() == 23, "Wrong number of approved timings")
	for i in range(23):
		check(is_equal_approx(float(timeline.frames[i].time),float(anim.MAVROS_ATTACK_TIMES[i])), "Timestamp mismatch %d" % i)
	# The real scene drives movement, target choice, attacks and real FX.
	# Sample the animation state frame-by-frame; no attack calls from this test.
	var started := 0
	var released := 0
	var recovered := 0
	var last_count := 0
	var last_released := false
	var last_attack := false
	var saw_walk := false
	var distinct_frames := {}
	var sample_count := 0
	var deadline := Time.get_ticks_msec() + 35000
	while is_instance_valid(mavros) and not battle.combat_over and Time.get_ticks_msec() < deadline and sample_count < 2000:
		await process_frame
		sample_count += 1
		if not is_instance_valid(mavros):
			break
		anim = mavros.character_animation
		if anim.current_pose == &"walk":
			saw_walk = true
			check(anim.frame_sprite.visible and not anim.mavros_attack_sprite.visible, "Walk art replaced")
		var attacking: bool = anim.current_pose == &"attack"
		if attacking:
			check(anim.mavros_attack_sprite.visible and not anim.frame_sprite.visible and not anim.sprite.visible, "Attack draws duplicate sprites")
			check(anim.mavros_attack_sprite.scale.is_equal_approx(Vector2.ONE * (70.0/390.0)), "Attack sprite scale changed")
			check(is_zero_approx(anim.mavros_attack_sprite.rotation), "Whole art rotation applied")
			distinct_frames[anim.mavros_attack_sprite.frame] = true
			if mavros.attack_count != last_count:
				started += 1
				last_count = mavros.attack_count
				last_released = false
			if anim.mavros_release_confirmed and not last_released:
				last_released = true
				released += 1
				check(anim.mavros_attack_sprite.frame == anim.MAVROS_RELEASE_FRAME, "Real release skipped pose")
				check(anim.pose_time >= 0.045 and anim.pose_time <= 0.13, "Release outside expected frame timing")
				print("MAVROS_RELEASE pace=",pace," attack=",mavros.attack_count," anim_time=",anim.pose_time," timer=",mavros.attack_timer," frame=",anim.mavros_attack_sprite.frame)
		else:
			check(not anim.mavros_attack_sprite.visible, "Attack art leaked into idle/walk/hit/death")
			if last_attack:
				recovered += 1
		last_attack = attacking
		if released >= 3 and recovered >= 3:
			break
	check(saw_walk, "No actual walk sampled")
	check(started >= 2 and released >= 2 and recovered >= 2, "Did not observe repeated actual attack/release/recovery")
	check(distinct_frames.size() >= 7, "Too few authored visual poses sampled")
	print("Mavros approved gameplay smoke pace=",pace," starts=",started," releases=",released," recoveries=",recovered," distinct_frames=",distinct_frames.size()," failures=",failures)
	battle.stop_all_combat_processing()
	battle.queue_free()
	await process_frame
	state.reset_match()
	quit(0 if failures == 0 else 1)
