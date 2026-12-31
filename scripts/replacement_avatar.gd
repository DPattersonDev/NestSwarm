extends Control
class_name ReplacementAvatar

signal selected(index: int)
signal tapped(index: int)

# Godot emits one emulated left-mouse gesture for touch (project setting).
# Keep one gesture path so synthetic mouse + touch cannot offer twice.
var tap_armed := false
var press_position := Vector2.ZERO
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
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	portrait = TextureRect.new()
	portrait.position = Vector2(0, 0)
	portrait.size = Vector2(239, 310)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.texture = data.battle_texture
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(portrait)

	name_label = Label.new()
	name_label.text = data.character_name
	name_label.position = Vector2(0, 324)
	name_label.size = Vector2(239, 25)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.add_theme_font_size_override("font_size", 21)
	name_label.add_theme_color_override("font_color", Color("#fff1dc"))
	name_label.add_theme_color_override("font_shadow_color", Color.BLACK)
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(name_label)

	meta_label = Label.new()
	meta_label.text = data.faction.to_upper()
	meta_label.position = Vector2(0, 349)
	meta_label.size = Vector2(239, 19)
	meta_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	meta_label.add_theme_font_size_override("font_size", 14)
	meta_label.add_theme_color_override("font_color", Color("#ead8b7"))
	meta_label.add_theme_color_override("font_shadow_color", Color.BLACK)
	meta_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(meta_label)

func set_selected(value: bool) -> void:
	is_selected = value
	name_label.add_theme_color_override("font_color", Color("#ffd273") if value else Color("#fff1dc"))

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.is_canceled():
		tap_armed = false


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			tap_armed = true
			press_position = event.position
			selected.emit(character_index)
		else:
			var completed := tap_armed and not event.is_canceled() and Rect2(Vector2.ZERO, size).has_point(event.position)
			tap_armed = false
			if completed:
				tapped.emit(character_index)
		accept_event()
	elif event is InputEventMouseMotion and tap_armed:
		# Movement or a drag cancels the tap, even if released on this avatar.
		if event.position.distance_to(press_position) >= 10.0:
			tap_armed = false

func _get_drag_data(_at_position: Vector2) -> Variant:
	tap_armed = false
	if character_data == null or not can_drag:
		return null
	var preview := TextureRect.new()
	preview.texture = character_data.battle_texture
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	preview.size = Vector2(112, 150)
	set_drag_preview(preview)
	return {"sacrifice_index": character_index}
