extends SceneTree
# Run: godot --headless --path . --script res://tests/ai_extreme_draft_diversity.gd
# Uses the real catalogue, player compositions (including actual playtest
# rosters), and explicit reproducible offer seeds.
const Catalog = preload("res://scripts/character_catalog.gd")
const GROUPS := [
	["Mordrax", "Thesira", "Tharos", "Nyxis"],
	["Veyra", "Melora", "Aurex", "Zekrin"],
	["Brontis", "Kharvos", "Ignivar", "Aurelia"],
	["Nyzara", "Syrra", "Noctren", "Virex"],
	["Droven", "Veyra", "Mordrax", "Brontis"],
	["Droven", "Veyra", "Nyxis", "Tarsik"],
	["Noctren", "Mavros", "Solvyr", "Droven"],
	["Kaelor", "Scyrix", "Mavros", "Solvyr"],
	["Aurex", "Zekrin", "Melora", "Syrra"]
]
const SEEDS := [241, 258, 275, 292, 309, 326, 343, 360, 377, 394, 411, 428]
var failures := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func _initialize() -> void:
	call_deferred("run")

func _expected_offer(roster: Array, group: Array, draft_seed: int) -> Array[String]:
	# Independently reconstruct exactly ONE uniform seeded draw over the
	# sorted unique legal names. Any reroll, bias or out-of-pool result fails.
	var legal: Array[String] = []
	for member in roster:
		if member != null and member.character_name not in group and member.character_name not in legal:
			legal.append(member.character_name)
	legal.sort()
	var rng := RandomNumberGenerator.new()
	rng.seed = draft_seed
	var offer: Array[String] = []
	for i in range(mini(8, legal.size())):
		var j := rng.randi_range(i, legal.size() - 1)
		var name := legal[i]
		legal[i] = legal[j]
		legal[j] = name
		offer.append(legal[i])
	return offer

func _verify_optimal(ai: Node, db: Node, synergy: Node, player_team: Array, offer: Array, picked_score: float) -> void:
	var data: Array[CharacterData] = []
	for name in offer:
		data.append(db.get_character_data(name))
	var values: Dictionary = ai._extreme_member_values(data, false)
	var roles: Dictionary = synergy.count_classes(player_team)
	var best := -INF
	for a in range(data.size() - 3):
		for b in range(a + 1, data.size() - 2):
			for c in range(b + 1, data.size() - 1):
				for d in range(c + 1, data.size()):
					var score: float = ai._extreme_team_score([data[a], data[b], data[c], data[d]], roles, values)
					best = maxf(best, score)
	check(is_equal_approx(best, picked_score), "Extreme did not select the highest strategic score within its fair offer")

func run() -> void:
	await process_frame
	var state = root.get_node("GameState")
	var ai = root.get_node("AIOpponent")
	var db = root.get_node("UpgradeDatabase")
	var synergy = root.get_node("SynergyManager")
	var roster := Catalog.roster()
	var total_nyzara_picks := 0
	var total_nyzara_offers := 0
	var eligible_nyzara_trials := 0
	var total_unique_plans := 0
	state.configure_ai_challenge("extreme")
	state.reset_match()
	for group in GROUPS:
		state.selected_team.clear()
		for name in group:
			state.selected_team.append(db.get_character_data(name))
		var plans: Dictionary = {}
		var offers: Dictionary = {}
		var nyzara_picks := 0
		var nyzara_offers := 0
		for draft_seed in SEEDS:
			var team: Array = ai.create_counter_team(state.selected_team, roster, draft_seed)
			var details: Dictionary = ai.get_last_extreme_draft_details()
			var names: Array = details["team"]
			var offer: Array = details["offer"]
			check(offer == _expected_offer(roster, group, draft_seed), "Offer differs from the one independently reconstructed seeded draw")
			check(offer.size() == 8 and int(details["evaluated_quartets"]) == 70, "Must draw 8 and score exactly 70 quartets")
			check(team.size() == 4 and names.size() == 4, "Draft must contain four units")
			for name in offer:
				check(name not in group and offer.count(name) == 1, "Blocked or duplicate offered character: " + str(name))
			for name in names:
				check(name not in group and names.count(name) == 1 and name in offer, "Blocked, duplicate, or unoffered selection: " + str(name))
			_verify_optimal(ai, db, synergy, state.selected_team, offer, float(details["score"]))
			check(int(details["seed"]) == int(draft_seed), "Explicit seed not honored")
			if draft_seed == SEEDS[0]:
				# Same seed must reproduce the draw and result even if the roster
				# is in reverse order or an input resource is duplicated.
				var reversed := roster.duplicate()
				reversed.reverse()
				reversed.append(roster[0])
				ai.create_counter_team(state.selected_team, reversed, draft_seed)
				var replay: Dictionary = ai.get_last_extreme_draft_details()
				check(replay["offer"] == offer and replay["team"] == names and replay["score"] == details["score"], "Same seed failed replay after roster order/duplicates changed")
			plans["|".join(PackedStringArray(names))] = true
			var sorted_offer := offer.duplicate()
			sorted_offer.sort()
			offers["|".join(PackedStringArray(sorted_offer))] = true
			if "Nyzara" not in group:
				eligible_nyzara_trials += 1
				if "Nyzara" in offer:
					nyzara_offers += 1
					total_nyzara_offers += 1
				if "Nyzara" in names:
					nyzara_picks += 1
					total_nyzara_picks += 1
		check(plans.size() >= 3 and offers.size() >= 3, "Seeds produced too little offer or lineup variation for " + str(group))
		total_unique_plans += plans.size()
		print("AI_DRAFT_DIVERSITY player=", group, " unique offers=", offers.size(), "/", SEEDS.size(), " unique teams=", plans.size(), " Nyzara offered=", nyzara_offers, " picked=", nyzara_picks)
	check(total_nyzara_picks > 0 and total_nyzara_picks <= total_nyzara_offers and total_nyzara_offers < eligible_nyzara_trials, "Nyzara must remain eligible but not be guaranteed an offer")

	# Depleted/custom roster: seven available draws seven; three available
	# returns precisely the three drawn legal names, without filling illegally.
	state.selected_team.clear()
	var limited: Array[CharacterData] = []
	for i in range(7):
		limited.append(roster[i])
	ai.create_counter_team(state.selected_team, limited, 123)
	var limited_details: Dictionary = ai.get_last_extreme_draft_details()
	check(limited_details["offer"].size() == 7 and limited_details["team"].size() == 4 and int(limited_details["evaluated_quartets"]) == 35, "Seven available must produce a seven-character offer and 35 quartets")
	limited.resize(3)
	ai.create_counter_team(state.selected_team, limited, 123)
	limited_details = ai.get_last_extreme_draft_details()
	check(limited_details["offer"].size() == 3 and limited_details["team"].size() == 3 and limited_details["reason"] == "insufficient_legal_characters", "Three available must not invent or reroll a fourth")
	print("AI_DRAFT_DIVERSITY_RESULT ", "PASS" if failures == 0 else "FAIL", " unique_plans_sum=", total_unique_plans,
		" eligible_Nyzara_offers=", total_nyzara_offers, "/", eligible_nyzara_trials, " eligible_Nyzara_picks=", total_nyzara_picks, "/", eligible_nyzara_trials)
	quit(failures)

