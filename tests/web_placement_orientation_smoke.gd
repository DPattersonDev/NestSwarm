extends SceneTree
# Deterministic timer regression. The browser's MediaQueryList.matches value is
# modeled with an object here; real WebKit/iPhone rotation is a separate test.
class MediaQueryStub extends RefCounted:
	var matches := false

var failures := 0
func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	root.size = Vector2i(844, 340)
	var state = root.get_node("GameState")
	state.configure_ai_challenge("medium")
	state.reset_match()
	for member in ["Veyra", "Aurex", "Mavros", "Veltrix"]:
		state.selected_team.append(load("res://Data/%s.tres" % member))
	change_scene_to_file("res://Scene/Placement.tscn")
	await scene_changed
	var placement = current_scene
	placement.set_process(false)
	placement.place_character(state.selected_team[0], Vector2i(0, 3))
	placement.selected_character = state.selected_team[1]
	var before: Dictionary = state.player_placements.duplicate()
	var selected = placement.selected_character
	var gate := MediaQueryStub.new()
	# The old build has no gate; test it too, rather than letting missing
	# property access cause a script error.
	var has_gate := false
	for prop in placement.get_property_list():
		if prop.name == "_web_portrait_gate":
			has_gate = true
	if has_gate:
		placement.set("_web_portrait_gate", gate)
	placement.placement_time_left = 12.0
	placement._process(1.0)
	check(is_equal_approx(placement.placement_time_left, 11.0), "Landscape should count")
	gate.matches = true
	placement._process(5.0)
	check(is_equal_approx(placement.placement_time_left, 11.0), "Portrait must freeze active countdown")
	check(state.player_placements == before and placement.selected_character == selected, "Orientation must retain selection and formation")
	gate.matches = false
	placement.placement_time_left = 11.0
	placement._process(0.5)
	check(is_equal_approx(placement.placement_time_left, 10.5), "Landscape should resume remaining countdown")
	placement.placement_time_left = 10.5
	placement.placement_timer_active = false
	gate.matches = true
	placement._process(5.0)
	gate.matches = false
	placement._process(1.0)
	check(not placement.placement_timer_active and is_equal_approx(placement.placement_time_left, 10.5), "Manual pause must survive rotation")
	# Do not start a match while the portrait gate obscures the controls.
	placement.placement_timer_active = true
	placement.placement_time_left = 0.1
	gate.matches = true
	placement._process(1.0)
	check(not placement.round_starting and is_equal_approx(placement.placement_time_left, 0.1), "Portrait near expiry cannot start combat")
	if not placement.round_starting:
		gate.matches = false
		placement._process(0.05)
		check(is_equal_approx(placement.placement_time_left, 0.05), "Resume near expiry")
		placement.set("_web_portrait_gate", null)
		placement.placement_time_left = 5.0
		placement._process(1.0)
		check(is_equal_approx(placement.placement_time_left, 4.0), "Native without gate should count normally")
	print("WEB PLACEMENT ORIENTATION failures=", failures, " gate_present=", has_gate, " mobile_ui=", placement.mobile_placement)
	quit(1 if failures else 0)
