extends Control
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
	custom_minimum_size = Vector2(188, 310)
	mouse_filter = Control.MOUSE_FILTER_STOP

	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	column.add_theme_constant_override("separation", 0)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(column)

	portrait = TextureRect.new()
	portrait.custom_minimum_size = Vector2(184, 238)
	portrait.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	portrait.size_flags_vertical = Control.SIZE_EXPAND_FILL
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.texture = data.battle_texture
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(portrait)

	name_label = Label.new()
	name_label.text = data.character_name
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.add_theme_font_size_override("font_size", 18)
	name_label.add_theme_color_override("font_color", Color("#fff0d0"))
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(name_label)

	meta_label = Label.new()
	meta_label.text = "%s  •  %s" % [data.faction.to_upper(), data.class_role.to_upper()]
	meta_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	meta_label.add_theme_font_size_override("font_size", 10)
	meta_label.add_theme_color_override("font_color", Color("#ead8b7"))
	meta_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(meta_label)
	set_selected(false)


func _draw() -> void:
	# Individual low-profile pedestals under each full-body character.
	var center_x := size.x * 0.5
	var center_y := size.y - 45.0
	var shadow := PackedVector2Array()
	var top := PackedVector2Array()
	for i in range(32):
		var angle := TAU * float(i) / 32.0
		shadow.append(Vector2(center_x + cos(angle) * 82.0, center_y + 17.0 + sin(angle) * 14.0))
		top.append(Vector2(center_x + cos(angle) * 78.0, center_y + sin(angle) * 12.0))
	draw_colored_polygon(shadow, Color(0.025, 0.018, 0.012, 0.9))
	draw_colored_polygon(top, Color("#5b3b1b"))
	var outline := top.duplicate()
	outline.append(top[0])
	draw_polyline(outline, Color("#ffc45b") if is_selected else Color("#bd873c"), 2.5 if is_selected else 1.5, true)
	if is_selected:
		draw_arc(Vector2(center_x, center_y), 88.0, PI, TAU, 32, Color(1.0, 0.73, 0.28, 0.85), 2.0, true)


func set_selected(value: bool) -> void:
	is_selected = value
	queue_redraw()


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
