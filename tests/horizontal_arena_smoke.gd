extends "res://tests/balance_benchmark.gd"
const Board = preload("res://scripts/board_layout.gd")
const View = preload("res://scripts/web_viewport.gd")
var failures := 0
func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func mouse_click(at: Vector2) -> void:
	for down in [true,false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.position = at
		event.global_position = at
		event.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
		root.push_input(event,true)

func touch_click(at: Vector2) -> void:
	for down in [true,false]:
		var event := InputEventScreenTouch.new()
		event.index = 0
		event.position = root.get_final_transform() * at
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()

func run() -> void:
	var native := OS.get_cmdline_user_args().has("--native-phone-test")
	root.size = Vector2i(844,390) if native else Vector2i(844,340)
	if OS.get_cmdline_user_args().has("--compact-phone"):
		root.size = Vector2i(667,320) if native else Vector2i(568,260)
	await process_frame
	var pace := 0.75 if OS.get_cmdline_user_args().has("75") else 1.0
	var horizontal := OS.get_cmdline_user_args().has("--horizontal-arena-review")
	seed(420)
	var a := team_from_names(["Tharos","Scyrix","Mavros","Raxen"])
	var b := team_from_names(["Veltrix","Aurex","Solvyr","Ignivar"])
	var state = root.get_node("GameState")
	state.configure_standard_match()
	state.reset_match()
	state.wins_needed = 1
	state.selected_team.assign(a)
	state.enemy_team.assign(b)
	state.player_placements = formation(a)
	state.enemy_placements = formation(b)
	var game = load("res://game.tscn").instantiate()
	game.combat_preview_pace_override = pace
	root.add_child(game)
	for unit in get_nodes_in_group("Characters"):
		unit.debug_combat_logs = false
	check(game.horizontal_arena == horizontal, "Review opt-in")
	var frame := 0
	var sizes_printed := false
	while not game.combat_over and frame < 4800:
		await process_frame
		frame += 1
		var snapshot := []
		for unit in get_nodes_in_group("Characters"):
			var target_name: String = unit.target.character_data.character_name if is_instance_valid(unit.target) else ""
			snapshot.append([unit.character_data.character_name,unit.current_health,unit.current_shield,unit.attack_count,target_name,snappedf(unit.position.x,.001),snappedf(unit.position.y,.001),snappedf(unit.velocity.x,.001),snappedf(unit.velocity.y,.001)])
			if horizontal and unit.is_alive:
				var up: Vector2 = unit.get_node("VisualPivot").get_global_transform_with_canvas().basis_xform(Vector2.UP).normalized()
				check(up.dot(Vector2.UP) > 0.95, "Unit visual not upright")
		if horizontal:
			for fx in game.get_children():
				if fx.get_script() == null or fx.get_script().resource_path != "res://scripts/combat_fx.gd" or fx.age <= 0:
					continue
				if fx.travel:
					var projected: Vector2 = root.canvas_transform.basis_xform(fx.destination-fx.from).normalized()
					var graphic: Vector2 = fx.get_global_transform_with_canvas().basis_xform(Vector2.RIGHT).normalized()
					check(projected.dot(graphic) > 0.99,"Travel FX follows projected destination")
				elif not fx.caption.is_empty():
					var up: Vector2 = fx.get_global_transform_with_canvas().basis_xform(Vector2.UP).normalized()
					check(up.dot(Vector2.UP) > 0.99,"Status caption remains upright")
		print("TRACE ",frame," ",JSON.stringify(snapshot))
		if frame == 12:
			var camera := root.canvas_transform
			var actual_size := root.get_final_transform().basis_xform(camera.basis_xform(Vector2(56,0))).length()
			print("FIGURE_56_WORLD_PX_PROJECTED ",actual_size)
			var first_unit = game.roster_rows[0].unit.get_ref()
			var anim = first_unit.get_node("CharacterAnimation")
			var atlas_path: String = anim._find_animation_atlas()
			if anim.frame_sprite != null and anim.visible_height_cache.has(atlas_path):
				var visible_height: float = anim.visible_height_cache[atlas_path]
				var extent: Vector2 = anim.frame_sprite.get_global_transform_with_canvas().basis_xform(Vector2(0,visible_height))
				print("LIVE_ATLAS_VISIBLE_HEIGHT_PX ",root.get_final_transform().basis_xform(extent).length())
			if horizontal:
				var safe := View.safe_viewport_rect(root.get_visible_rect())
				var first: Vector2 = camera * Board.center(Vector2i(1,7))
				var last: Vector2 = camera * Board.center(Vector2i(1,0))
				check(first.x < last.x,"Player on left")
				for c in Board.global_cells():
					var at: Vector2 = camera * Board.center(c)
					check((camera.affine_inverse() * at).distance_to(Board.center(c)) < 0.001, "Cell transform invertible")
					var poly := Board.polygon(c)
					var projected_bounds := Rect2(camera * poly[0], Vector2.ZERO)
					for point in poly:
						check(safe.has_point(camera * point),"All 32 hex polygons in safe area")
						projected_bounds = projected_bounds.expand(camera * point)
					for panel in game.horizontal_side_panels:
						check(not projected_bounds.intersects(panel.get_global_rect()), "Hex is clear of side roster")
					check(not projected_bounds.intersects(game.horizontal_score_panel.get_global_rect()), "Hex is clear of score")
				for panel in game.horizontal_side_panels:
					check(safe.encloses(panel.get_global_rect()), "Side roster panel fits")
				for entry in game.roster_rows:
					var btn: Button = entry.button
					check(safe.encloses(btn.get_global_rect()), "Roster button not clipped")
					check(root.get_final_transform().basis_xform(btn.size).y >= 44.0, "Roster button >=44 px")
				check(not game.hud.visible, "Normal board clear of inspection overlay")
				var entry = game.roster_rows[0]
				mouse_click(entry.button.get_global_rect().get_center())
				check(game.selected_battle_character == entry.unit.get_ref() and game.hud.visible,"Roster inspection opens")
		if horizontal and frame == 13:
			check(View.safe_viewport_rect(root.get_visible_rect()).encloses(game.horizontal_close.get_global_rect()), "Close action safe")
			check(root.get_final_transform().basis_xform(game.horizontal_close.size).y >= 44.0, "Close action >=44px")
			mouse_click(game.horizontal_close.get_global_rect().get_center())
			check(not game.hud.visible,"Inspection closes")
		if horizontal and frame == 14:
			var target = game.roster_rows[4].unit.get_ref()
			touch_click(root.canvas_transform * target.position)
			print("CLICK_SELECTED ",game.selected_battle_character.character_data.character_name if is_instance_valid(game.selected_battle_character) else "none", " target ",target.character_data.character_name)
			check(game.selected_battle_character == target and game.hud.visible, "Inverse battlefield click reaches exact unit")
		if horizontal and frame == 15:
			game.horizontal_close.pressed.emit()
			check(not game.hud.visible,"Board remains clear")
		if frame in [2,180,300] and DisplayServer.get_name() != "headless":
			for arg in OS.get_cmdline_user_args():
				if arg.begins_with("--capture-horizontal="):
					await RenderingServer.frame_post_draw
					root.get_texture().get_image().save_png(arg.trim_prefix("--capture-horizontal=") + "/arena-" + ("horizontal" if horizontal else "vertical") + "-" + str(pace) + "-" + str(frame) + ".png")
	print("RESULT ", state.get_match_winner()," ",frame)
	check(game.combat_over,"Live combat complete")
	if horizontal:
		check(game.hud.visible and game.results_panel.visible, "Actual match results overlay visible")
		check(View.safe_viewport_rect(root.get_visible_rect()).encloses(game.hud.get_global_rect()), "Match results overlay in safe bounds")
		await process_frame
		for control in game.results_panel.get_children():
			if control is Button:
				check(root.get_final_transform().basis_xform(control.size).y >= 44.0, "Result action >=44px")
				game.mobile_results_scroll.ensure_control_visible(control)
				await process_frame
				await process_frame
				check(game.mobile_results_scroll.get_global_rect().grow(1.0).encloses(control.get_global_rect()), "Result action scrolls into complete view")
	game.stop_all_combat_processing()
	game.queue_free()
	await process_frame
	check(root.canvas_transform.is_equal_approx(Transform2D.IDENTITY),"Canvas restored")
	print("HORIZONTAL_FAILURES ",failures)
	quit(1 if failures else 0)
