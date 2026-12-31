extends "res://tests/balance_benchmark.gd"
var failures := 0
func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func run() -> void:
	var native_size := OS.get_cmdline_user_args().has("--native-phone-test") or OS.get_cmdline_user_args().has("--native-comparison-size")
	root.size = Vector2i(844, 390) if native_size else Vector2i(844, 340)
	await process_frame
	var pace := 0.75 if OS.get_cmdline_user_args().has("75") else 1.0
	var mobile := OS.get_cmdline_user_args().has("--mobile-battle-test") or OS.get_cmdline_user_args().has("--native-phone-test")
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
	game.combat_preview_pace_override = pace
	root.add_child(game)
	for unit in get_nodes_in_group("Characters"):
		unit.debug_combat_logs = false
	check(game.mobile_battle == mobile, "Mobile gate differs")
	var frame := 0
	while not game.combat_over and frame < 4800:
		await process_frame
		frame += 1
		var snapshot := []
		for unit in get_nodes_in_group("Characters"):
			snapshot.append([unit.character_data.character_name, unit.current_health, unit.attack_count, snappedf(unit.position.x,.001), snappedf(unit.position.y,.001)])
		if frame % 30 == 0 or game.combat_over:
			print("TRACE ", frame, " ", JSON.stringify(snapshot))
		if frame == 12 and mobile:
			var bounds := preload("res://scripts/web_viewport.gd").safe_viewport_rect(root.get_visible_rect())
			print("HUD_GEOMETRY ",game.hud.size," ",game.hud.get_combined_minimum_size())
			for child in game.hud_content.get_children():
				print("HUD_CHILD ",child.name," ",child.size," ",child.get_combined_minimum_size()," ",child.visible)
			check(bounds.encloses(game.hud.get_global_rect()), "HUD clipped: %s vs %s" % [game.hud.get_global_rect(),bounds])
			for entry in game.roster_rows:
				var button: Button = entry.button
				check(bounds.encloses(button.get_global_rect()), "Roster button clipped")
				check(root.get_final_transform().basis_xform(button.size).y >= 44.0, "Roster touch target too short")
			var button: Button = game.roster_rows[0].button
			var point := button.get_global_rect().get_center()
			for down in [true,false]:
				var event := InputEventMouseButton.new()
				event.button_index = MOUSE_BUTTON_LEFT
				event.pressed = down
				event.position = point
				event.global_position = point
				root.push_input(event, true)
			check(is_instance_valid(game.selected_battle_character), "Roster selection failed")
			var target = game.roster_rows[4].unit.get_ref()
			var at: Vector2 = target.get_global_transform_with_canvas().origin
			for down in [true,false]:
				var evt := InputEventMouseButton.new()
				evt.button_index = MOUSE_BUTTON_LEFT
				evt.pressed = down
				evt.position = at
				evt.global_position = at
				root.push_input(evt, true)
			check(game.selected_battle_character == target, "Zoomed battlefield click failed")
			game.selected_battle_character = null
			game.get_node("HexBattlefield").inspect_unit(null)
			game.ledger_title_label.text = "Select a unit to inspect"
			game.ledger_stats_label.text = ""
			game.ledger_effects_label.text = ""
		if frame in [2,180] and mobile and DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			for arg in OS.get_cmdline_user_args():
				if arg.begins_with("--capture-battle="):
					root.get_texture().get_image().save_png(arg.trim_prefix("--capture-battle=") + "/combat-" + str(pace) + "-" + str(frame) + ".png")
	print("RESULT ", state.get_match_winner(), " ", frame)
	check(game.combat_over, "Combat did not finish")
	game.stop_all_combat_processing()
	game.queue_free()
	await process_frame
	check(root.canvas_transform.is_equal_approx(Transform2D.IDENTITY), "Canvas transform leaked")
	print("MOBILE_COMBAT_FAILURES ", failures)
	quit(0 if failures == 0 else 1)
