extends SceneTree
# QA only: uses the *real* game scene without altering gameplay or stats.
# Run in a graphical Godot process with --script this file -- "faction" or "classes".
func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	await process_frame
	root.size = Vector2i(1152,760)
	root.position = Vector2i.ZERO
	var state = root.get_node("GameState")
	state.configure_ai_challenge("easy")
	state.reset_match()
	seed(129)
	var mode: String = "faction"
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if not args.is_empty():
		mode = args[0]
	var friends: Array[String] = ["Veyra","Tharos","Aurex","Melora"]
	var rivals: Array[String] = ["Brontis","Kharvos","Ignivar","Virex"]
	if mode == "classes":
		friends = ["Tharos","Scyrix","Mavros","Raxen"]
		rivals = ["Veltrix","Aurex","Solvyr","Ignivar"]
	elif mode == "guards":
		friends = ["Veyra","Droven","Karnyx","Mordrax"]
		rivals = ["Lunara","Melora","Thesira","Aurelia"]
	for i in range(4):
		var f = friends[i]
		var r = rivals[i]
		state.selected_team.append(load("res://Data/%s.tres" % f))
		state.enemy_team.append(load("res://Data/%s.tres" % r))
		# Real valid setup cells, front melee and rear ranged wherever possible.
		state.player_placements[f] = Vector2i(i, 3 if state.selected_team[i].class_role not in ["Support","Marksman"] else 2)
		state.enemy_placements[r] = Vector2i(i, 3 if state.enemy_team[i].class_role not in ["Support","Marksman"] else 2)
	var battle = load("res://game.tscn").instantiate()
	root.add_child(battle)
	await process_frame
	print("CAPTURE_READY ", mode)
	await create_timer(22.0).timeout
	print("CAPTURE_DONE ", mode)
	quit()
