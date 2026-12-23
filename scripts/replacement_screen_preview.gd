extends Node2D

## Temporary editor preview for the locked Sacrifice Screen 3 layout.
## Run Scene/ReplacementScreenPreview.tscn with F6. This only seeds in-memory
## match state and does not change saved game data.

func _ready() -> void:
	GameState.selected_team.clear()
	for character_name in ["Raxen", "Karnyx", "Scyrix", "Aurex"]:
		GameState.selected_team.append(load("res://Data/" + character_name + ".tres"))

	GameState.character_upgrades.clear()
	GameState.retired_character_names.clear()
	GameState.player_placements.clear()
	GameState.sacrificed_character_name = ""
	GameState.replacement_character_name = ""
	GameState.current_round = 1
	GameState.between_round_time_left = 53.0
	GameState.between_round_phase_active = true

	get_tree().change_scene_to_file("res://Scene/ReplacementSelect.tscn")
