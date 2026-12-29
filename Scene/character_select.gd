extends Control

const ReviewCard = preload("res://scripts/choose_team_review_card.gd")
const Catalog = preload("res://scripts/character_catalog.gd")
const Instincts = preload("res://scripts/character_instincts.gd")
const CRESTS := {
	"Vanguard": preload("res://Art/UpgradeIcons/Vanguard.svg"),
	"Fighter": preload("res://Art/UpgradeIcons/Fighter.svg"),
	"Assassin": preload("res://Art/UpgradeIcons/Assassin.svg"),
	"Marksman": preload("res://Art/UpgradeIcons/Marksman.svg"),
	"Support": preload("res://Art/UpgradeIcons/Support.svg")
}
const INK := Color("#11161c")
const FRAME := Color("#18232d")
const PANEL := Color("#0e151d")
const TILE := Color("#1c2631")
const EDGE := Color("#435363")
const PAPER := Color("#eff3f8")
const MUTED := Color("#aebbc6")
const GOLD := Color("#eaba38")
const GREEN := Color("#40c760")
const BLUE := Color("#59abfa")

# Read-only presentation names for the existing class synergy tiers. The
# actual activation thresholds/counts always come from SynergyManager.
const CLASS_BONUSES := {
	"Vanguard": [["Bulwark", "Extra HP and incoming damage reduction."], ["Fortress", "Larger HP and reduction bonuses; a shield at low health."]],
	"Fighter": [["Battle Momentum", "Build additional attack damage over time."], ["War Machine", "Build stronger momentum; faster attacks at full momentum."]],
	"Assassin": [["Assassin synergy", "Increased movement speed and bonus damage on new targets."], ["Full Assassin synergy", "Stronger movement/new-target damage; bonus damage against low-health targets."]],
	"Marksman": [["Steady Aim", "Stack attack-speed bonuses while stationary."], ["Deadeye", "Stronger attack-speed stacks and bonus damage at full stacks."]],
	"Support": [["Inspiring Presence", "Faster team attacks and stronger support effects."], ["Overwhelming Presence", "Stronger team attack-speed/support effects and periodic shields."]]
}


# =========================================================
# CHARACTER SELECT TIMER
# =========================================================

# Maximum amount of time the player has
# to choose their starting team.
const CHARACTER_SELECT_TIME_LIMIT: float = 30.0


var character_select_time_left: float = (
	CHARACTER_SELECT_TIME_LIMIT
)


var character_select_timer_active: bool = true


# Prevents the timer and Continue button
# from starting the match at the same time.
var match_starting: bool = false


# =========================================================
# FULL CHARACTER ROSTER
# =========================================================


# =========================================================
# VESPER KINGDOM
# =========================================================

var veyra = preload(
	"res://Data/Veyra.tres"
)

var zekrin = preload(
	"res://Data/Zekrin.tres"
)

var melora = preload(
	"res://Data/Melora.tres"
)

var tharos = preload(
	"res://Data/Tharos.tres"
)

var aurex = preload(
	"res://Data/Aurex.tres"
)


# =========================================================
# ANTTALOPE KINGDOM
# =========================================================

var kaelor = preload(
	"res://Data/Kaelor.tres"
)

var syrra = preload(
	"res://Data/Syrra.tres"
)

var droven = preload(
	"res://Data/Droven.tres"
)

var nyxis = preload(
	"res://Data/Nyxis.tres"
)

var velkara = preload(
	"res://Data/Velkara.tres"
)


# =========================================================
# LEPIDRA KINGDOM - MOTHS
# =========================================================

var lunara = preload(
	"res://Data/Lunara.tres"
)

var vorren = preload(
	"res://Data/Vorren.tres"
)

var noctren = preload(
	"res://Data/Noctren.tres"
)

var solvyr = preload(
	"res://Data/Solvyr.tres"
)

var mavros = preload(
	"res://Data/Mavros.tres"
)


# =========================================================
# FORMICARA DOMINION - ANTS
# =========================================================

var karnyx = preload(
	"res://Data/Karnyx.tres"
)

var raxen = preload(
	"res://Data/Raxen.tres"
)

var vexira = preload(
	"res://Data/Vexira.tres"
)

var tarsik = preload(
	"res://Data/Tarsik.tres"
)

var myraxa = preload(
	"res://Data/Myraxa.tres"
)


# =========================================================
# CARAPHEX - BEETLES
# =========================================================

var brontis = preload(
	"res://Data/Brontis.tres"
)

var kharvos = preload(
	"res://Data/Kharvos.tres"
)

var virex = preload(
	"res://Data/Virex.tres"
)

var ignivar = preload(
	"res://Data/Ignivar.tres"
)

var aurelia = preload(
	"res://Data/Aurelia.tres"
)


# =========================================================
# SCOLYRA - CENTIPEDES
# =========================================================

var mordrax = preload(
	"res://Data/Mordrax.tres"
)

var scyrix = preload(
	"res://Data/Scyrix.tres"
)

var nyzara = preload(
	"res://Data/Nyzara.tres"
)

var veltrix = preload(
	"res://Data/Veltrix.tres"
)

var thesira = preload(
	"res://Data/Thesira.tres"
)


# =========================================================
# FULL ROSTER
# =========================================================

var full_roster: Array[CharacterData] = []


# =========================================================
# DRAFT STATE
# =========================================================

var offered_characters: Array[CharacterData] = []

var selected_characters: Array[CharacterData] = []

var character_buttons: Array[Button] = []


# =========================================================
# UI REFERENCES
# =========================================================

var selection_label: Label

var character_select_timer_label: Label
var timer_caption: Label

var start_button: Button
var heading_label: Label
var subtitle_label: Label
var squad_grid: GridContainer
var squad_buttons: Array[Button] = []
var squad_portraits: Array[TextureRect] = []
var squad_names: Array[Label] = []
var squad_roles: Array[Label] = []
var body_scroll: ScrollContainer
var body_layout: BoxContainer
var character_grid: GridContainer
var synergy_panel: PanelContainer
var faction_rows: VBoxContainer
var class_rows: VBoxContainer
var synergy_header: Label
var faction_heading: Label
var class_heading: Label
var synergy_explain: Label
var inspector_panel: PanelContainer
var inspector_scroll: ScrollContainer
var detail_name: Label
var detail_role: Label
var detail_portrait: TextureRect
var detail_status: Label
var detail_stats: Label
var detail_projection: Label
var detail_basic_tab: Button
var detail_special_tab: Button
var detail_basic_panel: PanelContainer
var detail_special_panel: PanelContainer
var detail_basic: Label
var detail_special: Label
var return_to_recruits: Button
var active_ability := "basic"
var detail_instinct: Label
var footer_label: Label
var bold_font: SystemFont
var portrait_cache: Dictionary = {}
var inspected_index := -1
var narrow_layout := false
var phone_web := false
var recruit_column: VBoxContainer
var mobile_detail_column: VBoxContainer
var mobile_details_open := false
var mobile_details_button: Button


# =========================================================
# STARTUP
# =========================================================

func _ready() -> void:

	full_roster = [

		# Vesper
		veyra,
		zekrin,
		melora,
		tharos,
		aurex,

		# Anttalope
		kaelor,
		syrra,
		droven,
		nyxis,
		velkara,

		# Lepidra
		lunara,
		vorren,
		noctren,
		solvyr,
		mavros,

		# Formicara
		karnyx,
		raxen,
		vexira,
		tarsik,
		myraxa,

		# Caraphex
		brontis,
		kharvos,
		virex,
		ignivar,
		aurelia,

		# Scolyra
		mordrax,
		scyrix,
		nyzara,
		veltrix,
		thesira
	]


	character_select_time_left = (
		CHARACTER_SELECT_TIME_LIMIT
	)

	character_select_timer_active = true

	match_starting = false


	create_random_offer()

	create_selection_ui()

	update_character_select_timer_display()


# =========================================================
# PROCESS
# =========================================================

func _process(
	delta: float
) -> void:

	if match_starting:
		return


	if not character_select_timer_active:
		return


	character_select_time_left -= delta


	if character_select_time_left <= 0.0:

		character_select_time_left = 0.0

		character_select_timer_active = false


		update_character_select_timer_display()


		handle_character_select_timeout()

		return


	update_character_select_timer_display()


# =========================================================
# RANDOM CHARACTER OFFER
# =========================================================

func create_random_offer() -> void:

	offered_characters.clear()


	var shuffled_roster = (
		full_roster.duplicate()
	)


	shuffled_roster.shuffle()


	for i in range(8):

		offered_characters.append(
			shuffled_roster[i]
		)


# =========================================================
# UI CREATION
# =========================================================

func create_selection_ui() -> void:
	phone_web = OS.has_feature("web") and DisplayServer.window_get_size().y < 600
	bold_font = SystemFont.new()
	bold_font.font_names = PackedStringArray(["Segoe UI", "Arial", "Noto Sans"])
	bold_font.font_weight = 700

	var background := ColorRect.new()
	background.color = INK
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margin := MarginContainer.new()
	_margin(margin, 12 if phone_web else 22, 8 if phone_web else 16)
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", _box(FRAME, EDGE, 16, 8 if phone_web else 16))
	margin.add_child(frame)
	var main := VBoxContainer.new()
	main.add_theme_constant_override("separation", 5 if phone_web else 9)
	frame.add_child(main)

	# Sticky title and live countdown, using the approved upgrade visual language.
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	main.add_child(header)
	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.add_theme_constant_override("separation", 1)
	header.add_child(titles)
	heading_label = _label("CHOOSE YOUR TEAM", 28, PAPER, true)
	titles.add_child(heading_label)
	subtitle_label = _label("OPENING DRAFT  •  Choose 4 of 8 recruits", 13, MUTED, false, true)
	titles.add_child(subtitle_label)
	if phone_web:
		subtitle_label.text = "Choose 4 of 8 recruits • tap i for details"
	var timer_frame := PanelContainer.new()
	timer_frame.custom_minimum_size = Vector2(150, 72) if phone_web else Vector2(116, 45)
	timer_frame.add_theme_stylebox_override("panel", _box(Color("#2d2618"), GOLD, 9, 6))
	header.add_child(timer_frame)
	var timer_column := VBoxContainer.new()
	timer_column.add_theme_constant_override("separation", 0)
	timer_frame.add_child(timer_column)
	timer_caption = _label("TIME LEFT", 10, GOLD, true)
	timer_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	timer_column.add_child(timer_caption)
	character_select_timer_label = _label("00:30", 22, GOLD, true)
	character_select_timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	timer_column.add_child(character_select_timer_label)

	selection_label = _label("YOUR TEAM   0 / 4", 13, GOLD, true)
	main.add_child(selection_label)
	squad_grid = GridContainer.new()
	squad_grid.name = "DraftTeamSlots"
	squad_grid.columns = 4
	squad_grid.add_theme_constant_override("h_separation", 9)
	squad_grid.add_theme_constant_override("v_separation", 6)
	main.add_child(squad_grid)
	for i in range(4):
		_create_squad_slot(i)

	# Only the body scrolls. Timer, squad slots, and confirmation stay visible,
	# including when a small viewport stacks the draft and details panels.
	body_scroll = ScrollContainer.new()
	body_scroll.name = "DraftBodyScroll"
	body_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_scroll.follow_focus = true
	main.add_child(body_scroll)
	body_layout = BoxContainer.new()
	body_layout.vertical = false
	body_layout.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body_layout.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_layout.add_theme_constant_override("separation", 13)
	body_scroll.add_child(body_layout)

	var left := VBoxContainer.new()
	recruit_column = left
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.size_flags_stretch_ratio = 2.35
	left.add_theme_constant_override("separation", 5)
	body_layout.add_child(left)
	var roster_heading := HBoxContainer.new()
	roster_heading.add_theme_constant_override("separation", 6)
	left.add_child(roster_heading)
	var offers_label := _label("AVAILABLE RECRUITS", 28 if phone_web else 13, PAPER, true)
	offers_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	roster_heading.add_child(offers_label)
	var hint := _label("Tap recruit • i = details" if phone_web else "Click to select  •  i to inspect", 25 if phone_web else 11, MUTED, false, true)
	hint.custom_minimum_size.x = 165
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	roster_heading.add_child(hint)
	if phone_web:
		roster_heading.hide() # mobile title already explains this; reclaim a full row of screen

	character_grid = GridContainer.new()
	character_grid.name = "DraftOffers"
	character_grid.columns = 4
	character_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	character_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	character_grid.add_theme_constant_override("h_separation", 8)
	character_grid.add_theme_constant_override("v_separation", 8)
	left.add_child(character_grid)

	var right := VBoxContainer.new()
	mobile_detail_column = right
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.size_flags_stretch_ratio = 1.0
	right.custom_minimum_size.x = 275
	right.add_theme_constant_override("separation", 8)
	body_layout.add_child(right)
	if phone_web:
		var detail_row := HBoxContainer.new()
		detail_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
		detail_row.add_theme_constant_override("separation", 12)
		right.add_child(detail_row)
		var synergy_column := VBoxContainer.new()
		synergy_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		synergy_column.size_flags_stretch_ratio = 1.0
		detail_row.add_child(synergy_column)
		var inspector_column := VBoxContainer.new()
		inspector_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		inspector_column.size_flags_stretch_ratio = 2.0
		detail_row.add_child(inspector_column)
		_create_synergy_panel(synergy_column)
		_create_inspector(inspector_column)
		right.hide()
	else:
		_create_synergy_panel(right)
		_create_inspector(right)

	var divider := HSeparator.new()
	main.add_child(divider)
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 12)
	main.add_child(footer)
	footer_label = _label("Choose four recruits. Time expiry fills open slots.", 12, MUTED, false, true)
	footer_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	footer.add_child(footer_label)
	if phone_web:
		mobile_details_button = Button.new()
		mobile_details_button.text = "DETAILS / SYNERGIES"
		mobile_details_button.custom_minimum_size = Vector2(390, 84)
		mobile_details_button.add_theme_font_size_override("font_size", 28)
		mobile_details_button.add_theme_stylebox_override("normal", _box(TILE, BLUE, 8, 6))
		mobile_details_button.pressed.connect(func(): _show_mobile_details(not mobile_details_open))
		footer.add_child(mobile_details_button)
	start_button = Button.new()
	start_button.text = "CONTINUE TO PLACEMENT"
	start_button.custom_minimum_size = Vector2(240, 45)
	start_button.add_theme_font_override("font", bold_font)
	start_button.add_theme_font_size_override("font_size", 15)
	start_button.add_theme_color_override("font_color", Color("#241b0e"))
	start_button.add_theme_color_override("font_hover_color", Color("#241b0e"))
	start_button.add_theme_color_override("font_pressed_color", Color("#241b0e"))
	start_button.add_theme_color_override("font_disabled_color", MUTED)
	start_button.add_theme_stylebox_override("normal", _box(GOLD, Color("#f5cf6b"), 8, 8))
	start_button.add_theme_stylebox_override("hover", _box(Color("#f4cb54"), Color("#ffe296"), 8, 8))
	start_button.add_theme_stylebox_override("pressed", _box(Color("#c99c26"), GOLD, 8, 8))
	start_button.add_theme_stylebox_override("disabled", _box(Color("#30332d"), Color("#695c32"), 8, 8))
	start_button.add_theme_stylebox_override("focus", _focus_style(PAPER))
	start_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	start_button.disabled = true
	start_button.pressed.connect(_on_start_battle_pressed)
	footer.add_child(start_button)

	_rebuild_offer_cards()
	resized.connect(_update_responsive_layout)
	get_window().size_changed.connect(_update_responsive_layout)
	_update_responsive_layout()
	update_selection_ui()
	_inspect_card(0, false)


func _create_squad_slot(index: int) -> void:
	var frame := PanelContainer.new()
	frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	frame.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	squad_grid.add_child(frame)
	var button := Button.new()
	button.custom_minimum_size.y = 49
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.pressed.connect(_remove_slot.bind(index))
	frame.add_child(button)
	squad_buttons.append(button)

	var margin := MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_margin(margin, 8, 4)
	frame.add_child(margin)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 7)
	margin.add_child(row)
	var portrait := _texture(Vector2(38, 38))
	row.add_child(portrait)
	squad_portraits.append(portrait)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	text.add_theme_constant_override("separation", 1)
	row.add_child(text)
	var identity := _label("SLOT %02d" % (index + 1), 15, MUTED, true)
	identity.clip_text = true
	text.add_child(identity)
	squad_names.append(identity)
	var role := _label("OPEN", 10, MUTED)
	role.clip_text = true
	text.add_child(role)
	squad_roles.append(role)


func _update_squad_slots() -> void:
	for i in range(squad_buttons.size()):
		var filled := i < selected_characters.size()
		var button := squad_buttons[i]
		button.disabled = not filled or match_starting
		button.tooltip_text = ""
		if filled:
			var member: CharacterData = selected_characters[i]
			squad_portraits[i].texture = _portrait_preview(member.battle_texture, 72)
			squad_names[i].text = "%02d  %s" % [i + 1, member.character_name]
			squad_names[i].add_theme_color_override("font_color", PAPER)
			squad_roles[i].text = "%s • %s" % [member.faction, member.class_role]
			button.tooltip_text = "Remove " + member.character_name
		else:
			squad_portraits[i].texture = null
			squad_names[i].text = "SLOT %02d" % (i + 1)
			squad_names[i].add_theme_color_override("font_color", MUTED)
			squad_roles[i].text = "OPEN"
		button.add_theme_stylebox_override("normal", _box(Color("#332b1d"), GOLD, 7))
		button.add_theme_stylebox_override("hover", _box(Color("#44351c"), GOLD, 7))
		button.add_theme_stylebox_override("pressed", _box(Color("#3d2e0d"), GOLD, 7))
		button.add_theme_stylebox_override("disabled", _box(Color("#19242f"), EDGE, 7))
		button.add_theme_stylebox_override("focus", _focus_style(GOLD))


func _remove_slot(index: int) -> void:
	if match_starting or index < 0 or index >= selected_characters.size():
		return
	var member: CharacterData = selected_characters[index]
	selected_characters.remove_at(index)
	var offered_index := offered_characters.find(member)
	if offered_index >= 0:
		_inspect_card(offered_index, false)
	update_selection_ui()


func _rebuild_offer_cards() -> void:
	for child in character_grid.get_children():
		character_grid.remove_child(child)
		child.queue_free()
	character_buttons.clear()
	for i in range(offered_characters.size()):
		var member: CharacterData = offered_characters[i]
		var button := ReviewCard.new()
		if phone_web:
			button.setup_mobile(member, _portrait_preview(member.battle_texture, 220), CRESTS.get(member.class_role), bold_font)
		else:
			button.setup(member, _portrait_preview(member.battle_texture, 220), CRESTS.get(member.class_role), bold_font)
		button.pressed.connect(_on_character_button_pressed.bind(i))
		button.inspect_requested.connect(_inspect_card.bind(i, true))
		button.mouse_entered.connect(_inspect_card.bind(i, false))
		button.focus_entered.connect(_inspect_card.bind(i, false))
		character_grid.add_child(button)
		character_buttons.append(button)
		if not phone_web:
			button.set_density(narrow_layout)


func _create_synergy_panel(parent: VBoxContainer) -> void:
	synergy_panel = PanelContainer.new()
	synergy_panel.name = "DraftSynergies"
	synergy_panel.add_theme_stylebox_override("panel", _box(PANEL, EDGE, 9, 7))
	parent.add_child(synergy_panel)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 4)
	synergy_panel.add_child(content)
	synergy_header = _label("TEAM SYNERGIES", 13, PAPER, true)
	content.add_child(synergy_header)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 8)
	content.add_child(columns)
	var factions := VBoxContainer.new()
	factions.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	factions.add_theme_constant_override("separation", 3)
	columns.add_child(factions)
	faction_heading = _label("FACTIONS", 11, GOLD, true)
	factions.add_child(faction_heading)
	faction_rows = VBoxContainer.new()
	faction_rows.add_theme_constant_override("separation", 2)
	factions.add_child(faction_rows)
	var classes := VBoxContainer.new()
	classes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	classes.add_theme_constant_override("separation", 3)
	columns.add_child(classes)
	class_heading = _label("CLASSES", 11, GREEN, true)
	classes.add_child(class_heading)
	class_rows = VBoxContainer.new()
	class_rows.add_theme_constant_override("separation", 2)
	classes.add_child(class_rows)
	synergy_explain = _label("Bonuses activate at 2 and 4 allies.", 11, MUTED, false, true)
	content.add_child(synergy_explain)


func _update_synergies() -> void:
	var factions: Dictionary = SynergyManager.count_factions(selected_characters)
	var classes: Dictionary = SynergyManager.count_classes(selected_characters)
	var active_factions: Dictionary = SynergyManager.get_active_faction_synergies(selected_characters)
	var active_classes: Dictionary = SynergyManager.get_active_class_synergies(selected_characters)
	synergy_header.text = "TEAM SYNERGIES  •  %d ACTIVE" % [active_factions.size() + active_classes.size()]
	_fill_synergy_rows(faction_rows, factions, active_factions, Catalog.BONUSES, GOLD)
	_fill_synergy_rows(class_rows, classes, active_classes, CLASS_BONUSES, GREEN)


func _fill_synergy_rows(parent: VBoxContainer, counts: Dictionary, active: Dictionary, bonuses: Dictionary, accent: Color) -> void:
	for child in parent.get_children():
		parent.remove_child(child)
		child.queue_free()
	if counts.is_empty():
		parent.add_child(_label("No recruits yet", 24 if phone_web else (15 if narrow_layout else 11), MUTED))
		return
	var keys: Array = counts.keys()
	keys.sort_custom(func(a: String, b: String) -> bool:
		return int(counts[a]) > int(counts[b]) if counts[a] != counts[b] else a < b)
	for key in keys:
		var count := int(counts[key])
		var tier := int(active.get(key, 0))
		var next_threshold := 2 if count < 2 else 4
		var definition: Array = bonuses.get(key, [])
		var tooltip := "%s\n" % key
		if definition.size() >= 2:
			tooltip += "2 allies — %s: %s\n4 allies — %s: %s" % [definition[0][0], definition[0][1], definition[1][0], definition[1][1]]
		var chip := PanelContainer.new()
		var active_fill := Color("#332b1d") if accent == GOLD else Color("#123319")
		chip.add_theme_stylebox_override("panel", _box(active_fill if tier > 0 else TILE, accent.darkened(0.35) if tier > 0 else Color("#2c3b48"), 5, 3))
		chip.tooltip_text = tooltip
		parent.add_child(chip)
		var lines := VBoxContainer.new()
		lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lines.add_theme_constant_override("separation", 1)
		chip.add_child(lines)
		lines.add_child(_label("%s  %d/%d%s" % [key, count, next_threshold, (" ACTIVE" if phone_web else "  ✓") if tier > 0 else ""], 26 if phone_web else (16 if narrow_layout else 12), accent if tier > 0 else PAPER, true, true))
		if tier > 0 and definition.size() >= 2:
			lines.add_child(_label(str(definition[1 if tier == 4 else 0][0]), 23 if phone_web else (14 if narrow_layout else 10), accent, false, true))


func _create_inspector(parent: VBoxContainer) -> void:
	inspector_panel = PanelContainer.new()
	inspector_panel.name = "RecruitInspector"
	inspector_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	inspector_panel.custom_minimum_size.y = 245
	inspector_panel.add_theme_stylebox_override("panel", _box(PANEL, EDGE, 9, 8))
	parent.add_child(inspector_panel)
	var inspector := VBoxContainer.new()
	inspector.add_theme_constant_override("separation", 4)
	inspector_panel.add_child(inspector)
	var title_row := HBoxContainer.new()
	inspector.add_child(title_row)
	var inspector_heading := _label("RECRUIT DETAIL", 13, MUTED, true)
	inspector_heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_row.add_child(inspector_heading)
	return_to_recruits = Button.new()
	return_to_recruits.text = "RECRUITS ↑"
	return_to_recruits.add_theme_font_override("font", bold_font)
	return_to_recruits.add_theme_font_size_override("font_size", 14)
	return_to_recruits.add_theme_color_override("font_color", BLUE)
	return_to_recruits.add_theme_stylebox_override("normal", _box(TILE, BLUE, 5, 4))
	return_to_recruits.pressed.connect(func(): body_scroll.call_deferred("ensure_control_visible", character_grid.get_child(0)))
	return_to_recruits.visible = false
	title_row.add_child(return_to_recruits)
	var heading := HBoxContainer.new()
	heading.add_theme_constant_override("separation", 6)
	inspector.add_child(heading)
	detail_portrait = _texture(Vector2(44, 44))
	heading.add_child(detail_portrait)
	var labels := VBoxContainer.new()
	labels.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	labels.add_theme_constant_override("separation", 1)
	heading.add_child(labels)
	detail_name = _label("", 20, PAPER, true, true)
	labels.add_child(detail_name)
	detail_role = _label("", 12, GOLD, true, true)
	labels.add_child(detail_role)
	detail_status = _label("", 11, BLUE, true, true)
	labels.add_child(detail_status)

	detail_stats = _label("", 11, MUTED, false, true)
	inspector.add_child(detail_stats)
	detail_projection = _label("", 11, GREEN, false, true)
	inspector.add_child(detail_projection)

	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 5)
	inspector.add_child(tabs)
	detail_basic_tab = _ability_tab("basic")
	tabs.add_child(detail_basic_tab)
	detail_special_tab = _ability_tab("special")
	tabs.add_child(detail_special_tab)

	inspector_scroll = ScrollContainer.new()
	inspector_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	inspector_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	inspector_scroll.custom_minimum_size.y = 73
	inspector.add_child(inspector_scroll)
	var abilities := VBoxContainer.new()
	abilities.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	abilities.add_theme_constant_override("separation", 4)
	inspector_scroll.add_child(abilities)

	detail_basic_panel = PanelContainer.new()
	detail_basic_panel.add_theme_stylebox_override("panel", _box(Color("#112147"), Color("#385678"), 6, 6))
	abilities.add_child(detail_basic_panel)
	detail_basic = _label("", 12, PAPER, false, true)
	detail_basic_panel.add_child(detail_basic)

	detail_special_panel = PanelContainer.new()
	detail_special_panel.add_theme_stylebox_override("panel", _box(Color("#3d2e0d"), Color("#80672d"), 6, 6))
	abilities.add_child(detail_special_panel)
	detail_special = _label("", 12, PAPER, false, true)
	detail_special_panel.add_child(detail_special)
	detail_instinct = _label("", 11, MUTED, false, true)
	abilities.add_child(detail_instinct)
	_show_ability("basic")


func _ability_tab(kind: String) -> Button:
	var button := Button.new()
	button.name = "BasicAbilityTab" if kind == "basic" else "SpecialAbilityTab"
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.custom_minimum_size.y = 40
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.clip_text = true
	button.add_theme_font_override("font", bold_font)
	button.add_theme_font_size_override("font_size", 11)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.pressed.connect(_show_ability.bind(kind))
	return button


func _show_ability(kind: String) -> void:
	active_ability = kind
	detail_basic_panel.visible = kind == "basic"
	detail_special_panel.visible = kind == "special"
	for tab_kind in ["basic", "special"]:
		var button := detail_basic_tab if tab_kind == "basic" else detail_special_tab
		var accent := BLUE if tab_kind == "basic" else GOLD
		var fill := Color("#112147") if tab_kind == "basic" else Color("#3d2e0d")
		button.add_theme_color_override("font_color", PAPER if kind == tab_kind else accent)
		button.add_theme_color_override("font_hover_color", PAPER)
		button.add_theme_stylebox_override("normal", _box(fill if kind == tab_kind else TILE, accent if kind == tab_kind else accent.darkened(0.45), 6, 4))
		button.add_theme_stylebox_override("hover", _box(fill, accent, 6, 4))
		button.add_theme_stylebox_override("pressed", _box(fill, accent, 6, 4))
		button.add_theme_stylebox_override("focus", _focus_style(accent))
	inspector_scroll.scroll_vertical = 0


func _inspect_card(index: int, jump_to_detail: bool) -> void:
	if match_starting or index < 0 or index >= offered_characters.size():
		return
	var changed := inspected_index != index
	inspected_index = index
	if changed:
		_show_ability("basic")
	for i in range(character_buttons.size()):
		character_buttons[i].call("set_card_inspected", i == index)
	_update_inspector()
	if jump_to_detail:
		# The explicit inspect action is especially useful on touch, where there
		# is no hover. Scroll only the body to details, leaving timer/team visible.
		if phone_web:
			_show_mobile_details(true)
		elif narrow_layout:
			body_scroll.call_deferred("ensure_control_visible", inspector_panel)
		inspector_scroll.scroll_vertical = 0


func _update_inspector() -> void:
	if inspected_index < 0 or inspected_index >= offered_characters.size():
		return
	var member: CharacterData = offered_characters[inspected_index]
	var owned := selected_characters.has(member)
	detail_portrait.texture = _portrait_preview(member.battle_texture, 100)
	detail_name.text = member.character_name
	detail_role.text = "%s • %s" % [member.faction, member.class_role]
	detail_status.text = "ON YOUR TEAM" if owned else "AVAILABLE RECRUIT"
	detail_status.add_theme_color_override("font_color", GOLD if owned else BLUE)
	detail_stats.text = "HP %d • ATK %d • SPD %s • %d hex • %.2fs" % [member.max_health, member.damage, str(snappedf(member.move_speed, 0.1)).trim_suffix(".0"), member.get_natural_attack_hexes(), member.attack_cooldown]
	var basic: Dictionary = UpgradeDatabase.get_basic_ability(member.basic_ability_id)
	var special: Dictionary = UpgradeDatabase.get_special(member.character_name)
	detail_basic_tab.text = "BASIC\n" + str(basic.get("name", "No assigned ability"))
	detail_basic.text = str(basic.get("description", ""))
	detail_special_tab.text = "SPECIAL • LOCKED\n" + str(special.get("name", "No assigned special"))
	detail_special.text = str(special.get("description", ""))
	detail_instinct.text = "Targeting: " + Instincts.targeting_text(member.character_name)

	var faction_count := int(SynergyManager.count_factions(selected_characters).get(member.faction, 0))
	var class_count := int(SynergyManager.count_classes(selected_characters).get(member.class_role, 0))
	if owned:
		detail_projection.text = "%s %d allies  •  %s %d allies" % [member.faction, faction_count, member.class_role, class_count]
	elif selected_characters.size() >= 4:
		detail_projection.text = "Team full — remove a recruit to add this one."
	else:
		var projected := selected_characters.duplicate()
		projected.append(member)
		var activations: Array[String] = []
		if SynergyManager.get_faction_tier(projected, member.faction) > SynergyManager.get_faction_tier(selected_characters, member.faction):
			activations.append(member.faction + " synergy")
		if SynergyManager.get_class_tier(projected, member.class_role) > SynergyManager.get_class_tier(selected_characters, member.class_role):
			activations.append(member.class_role + " synergy")
		if activations.is_empty():
			detail_projection.text = "If drafted: %s %d→%d • %s %d→%d" % [member.faction, faction_count, faction_count + 1, member.class_role, class_count, class_count + 1]
		else:
			detail_projection.text = "If drafted: activates " + " + ".join(activations)
	if phone_web:
		detail_projection.text = detail_projection.text.replace("→", " to ")


func _show_mobile_details(open: bool) -> void:
	if not phone_web:
		return
	mobile_details_open = open
	recruit_column.visible = not open
	mobile_detail_column.visible = open
	mobile_details_button.text = "BACK TO RECRUITS" if open else "DETAILS / SYNERGIES"
	body_scroll.scroll_vertical = 0


func _update_mobile_layout() -> void:
	# Game logical height is 760; sizes below correspond to roughly 12–14 CSS
	# pixels for text and 38–44 CSS pixels for primary actions at 340px height.
	body_layout.vertical = false
	character_grid.columns = 4 if get_window().size.x >= 780 else 2
	squad_grid.columns = 4
	heading_label.add_theme_font_size_override("font_size", 34)
	subtitle_label.add_theme_font_size_override("font_size", 24)
	timer_caption.add_theme_font_size_override("font_size", 23)
	character_select_timer_label.add_theme_font_size_override("font_size", 34)
	selection_label.add_theme_font_size_override("font_size", 28)
	for i in range(squad_buttons.size()):
		squad_buttons[i].custom_minimum_size.y = 72
		squad_portraits[i].custom_minimum_size = Vector2(56, 56)
		squad_names[i].add_theme_font_size_override("font_size", 29)
		squad_roles[i].add_theme_font_size_override("font_size", 20)
	footer_label.add_theme_font_size_override("font_size", 24)
	start_button.custom_minimum_size = Vector2(430, 84)
	start_button.add_theme_font_size_override("font_size", 29)
	return_to_recruits.visible = false
	inspector_panel.custom_minimum_size.y = 340
	inspector_scroll.custom_minimum_size.y = 100
	detail_portrait.custom_minimum_size = Vector2(72, 72)
	for entry in [[detail_name, 34], [detail_role, 26], [detail_status, 24], [detail_stats, 27], [detail_projection, 25], [detail_basic, 28], [detail_special, 28], [detail_instinct, 25], [synergy_header, 26], [faction_heading, 25], [class_heading, 25], [synergy_explain, 23]]:
		entry[0].add_theme_font_size_override("font_size", entry[1])
	for tab in [detail_basic_tab, detail_special_tab]:
		tab.add_theme_font_size_override("font_size", 25)
		tab.custom_minimum_size.y = 78
	_update_synergies()


func _update_responsive_layout() -> void:
	if body_layout == null:
		return
	if phone_web:
		_update_mobile_layout()
		return
	narrow_layout = size.x < 800.0 or get_window().size.x < 800
	body_layout.vertical = narrow_layout
	character_grid.columns = 2 if narrow_layout else 4
	squad_grid.columns = 2 if narrow_layout else 4
	for card in character_buttons:
		card.call("set_density", narrow_layout)
	heading_label.add_theme_font_size_override("font_size", 22 if get_window().size.x < 550 else 28)
	start_button.custom_minimum_size.x = 190 if get_window().size.x < 550 else 240
	# Compensate for canvas scaling so the fixed controls stay readable at narrow
	# sizes. Only the card/inspector body scrolls, not the timer and confirmation.
	if narrow_layout:
		heading_label.add_theme_font_size_override("font_size", 34)
	subtitle_label.add_theme_font_size_override("font_size", 18 if narrow_layout else 13)
	timer_caption.add_theme_font_size_override("font_size", 14 if narrow_layout else 10)
	character_select_timer_label.add_theme_font_size_override("font_size", 29 if narrow_layout else 22)
	selection_label.add_theme_font_size_override("font_size", 18 if narrow_layout else 13)
	for i in range(squad_buttons.size()):
		squad_buttons[i].custom_minimum_size.y = 62 if narrow_layout else 49
		squad_portraits[i].custom_minimum_size = Vector2(47, 47) if narrow_layout else Vector2(38, 38)
		squad_names[i].add_theme_font_size_override("font_size", 20 if narrow_layout else 15)
		squad_roles[i].add_theme_font_size_override("font_size", 15 if narrow_layout else 10)
	footer_label.add_theme_font_size_override("font_size", 17 if narrow_layout else 12)
	start_button.custom_minimum_size.y = 58 if narrow_layout else 45
	start_button.add_theme_font_size_override("font_size", 20 if narrow_layout else 15)
	start_button.custom_minimum_size.x = 300 if narrow_layout else 240
	return_to_recruits.visible = narrow_layout
	inspector_panel.custom_minimum_size.y = 340 if narrow_layout else 245
	inspector_scroll.custom_minimum_size.y = 110 if narrow_layout else 73
	detail_name.add_theme_font_size_override("font_size", 26 if narrow_layout else 19)
	detail_role.add_theme_font_size_override("font_size", 17 if narrow_layout else 12)
	detail_status.add_theme_font_size_override("font_size", 15 if narrow_layout else 11)
	detail_stats.add_theme_font_size_override("font_size", 16 if narrow_layout else 11)
	detail_projection.add_theme_font_size_override("font_size", 16 if narrow_layout else 11)
	detail_basic.add_theme_font_size_override("font_size", 17 if narrow_layout else 12)
	detail_special.add_theme_font_size_override("font_size", 17 if narrow_layout else 12)
	detail_instinct.add_theme_font_size_override("font_size", 15 if narrow_layout else 11)
	for tab in [detail_basic_tab, detail_special_tab]:
		tab.add_theme_font_size_override("font_size", 16 if narrow_layout else 11)
		tab.custom_minimum_size.y = 56 if narrow_layout else 38
	return_to_recruits.add_theme_font_size_override("font_size", 18 if narrow_layout else 14)
	synergy_header.add_theme_font_size_override("font_size", 18 if narrow_layout else 13)
	faction_heading.add_theme_font_size_override("font_size", 15 if narrow_layout else 11)
	class_heading.add_theme_font_size_override("font_size", 15 if narrow_layout else 11)
	synergy_explain.add_theme_font_size_override("font_size", 15 if narrow_layout else 11)
	_update_synergies()


# Existing art only. Crop transparent padding in memory and resample so small
# portraits stay smooth; never edit the actual battle-texture files.
func _portrait_preview(source: Texture2D, extent: int) -> Texture2D:
	if source == null:
		return null
	var key := "%d:%d" % [source.get_instance_id(), extent]
	if portrait_cache.has(key):
		return portrait_cache[key]
	var pixels: Image = source.get_image()
	if pixels == null or pixels.is_empty():
		return source
	if pixels.is_compressed() and pixels.decompress() != OK:
		return source
	var used := pixels.get_used_rect()
	if used.size.x > 0 and used.size.y > 0:
		pixels = pixels.get_region(used)
	var ratio := minf(1.0, float(extent) / maxf(pixels.get_width(), pixels.get_height()))
	if ratio < 1.0:
		pixels.resize(maxi(1, roundi(pixels.get_width() * ratio)), maxi(1, roundi(pixels.get_height() * ratio)), Image.INTERPOLATE_LANCZOS)
	var preview := ImageTexture.create_from_image(pixels)
	preview.set_meta("source_texture", source)
	portrait_cache[key] = preview
	return preview


func _margin(node: MarginContainer, horizontal: int, vertical: int) -> void:
	node.add_theme_constant_override("margin_left", horizontal)
	node.add_theme_constant_override("margin_right", horizontal)
	node.add_theme_constant_override("margin_top", vertical)
	node.add_theme_constant_override("margin_bottom", vertical)


func _box(fill: Color, edge: Color, radius: int, padding: int = 0) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(1)
	style.set_corner_radius_all(radius)
	style.content_margin_left = padding
	style.content_margin_right = padding
	style.content_margin_top = padding
	style.content_margin_bottom = padding
	return style


func _focus_style(color: Color) -> StyleBoxFlat:
	var style := _box(Color.TRANSPARENT, color, 7)
	style.draw_center = false
	style.set_border_width_all(2)
	return style


func _label(value: String, font_size: int, color: Color, bold: bool = false, wrap: bool = false) -> Label:
	var label := Label.new()
	label.text = value
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_size_override("font_size", font_size)
	if bold:
		label.add_theme_font_override("font", bold_font)
	if wrap:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


func _texture(minimum: Vector2) -> TextureRect:
	var icon := TextureRect.new()
	icon.custom_minimum_size = minimum
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return icon


# =========================================================
# CHARACTER CARD TEXT
# =========================================================

func create_character_card_text(
	character: CharacterData
) -> String:

	var card_text: String = ""


	# =====================================================
	# IDENTITY
	# =====================================================

	card_text += (
		character.character_name
	)


	card_text += "\n"


	card_text += (
		character.faction
	)


	card_text += "\n"


	card_text += (
		character.class_role
	)


	card_text += "\n\n"


	# =====================================================
	# HEALTH
	# =====================================================

	card_text += (
		"HP: "
		+ str(
			character.max_health
		)
	)


	card_text += "\n"


	# =====================================================
	# ATTACK DAMAGE
	# =====================================================

	card_text += (
		"ATK: "
		+ str(
			character.damage
		)
	)


	card_text += "\n"


	# =====================================================
	# MOVEMENT SPEED
	# =====================================================

	card_text += (
		"SPEED: "
		+ str(
			character.move_speed
		)
	)


	card_text += "\n"


	# =====================================================
	# ATTACK RANGE
	# =====================================================

	card_text += (
		"RANGE: "
		+ str(
			character.get_natural_attack_hexes()
		)
		+ " hex"
	)


	card_text += "\n"


	# =====================================================
	# ATTACK COOLDOWN
	# =====================================================

	card_text += (
		"COOLDOWN: "
		+ "%.2f" % character.attack_cooldown
		+ "s"
	)


	return card_text


# =========================================================
# CHARACTER SELECTION
# =========================================================

func _on_character_button_pressed(
	index: int
) -> void:

	if match_starting:
		return


	if index < 0:
		return


	if index >= offered_characters.size():
		return


	var character = (
		offered_characters[
			index
		]
	)

	_inspect_card(index, false)

	# =====================================================
	# REMOVE CHARACTER
	# =====================================================

	if selected_characters.has(
		character
	):

		selected_characters.erase(
			character
		)


	# =====================================================
	# ADD CHARACTER
	# =====================================================

	elif selected_characters.size() < 4:

		selected_characters.append(
			character
		)


	update_selection_ui()


# =========================================================
# UPDATE CHARACTER SELECT UI
# =========================================================

func update_selection_ui() -> void:
	selection_label.text = "YOUR TEAM   %d / 4" % selected_characters.size()
	for i in range(character_buttons.size()):
		var pick := selected_characters.find(offered_characters[i])
		character_buttons[i].call("set_card_selected", pick >= 0, pick)
	start_button.disabled = selected_characters.size() != 4 or match_starting
	footer_label.text = "Team ready. Confirm to enter placement." if selected_characters.size() == 4 else "Choose four recruits. Time expiry fills open slots."
	_update_squad_slots()
	_update_synergies()
	_update_inspector()


# =========================================================
# TIMER DISPLAY
# =========================================================

func update_character_select_timer_display() -> void:
	if character_select_timer_label == null:
		return
	var seconds_left := maxi(0, ceili(character_select_time_left))
	character_select_timer_label.text = "%02d:%02d" % [int(seconds_left / 60.0), seconds_left % 60]


# =========================================================
# CHARACTER SELECT TIMER EXPIRED
# =========================================================

func handle_character_select_timeout() -> void:

	if match_starting:
		return


	print("====================")
	print("CHARACTER SELECT TIMER EXPIRED")
	print("====================")


	auto_fill_remaining_characters()


	update_selection_ui()


	start_new_match()


# =========================================================
# AUTO-FILL REMAINING CHARACTERS
# =========================================================

func auto_fill_remaining_characters() -> void:

	if selected_characters.size() >= 4:
		return


	var available_choices: Array[CharacterData] = []


	for character in offered_characters:

		if not selected_characters.has(
			character
		):

			available_choices.append(
				character
			)


	available_choices.shuffle()


	for character in available_choices:

		if selected_characters.size() >= 4:
			break


		selected_characters.append(
			character
		)


		print(
			"Auto-selected ",
			character.character_name
		)


# =========================================================
# CONTINUE BUTTON
# =========================================================

func _on_start_battle_pressed() -> void:

	if match_starting:
		return


	if selected_characters.size() != 4:
		return


	start_new_match()


# =========================================================
# START NEW MATCH
# =========================================================

func start_new_match() -> void:

	if match_starting:
		return


	if selected_characters.size() != 4:

		auto_fill_remaining_characters()


	if selected_characters.size() != 4:

		print(
			"Character Select Error: Could not create a 4-character team."
		)

		return


	match_starting = true

	character_select_timer_active = false


	start_button.disabled = true


	# =====================================================
	# RESET PREVIOUS MATCH
	# =====================================================

	GameState.reset_match()
	GameState.begin_profile_match()


	# =====================================================
	# SAVE PLAYER TEAM
	# =====================================================

	GameState.selected_team = (
		selected_characters.duplicate()
	)


	print("====================")
	print("NEW MATCH")
	print("====================")

	print("Selected Team:")


	for character in GameState.selected_team:

		print(
			character.character_name
		)


	print("====================")


	# =====================================================
	# SYNERGY TEST
	# =====================================================

	SynergyManager.print_team_synergies(
		GameState.selected_team
	)


	# =====================================================
	# GO TO PLACEMENT
	# =====================================================

	get_tree().change_scene_to_file(
		"res://Scene/Placement.tscn"
	)
