extends SceneTree
const Stats = preload("res://scripts/combat_statistics.gd")
var failures := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	await process_frame
	root.size = Vector2i(1152, 760)
	var state = root.get_node("GameState")
	state.configure_ai_challenge("medium")
	state.reset_match()
	for unit_name in ["Mordrax", "Thesira", "Tharos", "Nyxis"]:
		state.selected_team.append(load("res://Data/%s.tres" % unit_name))
	for unit_name in ["Veyra", "Brontis", "Melora", "Aurex"]:
		state.enemy_team.append(load("res://Data/%s.tres" % unit_name))
	# Exercise the same placement scene players use.
	var placement = load("res://Scene/Placement.tscn").instantiate()
	root.add_child(placement)
	placement.placement_timer_active = false
	await process_frame
	var toggle: Button = placement.get_node("CharacterDetailsToggle")
	var panel: PanelContainer = placement.get_node("CharacterLedger")
	toggle.pressed.emit()
	await process_frame
	check(panel.visible, "Placement detail panel did not open")
	for item in placement.placement_overview:
		check(not item.visible, "Placement overview overlaps ledger")
	check(not panel.get_rect().intersects(toggle.get_rect()), "Details toggle overlaps ledger")
	check(panel.get_rect().end.y <= placement.start_round_button.position.y, "Ledger overlaps Start Round")
	toggle.pressed.emit()
	await process_frame
	check(not panel.visible, "Placement detail panel did not close")
	for item in placement.placement_overview:
		check(item.visible, "Placement overview did not return")
	placement.queue_free()
	await process_frame

	# Exercise actual battle scene and character scripts.
	var battle = load("res://game.tscn").instantiate()
	root.add_child(battle)
	battle.set_process(false)
	var units: Array = get_nodes_in_group("Characters")
	for unit in units:
		unit.set_physics_process(false)
		unit.debug_combat_logs = false
	await process_frame
	await process_frame
	check(battle.roster_panel.get_child_count() == 8, "Missing battle roster entries")
	check(battle.hud.get_rect().end.x <= root.get_visible_rect().end.x, "HUD clipped to right")
	check(battle.hud.get_rect().end.y <= root.get_visible_rect().end.y, "HUD clipped to bottom")
	# David prefers health and identity in the side roster only, not on sprites.
	battle._update_roster()
	for unit in units:
		for child in unit.get_children():
			var child_script: Script = child.get_script()
			check(child_script == null or child_script.resource_path != "res://scripts/battle_health_bar.gd", "Floating health or team marker attached to unit")
		var roster_entry: Dictionary = {}
		for entry in battle.roster_rows:
			if entry["unit"].get_ref() == unit:
				roster_entry = entry
				break
		check(not roster_entry.is_empty(), "Unit missing from side HP roster")
		if not roster_entry.is_empty():
			var button: Button = roster_entry["button"]
			check(button.text == "%s  %d/%d" % [unit.get_character_name(), unit.current_health, unit.max_health], "Side roster HP missing or incorrect")
			var expected_color := Color("#7de3ff") if unit.team_id == 1 else Color("#ffb580")
			check(button.get_theme_color("font_color") == expected_color, "Side team color missing")
	var ally = units[0]
	var opponent = units[4]
	battle._select_battle_unit(ally)
	check(battle.ledger_title_label.text.contains(ally.get_character_name()), "Live ledger did not select ally")
	check(battle.ledger_panel.get_global_rect().position.x > 660.0, "Ledger covers battlefield")
	Stats.reset()
	opponent.current_health = 15
	opponent.current_shield = 0
	var hp_before: int = opponent.current_health
	opponent.take_damage(3, ally)
	var hp_removed: int = hp_before - opponent.current_health
	check(Stats.summary()[1]["damage"] == hp_removed, "Damage telemetry must match actual HP removed")
	var hp_after: int = opponent.current_health
	opponent.heal(10, opponent)
	check(Stats.summary()[2]["healing"] == opponent.current_health - hp_after, "Healing telemetry must match actual HP restored")
	battle.combat_over = true
	state.player_round_wins = 4
	battle.update_score_label()
	battle.end_match()
	await process_frame
	await process_frame
	check(battle.results_panel.visible, "Match results were not shown")
	check(battle.winner_label.text == "VICTORY", "Wrong match title")
	var buttons: Array[String] = []
	for child in battle.results_panel.get_children():
		if child is Button:
			buttons.append(child.text)
	check("PLAY AGAIN" in buttons and "MAIN MENU" in buttons, "Missing result navigation")
	check(battle.hud.get_rect().end.x <= root.get_visible_rect().end.x, "Results clipped")
	battle.queue_free()
	await process_frame
	print("Combat usability smoke: ", failures, " failures")
	quit(0 if failures == 0 else 1)
