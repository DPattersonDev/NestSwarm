extends SceneTree
var state: Node
var ai: Node
var db: Node
var failures := 0
func _initialize() -> void:
	call_deferred("run")
func check(ok: bool, msg: String) -> bool:
	if not ok:
		failures += 1
		push_error(msg)
	return ok
func names(team: Array) -> Array:
	return team.map(func(c): return c.character_name)
func find_button(node: Node, caption: String) -> Button:
	if node is Button and node.text == caption:
		return node
	for child in node.get_children():
		var found := find_button(child, caption)
		if found != null: return found
	return null
func reach(path: String, limit: int = 300) -> bool:
	for i in range(limit):
		await process_frame
		if current_scene != null and current_scene.scene_file_path == path:
			await process_frame
			return true
	return check(false,"not reached "+path)
func click(caption: String, path: String) -> bool:
	var button := find_button(current_scene,caption)
	if not check(button != null and not button.disabled,"button "+caption): return false
	button.pressed.emit()
	return await reach(path)
func run() -> void:
	root.size = Vector2i(1152,760)
	await process_frame
	state = root.get_node("GameState")
	ai = root.get_node("AIOpponent")
	db = root.get_node("UpgradeDatabase")
	change_scene_to_file("res://Scene/MainMenu.tscn")
	if not await reach("res://Scene/MainMenu.tscn"): quit(1);return
	if not await click("PLAY","res://Scene/PlayMenu.tscn"): quit(1);return
	if not await click("VS AI","res://Scene/AIChallenge.tscn"): quit(1);return
	seed(301226)
	if not await click("EXTREME\nBuilds a counter-team and makes deliberate decisions.","res://Scene/CharacterSelect.tscn"): quit(1);return
	var draft = current_scene
	var offer: Array = draft.offered_characters.duplicate()
	print("QA seed=301226 offers=",names(offer))
	check(offer.size()==8,"eight draft characters")
	var picked: Array = []
	for role in ["Vanguard","Marksman","Support","Fighter","Assassin"]:
		for card in offer:
			if picked.size()<4 and card.class_role==role and card not in picked:
				picked.append(card)
				break
	for card in offer:
		if picked.size()<4 and card not in picked: picked.append(card)
	for card in picked:
		draft.character_buttons[offer.find(card)].pressed.emit()
	print("QA draft roster=",names(draft.selected_characters)," roles=",picked.map(func(c):return c.class_role))
	draft.start_button.pressed.emit()
	if not await reach("res://Scene/Placement.tscn"): quit(1);return
	var replaced := false
	var defensive := "--defensive" in OS.get_cmdline_user_args()
	for round_no in range(1,8):
		var p = current_scene
		var front := 0
		var rear := 0
		for member in state.selected_team:
			var pos := Vector2i(1,0)
			if member.class_role in ["Vanguard","Fighter","Assassin"]:
				pos = Vector2i([1,2,0,3][front],3 if member.class_role=="Vanguard" else 2)
				front += 1
			else:
				pos = Vector2i([1,2,0,3][rear],0)
				rear += 1
			if defensive:
				match member.character_name:
					"Mordrax":pos=Vector2i(1,0)
					"Ignivar":pos=Vector2i(1,1)
					"Melora":pos=Vector2i(2,1)
					"Kaelor","Vorren":pos=Vector2i(2,3)
			p.character_buttons[member.character_name].pressed.emit()
			p.grid_buttons[pos].pressed.emit()
		check(p.occupied_cells.size()==4,"valid full formation")
		print("QA round=",round_no," player=",names(state.selected_team)," formation=",state.player_placements)
		p.start_round_button.pressed.emit()
		if not await reach("res://game.tscn"): quit(1);return
		if round_no == 1:
			print("QA AI draft detail=",ai.get_last_extreme_draft_details())
			check(ai.get_last_extreme_draft_details().get("offer",[]).size()==8,"AI eight offers")
		print("QA AI team=",names(state.enemy_team)," formation=",state.enemy_placements)
		for unit in get_nodes_in_group("Characters"):
			unit.debug_combat_logs=false
		var frames := 0
		while current_scene.scene_file_path == "res://game.tscn" and not current_scene.combat_over and frames<7200:
			await process_frame
			frames+=1
		if not check(frames<7200,"round finishes naturally"):quit(1);return
		print("QA survivors=",get_nodes_in_group("Characters").filter(func(c):return c.is_alive).map(func(c):return [c.character_data.character_name,c.team_id,c.current_health,c.attack_count]))
		print("QA actual round winner=",state.last_round_winner," score=",state.player_round_wins,":",state.enemy_round_wins," frames=",frames)
		if state.is_match_over():break
		if not await reach("res://Scene/ReplacementSelect.tscn",400):quit(1);return
		var rep = current_scene
		if state.last_round_winner==2 and not replaced:
			var idx := 0
			for i in range(state.selected_team.size()):
				if state.selected_team[i].class_role in ["Fighter","Assassin"]:idx=i;break
			var old: String=state.selected_team[idx].character_name
			rep._on_altar_character_dropped(idx)
			rep.confirm_button.pressed.emit()
			var recruits: Array=rep.replacement_choices
			check(recruits.size()==4,"four recruit choices")
			var ri:=0
			for i in range(recruits.size()):
				if recruits[i].class_role=="Vanguard":ri=i;break
			print("QA recruit offer=",names(recruits)," retired=",old," picked=",recruits[ri].character_name)
			rep._on_avatar_selected(ri)
			rep.confirm_button.pressed.emit()
			replaced=true
		else:
			rep.skip_button.pressed.emit()
		if not await reach("res://Scene/UpgradeSelect.tscn"):quit(1);return
		print("QA AI decision=",ai.get_last_replacement_details())
		print("QA AI cards=",ai.get_last_upgrade_offer_details())
		var picks:=0
		while current_scene.scene_file_path=="res://Scene/UpgradeSelect.tscn" and picks<20:
			var u=current_scene
			if u.upgrade_phase_finished:
				await process_frame
				continue
			var member=state.selected_team[u.current_character_index]
			var choices: Array=u.current_choices
			if not check(not choices.is_empty() and choices.size()<=3,"valid upgrades"):quit(1);return
			var ix:=0
			for i in range(choices.size()):
				if choices[i].type=="Special":ix=i;break
			if choices[ix].type!="Special" and member.class_role=="Vanguard":
				for i in range(choices.size()):
					if "Health" in str(choices[i].description) or "Armor" in str(choices[i].description):ix=i;break
			print("QA upgrade ",member.character_name," ",choices.map(func(c): return c.id)," pick=",choices[ix].id)
			u.upgrade_buttons[ix].pressed.emit()
			picks+=1
			await process_frame
		if not await reach("res://Scene/Placement.tscn"):quit(1);return
	check(state.is_match_over() and maxi(state.player_round_wins,state.enemy_round_wins)==4,"terminal legal score")
	print("QA FINAL score=",state.player_round_wins,":",state.enemy_round_wins," player=",names(state.selected_team)," AI=",names(state.enemy_team)," progress=",root.get_node("PlayerProfile").progress()," failures=",failures)
	quit(0 if failures==0 else 1)
