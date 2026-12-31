extends Button
## Opening draft only. This card owns presentation, never roster/draft rules.
## The shared replacement card is deliberately untouched.

signal inspect_requested

const INK := Color("#0e151d")
const PANEL := Color("#1c2a36")
const EDGE := Color("#435363")
const GOLD := Color("#eaba38")
const GREEN := Color("#40c760")
const BLUE := Color("#59abfa")
const PAPER := Color("#eff3f8")
const MUTED := Color("#aebbc6")

var character: CharacterData
var portrait: TextureRect
var info_button: Button
var selected_badge: PanelContainer
var badge_label: Label
var name_label: Label
var role_label: Label
var stats_one: Label
var stats_two: Label
var plain_font: Font
var bold_font: Font
var role_icon: TextureRect
var portrait_panel: Control
var selected := false
var inspected := false
var pick_number := -1


func setup(member: CharacterData, source_art: Texture2D, crest: Texture2D, bold: Font) -> void:
	character = member
	bold_font = bold
	plain_font = ThemeDB.fallback_font
	text = ""
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	custom_minimum_size = Vector2(136, 200)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	clip_contents = true
	focus_mode = Control.FOCUS_ALL
	tooltip_text = "Select or remove %s. Use i to inspect." % member.character_name

	var margin := MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for key in ["margin_left", "margin_right"]:
		margin.add_theme_constant_override(key, 8)
	for key in ["margin_top", "margin_bottom"]:
		margin.add_theme_constant_override(key, 7)

	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 4)
	margin.add_child(column)

	var title := HBoxContainer.new()
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.add_theme_constant_override("separation", 4)
	column.add_child(title)
	name_label = _label(member.character_name, 17, PAPER, true)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_label.clip_text = true
	title.add_child(name_label)

	info_button = Button.new()
	info_button.text = "i"
	info_button.custom_minimum_size = Vector2(27, 27)
	info_button.add_theme_font_override("font", bold_font)
	info_button.add_theme_font_size_override("font_size", 15)
	info_button.add_theme_color_override("font_color", BLUE)
	info_button.add_theme_color_override("font_hover_color", PAPER)
	info_button.add_theme_stylebox_override("normal", _box(Color("#142335"), Color("#385678"), 5))
	info_button.add_theme_stylebox_override("hover", _box(Color("#254768"), BLUE, 5))
	info_button.add_theme_stylebox_override("pressed", _box(Color("#1a324b"), BLUE, 5))
	info_button.add_theme_stylebox_override("focus", _focus_style(BLUE, 5))
	info_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	info_button.tooltip_text = "Inspect %s without changing your team" % member.character_name
	info_button.pressed.connect(func(): inspect_requested.emit())
	title.add_child(info_button)

	var role := HBoxContainer.new()
	role.mouse_filter = Control.MOUSE_FILTER_IGNORE
	role.add_theme_constant_override("separation", 5)
	column.add_child(role)
	role_icon = _art(Vector2(17, 17), crest)
	role.add_child(role_icon)
	role_label = _label("%s • %s" % [member.faction, member.class_role], 11, MUTED)
	role_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	role_label.clip_text = true
	role_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	role.add_child(role_label)

	portrait_panel = PanelContainer.new()
	portrait_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait_panel.add_theme_stylebox_override("panel", _box(INK, Color("#2a3a47"), 7, 4))
	portrait_panel.custom_minimum_size.y = 91
	portrait_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(portrait_panel)
	var portrait_stack := Control.new()
	portrait_stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait_panel.add_child(portrait_stack)
	portrait = _art(Vector2.ZERO, source_art)
	portrait_stack.add_child(portrait)
	portrait.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	selected_badge = PanelContainer.new()
	selected_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	selected_badge.add_theme_stylebox_override("panel", _box(Color("#332b1d"), GOLD, 5, 4))
	portrait_stack.add_child(selected_badge)
	selected_badge.anchor_right = 1.0
	selected_badge.anchor_left = 1.0
	selected_badge.offset_left = -74
	selected_badge.offset_right = 0
	selected_badge.offset_top = 0
	selected_badge.offset_bottom = 22
	badge_label = _label("", 10, GOLD, true)
	badge_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	selected_badge.add_child(badge_label)
	selected_badge.visible = false

	var stats := PanelContainer.new()
	stats.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stats.add_theme_stylebox_override("panel", _box(Color("#18232d"), Color("#263645"), 5, 3))
	column.add_child(stats)
	var stat_lines := VBoxContainer.new()
	stat_lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stat_lines.add_theme_constant_override("separation", 1)
	stats.add_child(stat_lines)
	stats_one = _label("HP %d  •  ATK %d  •  SPD %s" % [member.max_health, member.damage, str(snappedf(member.move_speed, 0.1)).trim_suffix(".0")], 11, PAPER, true)
	stats_one.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stats_one.clip_text = true
	stat_lines.add_child(stats_one)
	stats_two = _label("RNG %d hex  •  CD %.2fs" % [member.get_natural_attack_hexes(), member.attack_cooldown], 11, MUTED)
	stats_two.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stats_two.clip_text = true
	stat_lines.add_child(stats_two)
	_refresh_style()


# Short-landscape browser card: same select/inspect signals, larger text and
# an independent, finger-sized inspect button. Native card remains untouched.
func setup_mobile(member: CharacterData, source_art: Texture2D, crest: Texture2D, bold: Font) -> void:
	character = member
	bold_font = bold
	plain_font = ThemeDB.fallback_font
	text = ""
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	custom_minimum_size = Vector2(280, 202)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	clip_contents = true
	focus_mode = Control.FOCUS_ALL
	tooltip_text = "Tap to select/remove %s. Tap i for details." % member.character_name
	var margin := MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for key in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		margin.add_theme_constant_override(key, 4 if key in ["margin_top", "margin_bottom"] else 8)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 9)
	margin.add_child(row)
	portrait_panel = PanelContainer.new()
	portrait_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait_panel.add_theme_stylebox_override("panel", _box(INK, Color("#2a3a47"), 7, 4))
	portrait_panel.custom_minimum_size = Vector2(106, 150)
	row.add_child(portrait_panel)
	portrait = _art(Vector2.ZERO, source_art)
	portrait_panel.add_child(portrait)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 2)
	row.add_child(column)
	var title := HBoxContainer.new()
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(title)
	name_label = _label(member.character_name, 30, PAPER, true)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_label.clip_text = true
	title.add_child(name_label)
	info_button = Button.new()
	info_button.text = "i"
	info_button.custom_minimum_size = Vector2(96, 96)
	info_button.add_theme_font_override("font", bold_font)
	info_button.add_theme_font_size_override("font_size", 36)
	info_button.add_theme_color_override("font_color", BLUE)
	info_button.add_theme_stylebox_override("normal", _box(Color("#142335"), BLUE, 7))
	info_button.add_theme_stylebox_override("hover", _box(Color("#254768"), BLUE, 7))
	info_button.add_theme_stylebox_override("pressed", _box(Color("#1a324b"), BLUE, 7))
	info_button.pressed.connect(func(): inspect_requested.emit())
	title.add_child(info_button)
	var role := HBoxContainer.new()
	role.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(role)
	role_icon = _art(Vector2(25, 25), crest)
	role.add_child(role_icon)
	role_label = _label("%s • %s" % [member.faction, member.class_role], 23, MUTED)
	role_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	role_label.clip_text = true
	role.add_child(role_label)
	stats_one = _label("HP %d • ATK %d" % [member.max_health, member.damage], 25, PAPER, true)
	stats_one.clip_text = true
	column.add_child(stats_one)
	stats_two = _label("RNG %d hex • CD %.2fs" % [member.get_natural_attack_hexes(), member.attack_cooldown], 23, MUTED)
	stats_two.clip_text = true
	column.add_child(stats_two)
	selected_badge = PanelContainer.new()
	selected_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	selected_badge.add_theme_stylebox_override("panel", _box(Color("#332b1d"), GOLD, 5, 2))
	portrait_panel.add_child(selected_badge)
	selected_badge.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	badge_label = _label("", 22, GOLD, true)
	badge_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	selected_badge.add_child(badge_label)
	selected_badge.visible = false
	_refresh_style()


func set_card_selected(value: bool, number: int = -1) -> void:
	selected = value
	pick_number = number
	selected_badge.visible = selected
	badge_label.text = "PICK %02d" % (number + 1)
	_refresh_style()


func set_card_inspected(value: bool) -> void:
	inspected = value
	_refresh_style()


func set_density(narrow: bool) -> void:
	custom_minimum_size.y = 282 if narrow else 200
	name_label.add_theme_font_size_override("font_size", 23 if narrow else 18)
	role_label.add_theme_font_size_override("font_size", 15 if narrow else 12)
	stats_one.add_theme_font_size_override("font_size", 15 if narrow else 11)
	stats_two.add_theme_font_size_override("font_size", 15 if narrow else 11)
	info_button.custom_minimum_size = Vector2(38, 38) if narrow else Vector2(27, 27)
	role_icon.custom_minimum_size = Vector2(22, 22) if narrow else Vector2(17, 17)
	portrait_panel.custom_minimum_size.y = 145 if narrow else 91


func _refresh_style() -> void:
	var outline := GOLD if selected else (BLUE if inspected else EDGE)
	var fill := Color("#332b1d") if selected else PANEL
	add_theme_stylebox_override("normal", _box(fill, outline, 9, 0, 2 if selected else 1))
	add_theme_stylebox_override("hover", _box(Color("#3b301b") if selected else Color("#263644"), GOLD if selected else BLUE, 9, 0, 2))
	add_theme_stylebox_override("pressed", _box(Color("#3d2e0d") if selected else Color("#233749"), GOLD if selected else BLUE, 9, 0, 2))
	add_theme_stylebox_override("focus", _focus_style(GOLD if selected else BLUE, 9))
	queue_redraw()


func _box(fill: Color, edge: Color, radius: int, padding: int = 0, line_width: int = 1) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_corner_radius_all(radius)
	style.set_border_width_all(line_width)
	style.content_margin_left = padding
	style.content_margin_right = padding
	style.content_margin_top = padding
	style.content_margin_bottom = padding
	return style


func _focus_style(color: Color, radius: int) -> StyleBoxFlat:
	var style := _box(Color.TRANSPARENT, color, radius, 0, 2)
	style.draw_center = false
	return style


func _label(value: String, fontsize: int, color: Color, bold: bool = false) -> Label:
	var label := Label.new()
	label.text = value
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", fontsize)
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_override("font", bold_font if bold else plain_font)
	return label


func _art(minimum: Vector2, texture: Texture2D) -> TextureRect:
	var icon := TextureRect.new()
	icon.texture = texture
	icon.custom_minimum_size = minimum
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return icon
