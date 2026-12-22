extends PanelContainer
class_name ReplacementAvatar

signal selected(index: int)

var character_data: CharacterData
var character_index: int = -1
var is_selected: bool = false

var portrait: TextureRect
var name_label: Label
var meta_label: Label


func setup(data: CharacterData, index: int) -> void:
	character_data = data
	character_index = index
	custom_minimum_size = Vector2(174, 278)
	mouse_filter = Control.MOUSE_FILTER_STOP

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.055, 0.075, 0.12, 0.94)
	style.border_color = Color(0.34, 0.39, 0.48, 0.95)
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.content_margin_left = 7
	style.content_margin_right = 7
	style.content_margin_top = 7
	style.content_margin_bottom = 7
	add_theme_stylebox_override("panel", style)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(column)

	portrait = TextureRect.new()
	portrait.custom_minimum_size = Vector2(158, 218)
	portrait.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.texture = data.battle_texture
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(portrait)

	name_label = Label.new()
	name_label.text = data.character_name
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.add_theme_font_size_override("font_size", 18)
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(name_label)

	meta_label = Label.new()
	meta_label.text = "%s  •  %s" % [data.faction, data.class_role]
	meta_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	meta_label.add_theme_font_size_override("font_size", 11)
	meta_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	meta_label.add_theme_color_override("font_color", Color(0.82, 0.84, 0.88))
	column.add_child(meta_label)
	set_selected(false)


func set_selected(value: bool) -> void:
	is_selected = value
	var style := get_theme_stylebox("panel").duplicate() as StyleBoxFlat
	style.border_color = Color(1.0, 0.72, 0.24) if value else Color(0.34, 0.39, 0.48, 0.95)
	style.set_border_width_all(4 if value else 2)
	style.bg_color = Color(0.12, 0.105, 0.07, 0.98) if value else Color(0.055, 0.075, 0.12, 0.94)
	add_theme_stylebox_override("panel", style)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		selected.emit(character_index)
		accept_event()
	elif event is InputEventScreenTouch and event.pressed:
		selected.emit(character_index)
		accept_event()


func _get_drag_data(_at_position: Vector2) -> Variant:
	if character_data == null:
		return null
	var preview := TextureRect.new()
	preview.texture = character_data.battle_texture
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	preview.custom_minimum_size = Vector2(112, 150)
	set_drag_preview(preview)
	return {"sacrifice_index": character_index}
