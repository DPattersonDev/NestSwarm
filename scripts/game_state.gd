extends Node


# =========================================================
# MATCH TEAMS
# =========================================================

# The four characters selected by the player.
var selected_team: Array[CharacterData] = []

# Opponent team.
var enemy_team: Array = []

# AI Challenge settings persist while the selected team is drafted.
var ai_challenge_active: bool = false
var ai_difficulty: String = ""
# Match-local offline preview; normal selection remains 100%.
var ai_combat_preview_pace: float = 1.0
var last_round_winner: int = 0
var enemy_retired_character_names: Array[String] = []
var enemy_replacement_name: String = ""
var enemy_replacement_upgrade_picks: int = 0


# =========================================================
# CHARACTER UPGRADES
# =========================================================

# Stores all upgrades earned by each player character.
var character_upgrades: Dictionary = {}

# Separate loadout for the second player; empty in offline matches.
var enemy_character_upgrades: Dictionary = {}


# =========================================================
# PLAYER PLACEMENT
# =========================================================

var player_placements: Dictionary = {}


# =========================================================
# OPPONENT PLACEMENT
# =========================================================

var enemy_placements: Dictionary = {}

# Snapshot only the formation that was revealed when a battle started.
var last_enemy_formation: Dictionary = {}
var last_enemy_art: Dictionary = {}
var last_enemy_formation_round: int = 0

func remember_enemy_formation() -> void:
	last_enemy_formation = enemy_placements.duplicate(true)
	last_enemy_art.clear()
	for data in enemy_team:
		last_enemy_art[data.character_name] = data.battle_texture
	last_enemy_formation_round = current_round

func get_visible_enemy_history() -> Dictionary:
	if last_enemy_formation_round <= 0 or last_enemy_formation_round >= current_round:
		return {}
	return {"round": last_enemy_formation_round, "cells": last_enemy_formation.duplicate(true), "art": last_enemy_art.duplicate()}



# =========================================================
# ROUND / MATCH STATE
# =========================================================

var current_round: int = 1

var player_round_wins: int = 0
var enemy_round_wins: int = 0

var wins_needed: int = 3

# Local profile eligibility begins only at the actual confirmed draft.
var profile_match_id := ""
var review_contract_active := false

func begin_profile_match() -> void:
	if ai_challenge_active and ai_difficulty in ["easy", "medium", "hard", "extreme"]:
		profile_match_id = Crypto.new().generate_random_bytes(16).hex_encode()

func settle_profile_match() -> Dictionary:
	if not ai_challenge_active or profile_match_id.is_empty() or wins_needed != 4 or not is_match_over():
		return {}
	return PlayerProfile.settle(profile_match_id, ai_difficulty, player_round_wins, enemy_round_wins)


# =========================================================
# BETWEEN-ROUND TIMER
# =========================================================

# The entire decision phase shares ONE timer.
#
# This covers:
#
# Replacement decision
# Replacement selection
# Replacement catch-up upgrades
# Normal character upgrades
const BETWEEN_ROUND_TIME_LIMIT: float = 60.0


var between_round_time_left: float = 0.0

var between_round_phase_active: bool = false


# =========================================================
# REPLACEMENT STATE
# =========================================================

# Name of the character sacrificed this round.
var sacrificed_character_name: String = ""


# Name of the replacement character.
var replacement_character_name: String = ""


# Number of catch-up upgrade selections
# the replacement still needs.
var replacement_upgrade_picks_remaining: int = 0


# Prevents the replacement from also receiving
# a normal upgrade after completing catch-up.
var replacement_completed_this_phase: bool = false


# Characters sacrificed during this match.
#
# They cannot immediately return later
# through another replacement.
var retired_character_names: Array[String] = []


# =========================================================
# TIMER PROCESS
# =========================================================

func _process(
	delta: float
) -> void:

	if not between_round_phase_active:
		return


	if between_round_time_left <= 0.0:

		between_round_time_left = 0.0
		return


	between_round_time_left -= delta


	if between_round_time_left < 0.0:

		between_round_time_left = 0.0


# =========================================================
# START BETWEEN-ROUND PHASE
# =========================================================

func start_between_round_phase() -> void:

	between_round_time_left = (
		BETWEEN_ROUND_TIME_LIMIT
	)


	between_round_phase_active = true


	# Clear replacement information
	# from the previous between-round phase.
	sacrificed_character_name = ""

	replacement_character_name = ""

	replacement_upgrade_picks_remaining = 0

	replacement_completed_this_phase = false


# =========================================================
# END BETWEEN-ROUND PHASE
# =========================================================

func end_between_round_phase() -> void:

	between_round_phase_active = false

	between_round_time_left = 0.0


# =========================================================
# GET NEXT ROUND NUMBER
# =========================================================

func get_next_round_number() -> int:

	return (
		current_round
		+ 1
	)


# =========================================================
# GET REPLACEMENT CATCH-UP PICKS
# =========================================================
#
# Preparing for Round 2 = 2 picks
# Preparing for Round 3 = 3 picks
# Preparing for Round 4 = 4 picks
# Preparing for Round 5 = 5 picks
func get_replacement_catchup_count() -> int:

	return (
		get_next_round_number()
	)


# =========================================================
# RECORD REPLACEMENT
# =========================================================

func record_replacement(
	old_character_name: String,
	new_character_name: String
) -> void:

	sacrificed_character_name = (
		old_character_name
	)


	replacement_character_name = (
		new_character_name
	)


	replacement_upgrade_picks_remaining = (
		get_replacement_catchup_count()
	)


	replacement_completed_this_phase = false


	if not retired_character_names.has(
		old_character_name
	):

		retired_character_names.append(
			old_character_name
		)


# =========================================================
# NEW MATCH
# =========================================================

func configure_ai_challenge(difficulty: String, preview_pace: float = 1.0) -> void:
	review_contract_active = false
	profile_match_id = ""
	ai_challenge_active = true
	ai_difficulty = difficulty.to_lower()
	ai_combat_preview_pace = preview_pace if preview_pace in [1.0, 0.85, 0.75] else 1.0

func configure_standard_match() -> void:
	review_contract_active = false
	profile_match_id = ""
	ai_challenge_active = false
	ai_difficulty = ""
	ai_combat_preview_pace = 1.0

func reset_match() -> void:
	profile_match_id = ""

	last_enemy_formation.clear()
	last_enemy_art.clear()
	last_enemy_formation_round = 0

	selected_team.clear()

	enemy_team.clear()


	character_upgrades.clear()
	enemy_character_upgrades.clear()


	player_placements.clear()

	enemy_placements.clear()


	current_round = 1
	wins_needed = 4 if ai_challenge_active else 3
	last_round_winner = 0
	enemy_retired_character_names.clear()
	enemy_replacement_name = ""
	enemy_replacement_upgrade_picks = 0

	player_round_wins = 0

	enemy_round_wins = 0


	# Reset timer.
	between_round_time_left = 0.0

	between_round_phase_active = false


	# Reset replacement state.
	sacrificed_character_name = ""

	replacement_character_name = ""

	replacement_upgrade_picks_remaining = 0

	replacement_completed_this_phase = false

	retired_character_names.clear()


# =========================================================
# ROUND WINNER
# =========================================================

func record_round_winner(
	winning_team: int
) -> void:

	if winning_team == 1:

		player_round_wins += 1


	elif winning_team == 2:

		enemy_round_wins += 1


# =========================================================
# MATCH WINNER CHECK
# =========================================================

func is_match_over() -> bool:

	return (
		player_round_wins >= wins_needed
		or enemy_round_wins >= wins_needed
	)


# =========================================================
# GET MATCH WINNER
# =========================================================

func get_match_winner() -> int:

	if player_round_wins >= wins_needed:

		return 1


	if enemy_round_wins >= wins_needed:

		return 2


	return 0

## Review-only single-round fixed faction puzzle. No XP, Nectar or rank reward.
func start_review_contract() -> bool:
	if not PlayerProfile.owns_review_contract():
		return false
	configure_standard_match()
	reset_match()
	review_contract_active = true
	wins_needed = 1
	for path in ["Veyra", "Melora", "Tharos", "Aurex"]:
		selected_team.append(load("res://Data/%s.tres" % path))
	for path in ["Brontis", "Aurelia", "Kharvos", "Ignivar"]:
		enemy_team.append(load("res://Data/%s.tres" % path))
	enemy_placements = {"Brontis": Vector2i(1, 3), "Kharvos": Vector2i(2, 3), "Aurelia": Vector2i(1, 1), "Ignivar": Vector2i(2, 0)}
	return true
