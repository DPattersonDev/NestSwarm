extends "res://tests/balance_benchmark.gd"
func run() -> void:
	var pace:=0.75 if OS.get_cmdline_user_args().has("75") else 1.0
	var native:=OS.get_cmdline_user_args().has("--veyra-native-skeleton")
	seed(420)
	var a:=team_from_names(["Veyra","Scyrix","Mavros","Raxen"])
	var b:=team_from_names(["Veltrix","Aurex","Solvyr","Ignivar"])
	var state=root.get_node("GameState")
	state.configure_standard_match()
	state.reset_match()
	state.wins_needed=1
	state.selected_team.assign(a)
	state.enemy_team.assign(b)
	state.player_placements=formation(a)
	state.enemy_placements=formation(b)
	var game=load("res://game.tscn").instantiate()
	game.combat_preview_pace_override=pace
	root.add_child(game)
	var veyra:Node
	for unit in get_nodes_in_group("Characters"):
		unit.debug_combat_logs=false
		if unit.character_data.character_name=="Veyra":veyra=unit
	if not is_instance_valid(veyra):quit(1);return
	var ctrl=veyra.character_animation
	var active_native:bool=ctrl.articulated_rig.has_node("Skeleton2D")
	if active_native!=native:push_error("Wrong Veyra driver");quit(1);return
	var frames:=0
	var seen_attack:=false
	var seen_walk:=false
	var seen_release:=false
	var seen_hit:=false
	var seen_block:=false
	var hit_animated:=false
	var block_animated:=false
	var height:=0.
	while not game.combat_over and frames<4800:
		await process_frame
		frames+=1
		if is_instance_valid(veyra) and is_instance_valid(ctrl.articulated_rig):
			var rig=ctrl.articulated_rig
			if rig.visible and ctrl.current_pose==&"attack":
				seen_attack=true
				seen_release=seen_release or ctrl.rig_released
				height=float(rig.DATA.height)*absf(rig.global_scale.y)
			if rig.visible and ctrl.current_pose==&"walk":seen_walk=true
			if ctrl.current_pose==&"hit":
				seen_hit=true
				hit_animated=hit_animated or (active_native and rig.visible and absf(rig.joints.body.rotation)>.02)
			if ctrl.active_brace>.025 and ctrl.active_brace<.25 and ctrl.current_pose in [&"idle",&"walk"]:
				seen_block=true
				block_animated=block_animated or (active_native and rig.visible and rig.joints.shield.rotation<-.06)
		var snapshot:=[]
		for unit in get_nodes_in_group("Characters"):
			var target_name:String=unit.target.character_data.character_name if is_instance_valid(unit.target) else ""
			snapshot.append([unit.character_data.character_name,unit.current_health,unit.current_shield,unit.attack_count,snappedf(unit.position.x,.001),snappedf(unit.position.y,.001),target_name])
		print("TRACE ",frames," ",JSON.stringify(snapshot))
	print("RESULT ",state.get_match_winner()," ",frames)
	print("NATIVE_RUNTIME native=",active_native," attack=",seen_attack," walk=",seen_walk," release=",seen_release," hit=",seen_hit," hit_motion=",hit_animated," block=",seen_block," block_motion=",block_animated," height=",height)
	var finished:bool=game.combat_over
	game.stop_all_combat_processing()
	game.queue_free()
	await process_frame
	quit(0 if finished and seen_attack and seen_walk and seen_release and absf(height-56.)<.01 and (not native or ((not seen_hit or hit_animated) and (not seen_block or block_animated))) else 1)
