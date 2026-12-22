extends Control
class_name ReplacementAltarDrop

signal character_dropped(index: int)

var active_drop: bool = false
var drag_hovered: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	# This Control is deliberately transparent: its bounds sit over the
	# bee medallion already present in vesper_arena_placeholder.png.


func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	var valid := data is Dictionary and data.has("sacrifice_index")
	if valid and not drag_hovered:
		drag_hovered = true
		queue_redraw()
	return valid


func _drop_data(_at_position: Vector2, data: Variant) -> void:
	if not _can_drop_data(_at_position, data):
		return
	active_drop = true
	drag_hovered = false
	queue_redraw()
	character_dropped.emit(int(data["sacrifice_index"]))


func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_END and drag_hovered:
		drag_hovered = false
		queue_redraw()


func _draw() -> void:
	if drag_hovered or active_drop:
		var center := size * 0.5
		draw_arc(center, minf(size.x, size.y) * 0.38, 0.0, TAU, 48, Color("#ffd078"), 3.0, true)
		draw_arc(center, minf(size.x, size.y) * 0.44, 0.0, TAU, 48, Color(1.0, 0.78, 0.35, 0.5), 1.5, true)


func reset_drop_state() -> void:
	active_drop = false
	drag_hovered = false
	queue_redraw()
