extends SceneTree
## Captures the exact approved example using real BattleTextures and data.
var output := "user://approved_upgrade_screen.png"


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--output="):
			output = arg.trim_prefix("--output=")
	call_deferred("run")


func run() -> void:
	root.size = Vector2i(1152, 760)
	var state = root.get_node("GameState")
	var db = root.get_node("UpgradeDatabase")
	state.configure_standard_match()
	state.reset_match()
	for member in ["Mordrax", "Thesira", "Veltrix", "Nyxis"]:
		state.selected_team.append(load("res://Data/%s.tres" % member))
	state.start_between_round_phase()
	state.between_round_time_left = 42.0
	state.set_process(false)
	change_scene_to_file("res://Scene/UpgradeSelect.tscn")
	await process_frame
	await process_frame
	var screen = current_scene
	var rapid: Dictionary = {}
	for equipment in db.equipment:
		if equipment.id == "rapid_cycle_mechanism":
			rapid = equipment
	screen.choices_by_character["Veltrix"] = [db.get_special("Veltrix"), db.class_upgrades["Marksman"][0], rapid]
	screen.squad_buttons[2].pressed.emit()
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var code := root.get_texture().get_image().save_png(output)
	if code != OK:
		push_error("Could not save visual capture: %s" % error_string(code))
	print("Upgrade visual capture: %s" % ("PASS" if code == OK else "FAIL"))
	quit(0 if code == OK else 1)
