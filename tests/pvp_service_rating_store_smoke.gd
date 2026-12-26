extends SceneTree
const Store = preload("res://scripts/pvp_service/rating_store.gd")
var failures := 0


func _initialize() -> void:
	call_deferred("run")


func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)


func run() -> void:
	var path := "user://rating-test-" + Crypto.new().generate_random_bytes(8).hex_encode() + ".json"
	var store = Store.new()
	check(store.open_store(path) == OK, "Open fresh local rating store")
	var casual: Dictionary = store.settle("casual-one", "casual", "a", "b", 1, [3, 1], "combat_result")
	check(not casual.is_empty() and casual.before == casual.after and store.rating("a") == 1000, "Casual never affects rating")
	var ranked: Dictionary = store.settle("rank-one", "ranked", "a", "b", 1, [3, 1], "combat_result")
	check(not ranked.is_empty() and store.rating("a") == 1016 and store.rating("b") == 984, "Trusted ranked result")
	var persisted = Store.new()
	check(persisted.open_store(path) == OK and persisted.rating("a") == 1016 and persisted.rating("b") == 984, "Persisted pair after restart")
	var retry: Dictionary = persisted.settle("rank-one", "ranked", "a", "b", 1, [3, 1], "combat_result")
	check(retry.get("duplicate", false) and persisted.rating("a") == 1016, "Idempotent settlement")
	check(persisted.settle("rank-one", "ranked", "a", "b", 2, [3, 1], "combat_result").is_empty(), "Reject conflicting duplicate")
	var old_path: String = persisted.path
	persisted.path = old_path + "/missing/file.json"
	check(persisted.settle("rank-two", "ranked", "a", "b", 2, [0, 3], "combat_result").is_empty(), "Failed persistence fails closed")
	check(persisted.rating("a") == 1016 and persisted.state.matches.size() == 2, "No partial in-memory settlement")
	var reloaded = Store.new()
	check(reloaded.open_store(old_path) == OK and reloaded.rating("a") == 1016 and reloaded.state.matches.size() == 2, "No partial on-disk settlement")
	DirAccess.remove_absolute(old_path)
	print("PvP service rating store smoke: %s" % ("PASS" if failures == 0 else "FAIL"))
	quit(0 if failures == 0 else 1)
