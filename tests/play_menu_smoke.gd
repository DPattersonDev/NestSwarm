extends SceneTree
var failures := 0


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


func click(caption: String, expected_scene: String) -> bool:
	var button := find_button(current_scene, caption)
	if button == null or button.disabled:
		check(false, "Missing or disabled action: " + caption)
		return false
	button.pressed.emit()
	await process_frame
	await process_frame
	var reached := current_scene != null and current_scene.scene_file_path == expected_scene
	check(reached, "Navigation to " + expected_scene)
	return reached


func run() -> void:
	change_scene_to_file("res://Scene/MainMenu.tscn")
	await process_frame
	await process_frame
	if not await click("PLAY", "res://Scene/PlayMenu.tscn"):
		quit(1)
		return
	if not await click("VS AI", "res://Scene/AIChallenge.tscn"):
		quit(1)
		return
	check(find_button(current_scene, "EASY\nChoose your opponent. No AI upgrades.") != null, "AI difficulty choices preserved")
	if not await click("BACK TO PLAY", "res://Scene/PlayMenu.tscn"):
		quit(1)
		return
	if not await click("CASUAL PVP", "res://Scene/PrivatePvp.tscn"):
		quit(1)
		return
	check(find_button(current_scene, "Host Match") != null and find_button(current_scene, "Join Match") != null, "Existing casual host/join actions preserved")
	if not await click("Back to Play", "res://Scene/PlayMenu.tscn"):
		quit(1)
		return
	if not await click("RANKED • IN DEVELOPMENT", "res://Scene/Ranked.tscn"):
		quit(1)
		return
	var matchmaking := find_button(current_scene, "FIND MATCH • UNAVAILABLE")
	check(matchmaking != null and matchmaking.disabled, "Ranked queue cannot start without backend")
	if not await click("BACK", "res://Scene/PlayMenu.tscn"):
		quit(1)
		return
	if not await click("BACK", "res://Scene/MainMenu.tscn"):
		quit(1)
		return
	if not await click("STORE", "res://Scene/Store.tscn"):
		quit(1)
		return
	if not await click("BACK", "res://Scene/MainMenu.tscn"):
		quit(1)
		return
	if not await click("PLAY", "res://Scene/PlayMenu.tscn"):
		quit(1)
		return
	if not await click("LOCAL CUSTOM MATCH", "res://Scene/CharacterSelect.tscn"):
		quit(1)
		return
	check(not root.get_node("GameState").ai_challenge_active, "Custom match is not configured as AI challenge")
	print("Play menu smoke: %s" % ("PASS" if failures == 0 else "FAIL"))
	quit(0 if failures == 0 else 1)
