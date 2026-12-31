extends "res://tests/balance_benchmark.gd"

func run()->void:
	var pace:=.75 if OS.get_cmdline_user_args().has("75") else 1.
	var baseline:=OS.get_cmdline_user_args().has("baseline")
	var volley_trial:=OS.get_cmdline_user_args().has("volley")
	seed(420)
	var a:=team_from_names(["Nyxis","Aurex","Solvyr","Ignivar"])
	var b:=team_from_names(["Tharos","Scyrix","Mavros","Raxen"])
	var state=root.get_node("GameState")
	state.configure_standard_match()
	state.reset_match()
	state.wins_needed=1
	state.selected_team.assign(a)
	state.enemy_team.assign(b)
	state.player_placements=formation(a)
	state.enemy_placements=formation(b)
	if volley_trial:
		state.character_upgrades={"Nyxis":[root.get_node("UpgradeDatabase").specials.Nyxis.duplicate(true)]}
	var game=load("res://game.tscn").instantiate()
	game.combat_preview_pace_override=pace
	root.add_child(game)
	var rig_count:=0
	var expected_rig_count:=0
	var supported_rigs: Array[String] = ["Aurex","Brontis","Droven","Nyxis","Ignivar","Kharvos","Mavros","Melora","Nyzara","Solvyr","Syrra","Tharos","Veltrix","Veyra"]
	var rig_mismatch:=false
	for unit in get_nodes_in_group("Characters"):
		unit.debug_combat_logs=false
		var controller=unit.character_animation
		var expected:=str(unit.character_data.character_name) in supported_rigs
		if expected: expected_rig_count += 1
		if expected != is_instance_valid(controller.articulated_rig): rig_mismatch = true
		if is_instance_valid(controller.articulated_rig):
			rig_count+=1
			if baseline and unit.character_data.character_name=="Nyxis":
				controller.articulated_rig.free()
				controller.articulated_rig=null
				controller._update_frame_pose()
	if rig_mismatch or rig_count != expected_rig_count:
		push_error("Integrated roster rig availability mismatch")
		quit(1);return
	var frames:=0
	var seen_walk:=false
	var seen_release:=false
	
	var acid_count:=0
	var acid_cue:=0
	var volley_count:=0
	var volley_cue:=0
	
	
	while not game.combat_over and frames<4800:
		await process_frame
		frames+=1
		var snapshot:=[]
		for unit in get_nodes_in_group("Characters"):
			var ctrl=unit.character_animation
			if unit.character_data.character_name=="Nyxis":
				acid_count=unit.get_counter("acid_shot_activations")
				volley_count=acid_count/2 if unit.has_effect("corrosive_volley") else 0
				if not baseline and is_instance_valid(ctrl.articulated_rig):
					var rig=ctrl.articulated_rig
					seen_walk=seen_walk or (rig.visible and ctrl.current_pose==&"walk")
					seen_release=seen_release or (rig.visible and ctrl.current_pose==&"attack" and ctrl.rig_released)
					acid_cue=rig.acid_visual_count
					volley_cue=rig.volley_visual_count
			snapshot.append([unit.character_data.character_name,unit.current_health,unit.current_shield,unit.attack_count,unit.is_alive,str(unit.target.character_data.character_name) if is_instance_valid(unit.target) else "",snappedf(unit.position.x,.001),snappedf(unit.position.y,.001),snappedf(unit.velocity.x,.001),snappedf(unit.velocity.y,.001),unit.get_counter("acid_shot_activations"),unit.has_effect("corrosive_volley")])
		print("TRACE ",frames," ",JSON.stringify(snapshot))
	print("RESULT ",state.get_match_winner()," ",frames)
	print("VISUAL walk=",seen_walk," release=",seen_release," acid_count=",acid_count," acid_cue=",acid_cue," volley_count=",volley_count," volley_cue=",volley_cue)
	var finished:bool=game.combat_over
	game.stop_all_combat_processing()
	game.queue_free()
	await process_frame
	quit(0 if finished and (baseline or (seen_walk and seen_release and acid_cue==acid_count and volley_cue==volley_count)) and acid_count>0 and (not volley_trial or volley_count>0) else 1)
