extends Node2D
const MotionProfile = preload("res://scripts/combat_motion.gd")
const SHOT_KINDS := ["needle", "arrow", "shell", "acid", "crossbow", "dart", "nectar", "lantern", "moon", "crescent", "signal", "vial", "venom", "spark"]
const PROJECTILE_TIME := 0.12
# Cosmetic effects live under the combat scene, never under a dying unit.
var kind: String = "hit"
var tint: Color = Color("ffd278")
var age: float = 0.0
var lifetime: float = 0.35
var from: Vector2
var destination: Vector2
var target_unit: WeakRef
var caption: String = ""
var travel: bool = false
var intensity: float = 1.0
var line_origin: Vector2 = Vector2.ZERO
var follow_unit: bool = false
var cue_count: int = 0

static func burst(unit: Node2D, effect: String, amount: int = 0) -> void:
	if not is_instance_valid(unit) or not unit.is_inside_tree() or not is_instance_valid(unit.get_parent()):
		return
	var fx = load("res://scripts/combat_fx.gd").new()
	fx.kind = effect
	fx.position = unit.position
	fx.tint = Color("7df4b0") if effect == "heal" else Color("8ee1ff") if effect in ["shield", "block", "shield_break"] else Color("ec7a7a") if effect == "bleed" else Color("b0e950") if effect in ["poison", "corrosion"] else Color("ffe0a0")
	fx.lifetime = 0.65 if effect in ["heal", "shield", "poison", "bleed", "corrosion", "mark", "speed", "ward", "slow"] else 0.22
	fx.caption = "+%d HP" % amount if effect == "heal" else "+%d SHIELD" % amount if effect == "shield" else "BLOCK" if effect == "block" else ""
	unit.get_parent().add_child(fx)

static func make_projectile(source: Node2D, victim: Node2D, strength: float = 1.0) -> Node2D:
	var fx = load("res://scripts/combat_fx.gd").new()
	var data = source.character_data
	fx.kind = MotionProfile.attack_kind(data.character_name)
	fx.tint = MotionProfile.attack_tint(data.character_name)
	fx.intensity = strength
	fx.travel = true
	var direction: Vector2 = source.position.direction_to(victim.position)
	var lift := Vector2(0, -6)
	if source.get_parent().get_meta("horizontal_arena", false):
		lift = lift.rotated(-PI * 0.5)
	fx.from = source.position + direction * 18.0 + lift
	fx.destination = victim.position
	fx.target_unit = weakref(victim)
	fx.lifetime = PROJECTILE_TIME
	fx.position = fx.from
	source.get_parent().add_child(fx)
	return fx

static func projectile(source: Node2D, victim: Node2D, strength: float = 1.0) -> void:
	# Visual changes only; the original .12 sec combat wait is untouched.
	make_projectile(source, victim, strength)
	await source.get_tree().create_timer(PROJECTILE_TIME).timeout

static func extra_projectile(source: Node2D, victim: Node2D, strength: float = 0.7) -> void:
	if is_instance_valid(source) and is_instance_valid(victim) and source.is_inside_tree() and victim.is_inside_tree() and victim.is_alive:
		make_projectile(source, victim, strength)

static func melee(source: Node2D, victim: Node2D) -> void:
	var fx = load("res://scripts/combat_fx.gd").new()
	fx.kind = MotionProfile.attack_kind(source.character_data.character_name)
	fx.tint = MotionProfile.attack_tint(source.character_data.character_name)
	fx.position = victim.position
	fx.line_origin = source.position
	fx.rotation = source.position.angle_to_point(victim.position)
	fx.lifetime = 0.16
	source.get_parent().add_child(fx)

static func dash_trace(unit: Node2D, old_global: Vector2, new_global: Vector2, leap: bool = false) -> void:
	if not is_instance_valid(unit) or not unit.is_inside_tree() or old_global.distance_to(new_global) < 2.0:
		return
	var fx = load("res://scripts/combat_fx.gd").new()
	fx.kind = "leap" if leap else "dash"
	fx.tint = MotionProfile.attack_tint(unit.character_data.character_name)
	fx.position = unit.get_parent().to_local(new_global) if unit.get_parent() is Node2D else new_global
	fx.line_origin = unit.get_parent().to_local(old_global) if unit.get_parent() is Node2D else old_global
	fx.lifetime = 0.26
	unit.get_parent().add_child(fx)

static func impact_trace(source: Node2D, victim: Node2D, effect: String = "mark") -> void:
	if not is_instance_valid(source) or not is_instance_valid(victim) or not source.is_inside_tree() or not victim.is_inside_tree():
		return
	var fx = load("res://scripts/combat_fx.gd").new()
	fx.kind = effect
	fx.tint = MotionProfile.attack_tint(source.character_data.character_name)
	fx.position = victim.position
	fx.line_origin = source.position
	fx.lifetime = 0.42
	source.get_parent().add_child(fx)

# Six approved synergy treatments. Call only from gameplay events that
# actually occurred; these cues do not change stats, timers or targeting.
# Additional meaningful existing triggers reuse the same approved families.
static func synergy_cue(unit: Node2D, cue: String, amount: int = 0) -> void:
	if not is_instance_valid(unit) or not unit.is_inside_tree() or not is_instance_valid(unit.get_parent()):
		return
	var fx = load("res://scripts/combat_fx.gd").new()
	fx.kind = cue
	fx.position = unit.position
	fx.target_unit = weakref(unit)
	fx.follow_unit = true
	fx.cue_count = amount
	match cue:
		"formation_brace":
			fx.tint = Color("f2b94e")
			fx.lifetime = 0.53
		"lunar_veil":
			fx.tint = Color("bdcaff")
			fx.lifetime = 0.48
		"last_shell":
			fx.tint = Color("85bcff")
			fx.lifetime = 0.56
		"fortress_ward":
			fx.tint = Color("f2b94e")
			fx.lifetime = 0.56
		"momentum":
			fx.tint = Color("ff9b69")
			fx.lifetime = 0.44
			fx.caption = "+%d ATK" % amount if amount > 0 else ""
		"aim_stack", "deadeye":
			fx.tint = Color("9cdb78")
			fx.lifetime = 0.38
		"hive_heal":
			fx.tint = Color("b1e6b4")
			fx.lifetime = 0.52
		"presence_ward":
			fx.tint = Color("b1e6b4")
			fx.lifetime = 0.52
		"hunt_accent", "precision_accent":
			fx.tint = Color("ffe2a0")
			fx.lifetime = 0.22
		"venom_stack":
			fx.tint = Color("b2ee69")
			fx.lifetime = 0.30
		"colony_signal_cue":
			fx.tint = Color("e6ba7b")
			fx.lifetime = 0.45
		_:
			fx.queue_free()
			return
	unit.get_parent().add_child(fx)

func _ready() -> void:
	z_index = 20
	# Directional projectiles/melee/dashes/beam stay on world vectors.
	# Unit-local status cues and their captions stay upright on screen.
	if get_parent().get_meta("horizontal_arena", false) and kind in ["formation_brace", "lunar_veil", "last_shell", "fortress_ward", "presence_ward", "momentum", "colony_signal_cue", "aim_stack", "deadeye", "hive_heal", "hunt_accent", "precision_accent", "venom_stack", "heal", "shield", "block", "shield_break", "poison", "bleed", "corrosion", "mark", "slow", "speed", "ward", "hit"]:
		rotation = -PI * 0.5

func _process(delta: float) -> void:
	age += delta
	if age >= lifetime:
		queue_free()
		return
	var t := age / lifetime
	if travel:
		if target_unit != null and is_instance_valid(target_unit.get_ref()):
			destination = target_unit.get_ref().position
		position = from.lerp(destination, t)
		rotation = from.angle_to_point(destination)
	else:
		if follow_unit and target_unit != null and is_instance_valid(target_unit.get_ref()):
			position = target_unit.get_ref().position
		modulate.a = 1.0 - t
	queue_redraw()

func _draw() -> void:
	var t: float = age / lifetime
	var power: float = clampf(intensity, 0.3, 1.6)
	match kind:
		"formation_brace":
			# Foot-level planted stance: deliberately not a real or fake HP shield.
			for j in range(3):
				var r: float = 9.0 + t * 15.0 + j * 5.0
				var points := PackedVector2Array()
				for i in range(16):
					var angle: float = float(i) * PI / 15.0
					points.append(Vector2(cos(angle) * r, 23.0 + sin(angle) * r * 0.28))
				draw_polyline(points, tint, 2.0 if j == 0 else 1.0, true)
		"lunar_veil":
			for j in range(12):
				var angle: float = float(j) * TAU / 12.0 + t * 1.5
				var r: float = 18.0 + 14.0 * t
				draw_circle(Vector2(cos(angle) * r, sin(angle) * r * 0.75), 1.8, tint)
		"last_shell", "fortress_ward", "presence_ward":
			var r: float = 23.0 + t * 7.0
			var points := PackedVector2Array()
			for i in range(7):
				points.append(Vector2.RIGHT.rotated(float(i) * TAU / 6.0) * r)
			draw_polyline(points, tint, 2.6, true)
			if kind == "presence_ward":
				draw_arc(Vector2.ZERO, r + 4.0, 0.0, TAU, 26, Color(tint,0.55), 1.3, true)
		"momentum", "colony_signal_cue":
			for j in range(3):
				var y: float = 12.0 - 26.0 * t - j * 7.0
				draw_line(Vector2(-9,y), Vector2(0,y-7.0), tint, 2.0, true)
				draw_line(Vector2(0,y-7.0), Vector2(9,y), tint, 2.0, true)
			if not caption.is_empty():
				draw_string(ThemeDB.fallback_font, Vector2(-23,-30-10*t), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, tint)
		"aim_stack", "deadeye":
			var segments: int = clampi(cue_count,1,4) if kind == "aim_stack" else 4
			for j in range(segments):
				var angle: float = j * PI / 2.0 - 0.35
				draw_arc(Vector2.ZERO, 17.0 + 7.0*t, angle, angle+0.68, 9, tint, 2.0 if kind == "deadeye" else 1.4, true)
		"hive_heal":
			for j in range(4):
				var at := Vector2((j - 1.5) * 9.0, -7.0 - 27.0 * t - (j%2)*4.0)
				draw_line(at - Vector2(3.5,0),at+Vector2(3.5,0),tint,1.7,true)
				draw_line(at - Vector2(0,3.5),at+Vector2(0,3.5),tint,1.7,true)
		"hunt_accent", "precision_accent":
			draw_arc(Vector2.ZERO, 17.0 + t * 6.0, -1.2, 1.2, 15, tint, 2.5, true)
		"venom_stack":
			for j in range(clampi(cue_count,1,5)):
				draw_circle(Vector2((j - (cue_count-1)*0.5)*5.0,-23.0-5.0*t),1.9,tint)
		"needle", "arrow", "acid", "crossbow", "dart":
			var length: float = (20.0 if kind == "arrow" else 16.0 if kind == "crossbow" else 11.0) * power
			draw_line(Vector2(-length, 0), Vector2(5, 0), tint, 1.5 + power, true)
			draw_colored_polygon(PackedVector2Array([Vector2(9, 0), Vector2(0, -3.5), Vector2(0, 3.5)]), tint)
			if kind in ["arrow", "crossbow"]:
				draw_line(Vector2(-length, -4), Vector2(-length + 7, 0), tint, 2.0)
				draw_line(Vector2(-length, 4), Vector2(-length + 7, 0), tint, 2.0)
			elif kind == "acid":
				draw_circle(Vector2(-12, 4), 1.8, Color(tint, 0.75))
				draw_circle(Vector2(-19, -3), 1.2, Color(tint, 0.5))
			elif kind == "dart":
				draw_line(Vector2(-18, 2.5), Vector2(-4, 2.5), Color(tint, 0.55), 1.0, true)
		"shell", "venom", "spark", "nectar", "lantern", "moon", "signal", "vial":
			var radius: float = 5.5 if kind == "shell" else 3.2
			draw_circle(Vector2.ZERO, radius * power, tint)
			draw_line(Vector2(-17, 0), Vector2.ZERO, Color(tint, 0.5), 2.5, true)
			if kind in ["nectar", "lantern"]:
				draw_arc(Vector2.ZERO, 6.0, 0.0, TAU, 18, Color(tint, 0.65), 1.2, true)
			elif kind == "moon":
				draw_arc(Vector2(-1, 0), 7.0, -1.4, 1.4, 14, tint, 2.0, true)
			elif kind == "signal":
				draw_arc(Vector2(-2, 0), 7.0, -1.3, 1.3, 12, tint, 1.2, true)
				draw_arc(Vector2(-8, 0), 9.0, -1.3, 1.3, 12, Color(tint, 0.5), 1.2, true)
			elif kind == "vial":
				draw_circle(Vector2(-7, -4), 2.0, Color(tint, 0.7))
				draw_circle(Vector2(-12, 3), 1.5, Color(tint, 0.55))
		"crescent":
			draw_arc(Vector2(-5, 0), 10.0, -1.35, 1.35, 16, tint, 3.0, true)
			draw_arc(Vector2(-7, 0), 8.0, -1.2, 1.2, 14, Color(tint, 0.5), 1.0, true)
		"heal":
			for i in range(3):
				var at := Vector2((i - 1) * 15, -10 - t * 30 - i * 4)
				draw_line(at - Vector2(4, 0), at + Vector2(4, 0), tint, 2.5)
				draw_line(at - Vector2(0, 4), at + Vector2(0, 4), tint, 2.5)
			draw_string(ThemeDB.fallback_font, Vector2(-22, -38 - 20 * t), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, tint)
		"shield", "block", "shield_break":
			var radius: float = 22 + 5 * t
			for i in range(6):
				var a: float = i * TAU / 6.0
				var b: float = (i + 1) * TAU / 6.0
				var spread: float = 6.0 * t if kind == "shield_break" else 0.0
				draw_line(Vector2.RIGHT.rotated(a) * (radius + spread), Vector2.RIGHT.rotated(b) * (radius + spread), tint, 2.0 if kind == "block" else 1.5, true)
			if not caption.is_empty():
				draw_string(ThemeDB.fallback_font, Vector2(-29, -26 - 12 * t), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, tint)
		"poison", "bleed", "corrosion":
			for i in range(4):
				draw_circle(Vector2(sin(i * 2.1) * 16, -12 - t * 20 + i * 4), 2.5, tint)
			if kind == "corrosion":
				draw_arc(Vector2.ZERO, 20, 0, TAU, 20, tint, 1.2, true)
		"mark", "slow", "speed", "ward":
			draw_arc(Vector2.ZERO, 19 + 8 * t, 0, TAU, 24, tint, 1.7, true)
			if kind == "speed":
				for j in range(2):
					draw_line(Vector2(-10, 4 + j * 6), Vector2(0, -5 + j * 6), tint, 2, true)
					draw_line(Vector2(0, -5 + j * 6), Vector2(10, 4 + j * 6), tint, 2, true)
			else:
				draw_line(Vector2(-6, -22), Vector2(0, -28), tint, 1.5, true)
				draw_line(Vector2(0, -28), Vector2(6, -22), tint, 1.5, true)
		"dash", "leap":
			var origin: Vector2 = line_origin - position
			var points: PackedVector2Array = []
			for i in range(11):
				var q: float = float(i) / 10.0
				var here: Vector2 = origin.lerp(Vector2.ZERO, q)
				if kind == "leap":
					var arc := Vector2(0, -sin(q * PI) * minf(38.0, origin.length() * 0.4))
					if get_parent().get_meta("horizontal_arena", false):
						arc = arc.rotated(-PI * 0.5)
					here += arc
				points.append(here)
			draw_polyline(points, Color(tint, 0.65), 2.5, true)
			for i in [2, 5, 8]:
				draw_circle(points[i], 2.5, tint)
		"beam":
			draw_line(line_origin - position, Vector2.ZERO, Color(tint, 0.72), 2.0, true)
			draw_circle(Vector2.ZERO, 4.0, tint)
		"thrust", "guard_spear", "rapier", "stab", "pick":
			draw_line(Vector2(-21, 0), Vector2(8, 0), tint, 2.5, true)
			draw_line(Vector2(0, -5), Vector2(8, 0), tint, 1.8, true)
			draw_line(Vector2(0, 5), Vector2(8, 0), tint, 1.8, true)
			if kind == "stab":
				draw_line(Vector2(-16, -6), Vector2(7, -6), Color(tint, 0.6), 1.5, true)
		"hammer", "ram", "guard", "venom_punch", "chop", "cleaver":
			var radius: float = 12 + 14 * t
			draw_arc(Vector2.ZERO, radius, -1.3, 1.3, 16, tint, 3.0, true)
			if kind in ["hammer", "ram", "cleaver"]:
				draw_arc(Vector2.ZERO, radius + 5, -0.65, 0.65, 12, Color(tint, 0.55), 1.8, true)
			else:
				draw_circle(Vector2(4, 0), 3.0, tint)
		"hook", "cross", "scythe", "poleaxe", "spear_sweep", "saber", "chain", "slash":
			var sweep_center: float = -1.1 + t
			var sweep_end: float = 1.1 + t
			if kind == "spear_sweep" or kind == "chain":
				sweep_center = -1.65 + 2.3*t
				sweep_end = sweep_center + 2.8
			elif kind == "saber" or kind == "scythe":
				sweep_center = 0.8 - 2.1*t
				sweep_end = sweep_center + 1.9
			elif kind == "poleaxe" or kind == "cross":
				sweep_center = -1.5 + 1.3*t
				sweep_end = sweep_center + 2.5
			draw_arc(Vector2(-9, 0), 24, sweep_center, sweep_end, 23, tint, 2.7, true)
			if kind in ["cross", "hook", "spear_sweep"]:
				draw_arc(Vector2(-5, 0), 20, -1.6 - t, -0.1 - t, 14, Color(tint, 0.8), 2.0, true)
			if kind == "chain":
				for j in range(4):
					draw_circle(Vector2(-1, 0) + Vector2.RIGHT.rotated(-0.9 + j * 0.55 + t) * 19, 2.0, tint)
		_:
			for i in range(6):
				var ray := Vector2.RIGHT.rotated(i * TAU / 6)
				draw_line(ray * (3 + t * 5), ray * (8 + t * 15), tint, 2, true)
	# Show true origin/target for extended melee range without changing routing.
	if not travel and kind in ["thrust", "guard_spear", "rapier", "stab", "pick", "hammer", "ram", "guard", "venom_punch", "chop", "cleaver", "hook", "cross", "scythe", "poleaxe", "spear_sweep", "saber", "chain", "slash"]:
		var origin: Vector2 = (line_origin - position).rotated(-rotation)
		if origin.length() > 70.0:
			draw_dashed_line(origin, Vector2.ZERO, Color(tint, 0.6), 1.5, 5.0)
