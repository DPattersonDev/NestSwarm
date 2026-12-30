extends "res://tests/balance_benchmark.gd"

func run() -> void:
	seed(420)
	var a := team_from_names(["Tharos","Scyrix","Mavros","Raxen"])
	var b := team_from_names(["Veltrix","Aurex","Solvyr","Ignivar"])
	var state = root.get_node("GameState")
	state.configure_standard_match()
	state.reset_match()
	state.wins_needed = 1
	state.selected_team.assign(a)
	state.enemy_team.assign(b)
	state.player_placements = formation(a)
	state.enemy_placements = formation(b)
	var game = load("res://game.tscn").instantiate()
	root.add_child(game)
	var controller
	for unit in get_nodes_in_group("Characters"):
		unit.debug_combat_logs = false
		if unit.character_data.character_name == "Mavros":
			controller = unit.character_animation
	if not is_instance_valid(controller) or not is_instance_valid(controller.articulated_rig) or is_instance_valid(controller.mavros_attack_sprite) or ResourceLoader.has_cached(controller.MAVROS_ATTACK_TEXTURE):
		push_error("Expected Mavros rig without decoded fallback sheet")
		quit(1)
		return
	var frames := 0
	while frames < 180 and not game.combat_over:
		await process_frame
		frames += 1
		if controller.current_pose == &"attack" and controller.articulated_rig.visible:
			break
	if not is_instance_valid(controller) or not is_instance_valid(controller.articulated_rig) or not controller.articulated_rig.visible or controller.current_pose != &"attack" or is_instance_valid(controller.mavros_attack_sprite) or ResourceLoader.has_cached(controller.MAVROS_ATTACK_TEXTURE):
		push_error("Approved rig must attack without fallback being loaded")
		quit(1)
		return
	controller.articulated_rig.free()
	controller.articulated_rig = null
	controller._update_frame_pose()
	if not is_instance_valid(controller.mavros_attack_sprite) or not controller.mavros_attack_sprite.visible or controller.mavros_attack_sprite.texture.resource_path != controller.MAVROS_ATTACK_TEXTURE:
		push_error("Late failure should load and display exact existing fallback")
		quit(1)
		return
	controller.confirm_attack_release()
	if controller.mavros_attack_sprite.frame != controller.MAVROS_RELEASE_FRAME:
		push_error("Fallback did not display approved release frame")
		quit(1)
		return
	print("LAZY MAVROS PASS frame=", frames, " fallback_texture=", controller.mavros_attack_sprite.texture.get_size(), " release=", controller.mavros_attack_sprite.frame)
	game.stop_all_combat_processing()
	game.queue_free()
	await process_frame
	quit(0)
