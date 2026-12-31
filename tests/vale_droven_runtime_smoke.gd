extends "res://tests/balance_benchmark.gd"

func run()->void:
	var pace:=.75 if OS.get_cmdline_user_args().has("75") else 1.
	var baseline:=OS.get_cmdline_user_args().has("baseline")
	var territory_trial:=OS.get_cmdline_user_args().has("territory")
	seed(420)
	var a:=team_from_names(["Droven","Tharos","Veltrix","Mavros"])
	var b:=team_from_names(["Scyrix","Raxen","Solvyr","Ignivar"])
	var state=root.get_node("GameState")
	state.configure_standard_match()
	state.reset_match()
	state.wins_needed=1
	state.selected_team.assign(a)
	state.enemy_team.assign(b)
	state.player_placements=formation(a)
	state.enemy_placements=formation(b)
	if territory_trial:
		state.character_upgrades={"Droven":[root.get_node("UpgradeDatabase").specials.Droven.duplicate(true)]}
	var game=load("res://game.tscn").instantiate()
	game.combat_preview_pace_override=pace
	root.add_child(game)
	var rig_count:=0
	var expected_rig_count:=0
	var supported_rigs: Array[String] = ["Aurex","Brontis","Droven","Ignivar","Kharvos","Mavros","Melora","Nyzara","Solvyr","Syrra","Tharos","Veltrix","Veyra"]
	var rig_mismatch:=false
	for unit in get_nodes_in_group("Characters"):
		unit.debug_combat_logs=false
		var controller=unit.character_animation
		var expected:=str(unit.character_data.character_name) in supported_rigs
		if expected: expected_rig_count += 1
		if expected != is_instance_valid(controller.articulated_rig): rig_mismatch = true
		if is_instance_valid(controller.articulated_rig):
			rig_count+=1
			if baseline and unit.character_data.character_name=="Droven":
				controller.articulated_rig.free()
				controller.articulated_rig=null
				controller._update_frame_pose()
	if rig_mismatch or rig_count != expected_rig_count:
		push_error("Integrated roster rig availability mismatch")
		quit(1);return
	var frames:=0
	var seen_walk:=false
	var seen_left:=false
	var seen_right:=false
	var seen_guard:=false
	var seen_guard_cue:=false
	var seen_territory:=false
	var seen_territory_cue:=false
	var last_guard_deadline:=0.0
	var guard_activations:=0
	while not game.combat_over and frames<4800:
		await process_frame
		frames+=1
		var snapshot:=[]
		for unit in get_nodes_in_group("Characters"):
			var ctrl=unit.character_animation
			if unit.character_data.character_name=="Droven":
				var guard_deadline:=float(unit.cooldowns.get("territorial_guard",0.0))
				if guard_deadline>0.0 and guard_deadline!=last_guard_deadline:
					guard_activations+=1
				last_guard_deadline=guard_deadline
				seen_guard=seen_guard or guard_activations>0
				seen_territory=seen_territory or unit.flag_used("dominant_territory_used")
				if not baseline and is_instance_valid(ctrl.articulated_rig):
					var rig=ctrl.articulated_rig
					seen_walk=seen_walk or (rig.visible and ctrl.current_pose==&"walk")
					if rig.visible and ctrl.current_pose==&"attack" and ctrl.rig_released:
						seen_left=seen_left or rig.last_leading_left
						seen_right=seen_right or not rig.last_leading_left
					seen_guard_cue=seen_guard_cue or rig.guard_visual_active
					seen_territory_cue=seen_territory_cue or rig.territory_visual_active
			snapshot.append([unit.character_data.character_name,unit.current_health,unit.current_shield,unit.attack_count,unit.is_alive,str(unit.target.character_data.character_name) if is_instance_valid(unit.target) else "",snappedf(unit.position.x,.001),snappedf(unit.position.y,.001),snappedf(unit.velocity.x,.001),snappedf(unit.velocity.y,.001),guard_activations if unit.character_data.character_name=="Droven" else 0,unit.flag_used("dominant_territory_used")])
		print("TRACE ",frames," ",JSON.stringify(snapshot))
	print("RESULT ",state.get_match_winner()," ",frames)
	print("VISUAL walk=",seen_walk," left=",seen_left," right=",seen_right," guard=",seen_guard," guard_starts=",guard_activations," guard_cue=",seen_guard_cue," territory=",seen_territory," territory_cue=",seen_territory_cue)
	var finished:bool=game.combat_over
	game.stop_all_combat_processing()
	game.queue_free()
	await process_frame
	quit(0 if finished and (baseline or (seen_walk and seen_left and seen_right and (not seen_guard or seen_guard_cue))) and (not territory_trial or (seen_territory and (baseline or seen_territory_cue))) else 1)
