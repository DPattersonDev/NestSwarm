extends SceneTree
# Run: godot --headless --path . --script res://tests/ai_extreme_smoke.gd
const Layout = preload("res://scripts/board_layout.gd")
const Catalog = preload("res://scripts/character_catalog.gd")
var failures := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func _initialize() -> void:
	call_deferred("run")

func _names(team: Array) -> Array[String]:
	var names: Array[String] = []
	for member in team:
		names.append(member.character_name)
	return names

func _check_loadout(state: Node, db: Node, name: String, budget: int) -> void:
	var upgrades: Array = state.enemy_character_upgrades.get(name, [])
	check(upgrades.size() == budget, "%s must have exactly %d cards" % [name, budget])
	var counts: Dictionary = {}
	for upgrade in upgrades:
		var id: String = upgrade["id"]
		counts[id] = int(counts.get(id, 0)) + 1
		var copies := 1
		for item in db.equipment:
			if item["id"] == id:
				copies = int(item["max_copies"])
		check(int(counts[id]) <= copies, "Illegal upgrade copies: " + id)
		var valid := false
		for item in db.equipment:
			if item["id"] == id:
				valid = true
		var data := db.get_character_data(name) as CharacterData
		for ability in db.class_upgrades.get(data.class_role, []):
			if ability["id"] == id:
				valid = true
		var special: Dictionary = db.get_special(name)
		if special.get("id", "") == id:
			valid = true
		check(valid, "Invalid class or character upgrade: " + id)

func run() -> void:
	await process_frame
	seed(997)
	var state = root.get_node("GameState")
	var ai = root.get_node("AIOpponent")
	var db = root.get_node("UpgradeDatabase")
	var synergy = root.get_node("SynergyManager")
	state.configure_ai_challenge("extreme")
	state.reset_match()
	var roster := Catalog.roster()
	for name in ["Mordrax", "Thesira", "Tharos", "Nyxis"]:
		state.selected_team.append(db.get_character_data(name))
	var start_usec := Time.get_ticks_usec()
	var draft: Array = ai.create_counter_team(state.selected_team, roster)
	print("EXTREME DRAFT ", _names(draft), " (", float(Time.get_ticks_usec() - start_usec) / 1000.0, " ms)")
	check(draft.size() == 4, "Draft must have four")
	var player_names := _names(state.selected_team)
	var draft_names := _names(draft)
	check(_names(ai.create_counter_team(state.selected_team, roster)) == draft_names, "Same roster and opponent should produce same strategic draft")
	for name in draft_names:
		check(name not in player_names and draft_names.count(name) == 1, "Draft includes blocked or duplicate hero")
	var seen_synergies: Dictionary = synergy.get_active_faction_synergies(draft)
	var roles: Dictionary = synergy.get_active_class_synergies(draft)
	check(not seen_synergies.is_empty() or not roles.is_empty(), "Draft should capitalize on synergies")
	var formation: Dictionary = ai.create_counter_formation(draft)
	check(formation.size() == 4, "Formation must place all four")
	for name in formation:
		check(Layout.is_valid(formation[name], true) and formation.values().count(formation[name]) == 1, "Invalid or duplicate placement")

	# Use the actual game scene, rather than manually awarding first-round upgrades.
	# game.gd initializes the extreme opponent, formation, saved loadouts and units.
	var game = load("res://game.tscn").instantiate()
	root.add_child(game)
	await process_frame
	check(_names(state.enemy_team) == draft_names, "Actual game entry point must use Extreme draft")
	check(state.enemy_placements.size() == 4, "Game must create real formation")
	for name in draft_names:
		_check_loadout(state, db, name, 1)
	ai.ensure_initial_upgrades()
	for name in draft_names:
		_check_loadout(state, db, name, 1)
	game.queue_free()
	await process_frame

	# Five consecutive between-round phases with losses mixed with a win. Each loss
	# changes a legal hero; the replacement gets exactly the standard catch-up count.
	for round_index in range(1, 6):
		state.current_round = round_index
		var lost := round_index != 3
		state.last_round_winner = 1 if lost else 2
		var previous := _names(state.enemy_team)
		state.start_between_round_phase()
		# The real UpgradeSelect entry point calls prepare_between_round().
		var upgrades = load("res://Scene/UpgradeSelect.tscn").instantiate()
		root.add_child(upgrades)
		await process_frame
		var current := _names(state.enemy_team)
		var retired: Array = []
		var recruits: Array = []
		for name in previous:
			if name not in current:
				retired.append(name)
		for name in current:
			if name not in previous:
				recruits.append(name)
		check(current.size() == 4, "Replacement must preserve four members")
		if lost:
			check(retired.size() == 1 and recruits.size() == 1, "One legal swap required after a loss")
			if retired.size() == 1 and recruits.size() == 1:
				check(retired[0] in state.enemy_retired_character_names, "Sacrifice not retired")
				check(not state.enemy_character_upgrades.has(retired[0]), "Sacrificed loadout must be removed")
				check(recruits[0] not in player_names and recruits[0] not in state.enemy_retired_character_names, "Illegal recruit")
				check(state.enemy_placements.is_empty(), "Loss must trigger formation recalculation")
		else:
			check(current == previous, "AI must preserve team after a win")
		for name in current:
			_check_loadout(state, db, name, round_index + 1)
		ai.prepare_between_round()
		check(_names(state.enemy_team) == current, "Reentry must not cause a second swap")
		for name in current:
			_check_loadout(state, db, name, round_index + 1)
		print("ROUND ", round_index, " ", "LOSS" if lost else "WIN", " TEAM ", current)
		upgrades.queue_free()
		await process_frame
		state.end_between_round_phase()
		state.enemy_placements = ai.create_counter_formation(state.enemy_team)

	# The least difficult modes retain their basic behavior and do not sacrifice.
	state.configure_ai_challenge("medium")
	state.reset_match()
	for member in draft:
		state.enemy_team.append(member)
	ai.ensure_initial_upgrades()
	state.last_round_winner = 1
	ai.prepare_between_round()
	check(_names(state.enemy_team) == draft_names, "Medium must never replace")
	for name in draft_names:
		_check_loadout(state, db, name, 2)
	state.configure_ai_challenge("easy")
	state.reset_match()
	for member in draft:
		state.enemy_team.append(member)
	ai.ensure_initial_upgrades()
	ai.prepare_between_round()
	check(state.enemy_character_upgrades.is_empty(), "Easy must not receive upgrades")
	print("AI EXTREME SMOKE ", "PASS" if failures == 0 else "FAILED: %d" % failures)
	quit(failures)

