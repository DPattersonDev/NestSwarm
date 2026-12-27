extends SceneTree
var failures := 0


func _initialize() -> void:
	call_deferred("run")


func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)


func click(button: Button) -> void:
	var at := button.get_global_rect().get_center()
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.position = at
		event.global_position = at
		event.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
		root.push_input(event, true)
		await process_frame
		await process_frame


func open_draft():
	change_scene_to_file("res://Scene/CharacterSelect.tscn")
	await process_frame
	await process_frame
	return current_scene


func set_sample(screen) -> void:
	screen.offered_characters.clear()
	for member in ["Veyra", "Melora", "Aurex", "Brontis", "Nyxis", "Veltrix", "Thesira", "Scyrix"]:
		screen.offered_characters.append(load("res://Data/%s.tres" % member))
	screen.selected_characters.clear()
	screen._rebuild_offer_cards()
	screen._update_responsive_layout()
	screen.update_selection_ui()
	screen._inspect_card(0, false)


func run() -> void:
	root.size = Vector2i(1152, 760)
	var state = root.get_node("GameState")
	var database = root.get_node("UpgradeDatabase")
	state.configure_ai_challenge("medium")
	state.reset_match()
	var screen = await open_draft()
	if screen == null or screen.scene_file_path != "res://Scene/CharacterSelect.tscn":
		check(false, "Actual draft scene opens")
		quit(1)
		return
	check(screen.character_select_timer_active and screen.CHARACTER_SELECT_TIME_LIMIT == 30.0, "Original 30-second real draft timer")
	check(screen.offered_characters.size() == 8 and screen.character_buttons.size() == 8, "Exactly eight random offered cards")
	var unique := {}
	for member in screen.offered_characters:
		unique[member.character_name] = true
	check(unique.size() == 8, "Original random offer has eight distinct recruits")
	check(screen.start_button.disabled and screen.selected_characters.is_empty(), "Cannot confirm before selecting four")
	screen.character_select_timer_active = false
	set_sample(screen)
	await process_frame
	await process_frame
	check(screen.squad_buttons.size() == 4 and screen.squad_buttons[0].disabled, "Actual four visible empty team slots")
	check(screen.character_buttons[5].portrait.texture.get_meta("source_texture") == screen.offered_characters[5].battle_texture, "Original character artwork, no new graphics")
	check(screen.character_buttons[5].role_icon.texture.resource_path == "res://Art/UpgradeIcons/Marksman.svg", "Approved class crest reused")
	check("RNG 3 hex" in screen.character_buttons[5].stats_two.text, "Natural hex range displayed")
	check(screen.character_grid.columns == 4 and not screen.body_layout.vertical, "Desktop grid is four by two")
	check(screen.character_grid.get_global_rect().end.y <= screen.body_scroll.get_global_rect().end.y + 2.0, "All eight draft cards visible at 1152×760")
	check(screen.inspector_panel.get_global_rect().position.x >= screen.character_grid.get_global_rect().end.x, "Inspector clear of draft cards")
	await click(screen.character_buttons[5].info_button)
	check(screen.inspected_index == 5 and screen.selected_characters.is_empty(), "Explicit inspect does not select")
	check(screen.detail_name.text == "Veltrix" and screen.detail_basic.text == database.get_basic_ability("venom_shot").description and screen.detail_special.text == database.get_special("Veltrix").description, "Exact actual starting/special ability info")
	await click(screen.detail_special_tab)
	check(screen.active_ability == "special" and screen.detail_special_panel.visible and not screen.detail_basic_panel.visible and screen.selected_characters.is_empty(), "Locked Special tab inspects actual ability without selecting")
	await click(screen.character_buttons[0])
	check(screen.selected_characters.size() == 1 and screen.squad_names[0].text.contains("Veyra"), "Card mouse click selects, slot updates")
	await click(screen.character_buttons[3])
	check(screen.selected_characters.size() == 2 and "ACTIVE" in screen.synergy_header.text, "Two Vanguards activate class synergy")
	await click(screen.character_buttons[2])
	await click(screen.character_buttons[5])
	check(screen.selected_characters.size() == 4 and not screen.start_button.disabled, "Only four selected enables real continue")
	check(screen.synergy_header.text == "TEAM SYNERGIES  •  3 ACTIVE", "Actual selected team has Vesper, Vanguard, Marksman bonuses")
	await process_frame
	await process_frame
	check(screen.character_grid.get_global_rect().end.y <= screen.body_scroll.get_global_rect().end.y + 2.0, "All eight cards stay visible after activating three synergies")
	await click(screen.character_buttons[1])
	check(screen.selected_characters.size() == 4 and screen.inspected_index == 1, "Fifth card cannot select but still inspectable")
	await click(screen.squad_buttons[1])
	check(screen.selected_characters.size() == 3 and screen.start_button.disabled, "Slot removal updates draft and disables continue")
	await click(screen.character_buttons[3])
	check(screen.selected_characters.size() == 4 and not screen.start_button.disabled, "Removed recruit remains available")
	var expected_names: Array[String] = []
	for member in screen.selected_characters:
		expected_names.append(member.character_name)

	root.size = Vector2i(680, 800)
	await process_frame
	await process_frame
	check(screen.character_grid.columns == 2 and screen.squad_grid.columns == 2 and screen.body_layout.vertical, "Narrow viewport stacks content with two columns")
	check(screen.start_button.get_global_rect().end.y <= screen.size.y + 1, "Continue remains within narrow viewport")
	root.size = Vector2i(1152, 760)
	await process_frame
	await process_frame
	await click(screen.start_button)
	await process_frame
	await process_frame
	check(current_scene != null and current_scene.scene_file_path == "res://Scene/Placement.tscn", "Native continue click reaches real Placement")
	var saved_names: Array[String] = []
	for member in state.selected_team:
		saved_names.append(member.character_name)
	check(saved_names == expected_names and state.ai_challenge_active and state.ai_difficulty == "medium", "Exact selected order and AI mode preserved")

	state.configure_standard_match()
	screen = await open_draft()
	var offered_names: Array[String] = []
	for member in screen.offered_characters:
		offered_names.append(member.character_name)
	await click(screen.character_buttons[0])
	var retained: String = screen.selected_characters[0].character_name
	screen.character_select_time_left = 0.01
	await create_timer(0.05).timeout
	await process_frame
	await process_frame
	check(current_scene != null and current_scene.scene_file_path == "res://Scene/Placement.tscn", "Unchanged timeout fills and enters Placement")
	var final_names: Array[String] = []
	for member in state.selected_team:
		final_names.append(member.character_name)
	check(final_names.size() == 4 and retained in final_names, "Timeout fills exactly four and keeps manual selection")
	var dedup := {}
	for member_name in final_names:
		dedup[member_name] = true
		check(member_name in offered_names, "Timeout did not introduce an extra offer")
	check(dedup.size() == 4 and not state.ai_challenge_active, "Timeout team is unique and custom mode preserved")
	print("Choose Your Team review smoke: %s" % ("PASS" if failures == 0 else "FAIL"))
	quit(0 if failures == 0 else 1)
