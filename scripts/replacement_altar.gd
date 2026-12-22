extends PanelContainer
class_name ReplacementAltarDrop

signal character_dropped(index: int)

var title_label: Label
var hint_label: Label
var active_drop: bool = false


func _ready() -> void:
	custom_minimum_size = Vector2(520, 128)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.13, 0.085, 0.035, 0.94)
	style.border_color = Color(0.82, 0.51, 0.16)
	style.set_border_width_all(3)
	style.set_corner_radius_all(18)
	style.content_margin_left = 18
	style.content_margin_right = 18
	style.content_margin_top = 12
	style.content_margin_bottom = 12
	add_theme_stylebox_override("panel", style)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 18)
	add_child(row)

	var emblem := Label.new()
	emblem.text = "✿"
	emblem.add_theme_font_size_override("font_size", 54)
	emblem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	emblem.add_theme_color_override("font_color", Color(1.0, 0.69, 0.2))
	row.add_child(emblem)

	var text_column := VBoxContainer.new()
	text_column.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(text_column)

	title_label = Label.new()
	title_label.text = "VESPER HIVE ALTAR"
	title_label.add_theme_font_size_override("font_size", 23)
	title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_label.add_theme_color_override("font_color", Color(1.0, 0.79, 0.39))
	text_column.add_child(title_label)

	hint_label = Label.new()
	hint_label.text = "DRAG A CHARACTER HERE TO OFFER THEM"
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_label.add_theme_font_size_override("font_size", 13)
	hint_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint_label.add_theme_color_override("font_color", Color(0.91, 0.84, 0.7))
	text_column.add_child(hint_label)


func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	return data is Dictionary and data.has("sacrifice_index")


func _drop_data(_at_position: Vector2, data: Variant) -> void:
	if not _can_drop_data(_at_position, data):
		return
	active_drop = true
	hint_label.text = "OFFER RECEIVED  •  REVIEW THE CHARACTER, THEN CONFIRM"
	var style := get_theme_stylebox("panel").duplicate() as StyleBoxFlat
	style.bg_color = Color(0.28, 0.16, 0.045, 0.98)
	style.border_color = Color(1.0, 0.76, 0.28)
	style.set_border_width_all(4)
	add_theme_stylebox_override("panel", style)
	character_dropped.emit(int(data["sacrifice_index"]))


func reset_drop_state() -> void:
	active_drop = false
	hint_label.text = "DRAG A CHARACTER HERE TO OFFER THEM"
	var style := get_theme_stylebox("panel").duplicate() as StyleBoxFlat
	style.bg_color = Color(0.13, 0.085, 0.035, 0.94)
	style.border_color = Color(0.82, 0.51, 0.16)
	style.set_border_width_all(3)
	add_theme_stylebox_override("panel", style)
