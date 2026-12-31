extends SceneTree
class SourceStub extends Node2D:
	var cooldowns: Dictionary = {}
	var count := 0
	func get_counter(key: String) -> int:
		return count if key == "groundbreaker_activations" else 0
func _initialize():
	call_deferred("run")
func run():
	var source := SourceStub.new()
	var pivot := Node2D.new()
	root.add_child(source)
	source.add_child(pivot)
	var rig = load("res://Art/Rigs/Kharvos/rig.gd").new()
	pivot.add_child(rig)
	await process_frame
	var max_error := 0.0
	var rigid_error := 0.0
	var clamps := 0
	var node: Node2D = rig.nodes.upper
	var h1 := Vector2(-112,-155)
	var h2 := Vector2(92,48)
	var original := h1.distance_to(h2)
	for i in range(221):
		rig.pose(i*.001,0.0,true)
		for e in rig.foot_errors: max_error=maxf(max_error,e)
		clamps += rig.reach_clamps
		var a: Vector2 = rig.artwork.to_local(node.to_global(h1))
		var b: Vector2 = rig.artwork.to_local(node.to_global(h2))
		rigid_error = maxf(rigid_error,absf(a.distance_to(b)-original))
	rig.pose(.069,0.0,true)
	var no_early_slam: bool = rig.slam_strength == 0.0
	rig.pose(.07,0.0,true)
	var ordinary: bool = is_equal_approx(rig.slam_strength,1.0)
	source.count = 1
	rig.pose(.07,0.0,true)
	var ground: bool = is_equal_approx(rig.slam_strength,1.25) and rig.actual_groundbreaker
	source.cooldowns["seismic_breaker"] = 6.0
	rig.pose(.07,0.0,true)
	var special: bool = is_equal_approx(rig.slam_strength,1.45) and rig.actual_seismic
	rig.pose(.069,0.0,true)
	rig.pose(.07,0.0,true)
	var no_false_special: bool = is_equal_approx(rig.slam_strength,1.0) and not rig.actual_seismic
	print("KHARVOS_ATTACK max_error ",max_error," rigid_error ",rigid_error," clamps ",clamps," timing ",no_early_slam," ordinary ",ordinary," ground ",ground," special ",special," no_false_special ",no_false_special)
	var walk_error := 0.0
	var walk_clamps := 0
	for speed in [35.0,65.0,75.0]:
		for w in [.25,.5,1.0]:
			for i in range(1200):
				rig.locomotion_pose(i*.001,speed,w,0.0)
				for e in rig.foot_errors: walk_error=maxf(walk_error,e)
				walk_clamps += rig.reach_clamps
	print("KHARVOS_WALK max_error ",walk_error," clamps ",walk_clamps)
	quit(0 if max_error < 0.01 and rigid_error < 0.01 and walk_error < 0.01 and clamps == 0 and walk_clamps == 0 and no_early_slam and ordinary and ground and special and no_false_special else 1)
