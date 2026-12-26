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
	setup_state()
	var battle = make_battle(0.75)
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
