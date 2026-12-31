extends "res://tests/balance_benchmark.gd"

func run() -> void:
	var pace:=0.75 if OS.get_cmdline_user_args().has("75") else 1.0
	var baseline:=OS.get_cmdline_user_args().has("baseline")
	var special_fixture:=OS.get_cmdline_user_args().has("special")
	seed(420)
	var a:=team_from_names(["Brontis","Scyrix","Virex","Raxen"])
	var b:=team_from_names(["Veltrix","Aurex","Solvyr","Ignivar"])
	var state=root.get_node("GameState")
	state.configure_standard_match()
	state.reset_match()
	state.wins_needed=1
	state.selected_team.assign(a)
	state.enemy_team.assign(b)
	if special_fixture:
		state.character_upgrades["Virex"] = [root.get_node("UpgradeDatabase").get_special("Virex").duplicate(true)]
	state.player_placements=formation(a)
	state.enemy_placements=formation(b)
	var game=load("res://game.tscn").instantiate()
	game.combat_preview_pace_override=pace
	root.add_child(game)
	var rig_count:=0
	var expected_rig_count:=0
	var supported_rigs: Array[String] = ["Aurex","Brontis","Droven","Ignivar","Kharvos","Mavros","Melora","Nyzara","Solvyr","Syrra","Tharos","Veltrix","Veyra","Virex"]
	var rig_mismatch:=false
	for unit in get_nodes_in_group("Characters"):
		unit.debug_combat_logs=false
		if special_fixture and unit.team_id==2:
			unit.receive_shield(40,20.0)
		var controller=unit.character_animation
		var expected:=str(unit.character_data.character_name) in supported_rigs
		if expected: expected_rig_count += 1
		if expected != is_instance_valid(controller.articulated_rig): rig_mismatch = true
		if is_instance_valid(controller.articulated_rig):
			rig_count+=1
			if baseline and unit.character_data.character_name=="Virex":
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
	var seen_release:=false
	var seen_heavy:=false
	while not game.combat_over and frames<4800:
		await process_frame
		frames+=1
		var snapshot:=[]
		for unit in get_nodes_in_group("Characters"):
			var ctrl=unit.character_animation
			if unit.character_data.character_name=="Virex" and not baseline and is_instance_valid(ctrl.articulated_rig):
				if ctrl.articulated_rig.visible and ctrl.current_pose==&"attack":seen_attack=true
				if ctrl.articulated_rig.visible and ctrl.current_pose==&"walk":seen_walk=true
				if ctrl.articulated_rig.visible and ctrl.rig_released and ctrl.articulated_rig.slash_strength > 0.0: seen_release=true
				if ctrl.articulated_rig.visible and ctrl.rig_released and ctrl.articulated_rig.actual_shatter and ctrl.articulated_rig.slash_strength > 1.0: seen_heavy=true
			snapshot.append([unit.character_data.character_name,unit.current_health,unit.current_shield,unit.attack_count,str(unit.target.character_data.character_name) if is_instance_valid(unit.target) else "",snappedf(unit.position.x,.001),snappedf(unit.position.y,.001),snappedf(unit.velocity.x,.001),snappedf(unit.velocity.y,.001)])
		if true:
			print("TRACE ",frames," ",JSON.stringify(snapshot))
	print("RESULT ",state.get_match_winner()," ",frames)
	print("VISUAL ",seen_attack," ",seen_walk," ",seen_release," heavy=",seen_heavy)
	var finished: bool=game.combat_over
	game.stop_all_combat_processing()
	game.queue_free()
	await process_frame
	quit(0 if finished and (baseline or (seen_attack and seen_walk and seen_release and (not special_fixture or seen_heavy))) else 1)
