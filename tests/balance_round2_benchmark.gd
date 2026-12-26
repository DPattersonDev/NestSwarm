extends "res://tests/balance_benchmark.gd"
## Expanded mirrored faction, role and equal-budget equipment matrix.
## Use --shard=0/4 ... --shard=3/4 to distribute full pairs without overlap.
## godot --headless --path . --script res://tests/balance_round2_benchmark.gd -- --profile=factions --seed=420
const Stats = preload("res://scripts/combat_statistics.gd")
const FACTIONS := {
	"Vesper": ["Veyra", "Tharos", "Aurex", "Melora"],
	"Anttalope": ["Droven", "Kaelor", "Nyxis", "Velkara"],
	"Caraphex": ["Brontis", "Kharvos", "Ignivar", "Aurelia"],
	"Scolyra": ["Mordrax", "Scyrix", "Veltrix", "Thesira"],
	"Formicara": ["Karnyx", "Raxen", "Tarsik", "Myraxa"],
	"Lepidra": ["Vorren", "Mavros", "Solvyr", "Lunara"]
}
const ASSASSINS := ["Zekrin", "Syrra", "Nyzara", "Vexira"]
const ITEMS := ["up_armored", "kinetic_overcharge", "rapid_cycle_mechanism"]
var shard_index: int = 0
var num_shards: int = 1
var caraphex_only := false
var trial_brontis_hp: int = 0

func run() -> void:
	profile = "factions"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--profile="):
			profile = arg.trim_prefix("--profile=")
		elif arg.begins_with("--seed="):
			run_seed = int(arg.trim_prefix("--seed="))
		elif arg.begins_with("--timeout="):
			timeout_seconds = maxf(5.0, arg.trim_prefix("--timeout=").to_float())
		elif arg.begins_with("--shard="):
			var shard := arg.trim_prefix("--shard=").split("/")
			if shard.size() != 2:
				quit(2)
				return
			shard_index = shard[0].to_int()
			num_shards = shard[1].to_int()
		elif arg == "--caraphex-only":
			caraphex_only = true
		elif arg.begins_with("--brontis-hp="):
			trial_brontis_hp = arg.trim_prefix("--brontis-hp=").to_int()
	if profile not in ["factions", "roles", "builds"] or shard_index < 0 or shard_index >= num_shards:
		push_error("Invalid profile or shard")
		quit(2)
		return
	Engine.max_fps = 60
	var cases: Array[Dictionary] = build_cases()
	for index in range(cases.size()):
		var spec := cases[index]
		if caraphex_only and not "Brontis" in spec.a and not "Brontis" in spec.b:
			continue
		if index % num_shards != shard_index:
			continue
		# All equipment conditions use same seed. Faction/role comparisons
		# keep a stable pair seed even when filtered or sharded.
		var seed_value := run_seed if profile == "builds" else run_seed + index
		for swap in [false, true]:
			var result := await play_round2(spec, swap, seed_value)
			if result.is_empty():
				quit(2)
				return
			rounds.append(result)
			print("BALANCE2_ROUND ", JSON.stringify(result))
	print_summary()
	quit(0)

func build_cases() -> Array[Dictionary]:
	var cases: Array[Dictionary] = []
	if profile == "factions":
		var clans := FACTIONS.keys()
		for i in range(clans.size()):
			for j in range(i + 1, clans.size()):
				cases.append(make_case(str(clans[i]), str(clans[j]), FACTIONS[clans[i]], FACTIONS[clans[j]]))
	elif profile == "roles":
		for clan in FACTIONS:
			cases.append(make_case("Assassins", clan, ASSASSINS, FACTIONS[clan]))
	else:
		# Both marksmen receive the same number of legal copies and both
		# teams remain otherwise untouched. This isolates comparable builds.
		for left in ITEMS:
			for right in ITEMS:
				cases.append(make_case(left, right, BALANCED_A, BALANCED_B, {"Veltrix": [left, left]}, {"Nyxis": [right, right]}))
	return cases

func make_case(a_label: String, b_label: String, a: Array, b: Array, gear_a: Dictionary = {}, gear_b: Dictionary = {}) -> Dictionary:
	return {"label": a_label + " vs " + b_label, "a_label": a_label, "b_label": b_label, "a": a, "b": b, "upgrades_a": gear_a, "upgrades_b": gear_b}

func trial_team(names: Array) -> Array[CharacterData]:
	var team := team_from_names(names)
	if trial_brontis_hp > 0:
		for i in range(team.size()):
			if team[i].character_name == "Brontis":
				team[i] = team[i].duplicate() as CharacterData
				team[i].max_health = trial_brontis_hp
	return team

func seeded_formation(team: Array[CharacterData], seed_value: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var lanes := [0, 1, 2, 3]
	for i in range(3, 0, -1):
		var j := rng.randi_range(0, i)
		var saved: int = lanes[i]
		lanes[i] = lanes[j]
		lanes[j] = saved
	var cells := {}
	for i in range(team.size()):
		var unit := team[i]
		var depth := 2
		match unit.class_role:
			"Vanguard": depth = 3
			"Marksman": depth = 0
			"Support": depth = 1
		cells[unit.character_name] = Vector2i(lanes[i], depth)
	return cells

func play_round2(spec: Dictionary, swap: bool, seed_value: int) -> Dictionary:
	seed(seed_value)
	var a := trial_team(spec.a)
	var b := trial_team(spec.b)
	if a.size() != 4 or b.size() != 4:
		push_error("Invalid draft pair")
		return {}
	var state = root.get_node("GameState")
	state.configure_standard_match()
	state.reset_match()
	state.wins_needed = 1
	state.selected_team.assign(b if swap else a)
	state.enemy_team.assign(a if swap else b)
	var formation_a := seeded_formation(a, seed_value)
	var formation_b := seeded_formation(b, seed_value)
	state.player_placements = formation_b if swap else formation_a
	state.enemy_placements = formation_a if swap else formation_b
	state.character_upgrades = materialize_equipment(spec.upgrades_b if swap else spec.upgrades_a)
	state.enemy_character_upgrades = materialize_equipment(spec.upgrades_a if swap else spec.upgrades_b)
	var game = load("res://game.tscn").instantiate()
	root.add_child(game)
	var initial := start_stats(game)
	if initial.size() != 8:
		push_error("Battle failed to spawn eight characters")
		game.queue_free()
		await process_frame
		return {}
	for unit in get_nodes_in_group("Characters"):
		unit.debug_combat_logs = false
	var begin := Time.get_ticks_msec()
	var latest := {}
	while not game.combat_over and float(Time.get_ticks_msec() - begin) / 1000.0 < timeout_seconds:
		await process_frame
		for unit in get_nodes_in_group("Characters"):
			if unit.get_parent() == game:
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
		"scenario": spec.label, "a_label": spec.a_label, "b_label": spec.b_label,
		"seed": seed_value, "swapped": swap, "trial_brontis_hp": trial_brontis_hp,
		"upgrades_a": spec.upgrades_a, "upgrades_b": spec.upgrades_b,
		"team_1": names_for(state.selected_team), "team_2": names_for(a if swap else b),
		"formation_a": str(formation_a), "formation_b": str(formation_b),
		"winner_side": winner, "winner_draft": "draw_or_timeout" if winner == 0 else ("A" if (winner == 1) != swap else "B"),
		"seconds": snappedf(float(Time.get_ticks_msec() - begin) / 1000.0, 0.01),
		"survivors": survivors, "remaining_hp": remaining_hp,
		"initial_stats": initial, "observed_attack_starts": latest, "battle_totals": Stats.summary()
	}
	game.stop_all_combat_processing()
	game.queue_free()
	await process_frame
	await create_timer(0.3).timeout
	return result
