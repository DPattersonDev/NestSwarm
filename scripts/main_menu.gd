extends Control

const BACKGROUNDS := {
	"veyra_melora": preload("res://Art/Menu/veyra_melora.webp"),
	"aurex_brontis": preload("res://Art/Menu/aurex_brontis.webp"),
	"zekrin_nyxis": preload("res://Art/Menu/zekrin_nyxis.webp"),
	"full_roster": preload("res://Art/Menu/full_roster.webp"),
}
const FIRST_BACKGROUND := "veyra_melora"
const ROTATION_SAVE := "user://menu_background.cfg"
const BUTTON_SIZE := Vector2(236, 46)

static var session_background := ""
var _account_button: Button


func _ready() -> void:
	var menu := _menu_shell("NESTSWARM")
	_add_profile_summary(menu)
	var buttons := VBoxContainer.new()
	buttons.add_theme_constant_override("separation", 9)
	menu.add_child(buttons)
	buttons.add_child(_menu_button("PLAY", _on_play_button_pressed, true))
	buttons.add_child(_menu_button("CHARACTERS", _on_character_button_pressed))
	buttons.add_child(_menu_button("STORE", _on_store_button_pressed))
	_account_button = _menu_button("PLAYER ACCOUNT" if not AccountService.signed_in() else "PLAYER ACCOUNT • SIGNED IN", _on_account_button_pressed)
	buttons.add_child(_account_button)
	AccountService.account_changed.connect(_sync_account_button)
	buttons.add_child(_menu_button("SETTINGS", _on_settings_button_pressed))


# Only the browser home and Play menus use larger tap targets; desktop and
# other screens retain their exact current layouts.
func _mobile_web_home_or_play() -> bool:
	var source_path: String = get_script().resource_path
	return source_path in ["res://scripts/main_menu.gd", "res://scripts/play_menu.gd"] and preload("res://scripts/web_viewport.gd").use_short_layout("--mobile-home-test")


func _menu_shell(heading: String) -> VBoxContainer:
	if _mobile_web_home_or_play():
		var mat := ColorRect.new()
		mat.name = "MobileArtMat"
		mat.color = Color("#18121d")
		mat.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(mat)
		mat.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var background := TextureRect.new()
	background.name = "Background"
	background.texture = _background_for_session()
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	# Fit the authored composition in full instead of cropping its edges to
	# a wide phone screen. Desktop and other screens retain existing cover.
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED if _mobile_web_home_or_play() else TextureRect.STRETCH_KEEP_ASPECT_COVERED
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var frame := Panel.new()
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var frame_style := StyleBoxFlat.new()
	frame_style.draw_center = false
	frame_style.border_color = Color("#d9b27755")
	frame_style.set_border_width_all(1)
	frame.add_theme_stylebox_override("panel", frame_style)
	add_child(frame)
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.offset_left = 18
	frame.offset_top = 18
	frame.offset_right = -18
	frame.offset_bottom = -18

	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.offset_top = 12

	var menu := VBoxContainer.new()
	menu.name = "Menu"
	menu.alignment = BoxContainer.ALIGNMENT_CENTER
	menu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu.add_theme_constant_override("separation", 10)
	center.add_child(menu)

	var title := Label.new()
	title.text = heading
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var title_font := SystemFont.new()
	title_font.font_names = PackedStringArray(["Georgia", "Nimbus Roman", "Noto Serif"])
	title_font.font_weight = 700
	title.add_theme_font_override("font", title_font)
	title.add_theme_font_size_override("font_size", 50)
	title.add_theme_color_override("font_color", Color("#ffe4ae"))
	title.add_theme_color_override("font_shadow_color", Color("#190e16"))
	title.add_theme_constant_override("shadow_offset_y", 3)
	menu.add_child(title)

	var divider := ColorRect.new()
	divider.color = Color("#c39860aa")
	divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	divider.custom_minimum_size = Vector2(118, 1)
	divider.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	menu.add_child(divider)

	return menu


func _background_for_session() -> Texture2D:
	if not session_background.is_empty():
		return BACKGROUNDS[session_background]

	var config := ConfigFile.new()
	var last: String = ""
	var remaining: Array[String] = []
	if config.load(ROTATION_SAVE) == OK:
		var saved_last = config.get_value("rotation", "last", "")
		if BACKGROUNDS.has(saved_last):
			last = saved_last
		var saved_remaining = config.get_value("rotation", "remaining", [])
		if saved_remaining is Array:
			for id in saved_remaining:
				if id != last and BACKGROUNDS.has(id) and not remaining.has(id):
					remaining.append(id)

	if remaining.is_empty():
		remaining.assign(BACKGROUNDS.keys())
		remaining.shuffle()
		if last.is_empty():
			remaining.erase(FIRST_BACKGROUND)
			remaining.push_front(FIRST_BACKGROUND)
		elif remaining[0] == last and remaining.size() > 1:
			remaining.push_back(remaining.pop_front())

	session_background = remaining.pop_front()
	config.set_value("rotation", "last", session_background)
	config.set_value("rotation", "remaining", remaining)
	var save_error := config.save(ROTATION_SAVE)
	if save_error != OK:
		push_warning("Could not save the home-screen background rotation: " + error_string(save_error))
	return BACKGROUNDS[session_background]


func _menu_button(text: String, action: Callable, primary: bool = false) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(420, 90) if _mobile_web_home_or_play() else BUTTON_SIZE
	if _mobile_web_home_or_play() and (preload("res://scripts/web_viewport.gd").is_native_handheld() or preload("res://scripts/web_viewport.gd").simulated_native_phone()):
		button.custom_minimum_size.y = 100
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_size_override("font_size", 30 if _mobile_web_home_or_play() else 16)

	var normal := _button_style(
		Color("#d6a66c") if primary else Color("#19131cee"),
		Color("#f2c689") if primary else Color("#836347")
	)
	var hover := _button_style(
		Color("#f2c992") if primary else Color("#332334"), Color("#e4b677")
	)
	var pressed := _button_style(
		Color("#bf8d56") if primary else Color("#412d3b"), Color("#ffe4ae")
	)
	var focus := _button_style(Color.TRANSPARENT, Color("#ffe4ae"))
	focus.draw_center = false
	focus.set_border_width_all(2)

	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("focus", focus)
	var text_color := Color("#23150e") if primary else Color("#f2dcb8")
	button.add_theme_color_override("font_color", text_color)
	button.add_theme_color_override("font_hover_color", text_color)
	button.add_theme_color_override("font_focus_color", text_color)
	button.add_theme_color_override("font_pressed_color", text_color)
	button.pressed.connect(action)
	return button


func _button_style(fill: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(4)
	return style


func _on_play_button_pressed() -> void:
	get_tree().change_scene_to_file("res://Scene/PlayMenu.tscn")


func _on_store_button_pressed() -> void:
	get_tree().change_scene_to_file("res://Scene/Store.tscn")


func _on_character_button_pressed() -> void:
	get_tree().change_scene_to_file("res://Scene/CharacterBrowser.tscn")


func _on_settings_button_pressed() -> void:
	print("Settings pressed")

# Compact shared read-only profile and earned currency summary.
func _add_profile_summary(menu: VBoxContainer) -> void:
	var progress: Dictionary = PlayerProfile.progress()
	var panel := PanelContainer.new()
	panel.name = "LocalProfile"
	var style := _button_style(Color("#19131cee"), Color("#836347"))
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	panel.add_theme_stylebox_override("panel", style)
	menu.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 5)
	panel.add_child(column)
	var label := Label.new()
	label.name = "ProfileSummary"
	label.text = "LOCAL GUEST   •   LEVEL %d   •   %d LOCAL NECTAR" % [progress.level, progress.nectar] if progress.available else "LOCAL GUEST PROFILE UNAVAILABLE"
	label.add_theme_color_override("font_color", Color("#ffe4ae"))
	label.add_theme_font_size_override("font_size", 27 if _mobile_web_home_or_play() else 16)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(label)
	if not progress.available:
		return
	var bar := ProgressBar.new()
	bar.name = "ProfileXP"
	bar.custom_minimum_size = Vector2(260, 9)
	bar.max_value = max(1, progress.next_xp)
	bar.value = progress.xp if progress.next_xp > 0 else 1.0
	bar.show_percentage = false
	var track := _button_style(Color("#302735"), Color("#836347"))
	var fill := _button_style(Color("#d6a66c"), Color("#f2c689"))
	bar.add_theme_stylebox_override("background", track)
	bar.add_theme_stylebox_override("fill", fill)
	column.add_child(bar)
	var xp := Label.new()
	xp.text = "%d / %d XP to next level" % [progress.xp, progress.next_xp] if progress.next_xp > 0 else "MAX LEVEL • %d lifetime XP" % progress.lifetime_xp
	xp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	xp.add_theme_font_size_override("font_size", 22 if _mobile_web_home_or_play() else 13)
	column.add_child(xp)

func _on_account_button_pressed() -> void:
	get_tree().change_scene_to_file("res://Scene/AccountMenu.tscn")

func _sync_account_button() -> void:
	if is_instance_valid(_account_button):
		_account_button.text = "PLAYER ACCOUNT • SIGNED IN" if AccountService.signed_in() else "PLAYER ACCOUNT"
