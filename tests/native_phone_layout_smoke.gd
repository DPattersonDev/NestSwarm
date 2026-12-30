extends SceneTree
const View = preload("res://scripts/web_viewport.gd")
var failures := 0

func check(ok: bool, detail: String) -> void:
	if not ok:
		failures += 1
		push_error(detail)

func buttons_under(node: Node) -> Array[Button]:
	var result: Array[Button] = []
	if node is Button:
		result.append(node)
	for child in node.get_children():
		result.append_array(buttons_under(child))
	return result

func check_primary_buttons(scene: Node, safe: Rect2) -> void:
	for btn in buttons_under(scene):
		check(safe.grow(0.05).encloses(btn.get_global_rect()), "Safe primary bounds: " + btn.text)
		check(root.get_final_transform().basis_xform(btn.get_global_transform().basis_xform(btn.size)).y >= 44, "Primary 44pt equivalent: " + btn.text)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	check(View.is_native_phone(Vector2(2532, 1170), 3.0), "844x390 logical phone")
	check(View.is_native_phone(Vector2(1170, 2532), 3.0), "Transient portrait still classifies")
	check(View.is_native_phone(Vector2(2400, 1080), 2.75), "Android 393-point short edge")
	check(not View.is_native_phone(Vector2(2360, 1640), 2.0), "1180x820 logical tablet")
	check(not View.is_native_phone(Vector2(1920, 1200), 1.0), "Large unscaled display")
	check(not View.is_native_phone(Vector2.ZERO, 3.0), "Invalid dimensions")
	var physical := Rect2(100, 200, 2532, 1170)
	var viewport := Rect2(0, 0, 1644.72, 760)
	var safe := View.map_safe_rect(physical, Rect2(232, 200, 2268, 1107), viewport)
	check(is_equal_approx(safe.position.x, 1644.72 * 132 / 2532), "Screen-position offsets normalized into viewport")
	check(is_equal_approx(safe.size.y, 760.0 * 1107 / 1170), "Home indicator normalized")
	check(View.map_safe_rect(physical, Rect2(), viewport) == viewport, "Invalid safe rect retains viewport")
	var frame := View.safe_frame_transform(viewport, safe)
	check(safe.grow(0.01).has_point(frame * viewport.position), "Safe frame top-left")
	check(safe.grow(0.01).has_point(frame * viewport.end), "Safe frame bottom-right")
	check(is_equal_approx(frame.get_scale().x, frame.get_scale().y), "Uniform frame no image distortion")

	root.size = Vector2i(844, 390)
	change_scene_to_file("res://Scene/MainMenu.tscn")
	await scene_changed
	await process_frame
	var simulated := "--native-phone-test" in OS.get_cmdline_user_args()
	check(current_scene._mobile_web_home_or_play() == simulated, "Native desktop vs simulated phone home layout")
	var actual_safe := View.safe_viewport_rect(root.get_visible_rect())
	var scene_transform: Transform2D = current_scene.get_global_transform()
	check(actual_safe.grow(0.05).encloses(scene_transform * root.get_visible_rect()), "Real home transform inside safe frame")
	check(simulated == (current_scene.scale.x < 1.0), "Desktop unscaled; simulated phone letterbox")
	if simulated:
		check_primary_buttons(current_scene, actual_safe)
		change_scene_to_file("res://Scene/PlayMenu.tscn")
		await scene_changed
		await process_frame
		check_primary_buttons(current_scene, actual_safe)
		change_scene_to_file("res://Scene/AIChallenge.tscn")
		await scene_changed
		await process_frame
		check_primary_buttons(current_scene, actual_safe)
	change_scene_to_file("res://Scene/CharacterBrowser.tscn")
	await scene_changed
	await process_frame
	check(current_scene.mobile_browser == simulated, "Browser takes native phone layout only when appropriate")
	var portrait_rect: Rect2 = current_scene.portrait.get_global_rect()
	check(actual_safe.grow(0.05).encloses(portrait_rect), "Real portrait inside safe rectangle")
	for name in ["BackButton", "PreviousCharacter", "NextCharacter", "OverviewTab", "StoryTab"]:
		var btn = current_scene.find_child(name, true, false)
		check(btn != null and actual_safe.grow(0.05).encloses(btn.get_global_rect()), "Safe interactive bounds: " + name)
		if btn != null and simulated:
			check(root.get_final_transform().basis_xform(btn.get_global_transform().basis_xform(btn.size)).y >= 44, "Native phone 44pt equivalent: " + name)
	print("Native phone smoke failures=", failures, " modeled_phone=", simulated, " safe=", actual_safe)
	quit(1 if failures else 0)
