extends Control
class_name ReplacementAltarDrop

signal character_dropped(index: int)

var drag_hovered: bool = false
var active_drop: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	queue_redraw()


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
	var w := size.x
	var h := size.y
	var outer := PackedVector2Array([
		Vector2(0.0, h * 0.50), Vector2(w * 0.12, h * 0.10),
		Vector2(w * 0.88, h * 0.10), Vector2(w, h * 0.50),
		Vector2(w * 0.88, h * 0.90), Vector2(w * 0.12, h * 0.90)
	])
	var lower := PackedVector2Array()
	for point in outer:
		lower.append(point + Vector2(0.0, 13.0))
	draw_colored_polygon(lower, Color("#24170c"))
	draw_colored_polygon(outer, Color("#4b321b"))
	var inset := PackedVector2Array([
		Vector2(w * 0.07, h * 0.50), Vector2(w * 0.17, h * 0.22),
		Vector2(w * 0.83, h * 0.22), Vector2(w * 0.93, h * 0.50),
		Vector2(w * 0.83, h * 0.78), Vector2(w * 0.17, h * 0.78)
	])
	draw_colored_polygon(inset, Color("#655035"))
	var inner := PackedVector2Array([
		Vector2(w * 0.15, h * 0.50), Vector2(w * 0.22, h * 0.30),
		Vector2(w * 0.78, h * 0.30), Vector2(w * 0.85, h * 0.50),
		Vector2(w * 0.78, h * 0.70), Vector2(w * 0.22, h * 0.70)
	])
	draw_colored_polygon(inner, Color("#40301f"))
	var edge := outer.duplicate()
	edge.append(outer[0])
	draw_polyline(edge, Color("#f5b94c") if drag_hovered or active_drop else Color("#c58a35"), 4.0 if drag_hovered or active_drop else 2.8, true)
	var inner_edge := inner.duplicate()
	inner_edge.append(inner[0])
	draw_polyline(inner_edge, Color("#dba247"), 2.0, true)
	_draw_bee(Vector2(w * 0.5, h * 0.50), 1.0 if not drag_hovered else 1.12)
	if drag_hovered:
		draw_arc(Vector2(w * 0.5, h * 0.5), minf(w * 0.36, h * 1.45), 0.0, TAU, 64, Color(1.0, 0.78, 0.34, 0.9), 3.0, true)


func _draw_bee(center: Vector2, scale_factor: float) -> void:
	var gold := Color("#f5c65e")
	var wing_left := PackedVector2Array([
		center + Vector2(-8, -3) * scale_factor,
		center + Vector2(-78, -24) * scale_factor,
		center + Vector2(-49, 5) * scale_factor,
		center + Vector2(-9, 10) * scale_factor
	])
	var wing_right := PackedVector2Array([
		center + Vector2(8, -3) * scale_factor,
		center + Vector2(78, -24) * scale_factor,
		center + Vector2(49, 5) * scale_factor,
		center + Vector2(9, 10) * scale_factor
	])
	draw_colored_polygon(wing_left, gold)
	draw_colored_polygon(wing_right, gold)
	draw_circle(center + Vector2(0, -9) * scale_factor, 8.0 * scale_factor, gold)
	draw_colored_polygon(PackedVector2Array([
		center + Vector2(0, -2) * scale_factor,
		center + Vector2(15, 14) * scale_factor,
		center + Vector2(9, 34) * scale_factor,
		center + Vector2(0, 42) * scale_factor,
		center + Vector2(-9, 34) * scale_factor,
		center + Vector2(-15, 14) * scale_factor
	]), gold)
	for y in [12.0, 23.0, 33.0]:
		draw_line(center + Vector2(-10, y) * scale_factor, center + Vector2(10, y) * scale_factor, Color("#4b321b"), 3.0 * scale_factor, true)


func reset_drop_state() -> void:
	active_drop = false
	drag_hovered = false
	queue_redraw()
