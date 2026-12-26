extends "res://tests/balance_round2_benchmark.gd"
## Nyzara controlled comparison: fixed three allies, fixed opponent, mirrored sides,
## same formation seed and equal equipment count. Uses actual game actors + telemetry.
const CORE := ["Brontis", "Ignivar", "Virex"]
const VARIANTS := ["Nyzara", "Syrra", "Zekrin", "Noctren", "Vexira"]
const OPPONENTS := {
	"rival_tank": ["Mordrax", "Kaelor", "Myraxa", "Solvyr"],
	"ant_counter": ["Droven", "Kaelor", "Nyxis", "Velkara"]
}
const OPP_MARKSMAN := {"rival_tank": "Solvyr", "ant_counter": "Nyxis"}
var trial_interval: float = 0.0

func run() -> void:
	profile = "variants"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--profile="):
			profile = arg.trim_prefix("--profile=")
		elif arg.begins_with("--seed="):
			run_seed = arg.trim_prefix("--seed=").to_int()
		elif arg.begins_with("--shard="):
			var parts := arg.trim_prefix("--shard=").split("/")
			if parts.size() != 2:
				quit(2)
				return
			shard_index = parts[0].to_int()
			num_shards = parts[1].to_int()
		elif arg.begins_with("--nyzara-interval="):
			trial_interval = arg.trim_prefix("--nyzara-interval=").to_float()
	if profile not in ["variants", "base", "gear", "logged", "late", "ai_diagnostics"] or shard_index < 0 or shard_index >= num_shards:
		push_error("Invalid study profile/shard")
		quit(2)
		return
	Engine.max_fps = 60
	if profile == "ai_diagnostics":
		diagnose_ai_choices()
		quit(0)
		return
	var cases: Array[Dictionary] = []
	if profile in ["logged", "late"]:
		# The real M1 opening rosters; opponent gear and formations are controlled
		# fixtures, not a claim to reconstruct David's unknown actual choices.
		var candidates := ["Nyzara", "Syrra", "Noctren"] if profile == "logged" else ["Nyzara", "Syrra"]
		for candidate in candidates:
			var cards := ["up_armored", "up_armored"] if profile == "logged" else ["up_armored", "kinetic_overcharge", "targeting_system", "up_armored"]
			var counter_cards := ["kinetic_overcharge", "kinetic_overcharge"] if profile == "logged" else cards.duplicate()
			cases.append({"candidate": candidate, "counter": "logged_m1", "item": "armor2" if profile == "logged" else "late4",
				"a": ["Ignivar", "Mordrax", "Virex", candidate], "b": ["Droven", "Veyra", "Nyxis", "Tarsik"],
				"upgrades_a": {candidate: cards}, "upgrades_b": {"Nyxis": counter_cards}})
	for counter in OPPONENTS:
		if profile == "variants":
			for candidate in VARIANTS:
				cases.append(study_case(candidate, counter, "up_armored"))
		elif profile == "base":
			for candidate in ["Nyzara", "Syrra", "Noctren"]:
				cases.append(study_case(candidate, counter, "none"))
		elif profile == "gear":
			for candidate in ["Nyzara", "Syrra"]:
				for item in ["kinetic_overcharge", "rapid_cycle_mechanism"]:
					cases.append(study_case(candidate, counter, item))
	for index in range(cases.size()):
		if index % num_shards != shard_index:
			continue
		var spec := cases[index]
		# Keep the exact rival/formation seed constant across variants/builds.
		var case_seed := run_seed if spec.counter == "rival_tank" else run_seed + 1
		for swap in [false, true]:
			var result := await study_round(spec, swap, case_seed)
			if result.is_empty():
				quit(2)
				return
			print("NYZARA_STUDY_ROUND ", JSON.stringify(result))
	quit(0)

func study_case(candidate: String, counter: String, item: String) -> Dictionary:
	var team := CORE.duplicate()
	team.append(candidate)
	var a_gear := {}
	var b_gear := {}
	if item != "none":
		a_gear[candidate] = [item, item]
		# Always equal budget: exactly two legal equipment cards per team.
		# Opponent gear remains fixed (two damage) across A-side gear trials.
		b_gear[OPP_MARKSMAN[counter]] = ["kinetic_overcharge", "kinetic_overcharge"]
	return {"candidate": candidate, "counter": counter, "item": item, "a": team,
		"b": OPPONENTS[counter], "upgrades_a": a_gear, "upgrades_b": b_gear}

func study_team(names: Array) -> Array[CharacterData]:
	var team := team_from_names(names)
	if trial_interval > 0.0:
		for index in range(team.size()):
			if team[index].character_name == "Nyzara":
				team[index] = team[index].duplicate() as CharacterData
				team[index].attack_cooldown = trial_interval
	return team

func study_round(spec: Dictionary, swap: bool, seed_value: int) -> Dictionary:
	seed(seed_value)
	var a := study_team(spec.a)
	var b := study_team(spec.b)
	if a.size() != 4 or b.size() != 4:
		push_error("Study roster failed to load")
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
		push_error("Study battle did not spawn 8 units")
		game.queue_free()
		await process_frame
		return {}
	var candidate_node: Node = null
	for unit in get_nodes_in_group("Characters"):
		unit.debug_combat_logs = false
		if unit.get_character_name() == spec.candidate:
			candidate_node = unit
	var target_samples := {}
	var latest := {}
	var last_alive_seconds := 0.0
	var last_hp := 0
	var begin := Time.get_ticks_msec()
	while not game.combat_over and float(Time.get_ticks_msec() - begin) / 1000.0 < timeout_seconds:
		await process_frame
		for unit in get_nodes_in_group("Characters"):
			if unit.get_parent() == game:
				latest[unit.get_character_name()] = unit.attack_count
		if is_instance_valid(candidate_node) and candidate_node.is_alive:
			last_alive_seconds = float(Time.get_ticks_msec() - begin) / 1000.0
			last_hp = candidate_node.current_health
			if is_instance_valid(candidate_node.target):
				var target_name: String = candidate_node.target.get_character_name()
				target_samples[target_name] = int(target_samples.get(target_name, 0)) + 1
	var seconds := float(Time.get_ticks_msec() - begin) / 1000.0
	var winner: int = state.get_match_winner()
	var remaining_hp := [0, 0]
	for unit in get_nodes_in_group("Characters"):
		if unit.get_parent() == game and unit.is_alive:
			remaining_hp[unit.team_id - 1] += unit.current_health
	var side := 2 if swap else 1
	var credit_key := "%d:%s" % [side, spec.candidate]
	# This existing telemetry combines attributed actual HP damage + effective
	# healing. It is not raw printed attack damage and does not include shields.
	var contributor: int = int(Stats.contributors.get(credit_key, 0))
	var result := {
		"profile": profile, "candidate": spec.candidate, "counter": spec.counter,
		"item": spec.item, "seed": seed_value, "swapped": swap,
		"trial_nyzara_interval": trial_interval,
		"winner_a": winner == side, "timeout": winner == 0,
		"seconds": snappedf(seconds, 0.01), "remaining_hp_a": remaining_hp[side - 1],
		"remaining_hp_b": remaining_hp[2 - side], "candidate_stats": initial[spec.candidate],
		"candidate_attributed_hp_contribution": contributor,
		"candidate_attack_starts": latest.get(spec.candidate, 0),
		"candidate_survived": is_instance_valid(candidate_node) and candidate_node.is_alive,
		"candidate_last_alive_seconds": snappedf(last_alive_seconds, 0.01),
		"candidate_last_alive_hp": last_hp, "candidate_target_samples": target_samples,
		"all_contributors": Stats.contributors.duplicate(), "battle_totals": Stats.summary(),
		"team_a": names_for(a), "team_b": names_for(b)
	}
	game.stop_all_combat_processing()
	game.queue_free()
	await process_frame
	await create_timer(0.3).timeout
	return result

func diagnose_ai_choices() -> void:
	var state = root.get_node("GameState")
	var ai = root.get_node("AIOpponent")
	var database = root.get_node("UpgradeDatabase")
	for counter in OPPONENTS:
		for candidate in VARIANTS:
			state.configure_ai_challenge("extreme")
			state.reset_match()
			var spec := study_case(candidate, counter, "none")
			state.selected_team.assign(study_team(spec.b))
			state.enemy_team.assign(study_team(spec.a))
			var data: CharacterData = database.get_character_data(candidate)
			var picks := []
			for pick in range(4):
				var pool: Array = database.get_upgrade_pool(candidate, true)
				var scores := {}
				for item in pool:
					scores[item.id] = snappedf(ai.score_upgrade(data, item), 0.01)
				var selected: Dictionary = ai.choose_strategic_upgrade(data, pool)
				if selected.is_empty():
					break
				picks.append({"id": selected.id, "score": scores[selected.id], "all_scores": scores})
				if not state.enemy_character_upgrades.has(candidate):
					state.enemy_character_upgrades[candidate] = []
				state.enemy_character_upgrades[candidate].append(selected.duplicate(true))
			print("NYZARA_AI_CHOICES ", JSON.stringify({"candidate": candidate, "counter": counter, "picks": picks}))
	state.configure_standard_match()
	state.reset_match()
