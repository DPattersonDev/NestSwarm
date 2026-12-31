extends "res://tests/balance_benchmark.gd"

func run() -> void:
	var pace:=0.75 if OS.get_cmdline_user_args().has("75") else 1.0
	var baseline:=OS.get_cmdline_user_args().has("baseline")
	seed(420)
	var apex_trial:=OS.get_cmdline_user_args().has("apex")
	var walk_trial:=OS.get_cmdline_user_args().has("walk")
	var a:=team_from_names(["Tharos","Syrra" if walk_trial else "Scyrix","Mavros","Raxen"])
	var b:=team_from_names(["Veltrix","Aurex" if walk_trial else "Syrra","Solvyr","Ignivar"])
	if apex_trial:
		a=team_from_names(["Syrra","Mavros","Veltrix","Mordrax"])
		b=team_from_names(["Lunara","Tarsik","Solvyr","Aurex"])
	var state=root.get_node("GameState")
	state.configure_standard_match()
	state.reset_match()
	state.wins_needed=1
	state.selected_team.assign(a)
	state.enemy_team.assign(b)
	state.player_placements=formation(a)
	state.enemy_placements=formation(b)
	if apex_trial:
		var upgrade:Dictionary=root.get_node("UpgradeDatabase").specials["Syrra"].duplicate(true)
		state.character_upgrades={"Syrra":[upgrade]}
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
			if baseline and unit.character_data.character_name=="Syrra":
				controller.articulated_rig.free()
				controller.articulated_rig=null
				controller._update_frame_pose()
	if rig_mismatch or rig_count != expected_rig_count:
		push_error("Integrated roster rig availability mismatch")
		quit(1)
		return
	var frames:=0
	var seen_attack:=false
	var seen_walk:=false
	var seen_rush:=false
	var seen_release:=false
	var seen_rush_flag:=false
	var seen_apex_flag:=false
	var seen_apex_cue:=false
	while not game.combat_over and frames<4800:
		await process_frame
		frames+=1
		var snapshot:=[]
		for unit in get_nodes_in_group("Characters"):
			var ctrl=unit.character_animation
			if unit.character_data.character_name=="Syrra":
				seen_apex_flag=seen_apex_flag or unit.flag_used("apex_pounce_used")
				seen_rush_flag=seen_rush_flag or unit.flag_used("ambush_leap_pending_hit")
			if unit.character_data.character_name=="Syrra" and not baseline and is_instance_valid(ctrl.articulated_rig):
				seen_rush=seen_rush or ctrl.articulated_rig.rush_visual_active
				seen_release=seen_release or (ctrl.articulated_rig.visible and ctrl.current_pose==&"attack" and ctrl.rig_released)
				seen_apex_cue=seen_apex_cue or ctrl.articulated_rig.pounce_visual_active
				if ctrl.articulated_rig.visible and ctrl.current_pose==&"attack":seen_attack=true
				if ctrl.articulated_rig.visible and ctrl.current_pose==&"walk":seen_walk=true
			snapshot.append([unit.character_data.character_name,unit.current_health,unit.current_shield,unit.attack_count,unit.is_alive,str(unit.target.character_data.character_name) if is_instance_valid(unit.target) else "",snappedf(unit.position.x,.001),snappedf(unit.position.y,.001),snappedf(unit.velocity.x,.001),snappedf(unit.velocity.y,.001),unit.flag_used("ambush_leap_pending_hit"),unit.flag_used("apex_pounce_used")])
		if true:
			print("TRACE ",frames," ",JSON.stringify(snapshot))
	print("RESULT ",state.get_match_winner()," ",frames)
	print("VISUAL ",seen_attack," ",seen_walk," release=",seen_release," rush_flag=",seen_rush_flag," rush_cue=",seen_rush," apex_flag=",seen_apex_flag," apex_cue=",seen_apex_cue)
	var finished: bool=game.combat_over
	game.stop_all_combat_processing()
	game.queue_free()
	await process_frame
	quit(0 if finished and (baseline or ((seen_walk and (not seen_rush_flag or seen_rush)) if walk_trial else (seen_attack and seen_release))) and (not apex_trial or (seen_apex_flag and (baseline or seen_apex_cue))) else 1)
