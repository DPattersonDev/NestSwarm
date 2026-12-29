extends Control

# Exact approved glyph source from the visual review (no substitute artwork).
const ITEM_ICONS := {
	"up_armored": preload("res://Art/UpgradeIcons/up_armored.svg"),
	"kinetic_overcharge": preload("res://Art/UpgradeIcons/kinetic_overcharge.svg"),
	"quantum_thrusters": preload("res://Art/UpgradeIcons/quantum_thrusters.svg"),
	"targeting_system": preload("res://Art/UpgradeIcons/targeting_system.svg"),
	"rapid_cycle_mechanism": preload("res://Art/UpgradeIcons/rapid_cycle_mechanism.svg"),
	"reactive_exoframe": preload("res://Art/UpgradeIcons/reactive_exoframe.svg"),
	"long_barrel_conversion": preload("res://Art/UpgradeIcons/long_barrel_conversion.svg"),
	"rapid_chamber": preload("res://Art/UpgradeIcons/rapid_chamber.svg"),
}
const CLASS_ICONS := {
	"Vanguard": preload("res://Art/UpgradeIcons/Vanguard.svg"),
	"Fighter": preload("res://Art/UpgradeIcons/Fighter.svg"),
	"Assassin": preload("res://Art/UpgradeIcons/Assassin.svg"),
	"Marksman": preload("res://Art/UpgradeIcons/Marksman.svg"),
	"Support": preload("res://Art/UpgradeIcons/Support.svg"),
	"ricochet_round": preload("res://Art/UpgradeIcons/ricochet_round.svg"),
}


# =========================================================
# UPGRADE SCREEN STATE
# =========================================================

var current_character_index: int = 0

var current_choices: Array = []

var choices_by_character: Dictionary = {}

var upgraded_this_round: Dictionary = {}

var selected_this_round: Dictionary = {}

var upgrade_buttons: Array[Button] = []

# One moving shine strip per upgrade button.
# Only visible when that button is showing a Special.
var upgrade_shines: Array[ColorRect] = []


# =========================================================
# REPLACEMENT CATCH-UP STATE
# =========================================================

var catchup_mode: bool = false

var catchup_character_index: int = -1

var timer_finished: bool = false


# Prevents the upgrade phase from being
# completed more than once.
var upgrade_phase_finished: bool = false


# =========================================================
# COOLDOWN LIMIT
# =========================================================

const MIN_ATTACK_COOLDOWN: float = 0.25


# =========================================================
# CARD COLORS
# =========================================================
#
# Special = Gold
# Class   = Green
# Item    = Sapphire / Blue
# =========================================================

const SPECIAL_NORMAL_COLOR: Color = Color("#3d2e0d")
const SPECIAL_HOVER_COLOR: Color = Color(0.32, 0.24, 0.07, 1.0)
const SPECIAL_PRESSED_COLOR: Color = Color(0.18, 0.13, 0.04, 1.0)
const SPECIAL_BORDER_COLOR: Color = Color("#eaba38")

const CLASS_NORMAL_COLOR: Color = Color("#123319")
const CLASS_HOVER_COLOR: Color = Color(0.09, 0.27, 0.13, 1.0)
const CLASS_PRESSED_COLOR: Color = Color(0.05, 0.15, 0.07, 1.0)
const CLASS_BORDER_COLOR: Color = Color("#40c760")

const ITEM_NORMAL_COLOR: Color = Color("#112147")
const ITEM_HOVER_COLOR: Color = Color(0.095, 0.20, 0.41, 1.0)
const ITEM_PRESSED_COLOR: Color = Color(0.045, 0.10, 0.22, 1.0)
const ITEM_BORDER_COLOR: Color = Color("#59abfa")

const NEUTRAL_NORMAL_COLOR: Color = Color(0.16, 0.16, 0.16, 1.0)
const NEUTRAL_HOVER_COLOR: Color = Color(0.20, 0.20, 0.20, 1.0)
const NEUTRAL_PRESSED_COLOR: Color = Color(0.12, 0.12, 0.12, 1.0)
const NEUTRAL_BORDER_COLOR: Color = Color(0.33, 0.33, 0.33, 1.0)


# =========================================================
# UI REFERENCES
# =========================================================

var progress_label: Label
var timer_label: Label

var upgrade_container: VBoxContainer


var ledger_panel: PanelContainer
var ledger_name_label: Label
var ledger_stats_label: Label
var ledger_ability_label: Label
var ledger_upgrades_label: Label
var ledger_portrait: TextureRect
var ledger_role_label: Label
var heading_label: Label
var squad_grid: GridContainer
var squad_buttons: Array[Button] = []
var squad_labels: Array[Label] = []
var body_layout: BoxContainer
var upgrade_icons: Array[TextureRect] = []
var upgrade_icon_frames: Array[PanelContainer] = []
var upgrade_categories: Array[Label] = []
var upgrade_titles: Array[Label] = []
var upgrade_descriptions: Array[Label] = []
var upgrade_content: Array[MarginContainer] = []
var stat_values: Dictionary = {}
var bold_font: SystemFont
var portrait_previews: Dictionary = {}
var phone_round: bool = false


# =========================================================
# STARTUP
# =========================================================

func _ready() -> void:

	if GameState.selected_team.size() != 4:
		print("Upgrade Error: Player does not have 4 characters.")
		return

	# The opponent makes its decisions automatically while the player
	# uses the existing upgrade and replacement screens.
	AIOpponent.prepare_between_round()

	create_upgrade_ui()

	check_for_replacement_catchup()

	show_current_character()


# =========================================================
# PROCESS
# =========================================================

func _process(
	_delta: float
) -> void:

	update_timer_display()


	if upgrade_phase_finished:
		return


	if timer_finished:
		return


	if GameState.between_round_time_left > 0.0:
		return


	timer_finished = true

	auto_complete_remaining_upgrades()


# =========================================================
# CHECK REPLACEMENT CATCH-UP
# =========================================================

func check_for_replacement_catchup() -> void:

	catchup_mode = false

	catchup_character_index = -1


	if GameState.replacement_character_name == "":
		return


	if GameState.replacement_upgrade_picks_remaining <= 0:
		return


	for i in range(
		GameState.selected_team.size()
	):

		var character = (
			GameState.selected_team[i]
		)


		if (
			character.character_name
			== GameState.replacement_character_name
		):

			catchup_character_index = i
			current_character_index = i
			catchup_mode = true

			return


# =========================================================
# UI CREATION
# =========================================================

func create_upgrade_ui() -> void:
	phone_round = (OS.has_feature("web") or (OS.is_debug_build() and "--mobile-round-test" in OS.get_cmdline_user_args())) and DisplayServer.window_get_size().y < 600
	bold_font = SystemFont.new()
	bold_font.font_names = PackedStringArray(["Segoe UI", "Arial", "Noto Sans"])
	bold_font.font_weight = 700

	var background := ColorRect.new()
	background.color = Color("#11161c")
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var scroll := ScrollContainer.new()
	scroll.name = "UpgradeScreenScroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.offset_left = 24
	scroll.offset_right = -24
	scroll.offset_top = 24
	scroll.offset_bottom = -24

	var frame := PanelContainer.new()
	frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	frame.add_theme_stylebox_override("panel", _panel_style(Color("#18232d"), Color("#435363"), 16, 18))
	scroll.add_child(frame)

	var main := VBoxContainer.new()
	main.add_theme_constant_override("separation", 14)
	frame.add_child(main)

	# Approved header: title to the left, shared decision timer to the right.
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	main.add_child(header)
	heading_label = _label("CHOOSE AN UPGRADE", 28, Color("#eff3f8"), true)
	heading_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	header.add_child(heading_label)
	var timer_panel := PanelContainer.new()
	timer_panel.custom_minimum_size = Vector2(104, 42)
	timer_panel.add_theme_stylebox_override("panel", _panel_style(Color("#2d2618"), Color("#eaba38"), 9, 8))
	header.add_child(timer_panel)
	timer_label = _label("", 21, Color("#eaba38"), true)
	timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	timer_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	timer_panel.add_child(timer_label)

	# Four real selected characters. A click inspects that character's saved offer.
	squad_grid = GridContainer.new()
	squad_grid.name = "SquadSlots"
	squad_grid.columns = 4
	squad_grid.add_theme_constant_override("h_separation", 10)
	squad_grid.add_theme_constant_override("v_separation", 7)
	main.add_child(squad_grid)
	for i in range(GameState.selected_team.size()):
		var member: CharacterData = GameState.selected_team[i]
		var slot := PanelContainer.new()
		slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slot.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
		squad_grid.add_child(slot)
		var button := Button.new()
		button.custom_minimum_size.y = 56
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.tooltip_text = member.character_name
		button.pressed.connect(_on_squad_slot_pressed.bind(i))
		slot.add_child(button)
		squad_buttons.append(button)
		var slot_margin := MarginContainer.new()
		_margin(slot_margin, 8, 4)
		slot_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(slot_margin)
		var slot_row := HBoxContainer.new()
		slot_row.add_theme_constant_override("separation", 7)
		slot_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot_margin.add_child(slot_row)
		var portrait := _texture(Vector2(40, 45), _portrait_preview(member.battle_texture, 66))
		slot_row.add_child(portrait)
		var caption := _label(member.character_name, 15, Color("#eff3f8"), true)
		caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		caption.clip_text = true
		caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		slot_row.add_child(caption)
		squad_labels.append(caption)

	# Cards on the left and scrollable Current Build ledger on the right.
	body_layout = BoxContainer.new()
	body_layout.vertical = false
	body_layout.add_theme_constant_override("separation", 15)
	body_layout.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main.add_child(body_layout)
	upgrade_container = VBoxContainer.new()
	upgrade_container.name = "UpgradeCards"
	upgrade_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	upgrade_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	upgrade_container.size_flags_stretch_ratio = 2.1
	upgrade_container.add_theme_constant_override("separation", 12)
	body_layout.add_child(upgrade_container)

	for i in range(3):
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
		upgrade_container.add_child(card)

		var button := Button.new()
		button.name = "UpgradeChoice%d" % i
		button.custom_minimum_size.y = 134
		button.clip_contents = true
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.pressed.connect(_on_upgrade_button_pressed.bind(i))
		card.add_child(button)
		upgrade_buttons.append(button)

		var shine := ColorRect.new()
		shine.color = Color(1.0, 0.92, 0.58, 0.10)
		shine.size = Vector2(65, 200)
		shine.position = Vector2(-100, -30)
		shine.rotation_degrees = 12.0
		shine.mouse_filter = Control.MOUSE_FILTER_IGNORE
		shine.visible = false
		button.add_child(shine)
		upgrade_shines.append(shine)
		start_special_shine_animation(shine)

		# The content lays out independently so longer descriptions expand the card
		# instead of widening or clipping the screen. The button still covers all of it.
		var card_margin := MarginContainer.new()
		card_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_margin(card_margin, 15, 11)
		card.add_child(card_margin)
		var card_row := HBoxContainer.new()
		card_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card_row.add_theme_constant_override("separation", 16)
		card_margin.add_child(card_row)
		var icon_panel := PanelContainer.new()
		icon_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		icon_panel.custom_minimum_size = Vector2(84, 84)
		icon_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card_row.add_child(icon_panel)
		upgrade_icon_frames.append(icon_panel)
		var icon := _texture(Vector2(70, 70))
		icon_panel.add_child(icon)
		upgrade_icons.append(icon)

		var lines := VBoxContainer.new()
		lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lines.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lines.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		lines.add_theme_constant_override("separation", 4)
		card_row.add_child(lines)
		var category := _label("", 12, Color("#aebbc6"), true, true)
		category.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lines.add_child(category)
		upgrade_categories.append(category)
		var title := _label("", 23, Color("#eff3f8"), true, true)
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lines.add_child(title)
		upgrade_titles.append(title)
		var description := _label("", 15, Color("#e0e8ef"), false, true)
		description.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lines.add_child(description)
		upgrade_descriptions.append(description)
		upgrade_content.append(card_margin)

	create_upgrade_ledger()

	# The approved concept's footer becomes live progress, not mockup text.
	progress_label = _label("", 13, Color("#aebbc6"), false, true)
	main.add_child(progress_label)
	if phone_round:
		_apply_phone_upgrade_layout(scroll, frame, main, header, timer_panel)
	resized.connect(_update_responsive_layout)
	get_window().size_changed.connect(_update_responsive_layout)
	_update_responsive_layout()
	update_timer_display()


func _apply_phone_upgrade_layout(scroll: ScrollContainer, frame: PanelContainer, main: VBoxContainer, header: HBoxContainer, timer_panel: PanelContainer) -> void:
	# Keep the real approved cards, category colors, icons and current-build ledger.
	# Only the card list and the ledger scroll; the round timer and squad stay visible.
	scroll.offset_left = 10
	scroll.offset_right = -10
	scroll.offset_top = 8
	scroll.offset_bottom = -8
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	frame.add_theme_stylebox_override("panel", _panel_style(Color("#18232d"), Color("#435363"), 12, 10))
	main.add_theme_constant_override("separation", 8)
	header.add_theme_constant_override("separation", 8)
	timer_panel.custom_minimum_size = Vector2(180, 68)
	timer_label.add_theme_font_size_override("font_size", 38)
	progress_label.add_theme_font_size_override("font_size", 28)
	main.move_child(progress_label, main.get_child_count() - 2)
	for button in squad_buttons:
		button.custom_minimum_size.y = 102
	for label in squad_labels:
		label.add_theme_font_size_override("font_size", 30)
	var card_scroll := ScrollContainer.new()
	card_scroll.name = "PhoneUpgradeCardsScroll"
	card_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	card_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card_scroll.size_flags_stretch_ratio = 2.1
	body_layout.add_child(card_scroll)
	body_layout.move_child(card_scroll, 0)
	upgrade_container.reparent(card_scroll, false)
	upgrade_container.size_flags_stretch_ratio = 1.0
	upgrade_container.add_theme_constant_override("separation", 7)
	for button in upgrade_buttons:
		button.custom_minimum_size.y = 142
	for category in upgrade_categories:
		category.add_theme_font_size_override("font_size", 26)
	for description in upgrade_descriptions:
		description.add_theme_font_size_override("font_size", 28)
	ledger_panel.custom_minimum_size = Vector2(460, 0)
	_phone_enlarge_ledger_labels(ledger_panel)


func _phone_enlarge_ledger_labels(node: Node) -> void:
	if node is Label:
		node.add_theme_font_size_override("font_size", maxi(26, roundi(node.get_theme_font_size("font_size") * 1.65)))
	for child in node.get_children():
		_phone_enlarge_ledger_labels(child)


func _update_responsive_layout() -> void:
	if body_layout == null:
		return
	if phone_round:
		body_layout.vertical = false
		squad_grid.columns = 4
		heading_label.add_theme_font_size_override("font_size", 38)
		for title in upgrade_titles:
			title.add_theme_font_size_override("font_size", 36)
		return
	var narrow := size.x < 800.0 or get_window().size.x < 800
	body_layout.vertical = narrow
	squad_grid.columns = 2 if narrow else 4
	heading_label.add_theme_font_size_override("font_size", 18 if size.x < 550.0 or get_window().size.x < 550 else 28)
	for title in upgrade_titles:
		title.add_theme_font_size_override("font_size", 20 if narrow else 23)
	for icon_panel in upgrade_icon_frames:
		icon_panel.custom_minimum_size = Vector2(64, 64) if narrow else Vector2(84, 84)
	for icon in upgrade_icons:
		icon.custom_minimum_size = Vector2(54, 54) if narrow else Vector2(70, 70)
	ledger_panel.custom_minimum_size.x = 0.0 if narrow else 260.0


func _panel_style(fill: Color, border: Color, radius: int, padding: int = 0) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(radius)
	style.content_margin_left = padding
	style.content_margin_right = padding
	style.content_margin_top = padding
	style.content_margin_bottom = padding
	return style


func _margin(container: MarginContainer, horizontal: int, vertical: int) -> void:
	container.add_theme_constant_override("margin_left", horizontal)
	container.add_theme_constant_override("margin_right", horizontal)
	container.add_theme_constant_override("margin_top", vertical)
	container.add_theme_constant_override("margin_bottom", vertical)


func _label(value: String, font_size: int, color: Color, bold: bool = false, wrap: bool = false) -> Label:
	var label := Label.new()
	label.text = value
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	if bold:
		label.add_theme_font_override("font", bold_font)
	if wrap:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


func _texture(minimum: Vector2, source: Texture2D = null) -> TextureRect:
	var texture := TextureRect.new()
	texture.custom_minimum_size = minimum
	texture.texture = source
	texture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	texture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	texture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	texture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return texture


# Preserve the original battle art. High-quality downsampling prevents aliasing
# when 1400-pixel source textures are displayed in small UI portrait frames.
func _portrait_preview(source: Texture2D, extent: int) -> Texture2D:
	if source == null:
		return null
	var key := "%d:%d" % [source.get_instance_id(), extent]
	if portrait_previews.has(key):
		return portrait_previews[key]
	var pixels: Image = source.get_image()
	if pixels == null or pixels.is_empty():
		return source
	if pixels.is_compressed() and pixels.decompress() != OK:
		return source
	var scale_factor := minf(1.0, float(extent) / maxf(pixels.get_width(), pixels.get_height()))
	if scale_factor < 1.0:
		pixels.resize(maxi(1, roundi(pixels.get_width() * scale_factor)), maxi(1, roundi(pixels.get_height() * scale_factor)), Image.INTERPOLATE_LANCZOS)
	var preview := ImageTexture.create_from_image(pixels)
	preview.set_meta("source_texture", source)
	portrait_previews[key] = preview
	return preview


func _on_squad_slot_pressed(index: int) -> void:
	if catchup_mode or upgrade_phase_finished or index < 0 or index >= GameState.selected_team.size():
		return
	current_character_index = index
	show_current_character()


func _unhandled_key_input(event: InputEvent) -> void:
	if catchup_mode or upgrade_phase_finished or GameState.selected_team.is_empty():
		return
	if event.is_action_pressed("ui_left"):
		_on_previous_character_pressed()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_right"):
		_on_next_character_pressed()
		get_viewport().set_input_as_handled()


func _update_squad() -> void:
	for i in range(squad_buttons.size()):
		var member: CharacterData = GameState.selected_team[i]
		var active := i == current_character_index
		var completed := upgraded_this_round.has(member.character_name)
		var button := squad_buttons[i]
		var caption := squad_labels[i]
		caption.text = member.character_name + ("  •  CURRENT" if active else "") + ("  ✓" if completed else "")
		button.tooltip_text = caption.text
		button.disabled = catchup_mode and not active
		button.add_theme_stylebox_override("normal", _panel_style(Color("#332b1d") if active else Color("#1c2a36"), Color("#eaba38") if active else Color("#435363"), 8))
		button.add_theme_stylebox_override("hover", _panel_style(Color("#322d20") if active else Color("#263644"), Color("#eaba38") if active else Color("#70869b"), 8))
		button.add_theme_stylebox_override("pressed", _panel_style(Color("#302619"), Color("#eaba38"), 8))
		button.add_theme_stylebox_override("disabled", _panel_style(Color("#18232d"), Color("#394654"), 8))
		var focus := _panel_style(Color.TRANSPARENT, Color("#eaba38"), 8)
		focus.draw_center = false
		focus.set_border_width_all(2)
		button.add_theme_stylebox_override("focus", focus)


# =========================================================
# SPECIAL SHINE ANIMATION
# =========================================================

func start_special_shine_animation(
	shine: ColorRect
) -> void:

	var tween = (
		create_tween()
	)


	tween.set_loops()


	tween.tween_interval(
		0.7
	)


	tween.tween_property(
		shine,
		"position:x",
		720.0,
		1.0
	).set_trans(
		Tween.TRANS_SINE
	).set_ease(
		Tween.EASE_IN_OUT
	)


	tween.tween_interval(
		1.2
	)


	tween.tween_callback(
		func():
			shine.position.x = -100.0
	)


# =========================================================
# CREATE UPGRADE LEDGER
# =========================================================

func create_upgrade_ledger() -> void:
	ledger_panel = PanelContainer.new()
	ledger_panel.name = "CurrentBuild"
	ledger_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ledger_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ledger_panel.size_flags_stretch_ratio = 1.0
	ledger_panel.custom_minimum_size = Vector2(260, 420)
	ledger_panel.add_theme_stylebox_override("panel", _panel_style(Color("#0e151d"), Color("#435363"), 10, 13))
	body_layout.add_child(ledger_panel)

	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ledger_panel.add_child(scroll)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 4)
	scroll.add_child(column)

	column.add_child(_label("CURRENT BUILD", 13, Color("#aebbc6"), true))
	ledger_portrait = _texture(Vector2(0, 136))
	ledger_portrait.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_child(ledger_portrait)
	ledger_name_label = _label("", 24, Color("#eff3f8"), true)
	column.add_child(ledger_name_label)
	ledger_role_label = _label("", 13, Color("#eaba38"), true, true)
	column.add_child(ledger_role_label)

	var stats := GridContainer.new()
	stats.columns = 2
	stats.add_theme_constant_override("h_separation", 7)
	stats.add_theme_constant_override("v_separation", 6)
	column.add_child(stats)
	for key in ["Health", "Range", "Cooldown", "Movement"]:
		var tile := PanelContainer.new()
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tile.add_theme_stylebox_override("panel", _panel_style(Color("#1c2631"), Color("#1c2631"), 8, 6))
		stats.add_child(tile)
		var pair := VBoxContainer.new()
		pair.add_theme_constant_override("separation", 1)
		tile.add_child(pair)
		pair.add_child(_label(key, 11, Color("#aebbc6")))
		var value := _label("", 17, Color("#eff3f8"), true, true)
		pair.add_child(value)
		stat_values[key] = value

	ledger_stats_label = _label("", 12, Color("#aebbc6"), false, true)
	column.add_child(ledger_stats_label)
	ledger_ability_label = _label("", 13, Color("#e0e8ef"), false, true)
	column.add_child(ledger_ability_label)
	column.add_child(_label("CURRENT UPGRADES", 12, Color("#aebbc6"), true))
	ledger_upgrades_label = _label("", 13, Color("#eff3f8"), false, true)
	column.add_child(ledger_upgrades_label)


# =========================================================
# CURRENT CHARACTER
# =========================================================

func show_current_character() -> void:
	if GameState.selected_team.is_empty():
		return
	if catchup_mode:
		current_character_index = catchup_character_index
	current_character_index = posmod(current_character_index, GameState.selected_team.size())
	var member: CharacterData = GameState.selected_team[current_character_index]
	var member_name := member.character_name
	var completed := upgraded_this_round.has(member_name)

	if catchup_mode:
		progress_label.text = "REPLACEMENT CATCH-UP  •  %d pick(s) remaining" % GameState.replacement_upgrade_picks_remaining
		if current_choices.is_empty():
			current_choices = UpgradeDatabase.get_random_three(member_name)
	else:
		progress_label.text = "Character %d of %d  •  %d / %d complete%s" % [current_character_index + 1, GameState.selected_team.size(), upgraded_this_round.size(), GameState.selected_team.size(), "  •  UPGRADED THIS ROUND" if completed else ""]
		if not choices_by_character.has(member_name):
			choices_by_character[member_name] = UpgradeDatabase.get_random_three(member_name)
		current_choices = choices_by_character[member_name]

	if phone_round:
		progress_label.text += "  •  Swipe cards or Current Build"

	# Order the actual offered cards by approved category, without changing the pool.
	current_choices.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var rank_a := _category_rank(str(a.get("type", "")))
		var rank_b := _category_rank(str(b.get("type", "")))
		return rank_a < rank_b if rank_a != rank_b else str(a.get("id", "")) < str(b.get("id", "")))
	_update_squad()
	for i in range(upgrade_buttons.size()):
		var button := upgrade_buttons[i]
		var shine := upgrade_shines[i]
		if i >= current_choices.size():
			button.disabled = true
			button.tooltip_text = "No available upgrade"
			shine.visible = false
			apply_upgrade_button_style(button, "Neutral")
			upgrade_categories[i].text = ""
			upgrade_titles[i].text = "NO UPGRADE"
			upgrade_descriptions[i].text = ""
			upgrade_icons[i].texture = null
			upgrade_icon_frames[i].add_theme_stylebox_override("panel", _panel_style(Color("#0f1821"), NEUTRAL_BORDER_COLOR, 7, 6))
			upgrade_content[i].modulate = Color.WHITE
			continue
		var upgrade: Dictionary = current_choices[i]
		var kind := str(upgrade.get("type", ""))
		var accent := _category_color(kind)
		var id := str(upgrade.get("id", ""))
		apply_upgrade_button_style(button, kind)
		button.disabled = not catchup_mode and completed
		button.tooltip_text = create_upgrade_text(upgrade)
		shine.visible = kind == "Special" and not button.disabled

		match kind:
			"Special":
				upgrade_categories[i].text = "SPECIAL • " + member_name.to_upper()
				upgrade_icons[i].texture = _portrait_preview(member.battle_texture, 110)
			"Class":
				upgrade_categories[i].text = "CLASS • " + member.class_role.to_upper()
				upgrade_icons[i].texture = CLASS_ICONS.get(id, CLASS_ICONS.get(member.class_role, null))
			"Item":
				var max_copies := int(upgrade.get("max_copies", 1))
				var owned := 0
				for saved in GameState.character_upgrades.get(member_name, []):
					if saved.get("id", "") == id:
						owned += 1
				upgrade_categories[i].text = "EQUIPMENT • %s  •  %d/%d OWNED" % ["REPEATABLE" if max_copies > 1 else "ONE COPY", owned, max_copies]
				upgrade_icons[i].texture = ITEM_ICONS.get(id, null)
			_:
				upgrade_categories[i].text = kind.to_upper()
				upgrade_icons[i].texture = null
		upgrade_categories[i].add_theme_color_override("font_color", accent)
		upgrade_titles[i].text = str(upgrade.get("name", ""))
		upgrade_descriptions[i].text = str(upgrade.get("description", ""))
		upgrade_icon_frames[i].add_theme_stylebox_override("panel", _panel_style(Color("#231c13") if kind == "Special" else Color("#0f1821"), accent, 7, 6))
		upgrade_content[i].modulate = Color("#d3d3d3") if button.disabled else Color.WHITE
	update_upgrade_ledger(member)


func _category_rank(kind: String) -> int:
	match kind:
		"Special": return 0
		"Class": return 1
		"Item": return 2
		_: return 3


func _category_color(kind: String) -> Color:
	match kind:
		"Special": return SPECIAL_BORDER_COLOR
		"Class": return CLASS_BORDER_COLOR
		"Item": return ITEM_BORDER_COLOR
		_: return NEUTRAL_BORDER_COLOR


# =========================================================
# BUTTON STYLE
# =========================================================

func apply_upgrade_button_style(
	button: Button,
	upgrade_type: String
) -> void:

	var normal_color: Color = (
		NEUTRAL_NORMAL_COLOR
	)

	var hover_color: Color = (
		NEUTRAL_HOVER_COLOR
	)

	var pressed_color: Color = (
		NEUTRAL_PRESSED_COLOR
	)

	var border_color: Color = (
		NEUTRAL_BORDER_COLOR
	)


	if upgrade_type == "Special":

		normal_color = (
			SPECIAL_NORMAL_COLOR
		)

		hover_color = (
			SPECIAL_HOVER_COLOR
		)

		pressed_color = (
			SPECIAL_PRESSED_COLOR
		)

		border_color = (
			SPECIAL_BORDER_COLOR
		)


	elif upgrade_type == "Class":

		normal_color = (
			CLASS_NORMAL_COLOR
		)

		hover_color = (
			CLASS_HOVER_COLOR
		)

		pressed_color = (
			CLASS_PRESSED_COLOR
		)

		border_color = (
			CLASS_BORDER_COLOR
		)


	elif upgrade_type == "Item":

		normal_color = (
			ITEM_NORMAL_COLOR
		)

		hover_color = (
			ITEM_HOVER_COLOR
		)

		pressed_color = (
			ITEM_PRESSED_COLOR
		)

		border_color = (
			ITEM_BORDER_COLOR
		)


	var normal_style = (
		create_card_style(
			normal_color,
			border_color
		)
	)


	var hover_style = (
		create_card_style(
			hover_color,
			border_color
		)
	)


	var pressed_style = (
		create_card_style(
			pressed_color,
			border_color
		)
	)


	var disabled_style = (
		create_card_style(
			normal_color.darkened(
				0.35
			),
			border_color.darkened(
				0.30
			)
		)
	)


	button.add_theme_stylebox_override(
		"normal",
		normal_style
	)


	button.add_theme_stylebox_override(
		"hover",
		hover_style
	)


	button.add_theme_stylebox_override(
		"pressed",
		pressed_style
	)


	button.add_theme_stylebox_override(
		"disabled",
		disabled_style
	)


# =========================================================
# CREATE CARD STYLE
# =========================================================

func create_card_style(
	background_color: Color,
	border_color: Color
) -> StyleBoxFlat:

	var style = StyleBoxFlat.new()


	style.bg_color = (
		background_color
	)


	style.border_color = (
		border_color
	)


	style.set_border_width_all(
		1
	)


	style.corner_radius_top_left = 11
	style.corner_radius_top_right = 11
	style.corner_radius_bottom_left = 11
	style.corner_radius_bottom_right = 11


	style.content_margin_left = 8.0
	style.content_margin_right = 8.0
	style.content_margin_top = 6.0
	style.content_margin_bottom = 6.0


	return style


# =========================================================
# PREVIOUS CHARACTER
# =========================================================

func _on_previous_character_pressed() -> void:

	if catchup_mode:
		return


	current_character_index -= 1


	if current_character_index < 0:

		current_character_index = (
			GameState.selected_team.size()
			- 1
		)


	show_current_character()


# =========================================================
# NEXT CHARACTER
# =========================================================

func _on_next_character_pressed() -> void:

	if catchup_mode:
		return


	current_character_index += 1


	if current_character_index >= GameState.selected_team.size():

		current_character_index = 0


	show_current_character()


# =========================================================
# UPGRADE TEXT
# =========================================================

func create_upgrade_text(
	upgrade: Dictionary
) -> String:

	var text: String = ""


	if upgrade.has(
		"name"
	):

		text += str(
			upgrade["name"]
		)


	text += "\n"


	if upgrade.has(
		"type"
	):

		text += (
			str(
				upgrade["type"]
			)
			+ "\n"
		)


	if upgrade.has(
		"description"
	):

		text += (
			str(
				upgrade["description"]
			)
		)


	return text


# =========================================================
# UPGRADE SELECTION
# =========================================================

func _on_upgrade_button_pressed(
	choice_index: int
) -> void:

	if upgrade_phase_finished:
		return


	if choice_index < 0:
		return


	if choice_index >= current_choices.size():
		return


	if current_character_index < 0:
		return


	if current_character_index >= GameState.selected_team.size():
		return


	var character = (
		GameState.selected_team[
			current_character_index
		]
	)


	var character_name: String = (
		character.character_name
	)


	# =====================================================
	# REPLACEMENT CATCH-UP PICK
	# =====================================================

	if catchup_mode:

		var catchup_upgrade = (
			current_choices[
				choice_index
			]
		)


		print(
			character_name,
			" selected catch-up upgrade ",
			catchup_upgrade["name"]
		)


		save_character_upgrade(
			character_name,
			catchup_upgrade
		)


		GameState.replacement_upgrade_picks_remaining -= 1


		current_choices = []


		if GameState.replacement_upgrade_picks_remaining > 0:

			show_current_character()

			return


		# =================================================
		# CATCH-UP COMPLETE
		# =================================================

		catchup_mode = false


		GameState.replacement_completed_this_phase = true


		upgraded_this_round[
			character_name
		] = true


		print(
			character_name,
			" finished replacement catch-up."
		)


		move_to_next_unfinished_character()

		return


	# =====================================================
	# NORMAL UPGRADE
	# =====================================================

	if upgraded_this_round.has(
		character_name
	):

		return


	var normal_upgrade = (
		current_choices[
			choice_index
		]
	)


	print(
		character_name,
		" selected ",
		normal_upgrade["name"]
	)


	if normal_upgrade.has(
		"effect_id"
	):

		print(
			"Effect ID: ",
			normal_upgrade[
				"effect_id"
			]
		)


	save_character_upgrade(
		character_name,
		normal_upgrade
	)


	upgraded_this_round[
		character_name
	] = true


	selected_this_round[
		character_name
	] = (
		selected_upgrade_copy(
			normal_upgrade
		)
	)


	if upgraded_this_round.size() >= GameState.selected_team.size():

		finish_upgrade_phase()

		return


	move_to_next_unfinished_character()


# =========================================================
# MOVE TO NEXT UNFINISHED CHARACTER
# =========================================================

func move_to_next_unfinished_character() -> void:

	if upgrade_phase_finished:
		return


	var team_size: int = (
		GameState.selected_team.size()
	)


	for offset in range(
		1,
		team_size + 1
	):

		var test_index: int = (
			(
				current_character_index
				+ offset
			)
			% team_size
		)


		var test_character = (
			GameState.selected_team[
				test_index
			]
		)


		if not upgraded_this_round.has(
			test_character.character_name
		):

			current_character_index = (
				test_index
			)


			current_choices = []


			show_current_character()

			return


	finish_upgrade_phase()


# =========================================================
# SAVE UPGRADE
# =========================================================

func save_character_upgrade(
	character_name: String,
	upgrade: Dictionary
) -> void:

	if not GameState.character_upgrades.has(
		character_name
	):

		GameState.character_upgrades[
			character_name
		] = []


	GameState.character_upgrades[
		character_name
	].append(
		selected_upgrade_copy(
			upgrade
		)
	)


# =========================================================
# COPY UPGRADE
# =========================================================

func selected_upgrade_copy(
	upgrade: Dictionary
) -> Dictionary:

	return upgrade.duplicate(
		true
	)


# =========================================================
# AUTO COMPLETE ON TIMER EXPIRATION
# =========================================================

func auto_complete_remaining_upgrades() -> void:

	if upgrade_phase_finished:
		return


	print(
		"Between-round timer expired."
	)


	# =====================================================
	# FINISH REPLACEMENT CATCH-UP
	# =====================================================

	if catchup_mode:

		var replacement = (
			GameState.selected_team[
				catchup_character_index
			]
		)


		var replacement_name: String = (
			replacement.character_name
		)


		while (
			GameState.replacement_upgrade_picks_remaining
			> 0
		):

			var random_choices = (
				UpgradeDatabase.get_random_three(
					replacement_name
				)
			)


			if random_choices.size() == 0:
				break


			var random_upgrade = (
				random_choices[
					randi()
					% random_choices.size()
				]
			)


			save_character_upgrade(
				replacement_name,
				random_upgrade
			)


			print(
				"Auto-selected catch-up upgrade for ",
				replacement_name,
				": ",
				random_upgrade["name"]
			)


			GameState.replacement_upgrade_picks_remaining -= 1


		upgraded_this_round[
			replacement_name
		] = true


		GameState.replacement_completed_this_phase = true


		catchup_mode = false


	# =====================================================
	# FINISH NORMAL CHARACTER UPGRADES
	# =====================================================

	for character in GameState.selected_team:

		var character_name: String = (
			character.character_name
		)


		if upgraded_this_round.has(
			character_name
		):

			continue


		var random_choices = (
			UpgradeDatabase.get_random_three(
				character_name
			)
		)


		if random_choices.size() == 0:

			upgraded_this_round[
				character_name
			] = true

			continue


		var random_upgrade = (
			random_choices[
				randi()
				% random_choices.size()
			]
		)


		save_character_upgrade(
			character_name,
			random_upgrade
		)


		upgraded_this_round[
			character_name
		] = true


		print(
			"Auto-selected upgrade for ",
			character_name,
			": ",
			random_upgrade["name"]
		)


	finish_upgrade_phase()


# =========================================================
# UPDATE UPGRADE LEDGER
# =========================================================

func update_upgrade_ledger(character: CharacterData) -> void:
	if character == null:
		return
	var character_name := character.character_name
	ledger_name_label.text = character_name
	ledger_portrait.texture = _portrait_preview(character.battle_texture, 220)
	ledger_role_label.text = "%s • %s" % [character.faction, character.class_role]
	var preview_health := character.max_health
	var preview_damage := character.damage
	var preview_speed := character.move_speed
	var preview_range := character.get_natural_attack_hexes()
	var preview_cooldown := character.attack_cooldown

	# Match permanent equipment effects from combat. Legacy pixel range is not
	# basic attack reach. Temporary buffs, synergy, and in-round effects are excluded.
	for upgrade in GameState.character_upgrades.get(character_name, []):
		preview_health += int(upgrade.get("health_bonus", 0))
		preview_damage += int(upgrade.get("damage_bonus", 0))
		preview_speed += float(upgrade.get("move_speed_bonus", 0.0))
		preview_range += int(upgrade.get("range_hex_bonus", 0))
		preview_cooldown = maxf(MIN_ATTACK_COOLDOWN, preview_cooldown - float(upgrade.get("cooldown_reduction", 0.0)))
	preview_cooldown = maxf(MIN_ATTACK_COOLDOWN, preview_cooldown)
	stat_values["Health"].text = str(preview_health)
	stat_values["Range"].text = "%d hex" % mini(preview_range, 8)
	stat_values["Cooldown"].text = "%.2f s" % preview_cooldown
	stat_values["Movement"].text = str(snappedf(preview_speed, 0.1)).trim_suffix(".0")
	ledger_stats_label.text = "ATK: %d  •  Base + gear, pre-combat" % preview_damage
	ledger_ability_label.text = "Starting ability: " + get_starting_ability_text(character)
	ledger_upgrades_label.text = get_owned_upgrade_text(character_name)


# =========================================================
# STARTING ABILITY TEXT
# =========================================================

func get_starting_ability_text(
	character: CharacterData
) -> String:

	if character == null:

		return (
			"No starting ability assigned."
		)


	var ability_id: String = (
		character.basic_ability_id
	)


	if ability_id == "":

		return (
			"No starting ability assigned."
		)


	var ability: Dictionary = (
		UpgradeDatabase.get_basic_ability(
			ability_id
		)
	)


	if ability.size() == 0:

		return (
			"Unknown ability: "
			+ ability_id
		)


	var ability_name: String = (
		str(
			ability.get(
				"name",
				ability_id
			)
		)
	)


	var ability_description: String = (
		str(
			ability.get(
				"description",
				""
			)
		)
	)


	return (
		ability_name
		+ "\n"
		+ ability_description
	)


# =========================================================
# OWNED UPGRADE TEXT
# =========================================================

func get_owned_upgrade_text(
	character_name: String
) -> String:

	if not GameState.character_upgrades.has(
		character_name
	):

		return (
			"None"
		)


	var upgrades = (
		GameState.character_upgrades[
			character_name
		]
	)


	if upgrades.size() == 0:

		return (
			"None"
		)


	var upgrade_counts: Dictionary = {}


	for upgrade in upgrades:

		if not upgrade.has(
			"name"
		):

			continue


		var upgrade_name: String = (
			str(
				upgrade[
					"name"
				]
			)
		)


		if not upgrade_counts.has(
			upgrade_name
		):

			upgrade_counts[
				upgrade_name
			] = 0


		upgrade_counts[
			upgrade_name
		] += 1


	var upgrade_lines: Array[String] = []


	for upgrade_name in upgrade_counts:

		var count: int = (
			upgrade_counts[
				upgrade_name
			]
		)


		if count > 1:

			upgrade_lines.append(
				"• "
				+ str(upgrade_name)
				+ " x"
				+ str(count)
			)


		else:

			upgrade_lines.append(
				"• "
				+ str(upgrade_name)
			)


	if upgrade_lines.size() == 0:

		return (
			"None"
		)


	return (
		"\n".join(
			upgrade_lines
		)
	)


# =========================================================
# TIMER DISPLAY
# =========================================================

func update_timer_display() -> void:
	if timer_label == null:
		return
	var seconds_left := maxi(0, ceili(GameState.between_round_time_left))
	timer_label.text = "%02d:%02d" % [int(seconds_left / 60.0), seconds_left % 60]


# =========================================================
# FINISH UPGRADE PHASE
# =========================================================

func finish_upgrade_phase() -> void:

	if upgrade_phase_finished:
		return


	upgrade_phase_finished = true


	print(
		"All required upgrades have been selected."
	)


	GameState.end_between_round_phase()


	GameState.current_round += 1


	print(
		"Preparing Round ",
		GameState.current_round
	)


	get_tree().change_scene_to_file(
		"res://Scene/Placement.tscn"
	)
