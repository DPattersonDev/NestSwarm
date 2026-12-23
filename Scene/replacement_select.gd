extends Control

const AvatarSceneScript = preload("res://scripts/replacement_avatar.gd")
const AltarSceneScript = preload("res://scripts/replacement_altar.gd")
const BASE_SIZE := Vector2(1672.0, 941.0)
const GOLD := Color("#f2bb4e")
const PALE_GOLD := Color("#ffe0a0")
const INK := Color("#100d0b")
const PANEL := Color(0.035, 0.025, 0.022, 0.97)

var veyra = preload("res://Data/Veyra.tres")
var zekrin = preload("res://Data/Zekrin.tres")
var melora = preload("res://Data/Melora.tres")
var tharos = preload("res://Data/Tharos.tres")
var aurex = preload("res://Data/Aurex.tres")
var kaelor = preload("res://Data/Kaelor.tres")
var syrra = preload("res://Data/Syrra.tres")
var droven = preload("res://Data/Droven.tres")
var nyxis = preload("res://Data/Nyxis.tres")
var velkara = preload("res://Data/Velkara.tres")
var lunara = preload("res://Data/Lunara.tres")
var vorren = preload("res://Data/Vorren.tres")
var noctren = preload("res://Data/Noctren.tres")
var solvyr = preload("res://Data/Solvyr.tres")
var mavros = preload("res://Data/Mavros.tres")
var karnyx = preload("res://Data/Karnyx.tres")
var raxen = preload("res://Data/Raxen.tres")
var vexira = preload("res://Data/Vexira.tres")
var tarsik = preload("res://Data/Tarsik.tres")
var myraxa = preload("res://Data/Myraxa.tres")
var brontis = preload("res://Data/Brontis.tres")
var kharvos = preload("res://Data/Kharvos.tres")
var virex = preload("res://Data/Virex.tres")
var ignivar = preload("res://Data/Ignivar.tres")
var aurelia = preload("res://Data/Aurelia.tres")
var mordrax = preload("res://Data/Mordrax.tres")
var scyrix = preload("res://Data/Scyrix.tres")
var nyzara = preload("res://Data/Nyzara.tres")
var veltrix = preload("res://Data/Veltrix.tres")
var thesira = preload("res://Data/Thesira.tres")

var full_roster: Array[CharacterData] = []
var replacement_choices: Array[CharacterData] = []
var avatar_nodes: Array = []

var canvas: Control
var timer_label: Label
var instruction_label: Label
var detail_panel: PanelContainer
var detail_content: VBoxContainer
var altar: Control
var back_button: Button
var skip_button: Button
var confirm_button: Button

var selected_sacrifice_index: int = -1
var pending_sacrifice_index: int = -1
var selected_replacement_index: int = -1
var sacrifice_confirmed: bool = false
var replacement_stage: bool = false
var timer_finished: bool = false


class BeeMark extends Control:
	func _draw() -> void:
		var c := size * 0.5
		var gold := Color("#f5c34f")
		draw_colored_polygon(PackedVector2Array([
			c + Vector2(-5, -5), c + Vector2(-34, -17),
			c + Vector2(-23, 4), c + Vector2(-4, 7)
		]), gold)
		draw_colored_polygon(PackedVector2Array([
			c + Vector2(5, -5), c + Vector2(34, -17),
			c + Vector2(23, 4), c + Vector2(4, 7)
		]), gold)
		draw_circle(c + Vector2(0, -10), 5.5, gold)
		draw_colored_polygon(PackedVector2Array([
			c + Vector2(0, -3), c + Vector2(10, 9),
			c + Vector2(7, 23), c + Vector2(0, 29),
			c + Vector2(-7, 23), c + Vector2(-10, 9)
		]), gold)
		for y in [7.0, 15.0, 22.0]:
			draw_line(c + Vector2(-6, y), c + Vector2(6, y), Color("#6c481a"), 2.0, true)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	create_full_roster()
	_build_screen()
	show_sacrifice_choices()
	_fit_canvas()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_fit_canvas()


func _fit_canvas() -> void:
	if canvas == null:
		return
	var factor := minf(size.x / BASE_SIZE.x, size.y / BASE_SIZE.y)
	canvas.scale = Vector2.ONE * factor
	canvas.position = (size - BASE_SIZE * factor) * 0.5


func _process(_delta: float) -> void:
	_update_timer()
	if timer_finished or GameState.between_round_time_left > 0.0:
		return
	timer_finished = true
	_handle_timer_expired()


func create_full_roster() -> void:
	full_roster = [
		veyra, zekrin, melora, tharos, aurex,
		kaelor, syrra, droven, nyxis, velkara,
		lunara, vorren, noctren, solvyr, mavros,
		karnyx, raxen, vexira, tarsik, myraxa,
		brontis, kharvos, virex, ignivar, aurelia,
		mordrax, scyrix, nyzara, veltrix, thesira
	]


func _build_screen() -> void:
	canvas = Control.new()
	canvas.name = "SacrificeScreenCanvas"
	canvas.size = BASE_SIZE
	canvas.custom_minimum_size = BASE_SIZE
	add_child(canvas)

	var background := TextureRect.new()
	background.name = "VesperArenaBackground"
	background.texture = preload("res://Art/Arenas/Vesper/vesper_arena_placeholder.png")
	background.position = Vector2(-76, 0)
	background.size = Vector2(BASE_SIZE.x, BASE_SIZE.y * 1.38)
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_SCALE
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(background)

	var shade := ColorRect.new()
	shade.color = Color(0.035, 0.022, 0.008, 0.17)
	shade.size = BASE_SIZE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(shade)

	_build_header()
	_build_timer()
	_build_detail_panel()
	_build_altar()
	_build_buttons()


func _build_header() -> void:
	var header := PanelContainer.new()
	header.name = "ReplacementHeader"
	header.position = Vector2(18, 16)
	header.size = Vector2(970, 82)
	header.add_theme_stylebox_override("panel", _panel_style(Color(0.035, 0.025, 0.018, 0.82), Color(0.72, 0.48, 0.18, 0.55), 8))
	canvas.add_child(header)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	header.add_child(row)

	var emblem := BeeMark.new()
	emblem.custom_minimum_size = Vector2(78, 70)
	emblem.size = Vector2(78, 70)
	row.add_child(emblem)

	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", 0)
	row.add_child(words)

	var title := _label("REPLACEMENT", 35, PALE_GOLD)
	title.custom_minimum_size.y = 43
	words.add_child(title)

	instruction_label = _label("Select a character to inspect their stats, then drag them to the altar to sacrifice them.", 18, Color("#fff3df"))
	instruction_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_child(instruction_label)


func _build_timer() -> void:
	var timer_panel := PanelContainer.new()
	timer_panel.name = "RoundTimerPanel"
	timer_panel.position = Vector2(1390, 16)
	timer_panel.size = Vector2(258, 74)
	timer_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.04, 0.025, 0.015, 0.9), Color("#d99c37"), 8))
	canvas.add_child(timer_panel)
	timer_label = _label("", 20, PALE_GOLD)
	timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	timer_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	timer_panel.add_child(timer_label)
	_update_timer()


func _build_detail_panel() -> void:
	detail_panel = PanelContainer.new()
	detail_panel.name = "CharacterInspectionPanel"
	detail_panel.position = Vector2(1224, 128)
	detail_panel.size = Vector2(410, 665)
	detail_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.025, 0.022, 0.023, 0.97), Color("#c58b35"), 13))
	canvas.add_child(detail_panel)

	var scroll := ScrollContainer.new()
	scroll.name = "InspectionScroll"
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	detail_panel.add_child(scroll)

	detail_content = VBoxContainer.new()
	detail_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_content.add_theme_constant_override("separation", 7)
	scroll.add_child(detail_content)


func _build_altar() -> void:
	altar = AltarSceneScript.new()
	altar.name = "CentralBeeAltarDropTarget"
	altar.position = Vector2(310, 610)
	altar.size = Vector2(900, 165)
	altar.character_dropped.connect(_on_altar_character_dropped)
	canvas.add_child(altar)


func _build_buttons() -> void:
	back_button = _button("←  Back", Vector2(22, 850), Vector2(165, 64), _on_back_pressed)
	back_button.name = "BackButton"
	canvas.add_child(back_button)

	skip_button = _button("Skip Replacement", Vector2(642, 850), Vector2(332, 64), _on_skip_pressed)
	skip_button.name = "SkipReplacementButton"
	canvas.add_child(skip_button)

	confirm_button = _button("Confirm Sacrifice", Vector2(1210, 850), Vector2(430, 64), _on_confirm_pressed)
	confirm_button.name = "ConfirmSacrificeButton"
	confirm_button.disabled = true
	canvas.add_child(confirm_button)


func _panel_style(fill: Color, border: Color, padding: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.content_margin_left = padding
	style.content_margin_right = padding
	style.content_margin_top = padding
	style.content_margin_bottom = padding
	return style


func _label(value: String, font_size: int = 18, color: Color = Color.WHITE) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color("#17100a"))
	label.add_theme_constant_override("outline_size", 2)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _button(value: String, pos: Vector2, dimensions: Vector2, action: Callable) -> Button:
	var button := Button.new()
	button.text = value
	button.position = pos
	button.size = dimensions
	button.add_theme_font_size_override("font_size", 23)
	button.add_theme_color_override("font_color", Color("#fff0d1"))
	button.add_theme_color_override("font_hover_color", PALE_GOLD)
	button.add_theme_color_override("font_pressed_color", GOLD)
	button.add_theme_stylebox_override("normal", _panel_style(Color("#18120c"), Color("#d79b3e"), 8))
	button.add_theme_stylebox_override("hover", _panel_style(Color("#382612"), Color("#ffca63"), 8))
	button.add_theme_stylebox_override("pressed", _panel_style(Color("#4a3216"), Color("#ffda82"), 8))
	button.add_theme_stylebox_override("disabled", _panel_style(Color(0.09, 0.07, 0.05, 0.7), Color(0.46, 0.35, 0.19, 0.65), 8))
	button.pressed.connect(action)
	return button


func _clear_children(node: Node) -> void:
	for child in node.get_children():
		child.queue_free()


func _populate_lineup(characters: Array, allow_drag: bool) -> void:
	for child in avatar_nodes:
		if is_instance_valid(child):
			child.queue_free()
	avatar_nodes.clear()

	var count := characters.size()
	var start_x := 20.0
	if count < 4:
		start_x += float(4 - count) * 140.0

	for i in range(count):
		var data: CharacterData = characters[i]
		var avatar = AvatarSceneScript.new()
		avatar.setup(data, i, allow_drag)
		avatar.position = Vector2(start_x + float(i) * 280.0, 175.0)
		avatar.selected.connect(_on_avatar_selected)
		canvas.add_child(avatar)
		avatar_nodes.append(avatar)


func show_sacrifice_choices() -> void:
	replacement_stage = false
	pending_sacrifice_index = -1
	selected_sacrifice_index = -1
	selected_replacement_index = -1
	sacrifice_confirmed = false
	_populate_lineup(GameState.selected_team, true)
	instruction_label.text = "Select a character to inspect their stats, then drag them to the altar to sacrifice them."
	altar.visible = true
	altar.reset_drop_state()
	confirm_button.text = "Confirm Sacrifice"
	confirm_button.disabled = true
	skip_button.disabled = false
	if GameState.selected_team.size() > 0:
		_on_avatar_selected(mini(3, GameState.selected_team.size() - 1))
	else:
		_show_empty_details()


func show_replacement_choices() -> void:
	replacement_stage = true
	selected_replacement_index = -1
	_populate_lineup(replacement_choices, false)
	instruction_label.text = "Choose a replacement for your colony."
	altar.visible = false
	confirm_button.text = "Recruit Replacement"
	confirm_button.disabled = true
	skip_button.disabled = true
	if replacement_choices.size() > 0:
		_on_avatar_selected(0)
	else:
		_show_empty_details()


func _on_avatar_selected(index: int) -> void:
	if replacement_stage:
		if index < 0 or index >= replacement_choices.size():
			return
		selected_replacement_index = index
		for i in range(avatar_nodes.size()):
			avatar_nodes[i].set_selected(i == index)
		confirm_button.disabled = false
		_show_character_details(replacement_choices[index], false)
		return

	if index < 0 or index >= GameState.selected_team.size():
		return
	if pending_sacrifice_index != -1 and pending_sacrifice_index != index:
		pending_sacrifice_index = -1
		confirm_button.disabled = true
		altar.reset_drop_state()
	selected_sacrifice_index = index
	for i in range(avatar_nodes.size()):
		avatar_nodes[i].set_selected(i == index)
	_show_character_details(GameState.selected_team[index], true)


func _on_altar_character_dropped(index: int) -> void:
	if sacrifice_confirmed or replacement_stage:
		return
	if index < 0 or index >= GameState.selected_team.size():
		return
	pending_sacrifice_index = index
	selected_sacrifice_index = index
	for i in range(avatar_nodes.size()):
		avatar_nodes[i].set_selected(i == index)
	confirm_button.disabled = false
	_show_character_details(GameState.selected_team[index], true)
	instruction_label.text = "%s offered. Press Confirm Sacrifice to continue." % GameState.selected_team[index].character_name


func _show_empty_details() -> void:
	_clear_children(detail_content)
	detail_content.add_child(_label("CHARACTER DETAILS", 22, GOLD))
	detail_content.add_child(_label("Select a character to inspect their current stats and abilities.", 16, Color("#e6d7c3")))


func _show_character_details(data: CharacterData, include_owned_upgrades: bool) -> void:
	_clear_children(detail_content)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	detail_content.add_child(top)

	var portrait := TextureRect.new()
	portrait.custom_minimum_size = Vector2(132, 210)
	portrait.size = Vector2(132, 210)
	portrait.texture = data.battle_texture
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(portrait)

	var identity := VBoxContainer.new()
	identity.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	identity.add_theme_constant_override("separation", 4)
	top.add_child(identity)
	identity.add_child(_label(data.character_name, 25, PALE_GOLD))
	identity.add_child(_label("%s  •  %s" % [data.faction.to_upper(), data.class_role.to_upper()], 12, Color("#e6d5b8")))
	identity.add_child(_label("CURRENT STATS", 17, GOLD))

	var stats := _get_current_stats(data, include_owned_upgrades)
	_add_stat_row(identity, "♥", "Health", str(stats["health"]), Color("#ef6654"))
	_add_stat_row(identity, "⚔", "Attack", str(stats["attack"]), GOLD)
	_add_stat_row(identity, "➤", "Speed", "%.0f" % stats["speed"], Color("#e8c66f"))

	_add_separator()
	_add_stat_row(detail_content, "⌖", "Range", "%.0f" % stats["range"], PALE_GOLD)
	_add_stat_row(detail_content, "◷", "Cooldown", "%.2fs" % stats["cooldown"], PALE_GOLD)

	_add_heading("ABILITIES")
	var basic: Dictionary = UpgradeDatabase.get_basic_ability(data.basic_ability_id)
	_add_ability_card("⚔", basic, "BASIC ABILITY")
	var special: Dictionary = UpgradeDatabase.get_special(data.character_name)
	_add_ability_card("✦", special, "SIGNATURE ABILITY")

	_add_heading("TRAITS")
	_add_trait_details(data)



func _get_current_stats(data: CharacterData, include_owned_upgrades: bool) -> Dictionary:
	var stats := {
		"health": data.max_health,
		"attack": data.damage,
		"speed": data.move_speed,
		"range": data.attack_range,
		"cooldown": data.attack_cooldown
	}
	if include_owned_upgrades:
		for upgrade in GameState.character_upgrades.get(data.character_name, []):
			stats["health"] = int(stats["health"]) + int(upgrade.get("health_bonus", 0))
			stats["attack"] = int(stats["attack"]) + int(upgrade.get("damage_bonus", 0))
			stats["speed"] = float(stats["speed"]) + float(upgrade.get("move_speed_bonus", 0.0))
			stats["range"] = float(stats["range"]) + float(upgrade.get("range_bonus", 0.0))
			stats["cooldown"] = maxf(0.1, float(stats["cooldown"]) - float(upgrade.get("cooldown_reduction", 0.0)))

	# Match the permanent stat effects applied by Character.apply_faction_synergy()
	# and Character.apply_class_synergy() at combat start.
	var team: Array = GameState.selected_team.duplicate()
	if replacement_stage and selected_sacrifice_index >= 0 and selected_sacrifice_index < team.size():
		team[selected_sacrifice_index] = data
	var faction_tier: int = SynergyManager.get_faction_tier(team, data.faction)
	var class_tier: int = SynergyManager.get_class_tier(team, data.class_role)
	var support_tier: int = SynergyManager.get_class_tier(team, "Support")

	if data.faction == "Vesper":
		if faction_tier >= 4:
			stats["cooldown"] = float(stats["cooldown"]) * 0.90
		elif faction_tier >= 2:
			stats["cooldown"] = float(stats["cooldown"]) * 0.95
	elif data.faction == "Caraphex":
		if faction_tier >= 4:
			stats["health"] = int(round(float(stats["health"]) * 1.25))
		elif faction_tier >= 2:
			stats["health"] = int(round(float(stats["health"]) * 1.15))

	if support_tier >= 4:
		stats["cooldown"] = float(stats["cooldown"]) * 0.90
	elif support_tier >= 2:
		stats["cooldown"] = float(stats["cooldown"]) * 0.95

	if data.class_role == "Vanguard":
		if class_tier >= 4:
			stats["health"] = int(stats["health"]) + 50
		elif class_tier >= 2:
			stats["health"] = int(stats["health"]) + 25
	elif data.class_role == "Assassin":
		if class_tier >= 4:
			stats["speed"] = float(stats["speed"]) + 30.0
		elif class_tier >= 2:
			stats["speed"] = float(stats["speed"]) + 20.0

	return stats


func _add_stat_row(parent: Node, glyph: String, stat_name: String, stat_value: String, glyph_color: Color) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	parent.add_child(row)
	var icon := _label(glyph, 21, glyph_color)
	icon.custom_minimum_size = Vector2(28, 0)
	row.add_child(icon)
	var name_label := _label(stat_name, 15, Color("#ded7d0"))
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name_label)
	row.add_child(_label(stat_value, 20, Color("#fff7e9")))


func _add_separator() -> void:
	var line := ColorRect.new()
	line.custom_minimum_size.y = 2
	line.color = Color("#8c682f")
	detail_content.add_child(line)


func _add_heading(value: String) -> void:
	var label := _label(value, 19, GOLD)
	label.custom_minimum_size.y = 26
	detail_content.add_child(label)


func _add_ability_card(glyph: String, definition: Dictionary, category: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	detail_content.add_child(row)

	var icon := PanelContainer.new()
	icon.custom_minimum_size = Vector2(58, 58)
	icon.add_theme_stylebox_override("panel", _panel_style(Color("#3d260f"), Color("#d99b3d"), 4))
	row.add_child(icon)
	var icon_label := _label(glyph, 30, PALE_GOLD)
	icon_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	icon_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	icon.add_child(icon_label)

	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", 1)
	row.add_child(words)
	words.add_child(_label(category, 10, Color("#c9ad7c")))
	if definition.is_empty():
		words.add_child(_label("Ability data unavailable", 14, Color("#e7d9c2")))
		return
	words.add_child(_label(str(definition.get("name", "Ability")), 16, PALE_GOLD))
	var description := _label(str(definition.get("description", "")), 12, Color("#e8e0d8"))
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_child(description)


func _add_trait_details(data: CharacterData) -> void:
	detail_content.add_child(_label("%s  •  %s" % [data.faction, data.class_role], 15, Color("#fff0d4")))
	var team: Array = GameState.selected_team.duplicate()
	if replacement_stage and selected_sacrifice_index >= 0 and selected_sacrifice_index < team.size():
		team[selected_sacrifice_index] = data
	var faction_tier: int = SynergyManager.get_faction_tier(team, data.faction)
	var class_tier: int = SynergyManager.get_class_tier(team, data.class_role)
	var support_tier: int = SynergyManager.get_class_tier(team, "Support")
	var trait_text := "Faction synergy: %d-piece active" % faction_tier if faction_tier > 0 else "No faction synergy active"
	var class_text := "Class synergy: %d-piece active" % class_tier if class_tier > 0 else "No class synergy active"
	detail_content.add_child(_label(trait_text, 13, Color("#e4d3b4")))
	detail_content.add_child(_label(class_text, 13, Color("#e4d3b4")))
	if support_tier > 0:
		detail_content.add_child(_label("Support team synergy: %d-piece active" % support_tier, 13, Color("#e4d3b4")))


func _on_confirm_pressed() -> void:
	if replacement_stage:
		if selected_replacement_index < 0 or selected_replacement_index >= replacement_choices.size():
			return
		_complete_replacement(replacement_choices[selected_replacement_index])
		return

	if sacrifice_confirmed or pending_sacrifice_index < 0:
		return
	if pending_sacrifice_index >= GameState.selected_team.size():
		return

	sacrifice_confirmed = true
	skip_button.disabled = true
	confirm_button.disabled = true
	var old_character: CharacterData = GameState.selected_team[pending_sacrifice_index]
	var old_name := old_character.character_name
	GameState.sacrificed_character_name = old_name
	GameState.character_upgrades.erase(old_name)
	GameState.player_placements.erase(old_name)
	if not GameState.retired_character_names.has(old_name):
		GameState.retired_character_names.append(old_name)
	_create_replacement_choices()


func _create_replacement_choices() -> void:
	replacement_choices.clear()
	var available: Array[CharacterData] = []
	for candidate in full_roster:
		var already_on_team := false
		for teammate in GameState.selected_team:
			if teammate.character_name == candidate.character_name:
				already_on_team = true
				break
		if already_on_team or GameState.retired_character_names.has(candidate.character_name):
			continue
		available.append(candidate)
	available.shuffle()
	for i in range(mini(4, available.size())):
		replacement_choices.append(available[i])
	show_replacement_choices()


func _complete_replacement(replacement: CharacterData) -> void:
	if selected_sacrifice_index < 0 or selected_sacrifice_index >= GameState.selected_team.size():
		return
	var old_name := GameState.sacrificed_character_name
	GameState.selected_team[selected_sacrifice_index] = replacement
	GameState.record_replacement(old_name, replacement.character_name)
	get_tree().change_scene_to_file("res://Scene/UpgradeSelect.tscn")


func _on_back_pressed() -> void:
	if sacrifice_confirmed:
		return
	get_tree().change_scene_to_file("res://Scene/MainMenu.tscn")


func _on_skip_pressed() -> void:
	if sacrifice_confirmed:
		return
	get_tree().change_scene_to_file("res://Scene/UpgradeSelect.tscn")


func _handle_timer_expired() -> void:
	if not sacrifice_confirmed:
		get_tree().change_scene_to_file("res://Scene/UpgradeSelect.tscn")
		return
	if replacement_choices.is_empty():
		return
	var replacement_index := randi() % replacement_choices.size()
	_complete_replacement(replacement_choices[replacement_index])


func _update_timer() -> void:
	if timer_label == null:
		return
	var seconds_left := int(ceil(GameState.between_round_time_left))
	timer_label.text = "Round %d\nTime Remaining: %ds" % [GameState.get_next_round_number(), seconds_left]
