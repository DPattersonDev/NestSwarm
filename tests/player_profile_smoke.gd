extends SceneTree
## Run with a dedicated XDG_DATA_HOME (or fresh user profile) and --fixed-fps 60.
var failures := 0
var profile: Node
var state: Node
var reward_path := "user://progression_smoke_only.json"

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
		var found := find_button(child, caption)
		if found != null:
			return found
	return null

func reach(path: String) -> bool:
	for _frame in range(30):
		await process_frame
		if current_scene != null and current_scene.scene_file_path == path:
			await process_frame
			return true
	check(false, "Scene not reached: " + path)
	return false

func click(caption: String, path: String) -> bool:
	var button := find_button(current_scene, caption)
	if button == null or button.disabled:
		check(false, "Missing action " + caption)
		return false
	button.pressed.emit()
	return await reach(path)

func start_ai() -> bool:
	change_scene_to_file("res://Scene/MainMenu.tscn")
	if not await reach("res://Scene/MainMenu.tscn"):
		return false
	if not await click("PLAY", "res://Scene/PlayMenu.tscn") or not await click("VS AI", "res://Scene/AIChallenge.tscn"):
		return false
	if not await click("MEDIUM\nRandom opponent. Uses upgrades, keeps its team.", "res://Scene/CharacterSelect.tscn"):
		return false
	current_scene.handle_character_select_timeout()
	if not await reach("res://Scene/Placement.tscn"):
		return false
	check(state.profile_match_id.length() == 32, "Real draft starts unique profile match")
	current_scene.start_round()
	return await reach("res://game.tscn")

func natural_round() -> bool:
	for unit in get_nodes_in_group("Characters"):
		unit.debug_combat_logs = false
	for _frame in range(7200):
		await process_frame
		if state.last_round_winner != 0 and current_scene != null and (current_scene.scene_file_path != "res://game.tscn" or current_scene.combat_over):
			return true
	check(false, "Natural combat failed to finish")
	return false

func run() -> void:
	root.size = Vector2i(1152, 760)
	await process_frame
	profile = root.get_node("PlayerProfile")
	state = root.get_node("GameState")
	if "--reload" in OS.get_cmdline_user_args():
		check(profile.open_profile(reward_path) == OK, "Reload in fresh process")
		check(profile.progress().matches == 1 and profile.progress().lifetime_xp > 0 and profile.progress().nectar > 0, "Earned profile persisted across process restart")
		print("PROFILE_RELOAD ", profile.progress(), " failures=", failures)
		quit(0 if failures == 0 else 1)
		return
	if FileAccess.file_exists(reward_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(reward_path))
	check(profile.open_profile(reward_path) == OK, "Fresh isolated test profile")
	check(profile.progress().level == 1 and profile.progress().nectar == 0 and profile.progress().xp == 0, "New account defaults")
	check(profile.reward_for("medium", 4, 2).xp == 250 and profile.reward_for("medium", 4, 2).nectar == 50, "Exact Medium win formula")
	check(profile.reward_for("medium", 0, 4).xp == 100 and profile.reward_for("medium", 0, 4).nectar == 20, "Exact Medium loss formula")
	check(profile.reward_for("extreme", 4, 0).xp == 310, "Exact Extreme win formula")
	check(profile.settle("invalid", "medium", 3, 2).is_empty(), "Incomplete match earns nothing")
	seed(946)
	if not await start_ai():
		quit(1)
		return
	var abandoned_id: String = state.profile_match_id
	check(await natural_round(), "Natural 4v4 round")
	check(profile.progress().matches == 0, "Round alone earns nothing")
	change_scene_to_file("res://Scene/MainMenu.tscn")
	await reach("res://Scene/MainMenu.tscn")
	check(profile.progress().nectar == 0 and profile.progress().lifetime_xp == 0, "Abandoned match earns nothing")
	seed(291)
	if not await start_ai():
		quit(1)
		return
	check(state.profile_match_id != abandoned_id, "New match cannot reuse abandoned ID")
	var match_id: String = state.profile_match_id
	for _round in range(7):
		check(await natural_round(), "Natural 4v4 round in full match")
		if state.is_match_over():
			break
		check(profile.progress().matches == 0, "No awards during match")
		if not await reach_after_delay("res://Scene/ReplacementSelect.tscn"):
			quit(1)
			return
		state.between_round_time_left = 0.0
		if not await reach_after_delay("res://Scene/Placement.tscn"):
			quit(1)
			return
		state.last_round_winner = 0
		current_scene.start_round()
		if not await reach("res://game.tscn"):
			quit(1)
			return
	check(state.is_match_over() and maxi(state.player_round_wins, state.enemy_round_wins) == 4, "Real best-of-seven reached legal terminal score")
	var wins: int = state.player_round_wins
	var losses: int = state.enemy_round_wins
	var reward: Dictionary = profile.reward_for("medium", wins, losses)
	check(not reward.is_empty(), "Legal result formula")
	var actual: Dictionary = profile.progress()
	check(actual.matches == 1 and actual.lifetime_xp == reward.xp and actual.nectar == reward.nectar, "Actual game.end_match settles completed match once")
	var expected_level := 2 if reward.xp >= 250 else 1
	check(actual.level == expected_level, "Level reflects earned XP")
	check(find_button(current_scene, "MAIN MENU") != null, "Results menu rendered")
	var repeat: Dictionary = state.settle_profile_match()
	check(repeat.get("duplicate", false) and profile.progress() == actual, "Repeated result event is idempotent")
	check(profile.open_profile(reward_path) == OK and profile.progress() == actual, "Reopen save identical")
	check(profile.settle(match_id, "medium", wins, losses).get("duplicate", false), "Duplicate remains safe after reopen")
	check(profile.settle(match_id, "extreme", wins, losses).is_empty(), "Conflicting replay rejected")
	check(await click("MAIN MENU", "res://Scene/MainMenu.tscn"), "Post-match menu navigation")
	var summary: Label = current_scene.find_child("ProfileSummary", true, false)
	check(summary != null and summary.text.contains("%d LOCAL NECTAR" % actual.nectar), "Home wallet reflects completed match")
	check(await click("STORE", "res://Scene/Store.tscn"), "Store navigation")
	summary = current_scene.find_child("ProfileSummary", true, false)
	check(summary != null and summary.text.contains("LEVEL %d" % actual.level), "Store reflects player level")
	state.configure_standard_match()
	state.reset_match()
	state.begin_profile_match()
	state.player_round_wins = 4
	check(state.settle_profile_match().is_empty(), "Non-VS-AI completion no reward")
	check(profile.progress() == actual, "Profile unchanged by custom mode")
	# Separate fixture verifies a win crossing the first level threshold.
	var threshold_path := "user://progression_threshold_fixture.json"
	if FileAccess.file_exists(threshold_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(threshold_path))
	check(profile.open_profile(threshold_path) == OK, "Fresh threshold fixture")
	check(not profile.settle("threshold", "medium", 4, 2).is_empty(), "Winning match formula settles")
	check(profile.progress().level == 2 and profile.progress().xp == 0 and profile.progress().nectar == 50, "250 XP crosses exactly into level 2")
	check(profile.open_profile(reward_path) == OK, "Reopen actual match profile")
	print("PROFILE_REAL_MATCH score=", wins, ":", losses, " progress=", actual, " failures=", failures)
	quit(0 if failures == 0 else 1)

func reach_after_delay(path: String) -> bool:
	for _frame in range(3000):
		await process_frame
		if current_scene != null and current_scene.scene_file_path == path:
			await process_frame
			return true
	check(false, "Delayed scene not reached: " + path)
	return false
