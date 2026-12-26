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

# Reconstruct the legal pool at the instant of every audited upgrade choice.
# Restoring the actual loadouts afterwards keeps the real scene state intact.
func _check_upgrade_offers(state: Node, ai: Node, db: Node, before: Dictionary, expected_picks: int) -> void:
	var decisions: Array = ai.get_last_upgrade_offer_details()
	check(decisions.size() == expected_picks, "Upgrade opportunity count differs from expected round budget")
	var actual: Dictionary = state.enemy_character_upgrades
	state.enemy_character_upgrades = before.duplicate(true)
	for decision in decisions:
		var name: String = decision["character"]
		var selected: String = decision["chosen"]
		var offer: Array = decision["offer"]
		var legal: Array = db.get_upgrade_pool(name, true)
		var legal_ids: Array[String] = []
		var chosen_card: Dictionary = {}
		for item in legal:
			legal_ids.append(str(item["id"]))
			if item["id"] == selected:
				chosen_card = item
		check(offer.size() == mini(3, legal.size()) and int(decision["available_count"]) == legal.size(), "Upgrade must be a single three-card legal offer")
		check(decision["between_round"] and selected in offer and not chosen_card.is_empty(), "Illegal or non-between-round upgrade choice")
		for id in offer:
			check(id in legal_ids and offer.count(id) == 1, "Upgrade offer included invalid/duplicate card " + str(id))
		if not chosen_card.is_empty():
			var simulated: Array = state.enemy_character_upgrades.get(name, [])
			simulated.append(chosen_card)
			state.enemy_character_upgrades[name] = simulated
	state.enemy_character_upgrades = actual

func _check_replacement_offer(state: Node, decision: Dictionary, previous: Array, previously_retired: Array, roster: Array) -> void:
	var blocked: Array = previous + _names(state.selected_team) + previously_retired + state.retired_character_names
	var available: Array[String] = []
	for member in roster:
		if member.character_name not in blocked and member.character_name not in available:
			available.append(member.character_name)
	var offer: Array = decision.get("offer", [])
	check(offer.size() == mini(4, available.size()) and int(decision.get("available_count", -1)) == available.size(), "Replacement must have exactly four random legal candidates when available")
	for name in offer:
		check(name in available and offer.count(name) == 1, "Replacement offer included blocked/duplicate hero " + str(name))
	if decision.get("reason", "") == "adapted_after_loss":
		check(decision["incoming"] in offer, "Replacement selected an unoffered hero")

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
	var draft: Array = ai.create_counter_team(state.selected_team, roster, 997)
	print("EXTREME DRAFT ", _names(draft), " (", float(Time.get_ticks_usec() - start_usec) / 1000.0, " ms)")
	check(draft.size() == 4, "Draft must have four")
	var player_names := _names(state.selected_team)
	var draft_names := _names(draft)
	check(_names(ai.create_counter_team(state.selected_team, roster, 997)) == draft_names, "Same explicit seed, roster, and opponent should produce same strategic draft")
	var expected_details: Dictionary = ai.get_last_extreme_draft_details()
	check(expected_details.get("offer", []).size() == 8, "Draft must receive precisely eight legal offered characters")
	for name in draft_names:
		check(name in expected_details.get("offer", []), "Draft selected an unoffered character")
	check(int(expected_details.get("evaluated_quartets", 0)) == 70, "Extreme must score all 70 quartets of exactly eight offered characters")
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
	var actual_details: Dictionary = ai.get_last_extreme_draft_details()
	check(actual_details.get("team", []) == _names(state.enemy_team), "Actual game entry point must publish the selected Extreme draft details")
	check(actual_details.get("offer", []).size() == 8, "Live draft must draw eight characters")
	check(int(actual_details.get("evaluated_quartets", 0)) == 70, "Live draft must search only the 70 offered quartets")
	check(state.enemy_team.size() == 4, "Live draft must have four members")
	draft = state.enemy_team.duplicate()
	draft_names = _names(draft)
	for name in draft_names:
		check(name not in player_names and draft_names.count(name) == 1 and name in actual_details.get("offer", []), "Live draft includes blocked, duplicate, or unoffered hero")
	check(state.enemy_placements.size() == 4, "Game must create real formation")
	check(state.character_upgrades.is_empty(), "Player Round 1 starts without cards")
	for name in draft_names:
		_check_loadout(state, db, name, 0)
	ai.ensure_initial_upgrades()
	for name in draft_names:
		_check_loadout(state, db, name, 0)
	var expected_budgets: Dictionary = {}
	for name in draft_names:
		expected_budgets[name] = 0
	game.queue_free()
	await process_frame
	# A character retired by the player must not be available as an AI recruit.
	for member in roster:
		if member.character_name not in player_names and member.character_name not in draft_names:
			state.retired_character_names.append(member.character_name)
			break

	# Five consecutive between-round phases with losses mixed with a win. Each loss
	# changes a legal hero; the replacement gets exactly the standard catch-up count.
	for round_index in range(1, 6):
		state.current_round = round_index
		var lost := round_index != 3
		state.last_round_winner = 1 if lost else 2
		var previous := _names(state.enemy_team)
		var previous_retired: Array = state.enemy_retired_character_names.duplicate()
		var before_upgrades: Dictionary = state.enemy_character_upgrades.duplicate(true)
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
		var decision: Dictionary = ai.get_last_replacement_details()
		check(int(decision.get("round", -1)) == round_index, "Decision diagnostic must record the current round")
		if lost:
			check(decision.get("reason", "") == "adapted_after_loss", "Loss must explain adaptation")
			_check_replacement_offer(state, decision, previous, previous_retired, roster)
			check(decision.get("incoming", "") in decision.get("offer", []), "Recruit must be selected from the actual legal offer")
			check(int(decision.get("catchup_picks", 0)) == round_index + 1, "Diagnostic catch-up count must match budget")
			check(retired.size() == 1 and recruits.size() == 1, "One legal swap required after a loss")
			if retired.size() == 1 and recruits.size() == 1:
				check(retired[0] in state.enemy_retired_character_names, "Sacrifice not retired")
				check(not state.enemy_character_upgrades.has(retired[0]), "Sacrificed loadout must be removed")
				check(recruits[0] not in player_names and recruits[0] not in state.enemy_retired_character_names, "Illegal recruit")
				check(state.enemy_placements.is_empty(), "Loss must trigger formation recalculation")
		else:
			check(decision.get("reason", "") == "retained_after_win", "Win must explain retention")
			check(decision.get("team", []) == previous, "Win diagnostic must record unchanged team")
			check(current == previous, "AI must preserve team after a win")
		_check_upgrade_offers(state, ai, db, before_upgrades, 3 + round_index + 1 if lost else 4)
		for name in retired:
			expected_budgets.erase(name)
		for name in current:
			expected_budgets[name] = int(expected_budgets.get(name, 0)) + 1 if name not in recruits else round_index + 1
			_check_loadout(state, db, name, int(expected_budgets[name]))
		ai.prepare_between_round()
		check(_names(state.enemy_team) == current, "Reentry must not cause a second swap")
		for name in current:
			_check_loadout(state, db, name, int(expected_budgets[name]))
		print("ROUND ", round_index, " ", "LOSS" if lost else "WIN", " TEAM ", current)
		upgrades.queue_free()
		await process_frame
		state.end_between_round_phase()
		state.enemy_placements = ai.create_counter_formation(state.enemy_team)

	# Medium and Hard also start with zero cards through the real game entry
	# point. A normal completed round gives exactly one pick to each veteran.
	for difficulty in ["medium", "hard", "easy"]:
		state.configure_ai_challenge(difficulty)
		state.reset_match()
		for name in player_names:
			state.selected_team.append(db.get_character_data(name))
		var mode_game = load("res://game.tscn").instantiate()
		root.add_child(mode_game)
		await process_frame
		var previous := _names(state.enemy_team)
		check(previous.size() == 4, difficulty + " must draft four")
		check(state.character_upgrades.is_empty() and state.enemy_character_upgrades.is_empty(), difficulty + " must not receive initial cards")
		check(ai.get_last_upgrade_offer_details().is_empty(), difficulty + " must not have initial upgrade offers")
		mode_game.queue_free()
		await process_frame
		state.last_round_winner = 2 if difficulty == "hard" else 1
		ai.prepare_between_round()
		check(_names(state.enemy_team) == previous, difficulty + " must keep lineup on this round outcome")
		if difficulty == "easy":
			check(state.enemy_character_upgrades.is_empty(), "Easy must not receive upgrades")
			continue
		_check_upgrade_offers(state, ai, db, {}, 4)
		for name in previous:
			_check_loadout(state, db, name, 1)
		if difficulty == "hard":
			check(ai.get_last_replacement_details().get("reason", "") == "retained_after_win", "Hard must preserve winner")
			state.current_round = 2
			state.last_round_winner = 1
			var before_upgrades: Dictionary = state.enemy_character_upgrades.duplicate(true)
			ai.prepare_between_round()
			var decision: Dictionary = ai.get_last_replacement_details()
			_check_replacement_offer(state, decision, previous, [], roster)
			var adapted: bool = decision.get("reason", "") == "adapted_after_loss"
			_check_upgrade_offers(state, ai, db, before_upgrades, 6 if adapted else 4)
			for name in _names(state.enemy_team):
				_check_loadout(state, db, name, 3 if adapted and name == decision["incoming"] else 2)
	print("AI EXTREME SMOKE ", "PASS" if failures == 0 else "FAILED: %d" % failures)
	quit(failures)

