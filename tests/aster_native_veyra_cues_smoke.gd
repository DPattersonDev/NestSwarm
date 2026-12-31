extends "res://tests/balance_benchmark.gd"
func run()->void:
	seed(420)
	var a:=team_from_names(["Veyra","Scyrix","Mavros","Raxen"])
	var b:=team_from_names(["Veltrix","Aurex","Solvyr","Ignivar"])
	var state=root.get_node("GameState")
	state.configure_standard_match()
	state.reset_match()
	state.selected_team.assign(a)
	state.enemy_team.assign(b)
	state.player_placements=formation(a)
	state.enemy_placements=formation(b)
	var game=load("res://game.tscn").instantiate()
	root.add_child(game)
	var veyra:Node
	for unit in get_nodes_in_group("Characters"):
		unit.set_physics_process(false)
		unit.debug_combat_logs=false
		if unit.character_data.character_name=="Veyra":veyra=unit
	var ctrl=veyra.character_animation
	var native:bool=ctrl.articulated_rig.has_node("Skeleton2D")
	var hp_before:int=veyra.current_health
	veyra.receive_shield(30,3.)
	veyra.take_damage(8)
	var shield_after:int=veyra.current_shield
	var hp_after_block:int=veyra.current_health
	var block_motion:=0.
	for i in range(13):
		await process_frame
		if native: block_motion=maxf(block_motion,absf(ctrl.articulated_rig.joints.shield.rotation))
	veyra.take_damage(45)
	var hp_after_hit:int=veyra.current_health
	var hit_motion:=0.
	for i in range(13):
		await process_frame
		if native and ctrl.current_pose==&"hit":hit_motion=maxf(hit_motion,absf(ctrl.articulated_rig.joints.body.rotation))
	print("CUE_RESULT hp_before=",hp_before," block_hp=",hp_after_block," shield_after=",shield_after," hit_hp=",hp_after_hit," final_shield=",veyra.current_shield)
	print("CUE_MOTION native=",native," shield_angle=",block_motion," body_hit_angle=",hit_motion)
	var ok:=hp_before==hp_after_block and shield_after>0 and hp_after_hit<hp_before and (not native or (block_motion>.15 and hit_motion>.02))
	game.stop_all_combat_processing()
	game.queue_free()
	await process_frame
	quit(0 if ok else 1)
