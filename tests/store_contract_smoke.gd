extends SceneTree
var failures := 0
var profile: Node
var state: Node
func _initialize() -> void:
	call_deferred("run")
func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)
func find_button(node: Node, caption: String) -> Button:
	if node is Button and node.text == caption:
		return node
	for child in node.get_children():
		var result := find_button(child, caption)
		if result != null:
			return result
	return null
func reach(path: String) -> bool:
	for tick in range(120):
		await process_frame
		if current_scene != null and current_scene.scene_file_path == path:
			await process_frame
			return true
	check(false, "Missing scene: " + path)
	return false
func run() -> void:
	await process_frame
	profile = root.get_node("PlayerProfile")
	state = root.get_node("GameState")
	var path := "user://contract_smoke_only.json"
	if "--reload" in OS.get_cmdline_user_args():
		check(profile.open_profile(path) == OK, "Reload from new process")
		check(profile.owns_review_contract() and profile.progress().nectar == 0, "Unlock persists, no repeat charge")
		print("CONTRACT RELOAD failures=", failures)
		quit(failures)
		return
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	check(profile.open_profile(path) == OK, "New profile")
	change_scene_to_file("res://Scene/MainMenu.tscn")
	await reach("res://Scene/MainMenu.tscn")
	find_button(current_scene, "STORE").pressed.emit()
	await reach("res://Scene/Store.tscn")
	check(find_button(current_scene, "UNLOCK TRIAL • 100 LOCAL NECTAR").disabled, "Insufficient balance disabled")
	check(profile.unlock_review_contract() == "insufficient", "Insufficient direct method rejected")
	check(not state.start_review_contract(), "Locked launch rejected")
	profile.settle("win1", "medium", 4, 2)
	profile.settle("win2", "medium", 4, 2)
	check(profile.progress().nectar == 100, "Two real match reward records")
	change_scene_to_file("res://Scene/Store.tscn")
	await reach("res://Scene/Store.tscn")
	find_button(current_scene, "UNLOCK TRIAL • 100 LOCAL NECTAR").pressed.emit()
	await process_frame
	check(profile.owns_review_contract() and profile.progress().nectar == 0, "Exactly 100 local Nectar deducted")
	check(profile.unlock_review_contract() == "already_owned" and profile.progress().nectar == 0, "Repeated unlock no charge")
	check(profile.open_profile(path) == OK and profile.owns_review_contract(), "Reopen saved entitlement")
	find_button(current_scene, "PLAY TRIAL • OWNED").pressed.emit()
	if not await reach("res://Scene/Placement.tscn"):
		quit(1)
		return
	check(state.selected_team.size() == 4 and state.selected_team[0].character_name == "Veyra", "Preset player team")
	check(state.enemy_team.size() == 4 and state.enemy_team[0].character_name == "Brontis", "Preset opponent team")
	check(state.wins_needed == 1 and not state.ai_challenge_active and state.profile_match_id.is_empty(), "No competitive or progression reward")
	current_scene.start_round()
	if not await reach("res://game.tscn"):
		quit(1)
		return
	for unit in get_nodes_in_group("Characters"):
		unit.debug_combat_logs = false
	for tick in range(7200):
		await process_frame
		if state.is_match_over() and find_button(current_scene, "PLAY AGAIN") != null:
			break
	check(state.is_match_over(), "Natural one-round match completes")
	check(profile.progress().nectar == 0 and profile.progress().matches == 2, "No challenge reward or deduction")
	var replay := find_button(current_scene, "PLAY AGAIN")
	check(replay != null, "Actual match results include replay")
	if replay != null:
		replay.pressed.emit()
		await reach("res://Scene/Placement.tscn")
		check(state.review_contract_active and state.wins_needed == 1 and profile.progress().nectar == 0, "Replay starts free")
	state.configure_ai_challenge("medium")
	state.reset_match()
	check(not state.review_contract_active and state.wins_needed == 4, "Regular AI unchanged")
	print("CONTRACT TEST failures=", failures)
	quit(failures)
