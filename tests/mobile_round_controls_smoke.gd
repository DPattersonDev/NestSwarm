extends SceneTree
# Rendered at 844x340: godot --rendering-method gl_compatibility --resolution 844x340 --script res://tests/mobile_round_controls_smoke.gd -- --mobile-round-test
var failures := 0
func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)
func _initialize() -> void:
	call_deferred("run")
func click(control: Control, touch: bool = false) -> void:
	var at := control.get_global_rect().get_center()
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
func capture(name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("/tmp/mobile-round-" + name + ".png")
func check_hit(control: Control) -> void:
	check(preload("res://scripts/web_viewport.gd").safe_viewport_rect(root.get_visible_rect()).encloses(control.get_global_rect()), "Clipped target " + control.name)
	check(root.get_final_transform().basis_xform(control.get_global_transform().basis_xform(control.size)).y >= 44, "Undersized target " + control.name)
func run() -> void:
	root.size = Vector2i(844, 390) if "--native-phone-test" in OS.get_cmdline_user_args() else Vector2i(844, 340)
	await process_frame
	var state = root.get_node("GameState")
	state.configure_ai_challenge("medium")
	state.reset_match()
	for member in ["Veyra", "Aurex", "Mavros", "Veltrix"]:
		state.selected_team.append(load("res://Data/%s.tres" % member))
	for enemy in ["Mordrax", "Thesira", "Tharos", "Melora"]:
		state.enemy_team.append(load("res://Data/%s.tres" % enemy))
	state.start_between_round_phase()
	change_scene_to_file("res://Scene/ReplacementSelect.tscn")
	await scene_changed
	await process_frame
	var screen = current_scene
	check(screen.phone_round, "Mobile replacement not active")
	for button in [screen.phone_back, screen.phone_inspect, screen.phone_offer, screen.phone_skip, screen.phone_confirm]:
		check_hit(button)
	await click(screen.avatar_nodes[2], true)
	check(screen.pending_sacrifice_index == 2 and not screen.phone_confirm.disabled, "Completed touch must offer character")
	check(screen.offered_portrait.visible and screen.offered_portrait.texture == state.selected_team[2].battle_texture, "Offered avatar not visible")
	await click(screen.phone_inspect, false)
	check(screen.phone_inspector.visible and screen.detail_panel.get_parent() == screen.phone_inspector, "Inspector inaccessible")
	await capture("inspector")
	await click(screen.phone_close, true)
	check(not screen.phone_inspector.visible, "Inspector did not dismiss")
	check(screen.pending_sacrifice_index == 2 and not screen.phone_confirm.disabled, "Inspector must preserve pending offer")
	await capture("offer")
	await click(screen.phone_back, false)
	check(screen.pending_sacrifice_index == -1 and screen.phone_confirm.disabled, "Back did not clear offer")
	await click(screen.avatar_nodes[1], false)
	check(screen.pending_sacrifice_index == 1, "Mouse tap must offer")
	await click(screen.avatar_nodes[2], false)
	check(screen.pending_sacrifice_index == 2 and state.retired_character_names.is_empty(), "Second mouse tap must swap without retiring")
	await click(screen.phone_confirm, true)
	check(screen.replacement_stage and screen.replacement_choices.size() == 4, "Four replacements not offered")
	check(state.retired_character_names.has("Mavros"), "Original character not retired")
	for candidate in screen.replacement_choices:
		check(candidate.character_name not in ["Mavros", "Aurex", "Veyra", "Veltrix"], "Illegal recruit")
	await capture("recruit")
	var picked: String = screen.replacement_choices[1].character_name
	await click(screen.avatar_nodes[1], true)
	await click(screen.phone_confirm, false)
	if current_scene == screen:
		await scene_changed
	await process_frame
	screen = current_scene
	check(screen.scene_file_path == "res://Scene/UpgradeSelect.tscn" and screen.phone_round, "Actual upgrade scene not reached")
	check(state.selected_team[2].character_name == picked, "Incorrect recruit")
	check(screen.current_choices.size() == 3, "Three legal upgrade options required")
	check_hit(screen.squad_buttons[0])
	check_hit(screen.upgrade_buttons[0])
	await capture("upgrades")
	var before: int = state.replacement_upgrade_picks_remaining
	await click(screen.upgrade_buttons[0], true)
	check(state.replacement_upgrade_picks_remaining == before - 1, "Touch upgrade did not save one catch-up")
	while screen.catchup_mode:
		await click(screen.upgrade_buttons[0], false)
	for i in range(4):
		if current_scene != screen:
			break
		await click(screen.upgrade_buttons[0], i % 2 == 0)
		await process_frame
	check(current_scene.scene_file_path == "res://Scene/Placement.tscn", "Next real placement not reached")
	check(state.current_round == 2 and not state.between_round_phase_active, "Round advanced incorrectly")
	print("MOBILE ROUND CONTROLS: failures=", failures, " recruit=", picked)
	quit(1 if failures else 0)
