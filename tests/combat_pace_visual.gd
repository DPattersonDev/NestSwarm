extends "res://tests/balance_benchmark.gd"
## Graphical fixture for side-by-side recording. Launch with
## godot --path . --script res://tests/combat_pace_visual.gd -- --combat-pace=0.75
func run() -> void:
	seed(420)
	var state = root.get_node("GameState")
	state.configure_standard_match()
	state.reset_match()
	state.wins_needed = 1
	var a := team_from_names(BALANCED_A)
	var b := team_from_names(BALANCED_B)
	state.selected_team.assign(a)
	state.enemy_team.assign(b)
	state.player_placements = formation(a)
	state.enemy_placements = formation(b)
	var game = load("res://game.tscn").instantiate()
	root.add_child(game)
	for unit in get_nodes_in_group("Characters"):
		unit.debug_combat_logs = false
