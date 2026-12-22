extends Control

const AvatarSceneScript = preload("res://scripts/replacement_avatar.gd")
const AltarSceneScript = preload("res://scripts/replacement_altar.gd")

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
var selected_sacrifice_index: int = -1
var pending_sacrifice_index: int = -1
var selected_replacement_index: int = -1
var sacrifice_confirmed: bool = false
var timer_finished: bool = false
var replacement_stage: bool = false

var title_label: Label
var timer_label: Label
var instruction_label: Label
var avatar_grid: GridContainer
var detail_panel: PanelContainer
var detail_content: VBoxContainer
var altar: PanelContainer
var confirm_button: Button
var skip_button: Button
var status_label: Label
var avatar_nodes: Array = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	create_full_roster()
	create_ui()
	show_sacrifice_choices()
	queue_redraw()


func _draw() -> void:
	# The approved Vesper arena image is the background; do not draw a substitute.
	pass


func _process(_delta: float) -> void:
	update_timer_display()
	if timer_finished or GameState.between_round_time_left > 0.0:
		return
	timer_finished = true
	handle_timer_expired()


func create_full_roster() -> void:
	full_roster = [
		veyra, zekrin, melora, tharos, aurex,
		kaelor, syrra, droven, nyxis, velkara,
		lunara, vorren, noctren, solvyr, mavros,
		karnyx, raxen, vexira, tarsik, myraxa,
		brontis, kharvos, virex, ignivar, aurelia,
		mordrax, scyrix, nyzara, veltrix, thesira
	]


func create_ui() -> void:
	# Use the existing arena artwork as the actual screen background.
	var background := TextureRect.new()
	background.texture = preload("res://Art/Arenas/Vesper/vesper_hex_arena.png")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	background.z_index = -10
	add_child(background)

	var shade := ColorRect.new()
	shade.color = Color(0.025, 0.018, 0.012, 0.24)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.z_index = -9
	add_child(shade)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_bottom", 14)
	add_child(margin)

	var main := VBoxContainer.new()
	main.add_theme_constant_override("separation", 8)
	margin.add_child(main)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	main.add_child(header)

	var emblem := Label.new()
	emblem.text = "✿"
	emblem.add_theme_font_size_override("font_size", 34)
	emblem.add_theme_color_override("font_color", Color("#ffc34d"))
	header.add_child(emblem)

	title_label = Label.new()
	title_label.text = "REPLACEMENT"
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_label.add_theme_font_size_override("font_size", 30)
	title_label.add_theme_color_override("font_color", Color("#ffe2a0"))
	header.add_child(title_label)

	timer_label = Label.new()
	timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	timer_label.add_theme_font_size_override("font_size", 20)
	timer_label.add_theme_color_override("font_color", Color("#ffcf69"))
	header.add_child(timer_label)

	instruction_label = Label.new()
	instruction_label.text = "Select a character to inspect their stats, then drag them from their pedestal to the central platform."
	instruction_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	instruction_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	instruction_label.custom_minimum_size.y = 34
	instruction_label.add_theme_font_size_override("font_size", 15)
	instruction_label.add_theme_color_override("font_color", Color("#fff1d5"))
	main.add_child(instruction_label)

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 18)
	main.add_child(body)

	var left_column := VBoxContainer.new()
	left_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_column.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_column.add_theme_constant_override("separation", 8)
	body.add_child(left_column)

	status_label = Label.new()
	status_label.text = "YOUR COLONY  •  SELECT A PEDESTAL  •  DRAG TO THE CENTER"
	status_label.add_theme_font_size_override("font_size", 13)
	status_label.add_theme_color_override("font_color", Color("#ffd078"))
	left_column.add_child(status_label)

	avatar_grid = GridContainer.new()
	avatar_grid.columns = 4
	avatar_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	avatar_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	avatar_grid.add_theme_constant_override("h_separation", 8)
	avatar_grid.add_theme_constant_override("v_separation", 0)
	left_column.add_child(avatar_grid)

	# This is a transparent drop target positioned over the arena's own
	# central bee platform. It deliberately draws no second altar graphic.
	altar = AltarSceneScript.new()
	altar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	altar.character_dropped.connect(_on_altar_character_dropped)
	left_column.add_child(altar)

	detail_panel = PanelContainer.new()
	detail_panel.custom_minimum_size = Vector2(318, 0)
	detail_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var detail_style := StyleBoxFlat.new()
	detail_style.bg_color = Color(0.025, 0.018, 0.025, 0.94)
	detail_style.border_color = Color("#d99a36")
	detail_style.set_border_width_all(2)
	detail_style.set_corner_radius_all(10)
	detail_style.content_margin_left = 14
	detail_style.content_margin_right = 14
	detail_style.content_margin_top = 12
	detail_style.content_margin_bottom = 12
	detail_panel.add_theme_stylebox_override("panel", detail_style)
	body.add_child(detail_panel)

	var detail_scroll := ScrollContainer.new()
	detail_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	detail_panel.add_child(detail_scroll)
	detail_content = VBoxContainer.new()
	detail_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_content.add_theme_constant_override("separation", 7)
	detail_scroll.add_child(detail_content)
	show_empty_details()

	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", 18)
	main.add_child(actions)

	skip_button = Button.new()
	skip_button.text = "SKIP REPLACEMENT"
	skip_button.custom_minimum_size = Vector2(220, 48)
	skip_button.pressed.connect(_on_skip_pressed)
	actions.add_child(skip_button)

	confirm_button = Button.new()
	confirm_button.text = "CONFIRM SACRIFICE"
	confirm_button.custom_minimum_size = Vector2(250, 48)
	confirm_button.disabled = true
	confirm_button.pressed.connect(_on_confirm_pressed)
	actions.add_child(confirm_button)

	update_timer_display()


func clear_avatar_grid() -> void:
	for child in avatar_grid.get_children():
		child.queue_free()
	avatar_nodes.clear()


func populate_avatar_grid(characters: Array, can_drag: bool) -> void:
	clear_avatar_grid()
	for i in range(characters.size()):
		var avatar = AvatarSceneScript.new()
		avatar.setup(characters[i], i)
		avatar.selected.connect(_on_avatar_selected)
		avatar_grid.add_child(avatar)
		avatar_nodes.append(avatar)
		if not can_drag:
			avatar.mouse_filter = Control.MOUSE_FILTER_STOP


func show_sacrifice_choices() -> void:
	replacement_stage = false
	populate_avatar_grid(GameState.selected_team, true)
	instruction_label.text = "Select a character to inspect their current build. Drag their full-body avatar onto the Vesper altar to offer them."
	status_label.text = "YOUR COLONY  •  SELECT A PEDESTAL  •  DRAG TO THE CENTER"
	altar.visible = true
	altar.reset_drop_state()
	confirm_button.text = "CONFIRM SACRIFICE"
	confirm_button.disabled = true
	skip_button.disabled = false
	pending_sacrifice_index = -1
	selected_sacrifice_index = -1
	selected_replacement_index = -1
	if GameState.selected_team.size() > 0:
		_on_avatar_selected(0)
	else:
		show_empty_details()


func show_replacement_choices() -> void:
	replacement_stage = true
	populate_avatar_grid(replacement_choices, false)
	instruction_label.text = "The offering is complete. Inspect the candidates and choose a new member for your colony."
	status_label.text = "AVAILABLE RECRUITS  •  SELECT ONE TO INSPECT"
	altar.visible = false
	confirm_button.text = "RECRUIT REPLACEMENT"
	confirm_button.disabled = true
	skip_button.disabled = true
	selected_replacement_index = -1
	if replacement_choices.size() > 0:
		_on_avatar_selected(0)
	else:
		show_empty_details()


func _on_avatar_selected(index: int) -> void:
	if replacement_stage:
		if index < 0 or index >= replacement_choices.size():
			return
		selected_replacement_index = index
		for i in range(avatar_nodes.size()):
			avatar_nodes[i].set_selected(i == index)
		confirm_button.disabled = false
		show_character_details(replacement_choices[index], false)
		return

	if index < 0 or index >= GameState.selected_team.size():
		return
	if pending_sacrifice_index != -1 and pending_sacrifice_index != index:
		pending_sacrifice_index = -1
		selected_sacrifice_index = -1
		confirm_button.disabled = true
		altar.reset_drop_state()
	selected_sacrifice_index = index
	for i in range(avatar_nodes.size()):
		avatar_nodes[i].set_selected(i == index)
	show_character_details(GameState.selected_team[index], true)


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
	show_character_details(GameState.selected_team[index], true)
	instruction_label.text = "%s offered to the Vesper altar. Review their build, then confirm the sacrifice." % GameState.selected_team[index].character_name


func show_empty_details() -> void:
	for child in detail_content.get_children():
		child.queue_free()
	var label := Label.new()
	label.text = "CHARACTER DETAILS"
	label.add_theme_font_size_override("font_size", 19)
	label.add_theme_color_override("font_color", Color("#f3c36c"))
	detail_content.add_child(label)
	var hint := Label.new()
	hint.text = "Select a character to view their stats, abilities, and earned upgrades."
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail_content.add_child(hint)


func add_detail_heading(text_value: String) -> void:
	var label := Label.new()
	label.text = text_value
	label.add_theme_font_size_override("font_size", 14)
	label.add_theme_color_override("font_color", Color("#f0bd60"))
	detail_content.add_child(label)


func add_detail_text(text_value: String, font_size: int = 12) -> void:
	var label := Label.new()
	label.text = text_value
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color("#e4e4e7"))
	detail_content.add_child(label)


func show_character_details(data: CharacterData, show_owned: bool) -> void:
	for child in detail_content.get_children():
		child.queue_free()

	var name_label := Label.new()
	name_label.text = data.character_name
	name_label.add_theme_font_size_override("font_size", 23)
	name_label.add_theme_color_override("font_color", Color("#ffe0a0"))
	detail_content.add_child(name_label)
	add_detail_text("%s  •  %s" % [data.faction.to_upper(), data.class_role.to_upper()], 11)

	add_detail_heading("CURRENT STATS")
	var bonuses := get_character_stat_bonuses(data.character_name, show_owned)
	var hp := data.max_health + int(bonuses.get("health_bonus", 0))
	var attack := data.damage + int(bonuses.get("damage_bonus", 0))
	var speed := data.move_speed + float(bonuses.get("move_speed_bonus", 0.0))
	var range_value := data.attack_range + float(bonuses.get("range_bonus", 0.0))
	var cooldown := maxf(0.1, data.attack_cooldown - float(bonuses.get("cooldown_reduction", 0.0)))
	add_detail_text("HP  %d     ATK  %d\nSPD  %.0f     RNG  %.0f\nCOOLDOWN  %.2fs" % [hp, attack, speed, range_value, cooldown], 13)

	var basic := UpgradeDatabase.get_basic_ability(data.basic_ability_id)
	add_detail_heading("BASIC ABILITY")
	if not basic.is_empty():
		add_detail_text("%s\n%s" % [basic.get("name", "Basic Ability"), basic.get("description", "")])
	else:
		add_detail_text("No basic ability description is configured.")

	var special := UpgradeDatabase.get_special(data.character_name)
	add_detail_heading("SIGNATURE ABILITY")
	if not special.is_empty():
		add_detail_text("%s\n%s" % [special.get("name", "Signature Ability"), special.get("description", "")])
	else:
		add_detail_text("No signature ability is configured.")

	if show_owned:
		var owned: Array = GameState.character_upgrades.get(data.character_name, [])
		add_detail_heading("EARNED UPGRADES  •  %d" % owned.size())
		if owned.is_empty():
			add_detail_text("No upgrades earned yet.")
		else:
			for upgrade in owned:
				add_detail_text("• %s — %s" % [upgrade.get("name", "Upgrade"), upgrade.get("description", "")], 11)


func get_character_stat_bonuses(character_name: String, include_owned: bool) -> Dictionary:
	var result := {
		"health_bonus": 0,
		"damage_bonus": 0,
		"move_speed_bonus": 0.0,
		"range_bonus": 0.0,
		"cooldown_reduction": 0.0
	}
	if not include_owned:
		return result
	for upgrade in GameState.character_upgrades.get(character_name, []):
		result["health_bonus"] += int(upgrade.get("health_bonus", 0))
		result["damage_bonus"] += int(upgrade.get("damage_bonus", 0))
		result["move_speed_bonus"] += float(upgrade.get("move_speed_bonus", 0.0))
		result["range_bonus"] += float(upgrade.get("range_bonus", 0.0))
		result["cooldown_reduction"] += float(upgrade.get("cooldown_reduction", 0.0))
	return result


func _on_confirm_pressed() -> void:
	if replacement_stage:
		if selected_replacement_index < 0 or selected_replacement_index >= replacement_choices.size():
			return
		complete_replacement(replacement_choices[selected_replacement_index])
		return

	if sacrifice_confirmed or pending_sacrifice_index < 0:
		return
	if pending_sacrifice_index >= GameState.selected_team.size():
		return

	sacrifice_confirmed = true
	skip_button.disabled = true
	confirm_button.disabled = true
	var old_character: CharacterData = GameState.selected_team[pending_sacrifice_index]
	var old_name: String = old_character.character_name
	GameState.sacrificed_character_name = old_name
	GameState.character_upgrades.erase(old_name)
	GameState.player_placements.erase(old_name)
	if not GameState.retired_character_names.has(old_name):
		GameState.retired_character_names.append(old_name)
	create_replacement_choices()


func create_replacement_choices() -> void:
	replacement_choices.clear()
	var available: Array[CharacterData] = []
	for candidate in full_roster:
		var candidate_name := candidate.character_name
		var already_on_team := false
		for teammate in GameState.selected_team:
			if teammate.character_name == candidate_name:
				already_on_team = true
				break
		if already_on_team or GameState.retired_character_names.has(candidate_name):
			continue
		available.append(candidate)
	available.shuffle()
	for i in range(min(4, available.size())):
		replacement_choices.append(available[i])
	show_replacement_choices()


func complete_replacement(replacement: CharacterData) -> void:
	if selected_sacrifice_index < 0 or selected_sacrifice_index >= GameState.selected_team.size():
		return
	var old_name: String = GameState.sacrificed_character_name
	GameState.selected_team[selected_sacrifice_index] = replacement
	GameState.record_replacement(old_name, replacement.character_name)
	get_tree().change_scene_to_file("res://Scene/UpgradeSelect.tscn")


func _on_skip_pressed() -> void:
	if sacrifice_confirmed:
		return
	get_tree().change_scene_to_file("res://Scene/UpgradeSelect.tscn")


func handle_timer_expired() -> void:
	if not sacrifice_confirmed:
		get_tree().change_scene_to_file("res://Scene/UpgradeSelect.tscn")
		return
	if replacement_choices.is_empty():
		return
	var replacement_index := randi() % replacement_choices.size()
	complete_replacement(replacement_choices[replacement_index])


func update_timer_display() -> void:
	if timer_label == null:
		return
	var seconds_left := int(ceil(GameState.between_round_time_left))
	timer_label.text = "ROUND %d  •  %ds REMAINING" % [GameState.get_next_round_number(), seconds_left]
