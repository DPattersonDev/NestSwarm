extends Node
## Deterministic opponent decision layer for AI Challenge.
## Combat simulation remains in the existing NESTSWARM battle scene.

const DIFFICULTY_EASY := "easy"
const DIFFICULTY_MEDIUM := "medium"
const DIFFICULTY_HARD := "hard"
const DIFFICULTY_EXTREME := "extreme"

func is_challenge_active() -> bool:
	return GameState.ai_challenge_active

func uses_upgrades() -> bool:
	return is_challenge_active() and GameState.ai_difficulty != DIFFICULTY_EASY

func uses_advanced_logic() -> bool:
	return is_challenge_active() and GameState.ai_difficulty in [DIFFICULTY_HARD, DIFFICULTY_EXTREME]

func ensure_initial_upgrades() -> void:
	if not uses_upgrades():
		return
	for character in GameState.enemy_team:
		award_upgrade(character, false)

func prepare_between_round() -> void:
	if not uses_upgrades():
		return

	if uses_advanced_logic():
		consider_replacement()

	for character in GameState.enemy_team:
		var is_new_replacement := character.character_name == GameState.enemy_replacement_name
		var picks := GameState.enemy_replacement_upgrade_picks if is_new_replacement else 1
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

	if GameState.ai_difficulty == DIFFICULTY_EXTREME:
		var player_roles: Dictionary = {}
		for enemy in GameState.selected_team:
			player_roles[enemy.class_role] = int(player_roles.get(enemy.class_role, 0)) + 1
		if int(player_roles.get("Vanguard", 0)) >= 2:
			score += _keyword_score(name + " " + description, ["poison", "corrod", "pierce", "range", "armor"], 3.0)
		if int(player_roles.get("Assassin", 0)) >= 2 or int(player_roles.get("Fighter", 0)) >= 2:
			score += _keyword_score(name + " " + description, ["shield", "heal", "guard", "damage reduction", "stagger"], 3.0)
		if int(player_roles.get("Support", 0)) >= 1:
			score += _keyword_score(name + " " + description, ["bleed", "poison", "execute", "lowest-health", "burst"], 2.5)
		if int(player_roles.get("Marksman", 0)) >= 1:
			score += _keyword_score(name + " " + description, ["dash", "move speed", "range", "target", "stagger"], 2.0)

	# Stable tie-breaker: no random choice on Hard or Extreme.
	score += float(abs(hash(str(upgrade.get("id", name))) % 997)) / 100000.0
	return score

func _keyword_score(text: String, keywords: Array[String], weight: float) -> float:
	var score := 0.0
	for keyword in keywords:
		if text.contains(keyword):
			score += weight
	return score

func create_counter_team(player_team: Array, roster: Array) -> Array:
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
	var roles_needed: Array[String] = ["Vanguard", "Marksman", "Support", "Assassin"]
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

func _counter_character_score(candidate: CharacterData, player_team: Array, roles_needed: Array[String]) -> float:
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

	var best_candidate: CharacterData = null
	var best_score := weakest_score
	for candidate in roster:
		if candidate.character_name in used_names or candidate.character_name in GameState.enemy_retired_character_names:
			continue
		var score := _counter_character_score(candidate, GameState.selected_team, [])
		if score > best_score + (0.0 if GameState.ai_difficulty == DIFFICULTY_EXTREME else 5.0):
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
