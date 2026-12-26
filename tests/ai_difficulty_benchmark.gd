extends SceneTree
# Diagnostic benchmark, not a pass/fail balance criterion.
# Run: godot --headless --fixed-fps 60 --path . --script res://tests/ai_difficulty_benchmark.gd
# Three player compositions with two seeds each; identical strong fixed player
# kits for both difficulties. Reports first-round outcomes, not match win rate.
var groups := [
	["Mordrax", "Thesira", "Tharos", "Nyxis"],
	["Veyra", "Melora", "Aurex", "Zekrin"],
	["Brontis", "Kharvos", "Ignivar", "Aurelia"]
]
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	await process_frame
	var state = root.get_node("GameState")
	var db = root.get_node("UpgradeDatabase")
	var scores := {"medium": 0, "extreme": 0}
	for group in groups:
		for trial in range(2):
			for difficulty in ["medium", "extreme"]:
				seed(241 + trial * 17)
				state.configure_ai_challenge(difficulty)
				state.reset_match()
				state.wins_needed = 1
				for name in group:
					var character = db.get_character_data(name)
					state.selected_team.append(character)
					# Identical player loadouts for both difficulty levels.
					var item_id := "up_armored" if character.class_role in ["Vanguard", "Fighter"] else "kinetic_overcharge"
					for item in db.equipment:
						if item["id"] == item_id:
							state.character_upgrades[name] = [item.duplicate(true)]
					match character.class_role:
						"Vanguard": state.player_placements[name] = Vector2i(1, 3)
						"Fighter": state.player_placements[name] = Vector2i(2, 3)
						"Marksman": state.player_placements[name] = Vector2i(1, 1)
						"Support": state.player_placements[name] = Vector2i(2, 0)
						"Assassin": state.player_placements[name] = Vector2i(0, 3)
				var game = load("res://game.tscn").instantiate()
				root.add_child(game)
				await process_frame
				for unit in get_nodes_in_group("Characters"):
					unit.debug_combat_logs = false
				var frames := 0
				while state.last_round_winner == 0 and frames < 60 * 120:
					await process_frame
					frames += 1
				var winner: int = state.last_round_winner
				if winner == 2:
					scores[difficulty] += 1
				print("AI_BENCH ", difficulty, " player ", group, " seed ", 241 + trial * 17, " winner ", winner, " time ", float(frames)/60)
				game.queue_free()
				await process_frame
				await process_frame
	print("AI_BENCH_RESULT ", scores, " / 6 rounds each")
	quit()
