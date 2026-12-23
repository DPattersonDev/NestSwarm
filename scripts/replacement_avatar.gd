extends Control
class_name ReplacementAvatar

signal selected(index: int)

var character_data: CharacterData
var character_index: int = -1
var is_selected: bool = false
var can_drag: bool = true

var portrait: TextureRect
var name_label: Label
var faction_label: Label


func setup(data: CharacterData, index: int, allow_drag: bool = true) -> void:
	character_data = data
	character_index = index
	can_drag = allow_drag
	custom_minimum_size = Vector2(260, 405)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_STOP

	portrait = TextureRect.new()
	portrait.position = Vector2(0, 0)
	portrait.size = Vector2(260, 350)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.texture = data.battle_texture
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(portrait)

	name_label = Label.new()
	name_label.position = Vector2(0, 338)
	name_label.size = Vector2(260, 30)
	name_label.text = data.character_name
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_label.add_theme_font_size_override("font_size", 21)
	name_label.add_theme_color_override("font_color", Color("#fff5df"))
	name_label.add_theme_color_override("font_outline_color", Color("#17100a"))
	name_label.add_theme_constant_override("outline_size", 4)
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(name_label)

	faction_label = Label.new()
	faction_label.position = Vector2(0, 366)
	faction_label.size = Vector2(260, 22)
	faction_label.text = data.faction.to_upper()
	faction_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	faction_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	faction_label.add_theme_font_size_override("font_size", 14)
	faction_label.add_theme_color_override("font_color", Color("#f3e5cb"))
	faction_label.add_theme_color_override("font_outline_color", Color("#17100a"))
	faction_label.add_theme_constant_override("outline_size", 3)
	faction_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(faction_label)
	set_selected(false)


func _draw() -> void:
	# Individual shallow gold-edged pedestals; the character PNG remains separate.
	var center := Vector2(size.x * 0.5, 353.0)
	var shadow := PackedVector2Array()
	var face := PackedVector2Array()
	var top := PackedVector2Array()
	for i in range(48):
		var angle := TAU * float(i) / 48.0
		shadow.append(center + Vector2(cos(angle) * 112.0, sin(angle) * 20.0 + 13.0))
		face.append(center + Vector2(cos(angle) * 106.0, sin(angle) * 17.0 + 8.0))
		top.append(center + Vector2(cos(angle) * 106.0, sin(angle) * 17.0))
	draw_colored_polygon(shadow, Color(0.02, 0.012, 0.006, 0.8))
	draw_colored_polygon(face, Color("#392412"))
	draw_colored_polygon(top, Color("#73502a"))
	var outline := top.duplicate()
	outline.append(top[0])
	draw_polyline(outline, Color("#ffd16a") if is_selected else Color("#c18a3d"), 3.0 if is_selected else 1.8, true)
	if is_selected:
		draw_arc(center, 116.0, PI, TAU, 48, Color(1.0, 0.78, 0.36, 0.95), 2.5, true)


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
	if character_data == null or not can_drag:
		return null
	var preview := TextureRect.new()
	preview.texture = character_data.battle_texture
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	preview.custom_minimum_size = Vector2(150, 205)
	set_drag_preview(preview)
	return {"sacrifice_index": character_index}
