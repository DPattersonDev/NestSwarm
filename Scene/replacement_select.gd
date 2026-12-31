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
var avatar_grid: Control
var design_canvas: Control
var back_button: Button
var confirm_caption: Label
var instruction_bg: ColorRect
var offered_portrait: TextureRect
var recruit_caption_bg: ColorRect
var detail_panel: PanelContainer
var detail_content: VBoxContainer
var altar: Control
var confirm_button: Button
var skip_button: Button
var status_label: Label
var avatar_nodes: Array = []

# Phone-only controls supplement (not replace) the approved reference.
var phone_round: bool = false
var phone_footer: HBoxContainer
var phone_back: Button
var phone_inspect: Button
var phone_offer: Button
var phone_skip: Button
var phone_confirm: Button
var phone_timer: Label
var phone_inspector: ColorRect
var phone_close: Button
var phone_inspector_timer: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	create_full_roster()
	phone_round = preload("res://scripts/web_viewport.gd").use_short_layout("--mobile-round-test")
	create_ui()
	if phone_round:
		_create_phone_controls()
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
	# Pixel coordinates are in the original 1536 x 864 reference image.
	design_canvas = Control.new()
	design_canvas.size = Vector2(1536, 864)
	design_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(design_canvas)
	resized.connect(_fit_reference)
	_fit_reference()

	var background := TextureRect.new()
	background.texture = preload("res://Art/Replacement/sacrifice_screen_3_reference.jpg")
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_SCALE
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	background.size = Vector2(1536, 864)
	var material := ShaderMaterial.new()
	material.shader = preload("res://Art/Replacement/reference_composite.gdshader")
	material.set_shader_parameter("empty_pedestals", preload("res://Art/Replacement/sacrifice_screen_3_empty_pedestals.png"))
	background.material = material
	design_canvas.add_child(background)

	# Header artwork and button frames come directly from the reference.
	title_label = Label.new()
	title_label.text = "REPLACEMENT"
	title_label.hide()
	design_canvas.add_child(title_label)
	instruction_bg = _cover(Rect2(117, 57, 690, 29), Color("#201812"))
	instruction_bg.hide()
	instruction_label = _reference_label(Rect2(117, 57, 690, 29), 16)
	instruction_label.text = ""
	# The original instruction is visible until the stage changes.
	instruction_label.hide()

	_cover(Rect2(1344, 25, 149, 49), Color("#171411"))
	timer_label = _reference_label(Rect2(1322, 23, 192, 52), 19)
	timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	timer_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	timer_label.add_theme_color_override("font_color", Color("#ffdc76"))

	# Original pedestals have fixed image-space centers; characters sit on top.
	avatar_grid = Control.new()
	avatar_grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	avatar_grid.size = Vector2(1134, 550)
	design_canvas.add_child(avatar_grid)

	altar = AltarSceneScript.new()
	design_canvas.add_child(altar)
	altar.position = Vector2(302, 578)
	altar.size = Vector2(830, 141)
	altar.character_dropped.connect(_on_altar_character_dropped)
	offered_portrait = TextureRect.new()
	offered_portrait.position = Vector2(605, 377)
	offered_portrait.size = Vector2(220, 270)
	offered_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	offered_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	offered_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	offered_portrait.hide()
	design_canvas.add_child(offered_portrait)

	# Preserve the reference panel frame; replace its baked content entirely.
	detail_panel = PanelContainer.new()
	detail_panel.position = Vector2(1153, 132)
	detail_panel.size = Vector2(354, 592)
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color("#191618")
	panel_style.content_margin_left = 9
	panel_style.content_margin_right = 9
	panel_style.content_margin_top = 7
	panel_style.content_margin_bottom = 7
	detail_panel.add_theme_stylebox_override("panel", panel_style)
	design_canvas.add_child(detail_panel)
	var detail_scroll := ScrollContainer.new()
	detail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	detail_panel.add_child(detail_scroll)
	detail_content = VBoxContainer.new()
	detail_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_content.add_theme_constant_override("separation", 5)
	detail_scroll.add_child(detail_content)

	status_label = Label.new()
	status_label.hide()
	design_canvas.add_child(status_label)

	back_button = _reference_button(Rect2(25, 793, 147, 51), "Back")
	back_button.pressed.connect(_on_back_pressed)
	skip_button = _reference_button(Rect2(599, 793, 310, 51), "Skip Replacement")
	skip_button.pressed.connect(_on_skip_pressed)
	confirm_button = _reference_button(Rect2(1134, 791, 376, 53), "Confirm Sacrifice")
	confirm_button.pressed.connect(_on_confirm_pressed)
	confirm_button.disabled = true
	# The actual confirm/recruit label overlays the baked words only.
	recruit_caption_bg = _cover(Rect2(1246, 800, 250, 37), Color("#171411"))
	recruit_caption_bg.hide()
	confirm_caption = _reference_label(Rect2(1248, 800, 245, 38), 26)
	confirm_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	confirm_caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	confirm_caption.add_theme_color_override("font_color", Color("#ffd273"))
	confirm_caption.hide()
	update_timer_display()


func _phone_button(caption: String) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size.y = 100
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", 31)
	button.add_theme_color_override("font_color", Color("#ffe0a2"))
	button.add_theme_color_override("font_disabled_color", Color("#8d7866"))
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color("#2d2017") if state != "disabled" else Color("#1f1918")
		if state in ["hover", "pressed", "focus"]:
			style.bg_color = Color("#49301b")
		style.border_color = Color("#d5a64f") if state != "disabled" else Color("#64513d")
		style.set_border_width_all(2)
		style.set_corner_radius_all(9)
		button.add_theme_stylebox_override(state, style)
	return button


func _create_phone_controls() -> void:
	# Original Vesper altar, avatars, panel and image remain untouched.
	# Overlay only the baked footer controls on small web screens; add a
	# deliberate Offer action for touch users who prefer not to drag.
	var footer_bg := ColorRect.new()
	footer_bg.color = Color("#191618")
	footer_bg.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(footer_bg)
	footer_bg.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	footer_bg.offset_top = -112
	phone_footer = HBoxContainer.new()
	phone_footer.name = "PhoneReplacementControls"
	phone_footer.add_theme_constant_override("separation", 8)
	add_child(phone_footer)
	phone_footer.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	phone_footer.offset_left = 12
	phone_footer.offset_right = -12
	phone_footer.offset_top = -106
	phone_footer.offset_bottom = -6
	phone_back = _phone_button("Back")
	phone_inspect = _phone_button("Inspect")
	phone_offer = _phone_button("Offer")
	phone_skip = _phone_button("Skip")
	phone_confirm = _phone_button("Confirm")
	for button in [phone_back, phone_inspect, phone_offer, phone_skip, phone_confirm]:
		phone_footer.add_child(button)
	phone_back.pressed.connect(_on_back_pressed)
	phone_inspect.pressed.connect(_open_phone_inspector)
	phone_offer.pressed.connect(_phone_offer_selected)
	phone_skip.pressed.connect(_on_skip_pressed)
	phone_confirm.pressed.connect(_on_confirm_pressed)
	phone_timer = Label.new()
	phone_timer.add_theme_font_size_override("font_size", 32)
	phone_timer.add_theme_color_override("font_color", Color("#ffe0a2"))
	phone_timer.add_theme_color_override("font_shadow_color", Color.BLACK)
	phone_timer.add_theme_constant_override("shadow_offset_x", 2)
	phone_timer.add_theme_constant_override("shadow_offset_y", 2)
	phone_timer.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	phone_timer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(phone_timer)
	phone_timer.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	phone_timer.offset_left = -340
	phone_timer.offset_right = -14
	phone_timer.offset_top = 6
	phone_timer.offset_bottom = 55

	phone_inspector = ColorRect.new()
	phone_inspector.name = "PhoneFullInspector"
	phone_inspector.color = Color("#191618")
	phone_inspector.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(phone_inspector)
	phone_inspector.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	phone_close = _phone_button("Close details")
	phone_inspector.add_child(phone_close)
	phone_close.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	phone_close.offset_left = 12
	phone_close.offset_right = -12
	phone_close.offset_top = -106
	phone_close.offset_bottom = -6
	phone_close.pressed.connect(_close_phone_inspector)
	phone_inspector_timer = Label.new()
	phone_inspector_timer.add_theme_font_size_override("font_size", 30)
	phone_inspector_timer.add_theme_color_override("font_color", Color("#ffe0a2"))
	phone_inspector_timer.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	phone_inspector.add_child(phone_inspector_timer)
	phone_inspector_timer.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	phone_inspector_timer.offset_left = 12
	phone_inspector_timer.offset_right = -12
	phone_inspector_timer.offset_bottom = 49
	phone_inspector.hide()
	resized.connect(_fit_phone_inspector)


func _phone_offer_selected() -> void:
	if not replacement_stage and not sacrifice_confirmed:
		_on_altar_character_dropped(selected_sacrifice_index)


func _open_phone_inspector() -> void:
	if phone_inspector.visible:
		return
	detail_panel.reparent(phone_inspector, false)
	detail_panel.scale = Vector2.ONE
	_phone_inspection_fonts(detail_content, true)
	phone_inspector.show()
	_fit_phone_inspector()
	detail_panel.get_child(0).scroll_vertical = 0


func _fit_phone_inspector() -> void:
	if phone_inspector == null or not phone_inspector.visible:
		return
	detail_panel.position = Vector2(14, 58)
	detail_panel.size = Vector2(size.x - 28.0, size.y - 174.0)


func _close_phone_inspector() -> void:
	if phone_inspector == null or not phone_inspector.visible:
		return
	_phone_inspection_fonts(detail_content, false)
	detail_panel.reparent(design_canvas, false)
	detail_panel.position = Vector2(1153, 132)
	detail_panel.size = Vector2(354, 592)
	detail_panel.scale = Vector2.ONE
	phone_inspector.hide()


func _phone_inspection_fonts(node: Node, enlarge: bool) -> void:
	# Use actual font sizes rather than magnifying a rasterized tiny panel.
	if node is Label:
		if enlarge:
			node.set_meta("phone_original_font", node.get_theme_font_size("font_size"))
			node.add_theme_font_size_override("font_size", maxi(29, roundi(node.get_theme_font_size("font_size") * 2.1)))
		elif node.has_meta("phone_original_font"):
			node.add_theme_font_size_override("font_size", int(node.get_meta("phone_original_font")))
			node.remove_meta("phone_original_font")
	elif node is TextureRect:
		if enlarge:
			node.set_meta("phone_original_size", node.custom_minimum_size)
			node.custom_minimum_size = Vector2(260, 280)
		elif node.has_meta("phone_original_size"):
			node.custom_minimum_size = node.get_meta("phone_original_size")
			node.remove_meta("phone_original_size")
	for child in node.get_children():
		_phone_inspection_fonts(child, enlarge)


func _sync_phone_controls() -> void:
	if phone_footer == null:
		return
	phone_back.disabled = back_button.disabled
	phone_skip.disabled = skip_button.disabled
	phone_confirm.disabled = confirm_button.disabled
	phone_confirm.text = "Recruit" if replacement_stage else "Confirm sacrifice"
	phone_offer.visible = not replacement_stage
	phone_offer.disabled = pending_sacrifice_index != -1 or selected_sacrifice_index < 0
	phone_inspect.disabled = avatar_nodes.is_empty()
	var chosen := selected_replacement_index if replacement_stage else selected_sacrifice_index
	if chosen >= 0 and chosen < avatar_nodes.size():
		phone_inspect.text = "Inspect %s" % avatar_nodes[chosen].character_data.character_name
	else:
		phone_inspect.text = "Inspect"


func _fit_reference() -> void:
	if design_canvas == null:
		return
	var fit := minf(size.x / 1536.0, size.y / 864.0)
	design_canvas.scale = Vector2(fit, fit)
	design_canvas.position = (size - Vector2(1536, 864) * fit) * 0.5


func _cover(rect: Rect2, color: Color) -> ColorRect:
	var cover := ColorRect.new()
	cover.color = color
	cover.position = rect.position
	cover.size = rect.size
	cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	design_canvas.add_child(cover)
	return cover


func _reference_label(rect: Rect2, font_size: int) -> Label:
	var label := Label.new()
	label.position = rect.position
	label.size = rect.size
	label.add_theme_font_size_override("font_size", font_size)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	design_canvas.add_child(label)
	return label


func _reference_button(rect: Rect2, caption: String) -> Button:
	var button := Button.new()
	button.position = rect.position
	button.size = rect.size
	button.tooltip_text = caption
	button.flat = true
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state in ["normal", "pressed", "hover", "focus", "disabled"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0, 0, 0, 0)
		if state == "disabled":
			style.bg_color = Color(0, 0, 0, 0.36)
		elif state in ["hover", "pressed", "focus"]:
			style.bg_color = Color(1, 0.75, 0.25, 0.16)
		button.add_theme_stylebox_override(state, style)
	design_canvas.add_child(button)
	return button


func _on_back_pressed() -> void:
	_close_phone_inspector()
	if sacrifice_confirmed:
		return
	# No previous interactive scene exists after a completed battle.
	# Back clears the unconfirmed offer; it never restarts the battle.
	show_sacrifice_choices()


func clear_avatar_grid() -> void:
	for child in avatar_grid.get_children():
		child.get_parent().remove_child(child)
		child.queue_free()
	avatar_nodes.clear()


func populate_avatar_grid(characters: Array, can_drag: bool) -> void:
	clear_avatar_grid()
	for i in range(characters.size()):
		var avatar = AvatarSceneScript.new()
		avatar.setup(characters[i], i)
		avatar.selected.connect(_on_avatar_selected)
		avatar.tapped.connect(_on_avatar_tapped)
		avatar_grid.add_child(avatar)
		avatar.position = Vector2([48.0, 319.0, 566.0, 826.0][i], 170)
		avatar.size = Vector2(239, 367)
		avatar.can_drag = can_drag
		avatar_nodes.append(avatar)


func show_sacrifice_choices() -> void:
	_close_phone_inspector()
	replacement_stage = false
	instruction_label.show()
	instruction_bg.show()
	offered_portrait.hide()
	recruit_caption_bg.hide()
	populate_avatar_grid(GameState.selected_team, true)
	instruction_label.text = "Tap a character or drag them to the altar. Review their build before confirming."
	status_label.text = "YOUR COLONY  •  TAP OR DRAG TO OFFER"
	altar.visible = true
	altar.reset_drop_state()
	confirm_button.tooltip_text = "Confirm Sacrifice"
	confirm_caption.hide()
	back_button.disabled = false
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
	_close_phone_inspector()
	replacement_stage = true
	populate_avatar_grid(replacement_choices, false)
	instruction_label.text = "The offering is complete. Inspect the candidates and choose a new member for your colony."
	instruction_bg.show()
	instruction_label.show()
	status_label.text = "AVAILABLE RECRUITS  •  SELECT ONE TO INSPECT"
	altar.visible = false
	offered_portrait.hide()
	confirm_button.tooltip_text = "Recruit Replacement"
	back_button.disabled = true
	confirm_caption.text = "Recruit Replacement"
	confirm_caption.show()
	recruit_caption_bg.show()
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
		_sync_phone_controls()
		return

	if index < 0 or index >= GameState.selected_team.size():
		return
	if pending_sacrifice_index != -1 and pending_sacrifice_index != index:
		pending_sacrifice_index = -1
		selected_sacrifice_index = -1
		confirm_button.disabled = true
		altar.reset_drop_state()
		offered_portrait.hide()
		instruction_label.text = "Tap a character or drag them to the altar. Review their build before confirming."
		instruction_label.show()
		instruction_bg.show()
		for avatar in avatar_nodes:
			avatar.portrait.show()
	selected_sacrifice_index = index
	for i in range(avatar_nodes.size()):
		avatar_nodes[i].set_selected(i == index)
	show_character_details(GameState.selected_team[index], true)
	_sync_phone_controls()


func _on_avatar_tapped(index: int) -> void:
	if not replacement_stage and not sacrifice_confirmed:
		_on_altar_character_dropped(index)


func _on_altar_character_dropped(index: int) -> void:
	if sacrifice_confirmed or replacement_stage:
		return
	if index < 0 or index >= GameState.selected_team.size():
		return
	pending_sacrifice_index = index
	altar.active_drop = true
	selected_sacrifice_index = index
	for i in range(avatar_nodes.size()):
		avatar_nodes[i].set_selected(i == index)
	confirm_button.disabled = false
	show_character_details(GameState.selected_team[index], true)
	instruction_label.text = "%s offered to the altar. Review their build, then confirm the sacrifice." % GameState.selected_team[index].character_name
	instruction_bg.show()
	instruction_label.show()
	for i in range(avatar_nodes.size()):
		avatar_nodes[i].portrait.visible = i != index
	offered_portrait.texture = GameState.selected_team[index].battle_texture
	offered_portrait.show()
	_sync_phone_controls()


func show_empty_details() -> void:
	for child in detail_content.get_children():
		child.get_parent().remove_child(child)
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
	label.add_theme_font_size_override("font_size", 20)
	label.add_theme_color_override("font_color", Color("#f0bd60"))
	detail_content.add_child(label)


func add_detail_text(text_value: String, font_size: int = 15) -> void:
	var label := Label.new()
	label.text = text_value
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color("#e4e4e7"))
	detail_content.add_child(label)


func show_character_details(data: CharacterData, show_owned: bool) -> void:
	for child in detail_content.get_children():
		child.get_parent().remove_child(child)
		child.queue_free()

	var upper := HBoxContainer.new()
	upper.add_theme_constant_override("separation", 10)
	detail_content.add_child(upper)
	var portrait := TextureRect.new()
	portrait.texture = data.battle_texture
	portrait.custom_minimum_size = Vector2(132, 224)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	upper.add_child(portrait)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 8)
	upper.add_child(info)
	var name_label := Label.new()
	name_label.text = data.character_name
	name_label.add_theme_font_size_override("font_size", 24)
	name_label.add_theme_color_override("font_color", Color("#fff1dc"))
	info.add_child(name_label)
	var meta := Label.new()
	meta.text = "%s • %s" % [data.faction.to_upper(), data.class_role.to_upper()]
	meta.add_theme_font_size_override("font_size", 13)
	info.add_child(meta)
	var heading := Label.new()
	heading.text = "Current Stats"
	heading.add_theme_font_size_override("font_size", 20)
	heading.add_theme_color_override("font_color", Color("#ffc34d"))
	info.add_child(heading)
	var bonuses := get_character_stat_bonuses(data.character_name, show_owned)
	var hp := data.max_health + int(bonuses.get("health_bonus", 0))
	var attack := data.damage + int(bonuses.get("damage_bonus", 0))
	var speed := data.move_speed + float(bonuses.get("move_speed_bonus", 0.0))
	var range_value := data.attack_range + float(bonuses.get("range_bonus", 0.0))
	var cooldown := maxf(0.1, data.attack_cooldown - float(bonuses.get("cooldown_reduction", 0.0)))
	for stat in ["HP  %d   Health" % hp, "ATK  %d   Attack" % attack, "SPD  %.0f   Speed" % speed]:
		var stat_label := Label.new()
		stat_label.text = stat
		stat_label.add_theme_font_size_override("font_size", 17)
		info.add_child(stat_label)
	detail_content.add_child(HSeparator.new())
	add_detail_text("Range                         %.0f\nCooldown                   %.2fs" % [range_value, cooldown], 18)
	detail_content.add_child(HSeparator.new())
	add_detail_heading("Abilities")

	var basic: Dictionary = UpgradeDatabase.get_basic_ability(data.basic_ability_id)

	if not basic.is_empty():
		add_detail_text("%s\n%s" % [basic.get("name", "Basic Ability"), basic.get("description", "")])
	else:
		add_detail_text("No basic ability description is configured.")

	var special: Dictionary = UpgradeDatabase.get_special(data.character_name)

	if not special.is_empty():
		add_detail_text("%s\n%s" % [special.get("name", "Signature Ability"), special.get("description", "")])
	else:
		add_detail_text("No signature ability is configured.")

	detail_content.add_child(HSeparator.new())
	add_detail_heading("Traits")
	add_detail_text(preload("res://scripts/character_instincts.gd").targeting_text(data.character_name), 14)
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
	_close_phone_inspector()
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
	timer_label.text = "Round %d\nTime Remaining: %ds" % [GameState.get_next_round_number(), seconds_left]
	if phone_timer != null:
		phone_timer.text = "R%d  •  %ds" % [GameState.get_next_round_number(), seconds_left]
		phone_inspector_timer.text = "CHARACTER DETAILS   •   " + phone_timer.text
