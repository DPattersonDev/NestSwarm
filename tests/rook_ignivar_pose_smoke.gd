extends SceneTree
class SourceStub extends Node2D:
	var attack_count := 10
	var equipped := true
	func has_effect(id: String) -> bool:
		return equipped and id == "siege_cannon"
func _initialize():
	call_deferred("run")
func run():
	var source := SourceStub.new()
	var pivot := Node2D.new()
	root.add_child(source)
	source.add_child(pivot)
	var rig = load("res://Art/Rigs/Ignivar/rig.gd").new()
	pivot.add_child(rig)
	await process_frame
	var max_error := 0.0
	var clamps := 0
	for i in range(221):
		rig.pose(i*.001,0.0,true)
		for e in rig.foot_errors: max_error=maxf(max_error,e)
		clamps += rig.reach_clamps
	rig.pose(.069,0.0,true)
	var no_early_recoil: bool = rig.recoil_strength == 0.0
	rig.pose(.07,0.0,true)
	var empowered: bool = is_equal_approx(rig.recoil_strength,1.3)
	source.attack_count = 9
	rig.pose(.07,0.0,true)
	var ordinary: bool = is_equal_approx(rig.recoil_strength,1.0)
	source.attack_count = 10
	source.equipped = false
	rig.pose(.07,0.0,true)
	var disabled: bool = is_equal_approx(rig.recoil_strength,1.0)
	print("IGNIVAR_ATTACK max_error ",max_error," clamps ",clamps," timing ",no_early_recoil," special ",empowered, " ordinary ",ordinary," disabled ",disabled)
	var walk_error := 0.0
	var walk_clamps := 0
	for speed in [35.0,60.0,70.0]:
		for w in [.25,.5,1.0]:
			for i in range(1200):
				rig.locomotion_pose(i*.001,speed,w,0.0)
				for e in rig.foot_errors: walk_error=maxf(walk_error,e)
				walk_clamps += rig.reach_clamps
	print("IGNIVAR_WALK max_error ",walk_error," clamps ",walk_clamps)
	quit(0 if max_error < 0.01 and walk_error < 0.01 and clamps == 0 and walk_clamps == 0 and no_early_recoil and empowered and ordinary and disabled else 1)
