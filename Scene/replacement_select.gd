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
var altar: Control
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
	# The landscape Vesper arena is the approved rite background. Its own
	# central bee medallion is the sacrifice destination.
	var background := TextureRect.new()
	background.texture = preload("res://Art/Arenas/Vesper/vesper_arena_placeholder.png")
	set_anchor_rect(background, -0.175, 0.0, 1.175, 1.35)
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)

	var shade := ColorRect.new()
	shade.color = Color(0.025, 0.014, 0.005, 0.22)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)

	# Header: title on the left, round timer on the right.
	title_label = Label.new()
	title_label.text = "REPLACEMENT"
	title_label.add_theme_font_size_override("font_size", 28)
	title_label.add_theme_color_override("font_color", Color("#ffe0a0"))
	set_anchor_rect(title_label, 0.035, 0.025, 0.68, 0.095)
	add_child(title_label)

	timer_label = Label.new()
	timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	timer_label.add_theme_font_size_override("font_size", 20)
	timer_label.add_theme_color_override("font_color", Color("#ffd078"))
	set_anchor_rect(timer_label, 0.72, 0.03, 0.965, 0.09)
	add_child(timer_label)

	instruction_label = Label.new()
	instruction_label.text = "Select a character to inspect their build. Drag their full-body avatar to the central bee emblem to offer them."
	instruction_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	instruction_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	instruction_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	instruction_label.add_theme_font_size_override("font_size", 15)
	instruction_label.add_theme_color_override("font_color", Color("#fff3dc"))
	set_anchor_rect(instruction_label, 0.16, 0.105, 0.84, 0.145)
	add_child(instruction_label)

	# Four full-body characters sit across the arena foreground on individual
	# pedestals, leaving the central platform clear as the drag destination.
	status_label = Label.new()
	status_label.text = "YOUR COLONY  •  CLICK TO INSPECT  •  DRAG TO THE CENTER"
	status_label.add_theme_font_size_override("font_size", 13)
	status_label.add_theme_color_override("font_color", Color("#ffd078"))
	set_anchor_rect(status_label, 0.035, 0.15, 0.72, 0.18)
	add_child(status_label)

	avatar_grid = GridContainer.new()
	avatar_grid.columns = 4
	avatar_grid.add_theme_constant_override("h_separation", 8)
	avatar_grid.add_theme_constant_override("v_separation", 0)
	avatar_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	avatar_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	set_anchor_rect(avatar_grid, 0.025, 0.18, 0.735, 0.56)
	add_child(avatar_grid)

	# Transparent input target over the bee medallion already painted into
	# the arena art. No extra altar card or drawn emblem is added.
	altar = AltarSceneScript.new()
	set_anchor_rect(altar, 0.23, 0.56, 0.75, 0.79)
	altar.character_dropped.connect(_on_altar_character_dropped)
	add_child(altar)

	# Inspection panel stays on the right, matching the approved mockup.
	detail_panel = PanelContainer.new()
	var detail_style := StyleBoxFlat.new()
	detail_style.bg_color = Color(0.025, 0.018, 0.025, 0.94)
	detail_style.border_color = Color("#d99a36")
	detail_style.set_border_width_all(2)
	detail_style.set_corner_radius_all(10)
	detail_style.content_margin_left = 13
	detail_style.content_margin_right = 13
	detail_style.content_margin_top = 11
	detail_style.content_margin_bottom = 11
	detail_panel.add_theme_stylebox_override("panel", detail_style)
	set_anchor_rect(detail_panel, 0.765, 0.14, 0.97, 0.855)
	add_child(detail_panel)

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

	# Actions sit centered along the bottom edge, clear of the character row.
	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", 18)
	set_anchor_rect(actions, 0.30, 0.915, 0.70, 0.985)
	add_child(actions)

	skip_button = Button.new()
	skip_button.text = "SKIP REPLACEMENT"
	skip_button.custom_minimum_size = Vector2(205, 46)
	style_action_button(skip_button, false)
	skip_button.pressed.connect(_on_skip_pressed)
	actions.add_child(skip_button)

	confirm_button = Button.new()
	confirm_button.text = "CONFIRM SACRIFICE"
	confirm_button.custom_minimum_size = Vector2(225, 46)
	confirm_button.disabled = true
	style_action_button(confirm_button, true)
	confirm_button.pressed.connect(_on_confirm_pressed)
	actions.add_child(confirm_button)

	update_timer_display()


func set_anchor_rect(control: Control, left: float, top: float, right: float, bottom: float) -> void:
	control.anchor_left = left
	control.anchor_top = top
	control.anchor_right = right
	control.anchor_bottom = bottom
	control.offset_left = 0.0
	control.offset_top = 0.0
	control.offset_right = 0.0
	control.offset_bottom = 0.0


func style_action_button(button: Button, is_primary: bool) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color("#3b2510") if is_primary else Color("#171b22")
	normal.border_color = Color("#f1b84f") if is_primary else Color("#8c6938")
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(5)
	normal.content_margin_left = 12
	normal.content_margin_right = 12
	var hover: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color("#624018") if is_primary else Color("#292b30")
	var pressed: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color("#241706")
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_color_override("font_color", Color("#ffe5b2"))
	button.add_theme_color_override("font_hover_color", Color("#fff3d8"))
	button.add_theme_font_size_override("font_size", 14)


func clear_avatar_grid() -> void:
	for child in avatar_grid.get_children():
		child.queue_free()
	avatar_nodes.clear()


func populate_avatar_grid(characters: Array, can_drag: bool) -> void:
	clear_avatar_grid()
	for i in range(characters.size()):
		var avatar = AvatarSceneScript.new()
		avatar.setup(characters[i], i)
		avatar.can_drag = can_drag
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

	var identity := HBoxContainer.new()
	identity.add_theme_constant_override("separation", 10)
	detail_content.add_child(identity)

	var portrait := TextureRect.new()
	portrait.custom_minimum_size = Vector2(88, 112)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.texture = data.battle_texture
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	identity.add_child(portrait)

	var identity_text := VBoxContainer.new()
	identity_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	identity_text.add_theme_constant_override("separation", 4)
	identity.add_child(identity_text)

	var name_label := Label.new()
	name_label.text = data.character_name
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_label.add_theme_font_size_override("font_size", 22)
	name_label.add_theme_color_override("font_color", Color("#ffe0a0"))
	identity_text.add_child(name_label)
	var faction_label := Label.new()
	faction_label.text = data.faction.to_upper()
	faction_label.add_theme_font_size_override("font_size", 11)
	faction_label.add_theme_color_override("font_color", Color("#f0d9ad"))
	identity_text.add_child(faction_label)
	var role_label := Label.new()
	role_label.text = data.class_role.to_upper()
	role_label.add_theme_font_size_override("font_size", 11)
	role_label.add_theme_color_override("font_color", Color("#f0d9ad"))
	identity_text.add_child(role_label)

	add_detail_heading("CURRENT STATS")
	var bonuses := get_character_stat_bonuses(data.character_name, show_owned)
	var hp := data.max_health + int(bonuses.get("health_bonus", 0))
	var attack := data.damage + int(bonuses.get("damage_bonus", 0))
	var speed := data.move_speed + float(bonuses.get("move_speed_bonus", 0.0))
	var range_value := data.attack_range + float(bonuses.get("range_bonus", 0.0))
	var cooldown := maxf(0.1, data.attack_cooldown - float(bonuses.get("cooldown_reduction", 0.0)))
	add_detail_text("HP  %d     ATK  %d\nSPD  %.0f     RNG  %.0f\nCOOLDOWN  %.2fs" % [hp, attack, speed, range_value, cooldown], 13)

	add_detail_heading("TRAITS")
	add_detail_text("Faction: %s\nClass: %s" % [data.faction, data.class_role], 12)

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
