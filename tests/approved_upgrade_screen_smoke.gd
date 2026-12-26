extends SceneTree
var failures := 0


func _initialize() -> void:
	call_deferred("run")


func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failures += 1


func make_match() -> void:
	var state = root.get_node("GameState")
	state.configure_standard_match()
	state.reset_match()
	for member in ["Mordrax", "Thesira", "Veltrix", "Nyxis"]:
		state.selected_team.append(load("res://Data/%s.tres" % member))
	for enemy in ["Veyra", "Aurex", "Melora", "Tharos"]:
		state.enemy_team.append(load("res://Data/%s.tres" % enemy))
	state.start_between_round_phase()


func open_upgrade():
	change_scene_to_file("res://Scene/UpgradeSelect.tscn")
	await process_frame
	await process_frame
	return current_scene


func item(db, id: String) -> Dictionary:
	for entry in db.equipment:
		if entry.id == id:
			return entry
	return {}


func click(button: Button) -> void:
	var at := button.get_global_rect().get_center()
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.position = at
		event.global_position = at
		event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
		root.push_input(event, true)
		await process_frame
		await process_frame


func run() -> void:
	root.size = Vector2i(1152, 760)
	var state = root.get_node("GameState")
	var db = root.get_node("UpgradeDatabase")
	make_match()
	# Check right ledger using actual permanent equipment, not sample hardcoded stats.
	state.character_upgrades["Veltrix"] = [item(db, "long_barrel_conversion").duplicate(true), item(db, "rapid_cycle_mechanism").duplicate(true)]
	var screen = await open_upgrade()
	check(screen != null and screen.scene_file_path == "res://Scene/UpgradeSelect.tscn", "Actual upgrade scene opens")
	if screen == null:
		quit(1)
		return
	check(screen.squad_buttons.size() == 4, "All four selected squad slots are real")
	check(screen.upgrade_buttons.size() == 3, "Three actual upgrade choices")
	screen.choices_by_character["Veltrix"] = [item(db, "rapid_cycle_mechanism"), db.class_upgrades["Marksman"][0], db.get_special("Veltrix")]
	await click(screen.squad_buttons[2])
	check(screen.current_character_index == 2, "Squad slot navigation")
	check(screen.upgrade_titles[0].text == "Toxic Barrage" and screen.upgrade_titles[1].text == "Ricochet Round" and screen.upgrade_titles[2].text == "Rapid Cycle Mechanism", "Approved category and live offer order")
	check(screen.upgrade_icons[0].texture.get_meta("source_texture", null) == state.selected_team[2].battle_texture, "Special uses actual character art")
	check(screen.upgrade_icons[1].texture.resource_path == "res://Art/UpgradeIcons/ricochet_round.svg" and screen.upgrade_icons[2].texture.resource_path == "res://Art/UpgradeIcons/rapid_cycle_mechanism.svg", "Approved reused SVG icons")
	check(screen.upgrade_descriptions[0].text == db.get_special("Veltrix").description, "Full actual upgrade description")
	check(screen.stat_values.Range.text == "%d hex" % (state.selected_team[2].get_natural_attack_hexes() + 1), "Range reflects actual natural and equipment hex reach")
	check(screen.stat_values.Cooldown.text == "%.2f s" % maxf(0.25, state.selected_team[2].attack_cooldown - 0.2), "Cooldown matches actual equipment")
	check("1/2 OWNED" in screen.upgrade_categories[2].text, "Copy limit visible")
	check(screen.ledger_name_label.text == "Veltrix" and screen.ledger_portrait.texture.get_meta("source_texture", null) == state.selected_team[2].battle_texture, "Current build art and name")
	check(screen.timer_label.text.contains(":"), "Shared timer shown as minutes and seconds")
	check(not screen.body_layout.vertical, "Desktop side-by-side layout")
	check(screen.ledger_panel.position.x > screen.upgrade_container.position.x, "Ledger is to the right of the cards")
	check(screen.ledger_panel.get_global_rect().end.x <= screen.get_rect().size.x + 1.0, "Ledger stays within the upgrade viewport")
	check(screen.upgrade_buttons[0].get_global_rect().end.x <= screen.ledger_panel.get_global_rect().position.x, "Cards do not overlap ledger")
	screen.squad_buttons[0].pressed.emit()
	screen.squad_buttons[2].pressed.emit()
	check(screen.upgrade_titles[0].text == "Toxic Barrage", "Offers preserved after browsing another squad slot")
	await click(screen.upgrade_buttons[2])
	check(state.character_upgrades["Veltrix"].size() == 3, "Selecting one card adds exactly one upgrade")
	check(screen.upgraded_this_round.has("Veltrix"), "Normal pick marked complete")
	screen.squad_buttons[2].pressed.emit()
	check(screen.upgrade_buttons[0].disabled and screen.upgrade_buttons[1].disabled and screen.upgrade_buttons[2].disabled, "No second normal pick")
	check(db.get_upgrade_pool("Veltrix").all(func(choice): return choice.id != "rapid_cycle_mechanism"), "Repeatable copy cap enforced by existing database")
	check(screen.ledger_upgrades_label.text.contains("Rapid Cycle Mechanism x2"), "Owned upgrades ledger groups copies")

	# Narrow display must stack rather than clipping the right-side build ledger.
	root.size = Vector2i(680, 800)
	await process_frame
	await process_frame
	check(screen.body_layout.vertical and screen.squad_grid.columns == 2, "Narrow viewport stacks cards and ledger")
	root.size = Vector2i(1152, 760)
	await process_frame

	# Verify actual replacement catch-up, then timer completion into Placement.
	make_match()
	state.record_replacement("Tharos", "Veltrix")
	screen = await open_upgrade()
	check(screen.catchup_mode and screen.current_character_index == 2, "Catch-up starts on replacement")
	check(screen.squad_buttons[0].disabled and screen.squad_buttons[1].disabled and screen.squad_buttons[3].disabled, "Other squad slots are locked during catch-up")
	var before: int = state.replacement_upgrade_picks_remaining
	screen.upgrade_buttons[0].pressed.emit()
	check(state.replacement_upgrade_picks_remaining == before - 1 and screen.catchup_mode, "First catch-up card is saved and refreshes")
	screen.upgrade_buttons[0].pressed.emit()
	check(not screen.catchup_mode and state.replacement_completed_this_phase and screen.upgraded_this_round.has("Veltrix"), "Catch-up completion does not grant a normal pick")
	check(state.character_upgrades["Veltrix"].size() == before, "Exactly the required catch-up picks")
	state.between_round_time_left = 0.0
	await process_frame
	await process_frame
	await process_frame
	check(state.current_round == 2 and not state.between_round_phase_active, "Timer auto-completes and advances the round once")
	check(current_scene != null and current_scene.scene_file_path == "res://Scene/Placement.tscn", "Real Placement scene reached")
	for member in state.selected_team:
		var count: int = state.character_upgrades.get(member.character_name, []).size()
		check(count == (before if member.character_name == "Veltrix" else 1), "Correct total picks after timeout: " + member.character_name)
	print("Approved upgrade screen smoke: %s" % ("PASS" if failures == 0 else "FAIL"))
	quit(0 if failures == 0 else 1)
