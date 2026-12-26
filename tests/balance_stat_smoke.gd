extends SceneTree
## Fast regression checks for the existing range/cooldown/upgrade rules.
const CATALOG = preload("res://scripts/character_catalog.gd")
const LAYOUT = preload("res://scripts/board_layout.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func spawn(data: CharacterData):
	var unit = load("res://character/Character.tscn").instantiate()
	unit.character_data = data
	unit.team_id = 1
	unit.debug_combat_logs = false
	root.add_child(unit)
	unit.set_physics_process(false)
	return unit

func equipment(id: String) -> Dictionary:
	for item in root.get_node("UpgradeDatabase").equipment:
		if item.id == id:
			return item.duplicate(true)
	return {}

func run() -> void:
	await process_frame
	var state = root.get_node("GameState")
	state.configure_standard_match()
	state.reset_match()
	for data in CATALOG.roster():
		var unit = spawn(data)
		var expected_hexes := 3 if data.class_role == "Marksman" else (2 if data.class_role == "Support" else 1)
		check(unit.max_health == data.max_health and unit.damage == data.damage, data.character_name + ": starting HP/ATK drift")
		check(is_equal_approx(unit.attack_cooldown, data.attack_cooldown), data.character_name + ": cooldown not applied")
		check(is_equal_approx(unit.get_current_attack_cooldown(), data.attack_cooldown), data.character_name + ": base fire rate drift")
		check(unit.get_attack_range_hexes() == expected_hexes, data.character_name + ": current class reach rule changed")
		print("BALANCE_STAT ", JSON.stringify({
			"name": data.character_name, "class": data.class_role, "hp": data.max_health,
			"attack": data.damage, "base_range_stat": data.attack_range, "natural_hexes": unit.get_natural_attack_hexes(),
			"cooldown": data.attack_cooldown, "base_dps": float(data.damage) / data.attack_cooldown
		}))
		await process_frame
		unit.queue_free()
		await process_frame
	# Verify mechanism, not the desirability of the item values.
	var veltrix: CharacterData = load("res://Data/Veltrix.tres")
	var armour := equipment("up_armored")
	var rapid := equipment("rapid_cycle_mechanism")
	var barrel := equipment("long_barrel_conversion")
	check(not armour.is_empty() and not rapid.is_empty() and not barrel.is_empty(), "Benchmark equipment missing")
	state.character_upgrades["Veltrix"] = [armour, armour, rapid, rapid, barrel]
	var unit = spawn(veltrix)
	check(unit.max_health == veltrix.max_health + 2 * int(armour.health_bonus), "Armour copies not applied")
	check(is_equal_approx(unit.attack_cooldown, maxf(0.25, veltrix.attack_cooldown - 2 * float(rapid.cooldown_reduction))), "Cooldown copies not applied")
	check(unit.get_attack_range_hexes() == 3 + int(barrel.range_hex_bonus), "Long barrel does not extend hex reach")
	var pool_ids: Array[String] = []
	for item in root.get_node("UpgradeDatabase").get_upgrade_pool("Veltrix"):
		pool_ids.append(item.id)
	check("up_armored" not in pool_ids and "rapid_cycle_mechanism" not in pool_ids and "long_barrel_conversion" not in pool_ids, "Copy caps are bypassed in upgrade pool")
	print("BALANCE_EQUIPMENT ", JSON.stringify({"unit": "Veltrix", "base_hp": veltrix.max_health, "upgraded_hp": unit.max_health, "base_interval": veltrix.attack_cooldown, "upgraded_interval": unit.get_current_attack_cooldown(), "range_hexes": unit.get_attack_range_hexes()}))
	await process_frame
	unit.queue_free()
	await process_frame
	state.reset_match()
	# Authored long/short natural reach works; equipment adds one, not twice.
	for natural in [2, 4]:
		var trial := veltrix.duplicate() as CharacterData
		trial.attack_reach_hexes = natural
		state.character_upgrades["Veltrix"] = [barrel]
		var reach_unit = spawn(trial)
		check(reach_unit.get_natural_attack_hexes() == natural, "Authored natural reach ignored")
		check(reach_unit.get_attack_range_hexes() == natural + 1, "Authored reach and equipment overlap")
		check(load("res://Data/Veltrix.tres").attack_reach_hexes == 0, "Trial mutated cached roster resource")
		var board = load("res://scripts/arena_board.gd").new()
		root.add_child(board)
		var victim = spawn(load("res://Data/Brontis.tres"))
		var origin := Vector2i(0, 0)
		reach_unit.position = LAYOUT.center(origin)
		for cell in LAYOUT.global_cells():
			if LAYOUT.hex_steps(origin, cell) == natural + 1:
				victim.position = LAYOUT.center(cell)
				break
		board.register(reach_unit)
		check(board.can_attack(reach_unit, victim, reach_unit.attack_range), "Equipment extension unavailable on real hex board")
		check(reach_unit.apply_extended_range_damage(20, victim) == 15, "Extended hit must retain 25% damage tradeoff")
		for cell in LAYOUT.global_cells():
			if LAYOUT.hex_steps(origin, cell) == natural + 2:
				victim.position = LAYOUT.center(cell)
				break
		check(not board.can_attack(reach_unit, victim, reach_unit.attack_range), "Board attack ignores authored maximum reach")
		await process_frame
		victim.queue_free()
		board.queue_free()
		reach_unit.queue_free()
		await process_frame
	state.reset_match()
	print("Balance stat smoke: ", failures, " failures")
	quit(0 if failures == 0 else 1)
