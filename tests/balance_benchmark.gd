extends SceneTree
## Headless balance benchmark using the actual game.tscn, combat actors,
## upgrades and hex navigation. No simplified damage simulator.
## godot --headless --path . --script res://tests/balance_benchmark.gd -- --profile=baseline
const CATALOG = preload("res://scripts/character_catalog.gd")
const BALANCED_A := ["Mordrax", "Thesira", "Tharos", "Veltrix"]
const BALANCED_B := ["Brontis", "Kaelor", "Melora", "Nyxis"]
var roster: Array[CharacterData] = []
var rounds: Array[Dictionary] = []
var timeout_seconds: float = 60.0
var run_seed: int = 420
var profile := "baseline"

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--profile="):
			profile = arg.trim_prefix("--profile=")
		elif arg.begins_with("--seed="):
			run_seed = int(arg.trim_prefix("--seed="))
		elif arg.begins_with("--timeout="):
			timeout_seconds = maxf(5.0, float(arg.trim_prefix("--timeout=")))
	if profile not in ["baseline", "equipment", "sample", "reach"]:
		push_error("Unknown benchmark profile: " + profile)
		quit(2)
		return
	roster = CATALOG.roster()
	if roster.size() != 30:
		push_error("Expected full 30-unit roster")
		quit(2)
		return
	Engine.max_fps = 60
	var scenarios: Array[Dictionary] = []
	if profile == "baseline":
		scenarios = [
			scenario("mixed teams", BALANCED_A, BALANCED_B),
			scenario("ranged concentration", ["Aurex", "Ignivar", "Solvyr", "Tarsik"], ["Veyra", "Droven", "Karnyx", "Vorren"]),
			scenario("assassin concentration", ["Zekrin", "Syrra", "Nyzara", "Vexira"], ["Veyra", "Aurex", "Melora", "Tharos"]),
			scenario("faction contrast", ["Mordrax", "Scyrix", "Veltrix", "Thesira"], ["Brontis", "Kharvos", "Ignivar", "Aurelia"])
		]
	elif profile == "equipment":
		scenarios = [scenario("control", BALANCED_A, BALANCED_B)]
		for id in ["up_armored", "kinetic_overcharge", "rapid_cycle_mechanism"]:
			scenarios.append(scenario(id + " x2", BALANCED_A, BALANCED_B, {"Veltrix": [id, id]}))
	elif profile == "reach":
		scenarios = [
			scenario("reach control", BALANCED_A, BALANCED_B),
			scenario("long reach trial", BALANCED_A, BALANCED_B, {}, {"Veltrix": 4, "Thesira": 3}),
			scenario("short reach trial", BALANCED_A, BALANCED_B, {}, {"Veltrix": 2, "Thesira": 1})
		]
	else:
		# Deterministic seeded samples are disjoint; each draft reruns on both sides.
		seed(run_seed)
		for index in range(8):
			var names: Array[String] = []
			for data in roster:
				names.append(data.character_name)
			names.shuffle()
			scenarios.append(scenario("sample %d" % index, names.slice(0, 4), names.slice(4, 8)))
	for index in range(scenarios.size()):
		var spec: Dictionary = scenarios[index]
		for swap in [false, true]:
			var scenario_seed := run_seed if profile in ["equipment", "reach"] else run_seed + index
			var result: Dictionary = await play_round(spec, swap, scenario_seed)
			if result.is_empty():
				quit(2)
				return
			rounds.append(result)
			print("BALANCE_ROUND ", JSON.stringify(result))
	print_summary()
	quit(0)

func scenario(label: String, a: Array, b: Array, upgrades_a: Dictionary = {}, reach_a: Dictionary = {}) -> Dictionary:
	return {"label": label, "a": a, "b": b, "upgrades_a": upgrades_a, "reach_a": reach_a}

func team_from_names(names: Array, reach_override: Dictionary = {}) -> Array[CharacterData]:
	var team: Array[CharacterData] = []
	for character_name in names:
		var data := load("res://Data/%s.tres" % character_name) as CharacterData
		if data == null:
			return []
		if reach_override.has(character_name):
			# Trial resource is isolated; never mutate the cached roster resource.
			data = data.duplicate() as CharacterData
			data.attack_reach_hexes = int(reach_override[character_name])
		team.append(data)
	return team

func formation(team: Array[CharacterData]) -> Dictionary:
	var cells := {}
	for lane in range(team.size()):
		var unit := team[lane]
		var depth := 2
		match unit.class_role:
			"Vanguard": depth = 3
			"Marksman": depth = 0
			"Support": depth = 1
		cells[unit.character_name] = Vector2i(lane, depth)
	return cells

func materialize_equipment(ids_by_name: Dictionary) -> Dictionary:
	var loadout := {}
	var database = root.get_node("UpgradeDatabase")
	for character_name in ids_by_name:
		var effects: Array = []
		for id in ids_by_name[character_name]:
			for item in database.equipment:
				if item.id == id:
					effects.append(item.duplicate(true))
					break
		loadout[character_name] = effects
	return loadout

func names_for(team: Array[CharacterData]) -> Array[String]:
	var names: Array[String] = []
	for data in team:
		names.append(data.character_name)
	return names

func start_stats(game: Node) -> Dictionary:
	var stats := {}
	for unit in get_nodes_in_group("Characters"):
		if unit.get_parent() != game:
			continue
		var data: CharacterData = unit.character_data
		stats[data.character_name] = {
			"side": unit.team_id, "class": data.class_role, "faction": data.faction,
			"max_hp": unit.max_health, "damage": unit.damage,
			"base_range_stat": data.attack_range, "natural_hexes": unit.get_natural_attack_hexes(),
			"range_hexes": unit.get_attack_range_hexes(), "attack_cooldown": unit.get_current_attack_cooldown()
		}
	return stats

func play_round(spec: Dictionary, swap: bool, seed_value: int) -> Dictionary:
	seed(seed_value)
	var a := team_from_names(spec.a, spec.reach_a)
	var b := team_from_names(spec.b)
	if a.size() != 4 or b.size() != 4:
		push_error("Invalid benchmark roster")
		return {}
	var state = root.get_node("GameState")
	state.configure_standard_match()
	state.reset_match()
	state.wins_needed = 1
	state.selected_team.assign(b if swap else a)
	state.enemy_team.assign(a if swap else b)
	state.player_placements = formation(state.selected_team)
	state.enemy_placements = formation(a if swap else b)
	var upgrades := materialize_equipment(spec.upgrades_a)
	if swap:
		state.enemy_character_upgrades = upgrades
	else:
		state.character_upgrades = upgrades
	var game = load("res://game.tscn").instantiate()
	root.add_child(game)
	var initial_stats := start_stats(game)
	if initial_stats.size() != 8:
		push_error("Real battle did not spawn all eight characters")
		game.queue_free()
		await process_frame
		return {}
	for unit in get_nodes_in_group("Characters"):
		unit.debug_combat_logs = false
	var begin := Time.get_ticks_msec()
	var latest := {}
	# Retain the last observed attack start count even after a defeated unit
	# frees itself. This is not damage dealt or landed attacks.
	while not game.combat_over and float(Time.get_ticks_msec() - begin) / 1000.0 < timeout_seconds:
		await process_frame
		for unit in get_nodes_in_group("Characters"):
			if unit.get_parent() != game:
				continue
			latest[unit.character_data.character_name] = unit.attack_count
	var winner: int = state.get_match_winner()
	var remaining_hp := [0, 0]
	var survivors := [0, 0]
	for unit in get_nodes_in_group("Characters"):
		if unit.get_parent() == game and unit.is_alive:
			var side: int = unit.team_id - 1
			remaining_hp[side] += unit.current_health
			survivors[side] += 1
	var result := {
		"scenario": spec.label, "seed": seed_value, "swapped": swap,
		"reach_overrides": spec.reach_a,
		"team_1": names_for(state.selected_team), "team_2": names_for(a if swap else b),
		"winner_side": winner, "winner_draft": "draw_or_timeout" if winner == 0 else ("A" if (winner == 1) != swap else "B"),
		"seconds": snappedf(float(Time.get_ticks_msec() - begin) / 1000.0, 0.01),
		"survivors": survivors, "remaining_hp": remaining_hp,
		"initial_stats": initial_stats, "observed_attack_starts": latest
	}
	game.stop_all_combat_processing()
	game.queue_free()
	await process_frame
	# Pending projectile/animation awaits must clear before another round.
	await create_timer(0.3).timeout
	return result

func print_summary() -> void:
	var counters := {"A": 0, "B": 0, "draw_or_timeout": 0}
	var side_wins := {"1": 0, "2": 0}
	var unit_results := {}
	for result in rounds:
		counters[result.winner_draft] += 1
		if result.winner_side > 0:
			side_wins[str(result.winner_side)] += 1
		for name in result.initial_stats:
			if not unit_results.has(name):
				unit_results[name] = {"rounds": 0, "wins": 0, "timeouts": 0}
			var unit: Dictionary = unit_results[name]
			unit.rounds += 1
			if result.winner_side == 0:
				unit.timeouts += 1
			elif result.initial_stats[name].side == result.winner_side:
				unit.wins += 1
	print("BALANCE_SUMMARY ", JSON.stringify({
		"profile": profile, "rounds": rounds.size(), "draft_wins": counters,
		"side_wins": side_wins, "unit_results": unit_results
	}))
