extends Node
## Opponent decision layer for AI Challenge. Extreme uses fair random offers
## with deterministic scoring inside each offer; combat stats are unchanged.
## Combat simulation remains in the existing NESTSWARM battle scene.

const DIFFICULTY_EASY := "easy"
const DIFFICULTY_MEDIUM := "medium"
const DIFFICULTY_HARD := "hard"
const DIFFICULTY_EXTREME := "extreme"
const UPGRADE_OFFER_SIZE := 3
const RECRUIT_OFFER_SIZE := 4
var _last_prepared_round: int = 0

func is_challenge_active() -> bool:
	return GameState.ai_challenge_active

func uses_upgrades() -> bool:
	return is_challenge_active() and GameState.ai_difficulty != DIFFICULTY_EASY

func uses_advanced_logic() -> bool:
	return is_challenge_active() and GameState.ai_difficulty in [DIFFICULTY_HARD, DIFFICULTY_EXTREME]

func ensure_initial_upgrades() -> void:
	if not uses_upgrades():
		return
	if GameState.enemy_character_upgrades.is_empty():
		_last_prepared_round = 0
	for character in GameState.enemy_team:
		if GameState.enemy_character_upgrades.get(character.character_name, []).is_empty():
			award_upgrade(character, false)

func prepare_between_round() -> void:
	if not uses_upgrades() or _last_prepared_round == GameState.current_round:
		return
	_last_prepared_round = GameState.current_round

	if uses_advanced_logic():
		consider_replacement()

	for character in GameState.enemy_team:
		var is_new_replacement: bool = character.character_name == GameState.enemy_replacement_name
		var picks: int = GameState.enemy_replacement_upgrade_picks if is_new_replacement else 1
		for _pick in range(maxi(1, picks)):
			if not award_upgrade(character, true):
				break

	GameState.enemy_replacement_name = ""
	GameState.enemy_replacement_upgrade_picks = 0

func award_upgrade(character: CharacterData, between_round: bool) -> bool:
	if character == null:
		return false
	var pool: Array = UpgradeDatabase.get_upgrade_pool(character.character_name, true)
	if pool.is_empty():
		return false

	var chosen: Dictionary = {}
	if GameState.ai_difficulty == DIFFICULTY_MEDIUM:
		chosen = pool[randi() % pool.size()]
	else:
		if uses_advanced_logic():
			# Players choose from three random legal cards, not the full catalogue.
			pool.shuffle()
			pool.resize(mini(UPGRADE_OFFER_SIZE, pool.size()))
		chosen = choose_strategic_upgrade(character, pool)

	if chosen.is_empty():
		return false

	if not GameState.enemy_character_upgrades.has(character.character_name):
		GameState.enemy_character_upgrades[character.character_name] = []
	GameState.enemy_character_upgrades[character.character_name].append(chosen.duplicate(true))
	print("AI ", GameState.ai_difficulty, " selected ", chosen.get("name", "upgrade"), " for ", character.character_name)
	return true

func choose_strategic_upgrade(character: CharacterData, pool: Array) -> Dictionary:
	var best: Dictionary = {}
	var best_score := -INF
	for upgrade in pool:
		var score := score_upgrade(character, upgrade)
		if score > best_score:
			best_score = score
			best = upgrade
	return best

func score_upgrade(character: CharacterData, upgrade: Dictionary) -> float:
	if GameState.ai_difficulty == DIFFICULTY_EXTREME:
		return _extreme_upgrade_score(character, upgrade)
	var name := str(upgrade.get("name", "")).to_lower()
	var description := str(upgrade.get("description", "")).to_lower()
	var kind := str(upgrade.get("type", ""))
	var role := character.class_role
	var score := 0.0

	if kind == "Special":
		score += 7.0
	elif kind == "Class":
		score += 5.0
	elif kind == "Item":
		score += 2.0

	if role == "Vanguard":
		score += _keyword_score(name + " " + description, ["shield", "armor", "guard", "health", "damage reduction", "stagger"], 2.2)
	elif role == "Fighter":
		score += _keyword_score(name + " " + description, ["damage", "attack speed", "combo", "sweep", "stagger"], 2.0)
	elif role == "Assassin":
		score += _keyword_score(name + " " + description, ["bleed", "execute", "critical", "target", "dash", "speed"], 2.2)
	elif role == "Marksman":
		score += _keyword_score(name + " " + description, ["range", "pierce", "ricochet", "damage", "attack speed"], 2.2)
	elif role == "Support":
		score += _keyword_score(name + " " + description, ["heal", "shield", "ally", "support", "cleanse", "reduction"], 2.3)

	# Stable tie-breaker: no random choice on Hard or Extreme.
	score += float(abs(hash(str(upgrade.get("id", name))) % 997)) / 100000.0
	return score

func _keyword_score(text: String, keywords: Array, weight: float) -> float:
	var score := 0.0
	for keyword in keywords:
		if text.contains(keyword):
			score += weight
	return score

func create_counter_team(player_team: Array, roster: Array) -> Array:
	if GameState.ai_difficulty == DIFFICULTY_EXTREME:
		return _create_extreme_team(player_team, roster)
	var candidates: Array[CharacterData] = []
	for data in roster:
		var used := false
		for player in player_team:
			if player.character_name == data.character_name:
				used = true
				break
		if not used:
			candidates.append(data)

	var selected: Array[CharacterData] = []
	var roles_needed: Array = ["Vanguard", "Marksman", "Support", "Assassin"]
	while selected.size() < 4 and not candidates.is_empty():
		var best_index := 0
		var best_score := -INF
		for i in range(candidates.size()):
			var candidate: CharacterData = candidates[i]
			var score := _counter_character_score(candidate, player_team, roles_needed)
			if score > best_score:
				best_score = score
				best_index = i
		var chosen: CharacterData = candidates[best_index]
		selected.append(chosen)
		roles_needed.erase(chosen.class_role)
		candidates.remove_at(best_index)
	return selected

func _counter_character_score(candidate: CharacterData, player_team: Array, roles_needed: Array) -> float:
	var score := float(candidate.damage) * 1.4 + float(candidate.max_health) * 0.12 + float(candidate.move_speed) * 0.04
	if roles_needed.has(candidate.class_role):
		score += 5.0
	for player in player_team:
		if player.class_role == "Support" and candidate.class_role == "Assassin":
			score += 5.0
		elif player.class_role == "Vanguard" and candidate.class_role in ["Marksman", "Assassin"]:
			score += 3.0
		elif player.class_role == "Marksman" and candidate.class_role == "Assassin":
			score += 3.0
	return score

func create_counter_formation(team: Array) -> Dictionary:
	if GameState.ai_difficulty == DIFFICULTY_EXTREME:
		return _create_extreme_formation(team)
	var layout = preload("res://scripts/board_layout.gd")
	var cells: Array[Vector2i] = layout.all_cells(true)
	var result: Dictionary = {}
	var front_roles := ["Vanguard", "Fighter"]
	var back_roles := ["Marksman", "Support"]
	var front_cells: Array[Vector2i] = []
	var back_cells: Array[Vector2i] = []
	for cell in cells:
		if cell.y >= 2:
			front_cells.append(cell)
		else:
			back_cells.append(cell)
	var front_index := 0
	var back_index := 0
	for character in team:
		if character.class_role in front_roles and front_index < front_cells.size():
			result[character.character_name] = front_cells[front_index]
			front_index += 1
		elif character.class_role in back_roles and back_index < back_cells.size():
			result[character.character_name] = back_cells[back_index]
			back_index += 1
		elif back_index < back_cells.size():
			result[character.character_name] = back_cells[back_index]
			back_index += 1
		else:
			result[character.character_name] = front_cells[front_index]
			front_index += 1
	return result

func consider_replacement() -> void:
	if GameState.last_round_winner != 1 or GameState.enemy_team.size() != 4:
		return
	if GameState.ai_difficulty == DIFFICULTY_EXTREME:
		_consider_extreme_replacement()
		return

	var roster: Array[CharacterData] = preload("res://scripts/character_catalog.gd").roster()
	var weakest_index := -1
	var weakest_score := INF
	for i in range(GameState.enemy_team.size()):
		var current: CharacterData = GameState.enemy_team[i]
		var score := _counter_character_score(current, GameState.selected_team, [])
		if score < weakest_score:
			weakest_score = score
			weakest_index = i
	if weakest_index < 0:
		return

	var used_names: Array[String] = []
	for member in GameState.enemy_team:
		used_names.append(member.character_name)
	for member in GameState.selected_team:
		used_names.append(member.character_name)

	var available: Array[CharacterData] = []
	for candidate in roster:
		if candidate.character_name not in used_names and candidate.character_name not in GameState.enemy_retired_character_names:
			available.append(candidate)
	available.shuffle()
	available.resize(mini(RECRUIT_OFFER_SIZE, available.size()))
	var best_candidate: CharacterData = null
	var best_score := weakest_score
	for candidate in available:
		var score := _counter_character_score(candidate, GameState.selected_team, [])
		if score > best_score + 5.0:
			best_score = score
			best_candidate = candidate

	if best_candidate == null:
		return

	var old_character: CharacterData = GameState.enemy_team[weakest_index]
	GameState.enemy_retired_character_names.append(old_character.character_name)
	GameState.enemy_character_upgrades.erase(old_character.character_name)
	GameState.enemy_placements.erase(old_character.character_name)
	GameState.enemy_team[weakest_index] = best_candidate
	GameState.enemy_replacement_name = best_candidate.character_name
	GameState.enemy_replacement_upgrade_picks = GameState.get_replacement_catchup_count()
	print("AI colony sacrificed ", old_character.character_name, " and recruited ", best_candidate.character_name)

# Extreme's values are deliberately approximate strategy weights, not combat
# modifiers. The actual roster, legal upgrades and battle rules stay unchanged.
const BASIC_VALUE: Dictionary = {
	"royal_guard": 5.0, "predator_sting": 5.0, "royal_nectar": 8.0,
	"wing_rush": 3.0, "needle_line": 4.0, "horn_charge": 6.0,
	"ambush_leap": 8.0, "territorial_guard": 5.0, "acid_shot": 5.0,
	"marked_prey": 7.0, "moon_veil": 9.0, "phase_step": 3.0,
	"shadow_slip": 4.0, "lunar_sight": 5.0, "wingstep": 3.0,
	"hold_the_line": 3.0, "chain_work": 5.0, "weak_point": 4.0,
	"coordinated_fire": 7.0, "colony_signal": 6.0, "heavy_shell": 6.0,
	"groundbreaker": 3.0, "shellbreaker": 4.0, "heavy_bolt": 4.0,
	"shell_mend": 8.0, "toxic_guard": 4.0, "blood_rush": 6.0,
	"flashstep": 8.0, "venom_shot": 5.0, "adrenal_venom": 7.0
}
const EFFECT_VALUE: Dictionary = {
	"guardians_reach": 12.0, "shield_bash": 5.0, "last_stand": 6.0,
	"retaliation_protocol": 5.0, "combo_breaker": 6.0, "adrenal_surge": 5.0,
	"sweeping_strike": 6.0, "battle_pursuit": 4.0, "serrated_edge": 5.0,
	"shadow_momentum": 5.0, "quick_exit": 5.0, "evasive_step": 8.0,
	"ricochet_round": 5.0, "longshot_calibration": 9.0, "suppressing_fire": 8.0,
	"entrenched_position": 7.0, "emergency_aid": 5.0, "rally_pulse": 8.0,
	"protective_field": 11.0, "purifying_pulse": 6.0,
	"queens_bastion": 17.0, "predators_dive": 10.0, "royal_bloom": 17.0,
	"frenzy_tempest": 11.0, "golden_barrage": 8.0, "stampede": 9.0,
	"apex_pounce": 10.0, "dominant_territory": 12.0, "corrosive_volley": 11.0,
	"grand_hunt": 9.0, "lunar_sanctuary": 12.0, "phantom_bulwark": 9.0,
	"eclipse_dance": 7.0, "moonshot": 9.0, "phantom_assault": 8.0,
	"unbreakable_line": 12.0, "swarm_assault": 9.0, "colony_execution": 10.0,
	"suppression_volley": 12.0, "colony_command": 12.0, "fortress_shell": 14.0,
	"seismic_breaker": 9.0, "shatterstrike": 8.0, "siege_cannon": 9.0,
	"citadel_shell": 15.0, "toxic_retribution": 8.0, "blood_frenzy": 10.0,
	"venom_flash": 10.0, "toxic_barrage": 8.0, "frenzy_injection": 15.0
}
const FACTION_VALUE: Dictionary = {
	"Vesper": 3.0, "Anttalope": 5.0, "Caraphex": 5.0,
	"Scolyra": 5.0, "Formicara": 5.0, "Lepidra": 3.0
}
const CLASS_VALUE: Dictionary = {
	"Vanguard": 5.0, "Fighter": 4.0, "Assassin": 4.0, "Marksman": 5.0, "Support": 5.0
}

func _extreme_unit_value(character: CharacterData, loadout: Array) -> float:
	var hp := float(character.max_health)
	var damage := float(character.damage)
	var cooldown := character.attack_cooldown
	var speed := character.move_speed
	var extra_hexes := 0.0
	var effect_value := 0.0
	var execute := 0.0
	var bonus_hit := 0.0
	for upgrade in loadout:
		hp += float(upgrade.get("health_bonus", 0))
		hp += float(upgrade.get("reactive_shield", 0)) * 0.7
		damage += float(upgrade.get("damage_bonus", 0))
		cooldown -= float(upgrade.get("cooldown_reduction", 0.0))
		speed += float(upgrade.get("move_speed_bonus", 0))
		extra_hexes += float(upgrade.get("range_hex_bonus", 0))
		execute = maxf(execute, float(upgrade.get("execute_threshold", 0.0)))
		if int(upgrade.get("bonus_hit_every", 0)) > 0:
			bonus_hit = 0.5 / float(upgrade["bonus_hit_every"])
		effect_value += float(EFFECT_VALUE.get(upgrade.get("effect_id", ""), 0.0))
	# DPS accounts for real attack cadence; logs give diminishing returns so
	# stacking only health/damage is not automatically always optimal.
	var dps := maxf(1.0, damage * (1.0 + bonus_hit)) / maxf(0.25, cooldown)
	var durability_weight := 39.0 if character.class_role == "Vanguard" else 30.0
	var damage_weight := 37.0 if character.class_role != "Support" else 25.0
	var mobility_weight := 9.0 if character.class_role in ["Assassin", "Fighter"] else 5.0
	var value := durability_weight * log(maxf(1.0, hp) / 100.0)
	value += damage_weight * log(dps / 10.0)
	value += mobility_weight * log(maxf(1.0, speed) / 65.0)
	# Extra range attacks trade damage for reach; avoid treating range as pure DPS.
	value += extra_hexes * (9.0 if character.class_role in ["Marksman", "Support"] else 5.0)
	# Natural authored reach has no equipment damage tradeoff. Only explicit
	# overrides affect the heuristic, preserving all existing class defaults.
	if character.attack_reach_hexes > 0:
		var default_reach: int = 3 if character.class_role == "Marksman" else (2 if character.class_role == "Support" else 1)
		value += 10.0 * float(character.get_natural_attack_hexes() - default_reach)
	value += execute * (70.0 if character.class_role in ["Marksman", "Assassin"] else 55.0)
	value += effect_value + float(BASIC_VALUE.get(character.basic_ability_id, 3.0))
	return value

func _extreme_upgrade_score(character: CharacterData, upgrade: Dictionary) -> float:
	var current: Array = GameState.enemy_character_upgrades.get(character.character_name, [])
	var proposed := current.duplicate()
	proposed.append(upgrade)
	var score := _extreme_unit_value(character, proposed) - _extreme_unit_value(character, current)
	var text := str(upgrade.get("description", "")).to_lower()
	var id := str(upgrade.get("id", ""))
	var player_roles: Dictionary = SynergyManager.count_classes(GameState.selected_team)
	var colony_factions: Dictionary = SynergyManager.count_factions(GameState.enemy_team)
	if int(player_roles.get("Vanguard", 0)) >= 2:
		score += _keyword_score(text, ["corrod", "pierce", "execute", "shielded"], 2.5)
	if int(player_roles.get("Assassin", 0)) >= 1:
		score += _keyword_score(text, ["shield", "reduction", "heal", "stagger"], 1.8)
	if int(player_roles.get("Support", 0)) >= 1:
		score += _keyword_score(text, ["execute", "poison", "bleed", "damage"], 1.5)
	if id == "swarm_assault" and int(colony_factions.get("Formicara", 0)) < 2:
		score -= 8.0 # Needs a Formicara ally to activate.
	if id == "shatterstrike" and int(player_roles.get("Vanguard", 0)) > 0:
		score += 3.0
	if id == "guardians_reach":
		for teammate in GameState.enemy_team:
			if teammate == character:
				continue
			# Multiple Guardian's Reach auras do not stack.
			if UpgradeDatabase.character_has_upgrade(teammate.character_name, id, true):
				score -= 6.0
				break
	return score + float(abs(hash(id) % 997)) / 100000.0

func _extreme_member_values(roster: Array, include_upgrades: bool) -> Dictionary:
	var result: Dictionary = {}
	for member in roster:
		var upgrades: Array = GameState.enemy_character_upgrades.get(member.character_name, []) if include_upgrades else []
		result[member.character_name] = _extreme_unit_value(member, upgrades)
	return result

func _extreme_team_score(team: Array, player_roles: Dictionary, member_values: Dictionary) -> float:
	var faction_counts: Dictionary = {}
	var class_counts: Dictionary = {}
	var score := 0.0
	for member in team:
		score += float(member_values.get(member.character_name, 0.0))
		faction_counts[member.faction] = int(faction_counts.get(member.faction, 0)) + 1
		class_counts[member.class_role] = int(class_counts.get(member.class_role, 0)) + 1

	for faction in faction_counts:
		var count: int = faction_counts[faction]
		if count >= 2:
			score += float(FACTION_VALUE.get(faction, 0.0)) * (2.0 if count < 4 else 6.0)
	for role in class_counts:
		var count: int = class_counts[role]
		if count >= 2:
			score += float(CLASS_VALUE.get(role, 0.0)) * (2.0 if count < 4 else 5.0)

	var tanks := int(class_counts.get("Vanguard", 0))
	var fighters := int(class_counts.get("Fighter", 0))
	var marksmen := int(class_counts.get("Marksman", 0))
	var assassins := int(class_counts.get("Assassin", 0))
	var supports := int(class_counts.get("Support", 0))
	# A stable front plus backline damage usually outlasts four isolated glass cannons.
	score += 17.0 if tanks >= 1 else -18.0
	score += 12.0 if marksmen >= 1 else -12.0
	score += 11.0 if supports >= 1 else -9.0
	if tanks + fighters >= 1 and marksmen + supports >= 1:
		score += 10.0
	# Counter disclosed team composition without consulting hidden placements or
	# the player's still-unselected cards.
	var enemy_backline := int(player_roles.get("Marksman", 0)) + int(player_roles.get("Support", 0))
	score += minf(float(assassins), float(enemy_backline)) * 12.0
	score += minf(float(marksmen), float(player_roles.get("Vanguard", 0))) * 9.0
	score += minf(float(tanks + supports), float(player_roles.get("Assassin", 0))) * 8.0
	for member in team:
		if member.basic_ability_id == "chain_work" and int(faction_counts.get("Formicara", 0)) < 2:
			score -= 5.0
	return score

func _create_extreme_team(player_team: Array, roster: Array) -> Array:
	var blocked: Dictionary = {}
	for member in player_team:
		blocked[member.character_name] = true
	var candidates: Array[CharacterData] = []
	for member in roster:
		if member != null and not blocked.has(member.character_name):
			candidates.append(member)
			blocked[member.character_name] = true
	candidates.sort_custom(func(left: CharacterData, right: CharacterData): return left.character_name < right.character_name)
	if candidates.size() < 4:
		return candidates
	var values := _extreme_member_values(candidates, false)
	var player_roles: Dictionary = SynergyManager.count_classes(player_team)
	var best_team: Array[CharacterData] = []
	var best_score := -INF
	# Only 30 roster entries: evaluating every legal quartet avoids greedy drafts
	# missing a strong two-/four-member faction or class bonus.
	for a in range(candidates.size() - 3):
		for b in range(a + 1, candidates.size() - 2):
			for c in range(b + 1, candidates.size() - 1):
				for d in range(c + 1, candidates.size()):
					var team: Array[CharacterData] = [candidates[a], candidates[b], candidates[c], candidates[d]]
					var score := _extreme_team_score(team, player_roles, values)
					if score > best_score:
						best_score = score
						best_team = team
	return best_team

func _create_extreme_formation(team: Array) -> Dictionary:
	var result: Dictionary = {}
	# Frontline tanks protect central lanes. Ranged units start nearer effective
	# range, but supports stay behind the marksmen. Assassins approach by flanks.
	var preferred: Dictionary = {
		"Vanguard": [Vector2i(1, 3), Vector2i(2, 3), Vector2i(0, 3), Vector2i(3, 3)],
		"Fighter": [Vector2i(2, 3), Vector2i(1, 3), Vector2i(0, 3), Vector2i(3, 3)],
		"Marksman": [Vector2i(1, 1), Vector2i(2, 1), Vector2i(0, 1), Vector2i(3, 1)],
		"Support": [Vector2i(2, 0), Vector2i(1, 0), Vector2i(0, 0), Vector2i(3, 0)],
		"Assassin": [Vector2i(0, 3), Vector2i(3, 3), Vector2i(0, 2), Vector2i(3, 2)]
	}
	var occupied: Dictionary = {}
	var layout := preload("res://scripts/board_layout.gd")
	for role in ["Vanguard", "Fighter", "Marksman", "Support", "Assassin"]:
		for member in team:
			if member.class_role != role:
				continue
			for cell in preferred[role] + layout.all_cells(true):
				if not occupied.has(cell) and layout.is_valid(cell, true):
					result[member.character_name] = cell
					occupied[cell] = true
					break
	return result

func _expected_best_offer(scores: Array[float]) -> float:
	# Expected best score when shown four random candidates without replacement.
	# The i-th sorted candidate is the best iff the other three rank below it.
	if scores.is_empty():
		return -INF
	scores.sort()
	if scores.size() <= RECRUIT_OFFER_SIZE:
		return scores.back()
	var weighted := 0.0
	var total := 0.0
	for i in range(3, scores.size()):
		var weight := float(i * (i - 1) * (i - 2)) / 6.0
		weighted += scores[i] * weight
		total += weight
	return weighted / total

func _consider_extreme_replacement() -> void:
	var roster: Array[CharacterData] = preload("res://scripts/character_catalog.gd").roster()
	var blocked: Dictionary = {}
	for member in GameState.enemy_team:
		blocked[member.character_name] = true
	for member in GameState.selected_team:
		blocked[member.character_name] = true
	for retired_name in GameState.enemy_retired_character_names:
		blocked[retired_name] = true
	var candidates: Array[CharacterData] = []
	for member in roster:
		if not blocked.has(member.character_name):
			candidates.append(member)
	# Reconsider formation even if no eligible recruit remains.
	GameState.enemy_placements.clear()
	if candidates.is_empty():
		return

	var values := _extreme_member_values(roster, true)
	var catchup_picks: int = GameState.get_replacement_catchup_count()
	for member in candidates:
		# Recruit receives the same catch-up budget as the player, and current
		# veterans will get one ordinary pick. Model likely gains, not unseen card
		# identities. Diminishing returns prevents overrating fresh recruits.
		values[member.character_name] += 11.0 * float(catchup_picks) - 0.55 * float(catchup_picks * (catchup_picks - 1))
	for member in GameState.enemy_team:
		values[member.character_name] += 8.0
	var player_roles: Dictionary = SynergyManager.count_classes(GameState.selected_team)
	var outgoing_index := -1
	var outgoing_score := -INF
	# Like the player, decide whom to sacrifice BEFORE seeing the offered names.
	for i in range(GameState.enemy_team.size()):
		var scores: Array[float] = []
		for candidate in candidates:
			var proposed: Array = GameState.enemy_team.duplicate()
			proposed[i] = candidate
			scores.append(_extreme_team_score(proposed, player_roles, values))
		var expected := _expected_best_offer(scores)
		if expected > outgoing_score:
			outgoing_score = expected
			outgoing_index = i
	if outgoing_index < 0:
		return
	candidates.shuffle()
	candidates.resize(mini(RECRUIT_OFFER_SIZE, candidates.size()))
	var best_candidate: CharacterData = null
	var best_score := -INF
	for candidate in candidates:
		var proposed: Array = GameState.enemy_team.duplicate()
		proposed[outgoing_index] = candidate
		var score := _extreme_team_score(proposed, player_roles, values)
		if score > best_score:
			best_score = score
			best_candidate = candidate
	if best_candidate == null:
		return
	var old_character: CharacterData = GameState.enemy_team[outgoing_index]
	GameState.enemy_retired_character_names.append(old_character.character_name)
	GameState.enemy_character_upgrades.erase(old_character.character_name)
	GameState.enemy_team[outgoing_index] = best_candidate
	GameState.enemy_replacement_name = best_candidate.character_name
	GameState.enemy_replacement_upgrade_picks = catchup_picks
	print("AI extreme adapted after a loss: sacrificed ", old_character.character_name, " and recruited ", best_candidate.character_name)

