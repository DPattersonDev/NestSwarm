extends SceneTree
const Motion = preload("res://scripts/combat_motion.gd")
const FX = preload("res://scripts/combat_fx.gd")
var failures := 0
var stage: Node2D
var packed: PackedScene

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func unit(name: String, team: int = 1, location: Vector2 = Vector2.ZERO) -> CharacterBody2D:
	var u = packed.instantiate()
	u.character_data = load("res://Data/" + name + ".tres")
	u.team_id = team
	u.debug_combat_logs = false
	u.position = location
	stage.add_child(u)
	u.set_physics_process(false)
	return u

func cue_count(kind: String, who = null) -> int:
	var result := 0
	for child in stage.get_children():
		if child.get_script() == FX and child.kind == kind:
			if who == null or (child.target_unit != null and child.target_unit.get_ref() == who):
				result += 1
	return result

func run() -> void:
	await process_frame
	var state = root.get_node("GameState")
	state.reset_match()
	packed = load("res://character/Character.tscn")
	stage = Node2D.new()
	root.add_child(stage)
	var signatures := {}
	check(Motion.CHOREOGRAPHY.size() == 30, "All 30 named attack choreographies must exist")
	for name in Motion.CHOREOGRAPHY:
		var u := unit(name,1,Vector2(400,300))
		await process_frame
		var prep: Vector4 = Motion.attack_pose(name,0.04)
		var release: Vector4 = Motion.attack_pose(name,0.07)
		var follow: Vector4 = Motion.attack_pose(name,0.14)
		signatures[str([prep,release,follow])] = true
		check(prep != release and release != follow, name + ": named attack must have moving stages")
		check(Motion.attack_pose(name,0.0).is_equal_approx(Motion.REST_POSE), name + ": rest start missing")
		check(Motion.attack_pose(name,0.22).is_equal_approx(Motion.REST_POSE), name + ": no recovery")
		var before := [u.position,u.current_health,u.attack_timer,u.get_current_attack_cooldown(),u.get_attack_range_hexes(),u.damage]
		var anim = u.character_animation
		anim.attack()
		for pose_time in [0.04,0.07,0.14]:
			anim.pose_time = pose_time
			anim._update_frame_pose()
			anim._update_body_motion(0.0)
			var actual: Vector4 = Motion.attack_pose(name,pose_time)
			check(anim.frame_sprite.position.is_equal_approx(Vector2(actual.x,actual.y)),name + ": local sprite did not use its authored key pose")
			check(is_equal_approx(anim.frame_sprite.rotation,actual.z),name + ": rotation is not wired")
		check(before == [u.position,u.current_health,u.attack_timer,u.get_current_attack_cooldown(),u.get_attack_range_hexes(),u.damage], name + ": choreography changed gameplay state")
		anim.play_pose(&"idle",true)
		check(anim.frame_sprite.position.is_zero_approx() and is_zero_approx(anim.frame_sprite.rotation) and anim.frame_sprite.scale.is_equal_approx(anim.atlas_scale), name + ": pose not reset")
		u.queue_free()
		await process_frame
	check(signatures.size() == 30, "Need 30 distinct attack paths, not just color differences")
	# Real team data grants actual Vanguard spawn synergy; passive health brace
	# must not create shield health or repeat on subsequent process frames.
	state.selected_team.clear()
	for n in ["Veyra","Brontis","Karnyx","Mordrax"]:
		state.selected_team.append(load("res://Data/"+n+".tres"))
	var veyra := unit("Veyra",1,Vector2(200,300))
	await process_frame
	check(veyra.max_health == veyra.character_data.max_health+veyra.VANGUARD_FULL_HEALTH_BONUS,"Vanguard passive stats changed")
	check(cue_count("formation_brace",veyra)==1 and veyra.current_shield==0,"Spawn brace missing or fabricated shield")
	veyra.current_health = int(veyra.max_health*0.39)
	veyra.check_health_threshold_effects(null)
	var shield: int = veyra.current_shield
	check(shield == veyra.VANGUARD_FORTRESS_SHIELD and cue_count("fortress_ward",veyra)==1, "Fortress did not show actual shield grant")
	veyra.check_health_threshold_effects(null)
	check(veyra.current_shield==shield and cue_count("fortress_ward",veyra)==1,"Fortress ward retriggered")
	# Four Caraphex produces actual Last Shell threshold, not constant shield.
	var brontis := unit("Brontis",2,Vector2(300,300))
	await process_frame
	brontis.faction_synergy_tier = 4
	brontis.current_shield = 0
	brontis.current_health = int(brontis.max_health*0.29)
	brontis.check_health_threshold_effects(null)
	check(brontis.current_shield>0 and cue_count("last_shell",brontis)==1,"Last Shell must appear on actual threshold")
	# Protected Lepidra hits have the veil cue exactly twice.
	var vorren := unit("Vorren",2,Vector2(450,300))
	await process_frame
	vorren.faction_synergy_tier=2
	vorren.current_shield=0
	vorren.take_damage(20,veyra)
	vorren.take_damage(20,veyra)
	vorren.take_damage(20,veyra)
	check(cue_count("lunar_veil",vorren)==2,"Veil should only emit for real protected hits")
	# Real momentum timer: one increase, no pulse once capped.
	var fighter := unit("Scyrix",1,Vector2(550,300))
	await process_frame
	fighter.class_synergy_active=true
	fighter.class_synergy_tier=4
	fighter.fighter_momentum_timer=0.0
	fighter.update_synergy_timers(0.01)
	check(fighter.fighter_momentum_bonus==fighter.FIGHTER_FULL_MOMENTUM_PER_STACK and cue_count("momentum",fighter)==1,"Momentum cue must follow new stack")
	fighter.fighter_momentum_bonus=fighter.FIGHTER_FULL_MOMENTUM_MAX
	fighter.update_synergy_timers(5.0)
	check(cue_count("momentum",fighter)==1,"Momentum cue spammed after cap")
	var marksman := unit("Veltrix",1,Vector2(650,300))
	await process_frame
	marksman.class_synergy_active=true
	marksman.class_synergy_tier=4
	for i in range(6):
		marksman.gain_steady_aim_stack()
	check(marksman.steady_aim_stacks==4 and cue_count("aim_stack",marksman)==4,"Steady Aim cue spammed or no actual stack")
	# Hive healing only emits after real effective restored HP.
	var melora := unit("Melora",1,Vector2(750,300))
	await process_frame
	melora.faction_synergy_tier=4
	melora.hive_mind_heal_timer=0.0
	melora.update_synergy_timers(0.01)
	check(cue_count("hive_heal",melora)==0,"Full health Hive Mind must not fake heal")
	melora.current_health-=10
	melora.hive_mind_heal_timer=0.0
	var wounded_hp: int=melora.current_health
	melora.update_synergy_timers(0.01)
	check(melora.current_health>wounded_hp and cue_count("hive_heal",melora)==1,"Hive Mind healing cue missing")
	melora.class_synergy_tier=4
	melora.support_full_shield_timer=0.0
	var before_presence: int=cue_count("presence_ward")
	melora.update_synergy_timers(0.01)
	check(cue_count("presence_ward")==before_presence+1,"Presence did not mark actual shield recipient")
	stage.queue_free()
	await process_frame
	print("Synergy and 30 attack choreography smoke: ",failures," failures")
	quit(0 if failures==0 else 1)
