extends SceneTree
## Deterministic screenshots of the *actual* review scene; production draft randomizer unchanged.
var output := "user://draft-review"


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--output-dir="):
			output = arg.trim_prefix("--output-dir=")
	call_deferred("run")


func capture(name: String) -> bool:
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var code := root.get_texture().get_image().save_png(output.path_join(name))
	if code != OK:
		push_error("Capture failed: %s" % error_string(code))
	return code == OK


func run() -> void:
	DirAccess.make_dir_recursive_absolute(output)
	root.size = Vector2i(1152, 760)
	var state = root.get_node("GameState")
	state.configure_ai_challenge("medium")
	state.reset_match()
	change_scene_to_file("res://Scene/CharacterSelect.tscn")
	await process_frame
	await process_frame
	var screen = current_scene
	screen.character_select_timer_active = false
	screen.character_select_time_left = 24.0
	screen.update_character_select_timer_display()
	screen.offered_characters.clear()
	for member in ["Veyra", "Melora", "Aurex", "Brontis", "Nyxis", "Veltrix", "Thesira", "Scyrix"]:
		screen.offered_characters.append(load("res://Data/%s.tres" % member))
	screen.selected_characters.clear()
	screen._rebuild_offer_cards()
	screen._update_responsive_layout()
	screen.update_selection_ui()
	screen._on_character_button_pressed(0)
	screen._on_character_button_pressed(2)
	screen._inspect_card(5, false)
	var partial_ok := await capture("NestSwarm_Choose_Team_Review_Picking.png")

	screen._on_character_button_pressed(3)
	screen._on_character_button_pressed(5)
	screen._inspect_card(5, false)
	screen._show_ability("special")
	screen.character_select_time_left = 16.0
	screen.update_character_select_timer_display()
	var ready_ok := await capture("NestSwarm_Choose_Team_Review_Ready.png")

	root.size = Vector2i(680, 800)
	await process_frame
	await process_frame
	var narrow_ok := await capture("NestSwarm_Choose_Team_Review_Narrow.png")
	screen._inspect_card(5, true)
	await process_frame
	await process_frame
	var narrow_detail_ok := await capture("NestSwarm_Choose_Team_Review_Narrow_Detail.png")
	print("Choose Your Team visual captures: %s" % ("PASS" if partial_ok and ready_ok and narrow_ok and narrow_detail_ok else "FAIL"))
	quit(0 if partial_ok and ready_ok and narrow_ok else 1)
