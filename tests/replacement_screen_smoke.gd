extends SceneTree

var failures: int = 0

func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func text_in(node: Node) -> String:
	var result := ""
	if node is Label:
		result += node.text + "\n"
	for child in node.get_children():
		result += text_in(child)
	return result


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	var state = root.get_node("GameState")
	var original_team: Array = state.selected_team.duplicate()
	var original_upgrades: Dictionary = state.character_upgrades.duplicate(true)
	var original_retired: Array = state.retired_character_names.duplicate()
	var original_time: float = state.between_round_time_left
	var original_phase: bool = state.between_round_phase_active

	state.selected_team.clear()
	for character_name in ["Raxen", "Karnyx", "Scyrix", "Aurex"]:
		state.selected_team.append(load("res://Data/" + character_name + ".tres"))
	state.character_upgrades = {
		"Aurex": [
			{"id": "kinetic_overcharge", "name": "Kinetic Overcharge", "description": "+8 Damage", "damage_bonus": 8},
			{"id": "up_armored", "name": "Up-Armored", "description": "+100 Maximum Health", "health_bonus": 100}
		]
	}
	state.retired_character_names.clear()
	state.between_round_time_left = 53.0
	state.between_round_phase_active = true

	var screen = load("res://Scene/ReplacementSelect.tscn").instantiate()
	root.add_child(screen)
	await process_frame

	check(screen.avatar_nodes.size() == 4, "Replacement screen must show all four current characters")
	var arena_background: TextureRect = screen.get_child(0)
	check(arena_background.texture.resource_path.ends_with("vesper_arena_placeholder.png"), "Screen must use the wide Vesper arena artwork")
	check(screen.altar.get_child_count() == 0, "Central offering target must stay transparent over the arena platform")
	for i in range(4):
		var data: CharacterData = state.selected_team[i]
		var avatar = screen.avatar_nodes[i]
		check(avatar.character_data == data, "%s avatar must reference its actual CharacterData" % data.character_name)
		check(avatar.portrait.texture == data.battle_texture, "%s must use its real battle PNG" % data.character_name)
		check(data.battle_texture != null, "%s battle texture must be assigned" % data.character_name)

	screen._on_avatar_selected(3)
	var details: String = text_in(screen.detail_content)
	check(details.contains("Aurex"), "Inspection panel must show selected character")
	check(details.contains("TRAITS"), "Inspection panel must include character traits")
	check(screen.detail_panel.get_child_count() == 1, "Inspection panel must contain its scrollable detail view")
	check(details.contains("Golden Barrage"), "Inspection panel must show actual signature ability")
	check(details.contains("Needle Line"), "Inspection panel must show actual basic ability")
	check(details.contains("HP  230"), "Inspection panel must include owned health upgrades")
	check(details.contains("ATK  21"), "Inspection panel must include owned damage upgrades")
	check(details.contains("Kinetic Overcharge"), "Inspection panel must list earned upgrades")

	# Clicking only inspects. A sacrifice is not armed until the avatar is
	# deliberately dropped on the altar.
	check(screen.confirm_button.disabled, "Inspecting a character must not enable sacrifice")
	screen._on_altar_character_dropped(3)
	check(not screen.confirm_button.disabled, "Dropping an avatar on altar enables confirmation")
	check(screen.pending_sacrifice_index == 3, "Altar drop must identify the offered character")
	screen._on_confirm_pressed()
	await process_frame
	check(screen.replacement_stage, "Confirmed offering should advance to recruit selection")
	check(state.sacrificed_character_name == "Aurex", "Sacrifice must record the selected character")
	check(state.retired_character_names.has("Aurex"), "Sacrificed character must be retired")
	check(not state.character_upgrades.has("Aurex"), "Sacrifice must remove old character upgrades")
	check(screen.replacement_choices.size() == 4, "Four eligible replacements should be offered")
	check(screen.avatar_nodes.size() == 4, "Replacement candidates should use the same avatar layout")
	check(not screen.avatar_nodes[0].can_drag, "Replacement candidates must not be draggable for sacrifice")
	for candidate in screen.replacement_choices:
		check(candidate.character_name != "Aurex", "Retired character cannot be offered again")
		check(candidate.battle_texture != null, "%s replacement art must be assigned" % candidate.character_name)

	screen._on_avatar_selected(0)
	check(not screen.confirm_button.disabled, "Selecting a recruit enables recruitment confirmation")
	check(text_in(screen.detail_content).contains(screen.replacement_choices[0].character_name), "Recruit inspection must show candidate details")

	screen.queue_free()
	await process_frame
	state.selected_team.clear()
	for data in original_team:
		state.selected_team.append(data)
	state.character_upgrades = original_upgrades
	state.retired_character_names.clear()
	for name in original_retired:
		state.retired_character_names.append(name)
	state.between_round_time_left = original_time
	state.between_round_phase_active = original_phase

	print("Vesper replacement screen smoke: %s (%d failures)" % ["PASS" if failures == 0 else "FAIL", failures])
	quit(0 if failures == 0 else 1)
