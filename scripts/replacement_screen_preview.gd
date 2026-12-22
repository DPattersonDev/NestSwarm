extends Node2D

## Temporary editor preview entry point for the Vesper replacement UI.
## Run Scene/ReplacementScreenPreview.tscn with F6; this only seeds in-memory
## match state and does not modify saved game data.

func _ready() -> void:
	GameState.selected_team.clear()
	for character_name in ["Raxen", "Karnyx", "Scyrix", "Aurex"]:
		GameState.selected_team.append(load("res://Data/" + character_name + ".tres"))

	GameState.character_upgrades.clear()
	GameState.character_upgrades["Aurex"] = [
		{
			"id": "kinetic_overcharge",
			"name": "Kinetic Overcharge",
			"description": "+8 Damage",
			"damage_bonus": 8
		},
		{
			"id": "up_armored",
			"name": "Up-Armored",
			"description": "+100 Maximum Health",
			"health_bonus": 100
		}
	]
	GameState.retired_character_names.clear()
	GameState.sacrificed_character_name = ""
	GameState.current_round = 1
	GameState.between_round_time_left = 53.0
	GameState.between_round_phase_active = true

	get_tree().change_scene_to_file("res://Scene/ReplacementSelect.tscn")
