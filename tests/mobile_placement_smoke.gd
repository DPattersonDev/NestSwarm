extends SceneTree
# Run at an actual window size: godot --rendering-method gl_compatibility
# --resolution 844x340 --script res://tests/mobile_placement_smoke.gd -- --mobile-placement-test
const Layout = preload("res://scripts/board_layout.gd")
var failures := 0
func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)
func _initialize() -> void:
	call_deferred("run")
func click(button: Button, touch: bool = false) -> void:
	var at := button.get_global_rect().get_center()
	for down in [true, false]:
		if touch:
			var event := InputEventScreenTouch.new()
			event.position = root.get_final_transform() * at
			event.index = 0
			event.pressed = down
			Input.parse_input_event(event)
			Input.flush_buffered_events()
		else:
			var event := InputEventMouseButton.new()
			event.button_index = MOUSE_BUTTON_LEFT
			event.pressed = down
			event.position = at
			event.global_position = at
			event.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
			root.push_input(event, true)
		await process_frame
		await process_frame
func run() -> void:
	var native := "--native-phone-test" in OS.get_cmdline_user_args()
	root.size = Vector2i(844, 390) if native else Vector2i(844, 340)
	await process_frame
	var state = root.get_node("GameState")
	state.configure_ai_challenge("medium")
	state.reset_match()
	for member in ["Veyra", "Aurex", "Mavros", "Veltrix"]:
		state.selected_team.append(load("res://Data/%s.tres" % member))
	change_scene_to_file("res://Scene/Placement.tscn")
	await scene_changed
	var placement = current_scene
	check(placement.mobile_placement, "Mobile UI must be selected")
	check(placement.grid_buttons.size() == 16 and placement.character_buttons.size() == 4, "Missing controls")
	await click(placement.get_node("MobilePause"))
	check(not placement.placement_timer_active, "Pause did not work")
	var bounds := preload("res://scripts/web_viewport.gd").safe_viewport_rect(root.get_visible_rect())
	for tile in placement.grid_buttons.values():
		check(bounds.encloses(tile.get_global_rect()), "Tile is clipped")
		check(tile._has_point(tile.size / 2), "Center must hit")
		check(not tile._has_point(Vector2.ZERO), "Corner outside polygon accepted")
		var physical_size: Vector2 = root.get_final_transform().basis_xform(tile.get_global_transform().basis_xform(tile.size))
		check(physical_size.x >= 44.0 and physical_size.y >= 44.0, "Tile too small: %s" % physical_size)
	for card in placement.character_buttons.values():
		check(bounds.encloses(card.get_global_rect()), "Card clipped")
		check(root.get_final_transform().basis_xform(card.get_global_transform().basis_xform(card.size)).y >= 44, "Card too small")
	check(bounds.encloses(placement.start_round_button.get_global_rect()), "Start clipped")
	var spots := [Vector2i(0,3), Vector2i(2,3), Vector2i(1,0), Vector2i(3,1)]
	for i in range(4):
		var card: Button = placement.character_buttons[state.selected_team[i].character_name]
		await click(card, i % 2 == 1)
		check(placement.selected_character == state.selected_team[i], "Card selection failed, touch=%s" % (i % 2 == 1))
		await click(placement.grid_buttons[spots[i]], i % 2 == 1)
		check(state.player_placements.get(state.selected_team[i].character_name) == spots[i], "Tap placement failed")
		if i < 3:
			check(placement.start_round_button.disabled, "Start enabled before team complete")
	check(not placement.start_round_button.disabled, "Start locked with four units")
	await click(placement.grid_buttons[spots[0]])
	await click(placement.grid_buttons[spots[1]])
	check(state.player_placements.get("Veyra") == spots[0], "Occupied tile was overwritten")
	await click(placement.grid_buttons[Vector2i(0, 2)])
	spots[0] = Vector2i(0,2)
	check(state.player_placements.get("Veyra") == spots[0] and not placement.occupied_cells.has(Vector2i(0,3)), "Move did not clear original")
	await click(placement.get_node("CharacterDetailsToggle"))
	check(placement.get_node("CharacterLedger").visible, "Ledger inaccessible")
	await click(placement.get_node("CharacterDetailsToggle"))
	root.size = Vector2i(760, 390) if native else Vector2i(760, 340)
	await process_frame
	await process_frame
	check(not placement.placement_timer_active, "Resize resumed paused timer")
	check(placement.occupied_cells.size() == 4, "Resize lost formation")
	root.size = Vector2i(844, 390) if native else Vector2i(844, 340)
	await process_frame
	await process_frame
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("/tmp/mobile-placement-native.png")
	var exact: Dictionary = state.player_placements.duplicate()
	await click(placement.start_round_button)
	if current_scene == placement:
		await scene_changed
	var game = current_scene
	check(game.scene_file_path == "res://game.tscn", "Start did not enter actual combat")
	check(state.player_placements == exact, "Combat changed formation")
	var seen := 0
	for unit in get_nodes_in_group("Characters"):
		if unit.team_id == 1:
			seen += 1
			check(unit.position.distance_to(Layout.cell_center(exact[unit.character_data.character_name])) < 3.0, "Incorrect spawn: %s %s" % [unit.character_data.character_name, unit.position])
	check(seen == 4, "Four player characters must spawn")
	var frames := 0
	while not game.combat_over and frames < 4800:
		await process_frame
		frames += 1
	check(game.combat_over, "Actual round did not complete")
	print("MOBILE PLACEMENT: failures=", failures, " frames=", frames, " formation=", exact)
	quit(1 if failures else 0)
