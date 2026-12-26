extends RefCounted
## Match-only observational totals. Never affects the battle simulation.
static var totals: Dictionary = {}
static var contributors: Dictionary = {}

static func reset() -> void:
	totals = {1: {"damage": 0, "healing": 0}, 2: {"damage": 0, "healing": 0}}
	contributors.clear()

static func _ensure() -> void:
	if totals.is_empty():
		reset()

static func _credit(unit: Node, amount: int) -> void:
	if not is_instance_valid(unit) or unit.team_id not in [1, 2] or amount <= 0:
		return
	var key := "%d:%s" % [unit.team_id, unit.get_character_name()]
	contributors[key] = int(contributors.get(key, 0)) + amount

static func record_damage(victim: Node, attacker: Node, amount: int) -> void:
	if amount <= 0 or victim.team_id not in [1, 2]:
		return
	_ensure()
	# All HP lost, including unattributed DOT ticks, counts in opposing-team totals.
	var opponent: int = 3 - victim.team_id
	totals[opponent]["damage"] += amount
	if is_instance_valid(attacker) and attacker.team_id == opponent:
		_credit(attacker, amount)

static func record_healing(recipient: Node, healer: Node, amount: int) -> void:
	if amount <= 0 or recipient.team_id not in [1, 2]:
		return
	_ensure()
	totals[recipient.team_id]["healing"] += amount
	_credit(healer if is_instance_valid(healer) else recipient, amount)

static func summary() -> Dictionary:
	_ensure()
	return totals.duplicate(true)

static func contributor_text() -> String:
	_ensure()
	var best: String = ""
	var best_value: int = 0
	for key in contributors:
		var amount: int = contributors[key]
		if amount > best_value or (amount == best_value and key < best):
			best = key
			best_value = amount
	if best.is_empty():
		return "Top contributor: unavailable"
	var team := "Player" if best.begins_with("1:") else "Opponent"
	return "Top contributor: %s (%s)\n%d attributed HP damage + healing" % [best.substr(2), team, best_value]
