extends SceneTree
const Pace = preload("res://scripts/combat_pace_preview.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func make_battle(pace: float, pvp := false):
	var game = load("res://game.tscn").instantiate()
	if pvp:
		game.set_script(load("res://scripts/pvp_battle.gd"))
	game.combat_preview_pace_override = pace
	root.add_child(game)
	return game

func setup_state() -> void:
	var state = root.get_node("GameState")
	state.configure_standard_match()
	state.reset_match()
	state.wins_needed = 1
	for name in ["Mordrax", "Thesira", "Tharos", "Veltrix"]:
		state.selected_team.append(load("res://Data/%s.tres" % name))
	for name in ["Brontis", "Kaelor", "Melora", "Nyxis"]:
		state.enemy_team.append(load("res://Data/%s.tres" % name))

func run() -> void:
	var original := Engine.time_scale
	Engine.time_scale = 1.2
	check(Pace.begin(999, 0.75), "Explicit preview scope did not start")
	check(is_equal_approx(Engine.time_scale, 0.9), "Preview must scale prior engine value")
	var clock_before := Pace.now(999)
	Pace.advance(999, 0.25)
	check(is_equal_approx(Pace.now(999) - clock_before, 0.25), "Combat timestamps do not advance by game-time delta")
	Pace.restore(998)
	check(is_equal_approx(Engine.time_scale, 0.9), "Non-owner cleared a battle scope")
	Pace.restore(999)
	check(is_equal_approx(Engine.time_scale, 1.2), "Previous time scale not restored")
	Engine.time_scale = original
	# Actual difficulty menu selection: starts at 100%, stores 75% for future
	# rounds, but does not change engine time during the draft.
	var menu = load("res://Scene/AIChallenge.tscn").instantiate()
	root.add_child(menu)
	current_scene = menu
	var picker: OptionButton = menu.find_child("CombatPacePicker", true, false)
	check(picker != null and picker.item_count == 3 and picker.selected == 0, "Pace picker defaults to normal")
	if picker != null:
		picker.select(2)
	menu._on_difficulty_selected("easy")
	await process_frame
	await process_frame
	var match_state = root.get_node("GameState")
	check(is_equal_approx(match_state.ai_combat_preview_pace, 0.75), "Menu did not persist selected pace")
	check(is_equal_approx(Engine.time_scale, original), "Draft menu time was scaled")
	match_state.reset_match()
	check(is_equal_approx(match_state.ai_combat_preview_pace, 0.75), "Match reset discarded selected pace")
	if is_instance_valid(current_scene):
		current_scene.queue_free()
		await process_frame
	setup_state()
	check(is_equal_approx(match_state.ai_combat_preview_pace, 1.0), "Standard match inherited AI preview")
	match_state.configure_ai_challenge("easy", 0.75)
	var battle = make_battle(0.0)
	check(is_equal_approx(Engine.time_scale, original * 0.75), "Debug local battle did not opt in")
	await physics_frame
	await physics_frame
	check(battle.combat_preview_simulated_seconds > 0.0, "Battle simulation clock did not advance")
	battle.end_round(1)
	check(is_equal_approx(Engine.time_scale, original), "Result phase retains slowed time")
	battle.queue_free()
	await process_frame
	setup_state()
	battle = make_battle(0.85)
	check(is_equal_approx(Engine.time_scale, original * 0.85), "Second preview failed")
	battle.stop_all_combat_processing()
	battle.queue_free()
	await process_frame
	check(is_equal_approx(Engine.time_scale, original), "Early battle exit did not restore")
	setup_state()
	battle = make_battle(0.75, true)
	check(is_equal_approx(Engine.time_scale, original), "Network host must never use preview pace")
	battle.stop_all_combat_processing()
	battle.queue_free()
	await process_frame
	setup_state()
	var state = root.get_node("GameState")
	state.start_between_round_phase()
	battle = make_battle(0.75)
	check(is_equal_approx(Engine.time_scale, original), "Planning phase must not use preview pace")
	battle.stop_all_combat_processing()
	battle.queue_free()
	await process_frame
	state.reset_match()
	print("Combat pace smoke: ", failures, " failures")
	quit(0 if failures == 0 else 1)
