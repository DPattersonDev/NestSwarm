extends Node2D
## Non-interactive overlay, drawn above existing unit sprites.
const ALLY_COLOR := Color("#7de3ff")
const ENEMY_COLOR := Color("#ffb580")

func _ready() -> void:
	z_index = 20

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	var unit = get_parent()
	if unit == null or not unit.is_alive:
		return
	var team_color := ALLY_COLOR if unit.team_id == 1 else ENEMY_COLOR
	var health_fraction: float = clampf(float(unit.current_health) / maxf(float(unit.max_health), 1.0), 0.0, 1.0)
	var dark := Color("#10151e")
	draw_rect(Rect2(-25, -41, 50, 9), dark)
	draw_rect(Rect2(-23, -39, 46 * health_fraction, 5), team_color)
	draw_rect(Rect2(-25, -41, 50, 9), team_color, false, 1.0)
	# Team color plus a distinct shape, so identity does not depend solely on color.
	if unit.team_id == 1:
		draw_circle(Vector2(-30, -36), 3.0, team_color)
	else:
		draw_colored_polygon(PackedVector2Array([Vector2(-30, -40), Vector2(-34, -36), Vector2(-30, -32), Vector2(-26, -36)]), team_color)
	if unit.current_shield > 0:
		var shield_fraction: float = clampf(float(unit.current_shield) / maxf(float(unit.max_health), 1.0), 0.0, 1.0)
		draw_rect(Rect2(-23, -31, 46 * shield_fraction, 2), Color("#fff0a1"))
