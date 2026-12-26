extends SceneTree
# Diagnostic benchmark, not a pass/fail balance criterion.
# Run: godot --headless --fixed-fps 60 --path . --script res://tests/ai_difficulty_benchmark.gd
# Human and AI should enter Round 1 without cards; older builds with hidden
# initial AI equipment are identified explicitly in the printed audit.
# Append -- --expanded for seven player compositions (including actual
# playtest rosters) and four seeds each.
const Layout = preload("res://scripts/board_layout.gd")
const BASE_GROUPS := [
	["Mordrax", "Thesira", "Tharos", "Nyxis"],
	["Veyra", "Melora", "Aurex", "Zekrin"],
	["Brontis", "Kharvos", "Ignivar", "Aurelia"]
]
const EXTRA_GROUPS := [
	["Droven", "Veyra", "Nyxis", "Tarsik"],
	["Noctren", "Mavros", "Solvyr", "Droven"],
	["Kaelor", "Scyrix", "Mavros", "Solvyr"],
	["Aurex", "Zekrin", "Melora", "Syrra"]
]
const PREFERRED := {
	"Vanguard": [Vector2i(1, 3), Vector2i(2, 3), Vector2i(0, 3), Vector2i(3, 3)],
	"Fighter": [Vector2i(2, 3), Vector2i(1, 3), Vector2i(3, 3), Vector2i(0, 3)],
	"Marksman": [Vector2i(1, 1), Vector2i(2, 1), Vector2i(0, 1), Vector2i(3, 1)],
	"Support": [Vector2i(2, 0), Vector2i(1, 0), Vector2i(0, 0), Vector2i(3, 0)],
	"Assassin": [Vector2i(0, 3), Vector2i(3, 3), Vector2i(0, 2), Vector2i(3, 2)]
}
func _initialize() -> void:
	call_deferred("run")

func _card_count(loadouts: Dictionary) -> int:
	var count := 0
	for cards in loadouts.values():
		count += cards.size()
	return count

func run() -> void:
	await process_frame
	var state = root.get_node("GameState")
	var db = root.get_node("UpgradeDatabase")
	var ai = root.get_node("AIOpponent")
	var scores := {"medium": 0, "extreme": 0}
	var starting_cards := {"medium": 0, "extreme": 0}
	var drafts: Dictionary = {}
	var nyzara_picks := 0
	var nyzara_offers := 0
	var nyzara_eligible := 0
	var expanded := "--expanded" in OS.get_cmdline_user_args()
	var groups: Array = BASE_GROUPS.duplicate()
	if expanded:
		groups.append_array(EXTRA_GROUPS)
	var seeds: Array[int] = [241, 258, 275, 292] if expanded else [241, 258]
	for group in groups:
		for trial_seed in seeds:
			for difficulty in ["medium", "extreme"]:
				seed(trial_seed)
				state.configure_ai_challenge(difficulty)
				state.reset_match()
				state.wins_needed = 1
				for name in group:
					var character = db.get_character_data(name)
					state.selected_team.append(character)
					# Deterministic unique legal placement, including duplicate roles.
					for cell in PREFERRED.get(character.class_role, []) + Layout.all_cells(false):
						if cell not in state.player_placements.values():
							state.player_placements[name] = cell
							break
				var game = load("res://game.tscn").instantiate()
				root.add_child(game)
				await process_frame
				var enemy_names: Array[String] = []
				for member in state.enemy_team:
					enemy_names.append(member.character_name)
				var card_count := _card_count(state.enemy_character_upgrades)
				starting_cards[difficulty] += card_count
				if difficulty == "extreme":
					var sorted_names := enemy_names.duplicate()
					sorted_names.sort()
					drafts["|".join(PackedStringArray(sorted_names))] = true
					var details: Dictionary = ai.get_last_extreme_draft_details() if ai.has_method("get_last_extreme_draft_details") else {}
					if "Nyzara" not in group:
						nyzara_eligible += 1
						if "Nyzara" in enemy_names:
							nyzara_picks += 1
						if "Nyzara" in details.get("offer", []):
							nyzara_offers += 1
					print("AI_BENCH_DRAFT player=", group, " seed=", trial_seed, " offer=", details.get("offer", ["LEGACY unrestricted draft"]), " team=", enemy_names, " AI starting cards=", card_count)
				for unit in get_nodes_in_group("Characters"):
					unit.debug_combat_logs = false
				var frames := 0
				while state.last_round_winner == 0 and frames < 60 * 120:
					await process_frame
					frames += 1
				var winner: int = state.last_round_winner
				if winner == 2:
					scores[difficulty] += 1
				print("AI_BENCH ", difficulty, " player ", group, " seed ", trial_seed, " winner ", winner, " time ", float(frames)/60, " player initial=", _card_count(state.character_upgrades), " AI initial=", card_count)
				game.queue_free()
				await process_frame
				await process_frame
	print("AI_BENCH_RESULT ", scores, " / ", groups.size() * seeds.size(), " rounds each")
	print("AI_BENCH_FAIRNESS AI starting cards=", starting_cards, " Extreme unique drafts=", drafts.size(), " Nyzara eligible trials=", nyzara_eligible, " offered=", nyzara_offers, " selected=", nyzara_picks)
	quit()

