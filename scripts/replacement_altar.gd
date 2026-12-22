extends Control
class_name ReplacementAltarDrop

signal character_dropped(index: int)

var hint_label: Label
var active_drop: bool = false


func _ready() -> void:
	custom_minimum_size = Vector2(500, 118)
	mouse_filter = Control.MOUSE_FILTER_STOP

	hint_label = Label.new()
	hint_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hint_label.text = "VESPER OFFERING PLATFORM  •  DRAG A CHARACTER HERE"
	hint_label.add_theme_font_size_override("font_size", 15)
	hint_label.add_theme_color_override("font_color", Color("#ffe0a0"))
	hint_label.add_theme_color_override("font_shadow_color", Color(0.05, 0.025, 0.0, 0.9))
	hint_label.add_theme_constant_override("shadow_offset_x", 1)
	hint_label.add_theme_constant_override("shadow_offset_y", 2)
	hint_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hint_label)


func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	return data is Dictionary and data.has("sacrifice_index")


func _drop_data(_at_position: Vector2, data: Variant) -> void:
	if not _can_drop_data(_at_position, data):
		return
	active_drop = true
	hint_label.text = "OFFER RECEIVED  •  REVIEW THE CHARACTER, THEN CONFIRM"
	hint_label.add_theme_color_override("font_color", Color("#fff3bf"))
	character_dropped.emit(int(data["sacrifice_index"]))


func reset_drop_state() -> void:
	active_drop = false
	if is_instance_valid(hint_label):
		hint_label.text = "VESPER OFFERING PLATFORM  •  DRAG A CHARACTER HERE"
		hint_label.add_theme_color_override("font_color", Color("#ffe0a0"))
