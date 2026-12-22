extends Control
class_name ReplacementAvatar

signal selected(index: int)

var character_data: CharacterData
var character_index: int = -1
var is_selected: bool = false
var can_drag: bool = true

var portrait: TextureRect
var name_label: Label
var meta_label: Label


func setup(data: CharacterData, index: int) -> void:
	character_data = data
	character_index = index
	custom_minimum_size = Vector2(160, 240)
	mouse_filter = Control.MOUSE_FILTER_STOP

	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	column.add_theme_constant_override("separation", 0)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(column)

	portrait = TextureRect.new()
	portrait.custom_minimum_size = Vector2(150, 190)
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
	name_label.add_theme_font_size_override("font_size", 17)
	name_label.add_theme_color_override("font_color", Color("#fff0d0"))
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(name_label)

	meta_label = Label.new()
	meta_label.text = "%s  •  %s" % [data.faction, data.class_role]
	meta_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	meta_label.add_theme_font_size_override("font_size", 10)
	meta_label.add_theme_color_override("font_color", Color("#f0d9ad"))
	meta_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(meta_label)
	set_selected(false)


func _draw() -> void:
	# Low, beveled stone-and-gold plinths echo the existing Vesper floor.
	# The character art remains a separate transparent layer above each one.
	var cx := size.x * 0.5
	var cy := size.y - 20.0
	var top := PackedVector2Array()
	var front := PackedVector2Array()
	for i in range(6):
		var angle := TAU * float(i) / 6.0 - PI / 6.0
		var point := Vector2(cx + cos(angle) * 58.0, cy + sin(angle) * 10.0)
		top.append(point)
		front.append(point + Vector2(0.0, 8.0))
	var side := PackedVector2Array([top[5], top[0], top[1], front[1], front[0], front[5]])
	draw_colored_polygon(side, Color("#4a2d12"))
	draw_colored_polygon(top, Color("#9b6a2d"))
	var outline := top.duplicate()
	outline.append(top[0])
	draw_polyline(outline, Color("#ffd078") if is_selected else Color("#c08a3d"), 2.5 if is_selected else 1.5, true)
	if is_selected:
		draw_arc(Vector2(cx, cy), 66.0, PI, TAU, 36, Color(1.0, 0.77, 0.34, 0.9), 2.0, true)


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
	preview.custom_minimum_size = Vector2(112, 150)
	set_drag_preview(preview)
	return {"sacrifice_index": character_index}
