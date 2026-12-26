extends SceneTree
const Motion = preload("res://scripts/combat_motion.gd")
const FX = preload("res://scripts/combat_fx.gd")
const Layout = preload("res://scripts/board_layout.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func make_unit(name: String, location: Vector2, parent: Node) -> CharacterBody2D:
	var unit = load("res://character/Character.tscn").instantiate()
	unit.character_data = load("res://Data/" + name + ".tres")
	unit.position = location
	unit.team_id = 1
	unit.debug_combat_logs = false
	parent.add_child(unit)
	unit.set_physics_process(false)
	return unit

func run() -> void:
	await process_frame
	check(Motion.PROFILES.size() == 30, "All approved profiles are required")
	var fx_kinds := {}
	var motion_signatures := {}
	var stage := Node2D.new()
	root.add_child(stage)
	var target := make_unit("Brontis", Vector2(120,100), stage)
	for character_name in Motion.PROFILES:
		var unit := make_unit(character_name, Vector2(30,100), stage)
		await process_frame
		var p: Array = Motion.profile(character_name)
		var before: Array = [unit.position, unit.current_health, unit.get_current_attack_cooldown(), unit.get_attack_range_hexes(), unit.damage]
		fx_kinds[str(p[5])] = true
		motion_signatures[str(p.slice(0,5))] = true
		unit.character_animation.attack()
		if unit.character_data.class_role in ["Marksman", "Support"]:
			var fx: Node2D = FX.make_projectile(unit, target)
			check(fx.kind == p[5] and is_equal_approx(fx.lifetime, 0.12), character_name + " shot type or timing mismatch")
		else:
			FX.melee(unit, target)
			var fx = stage.get_child(stage.get_child_count()-1)
			check(fx.kind == p[5] and not fx.travel, character_name + " melee type mismatch")
		check([unit.position, unit.current_health, unit.get_current_attack_cooldown(), unit.get_attack_range_hexes(), unit.damage] == before, character_name + " cosmetic FX changed combat state")
		unit.queue_free()
		await process_frame
	check(fx_kinds.size() == 30 and motion_signatures.size() == 30, "Every approved character needs a distinct weapon and gait profile")
	stage.queue_free()
	await process_frame
	# Needle Line is a real bonus hit, never spawn a fake secondary recipient.
	var proc_stage := Node2D.new()
	root.add_child(proc_stage)
	var aurex := make_unit("Aurex", Vector2(40,100), proc_stage)
	var first := make_unit("Brontis", Vector2(120,100), proc_stage)
	first.team_id = 2
	var behind := make_unit("Karnyx", Vector2(180,100), proc_stage)
	behind.team_id = 2
	await process_frame
	first.current_shield = 0
	behind.current_shield = 0
	var hp_before: int = behind.current_health
	aurex.attack_count = 3
	aurex.activate_basic_after_attack(first, false)
	check(behind.current_health == hp_before, "Needle Line damaged a secondary before its real trigger")
	aurex.attack_count = 4
	aurex.activate_basic_after_attack(first, false)
	check(behind.current_health < hp_before, "Needle Line failed its actual fourth-hit secondary damage")
	var found_beam := false
	for child in proc_stage.get_children():
		if child.get_script() == FX and child.kind == "beam" and child.position.is_equal_approx(behind.position):
			found_beam = true
	check(found_beam, "Needle Line cue did not mark the actual hit recipient")
	var empowered = FX.make_projectile(aurex, first, 1.55)
	check(is_equal_approx(empowered.lifetime, FX.PROJECTILE_TIME) and is_equal_approx(empowered.intensity, 1.55), "Empowered shot changes timing rather than appearance")
	proc_stage.queue_free()
	await process_frame
	var board_stage := Node2D.new()
	root.add_child(board_stage)
	var board = preload("res://scripts/arena_board.gd").new()
	board_stage.add_child(board)
	var marksman := make_unit("Veltrix", Layout.center(Vector2i(1,4)), board_stage)
	board.register(marksman)
	await process_frame
	board.inspect_unit(marksman)
	check(board.inspected_reach == 3 and board.inspected_tiles.size() > 4, "Natural inspected Marksman range missing")
	marksman.range_hex_bonus = 1
	board.refresh_inspection()
	check(board.inspected_reach == 4 and board.inspected_natural == 3, "Extended reach does not match actual stat")
	for cell in board.inspected_tiles:
		check(Layout.hex_steps(board.inspected_origin, cell) <= marksman.get_attack_range_hexes(), "Inspection includes unreachable hex")
	board.inspect_unit(null)
	check(board.inspected_tiles.is_empty(), "Inspection overlay not cleared")
	board_stage.queue_free()
	await process_frame
	print("Approved motion/FX smoke: ", failures, " failures")
	quit(0 if failures == 0 else 1)
