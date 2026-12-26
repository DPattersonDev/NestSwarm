extends Control
class_name ReplacementAltarDrop

signal character_dropped(index: int)
var active_drop: bool = false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP

func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	return data is Dictionary and data.has("sacrifice_index")

func _drop_data(_at_position: Vector2, data: Variant) -> void:
	if not _can_drop_data(_at_position, data):
		return
	active_drop = true
	character_dropped.emit(int(data["sacrifice_index"]))

func reset_drop_state() -> void:
	active_drop = false
