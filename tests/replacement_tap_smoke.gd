extends SceneTree

var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)

func mouse(at: Vector2, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = down
	event.position = at
	event.global_position = at
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	root.push_input(event, true)
	await process_frame

func motion(at: Vector2, from: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = at
	event.global_position = at
	event.relative = at - from
	event.button_mask = MOUSE_BUTTON_MASK_LEFT
	root.push_input(event, true)
	await process_frame

func touch(at: Vector2, down: bool, cancelled: bool = false) -> void:
	var event := InputEventScreenTouch.new()
	event.position = root.get_final_transform() * at
	event.index = 0
	event.pressed = down
	event.canceled = cancelled
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await process_frame
	await process_frame

func center(node: Control) -> Vector2:
	return node.get_global_rect().get_center()

func run() -> void:
	var mobile := "--mobile-round-test" in OS.get_cmdline_user_args()
	root.size = Vector2i(844, 340) if mobile else Vector2i(1536, 864)
	await process_frame
	var state = root.get_node("GameState")
	state.configure_ai_challenge("medium")
	state.reset_match()
	for name in ["Veyra", "Aurex", "Mavros", "Veltrix"]:
		state.selected_team.append(load("res://Data/%s.tres" % name))
	state.start_between_round_phase()
	change_scene_to_file("res://Scene/ReplacementSelect.tscn")
	await scene_changed
	await process_frame
	var screen = current_scene
	check(screen.phone_round == mobile, "Wrong layout")
	check(screen.pending_sacrifice_index == -1 and screen.confirm_button.disabled, "Initial inspection armed an offer")
	var a := center(screen.avatar_nodes[0])
	var b := center(screen.avatar_nodes[1])
	var altar := center(screen.altar)
	var completed: Array[int] = []
	for avatar in screen.avatar_nodes:
		avatar.tapped.connect(func(index: int): completed.append(index))
	await mouse(a, true)
	check(screen.pending_sacrifice_index == -1, "Pointer down offered")
	await mouse(a, false)
	check(screen.pending_sacrifice_index == 0 and completed == [0], "Mouse tap must offer exactly once")
	await touch(b, true)
	check(screen.pending_sacrifice_index != 1, "Touch down offered")
	await touch(b, false)
	check(screen.pending_sacrifice_index == 1 and completed == [0, 1], "Touch must swap exactly once")
	check(screen.offered_portrait.visible and screen.offered_portrait.texture == state.selected_team[1].battle_texture and screen.avatar_nodes[0].portrait.visible and not screen.avatar_nodes[1].portrait.visible, "Swapped altar portrait incorrect")
	check(state.retired_character_names.is_empty(), "Tap retired character without confirmation")
	screen._on_back_pressed()
	check(screen.pending_sacrifice_index == -1 and screen.confirm_button.disabled and not screen.offered_portrait.visible, "Back must clear without retirement")
	# Back reconstructs avatar nodes.
	a = center(screen.avatar_nodes[0])
	await touch(a, true)
	await touch(a, false, true)
	check(screen.pending_sacrifice_index == -1, "Cancelled touch offered")
	await mouse(a, true)
	await motion(a + Vector2(40, 0), a)
	await motion(a, a + Vector2(40, 0))
	await mouse(a, false)
	check(screen.pending_sacrifice_index == -1, "Drag returned to avatar offered")
	await mouse(a, true)
	await motion(altar, a)
	await mouse(altar, false)
	check(screen.pending_sacrifice_index == 0, "Actual mouse drop on altar failed")
	check(state.retired_character_names.is_empty(), "Drag retired character")
	await touch(b, true)
	await touch(b, false)
	check(screen.pending_sacrifice_index == 1, "Touch must replace mouse drop")
	if "--confirm-tap-test" in OS.get_cmdline_user_args():
		var confirm := center(screen.phone_confirm if mobile else screen.confirm_button)
		await mouse(confirm, true)
		await mouse(confirm, false)
		check(screen.replacement_stage and screen.replacement_choices.size() == 4, "Explicit confirm did not enter recruitment")
		check(state.retired_character_names == ["Aurex"] and state.sacrificed_character_name == "Aurex", "Explicit confirm retired wrong character")
		print("REPLACEMENT TAP CONFIRM failures=", failures, " mobile=", mobile)
		quit(1 if failures else 0)
		return
	state.between_round_time_left = 0.0
	await process_frame
	if current_scene == screen:
		await scene_changed
	check(current_scene.scene_file_path == "res://Scene/UpgradeSelect.tscn", "Expiry didn't skip")
	check(state.retired_character_names.is_empty() and state.selected_team[1].character_name == "Aurex", "Expiry retired offered character")
	print("REPLACEMENT TAP failures=", failures, " mobile=", mobile)
	quit(1 if failures else 0)
