extends "res://tests/balance_benchmark.gd"
## Compare real, offline battles at normal or explicitly previewed pace.
## godot --headless --path . --script res://tests/combat_pace_benchmark.gd -- --pace=0.75 --seed=420
const Stats = preload("res://scripts/combat_statistics.gd")
var preview_pace: float = 1.0

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--pace="):
			preview_pace = arg.trim_prefix("--pace=").to_float()
		elif arg.begins_with("--seed="):
			run_seed = int(arg.trim_prefix("--seed="))
	if preview_pace not in [0.0, 1.0, 0.85, 0.75]:
		push_error("Use 0 (original), 1, 0.85 or 0.75 pace")
		quit(2)
		return
	Engine.max_fps = 60
	var cases: Array[Dictionary] = [
		scenario("mixed", BALANCED_A, BALANCED_B),
		scenario("assassins", ["Zekrin", "Syrra", "Nyzara", "Vexira"], ["Veyra", "Aurex", "Melora", "Tharos"])
	]
	for index in range(cases.size()):
		for swap in [false, true]:
			var result := await play_paced_round(cases[index], swap, run_seed + index)
			if result.is_empty():
				quit(2)
				return
			print("PACE_ROUND ", JSON.stringify(result))
	quit(0)

func play_paced_round(spec: Dictionary, swap: bool, seed_value: int) -> Dictionary:
	seed(seed_value)
	var a := team_from_names(spec.a)
	var b := team_from_names(spec.b)
	var state = root.get_node("GameState")
	state.configure_standard_match()
	state.reset_match()
	state.wins_needed = 1
	state.selected_team.assign(b if swap else a)
	state.enemy_team.assign(a if swap else b)
	state.player_placements = formation(state.selected_team)
	state.enemy_placements = formation(a if swap else b)
	var prior_scale: float = Engine.time_scale
	var game = load("res://game.tscn").instantiate()
	game.combat_preview_pace_override = preview_pace
	root.add_child(game)
	var expected_scale := prior_scale * (preview_pace if preview_pace > 0.0 else 1.0)
	if not is_equal_approx(Engine.time_scale, expected_scale):
		push_error("Expected scoped pace not applied")
		game.queue_free()
		await process_frame
		return {}
	var initial := start_stats(game)
	var latest := {}
	for unit in get_nodes_in_group("Characters"):
		unit.debug_combat_logs = false
	var begin := Time.get_ticks_msec()
	while not game.combat_over and float(Time.get_ticks_msec() - begin) / 1000.0 < 90.0:
		await process_frame
		for unit in get_nodes_in_group("Characters"):
			if unit.get_parent() == game:
				latest[unit.character_data.character_name] = unit.attack_count
	var wall := float(Time.get_ticks_msec() - begin) / 1000.0
	var winner: int = state.get_match_winner()
	var hp := [0, 0]
	var attacks := 0
	for unit in get_nodes_in_group("Characters"):
		if unit.get_parent() == game and unit.is_alive:
			var side: int = unit.team_id - 1
			hp[side] += unit.current_health
	for count in latest.values():
		attacks += int(count)
	if game.combat_over and not is_equal_approx(Engine.time_scale, prior_scale):
		push_error("Pace leaked into result/planning phase")
		game.queue_free()
		await process_frame
		return {}
	var result := {
		"scenario": spec.label, "swapped": swap, "seed": seed_value, "pace": preview_pace,
		"winner_draft": "draw_or_timeout" if winner == 0 else ("A" if (winner == 1) != swap else "B"),
		"wall_seconds": snappedf(wall, 0.01),
		"simulated_seconds": snappedf(game.combat_preview_simulated_seconds, 0.01),
		"observed_attack_starts": attacks, "attack_starts_per_wall_second": snappedf(float(attacks) / maxf(wall, 0.01), 0.01),
		"per_unit_attack_starts": latest, "remaining_hp": hp, "initial_stats": initial,
		"battle_totals": Stats.summary(), "contributors": Stats.contributors.duplicate()
	}
	game.stop_all_combat_processing()
	game.queue_free()
	await process_frame
	if not is_equal_approx(Engine.time_scale, prior_scale):
		push_error("Pace leaked after battle freed")
		return {}
	await create_timer(0.3).timeout
	return result
