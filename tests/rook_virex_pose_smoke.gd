extends SceneTree
class SourceStub extends Node2D:
	var cooldowns: Dictionary = {}
	func has_effect(_key: String) -> bool:
		return true
func _initialize():
	call_deferred("run")
func run():
	var source := SourceStub.new()
	var pivot := Node2D.new()
	root.add_child(source)
	source.add_child(pivot)
	var rig = load("res://Art/Rigs/Virex/rig.gd").new()
	pivot.add_child(rig)
	await process_frame
	var node: Node2D = rig.nodes.scythe
	var a := Vector2(-122,-79)
	var b := Vector2(-82,18)
	var original := a.distance_to(b)
	var rigid_error := 0.0
	var finite := true
	var start: Vector2 = rig.artwork.to_local(node.to_global(a))
	var release: Vector2
	for i in range(221):
		rig.pose(i*.001,0.0,true)
		var one: Vector2 = rig.artwork.to_local(node.to_global(a))
		var two: Vector2 = rig.artwork.to_local(node.to_global(b))
		rigid_error = maxf(rigid_error,absf(one.distance_to(two)-original))
		finite = finite and one.is_finite() and two.is_finite()
		if i == 70: release=one
	rig.pose(0.,0.,false)
	source.cooldowns["shatterstrike"] = 5.0
	rig.pose(.069,0.,true)
	var no_early: bool = rig.slash_strength == 0.0 and not rig.actual_shatter
	rig.pose(.07,0.,true)
	var shatter: bool = rig.actual_shatter and is_equal_approx(rig.slash_strength,1.38)
	rig.pose(0.,0.,false)
	rig.pose(.07,0.,true)
	var ordinary: bool = not rig.actual_shatter and is_equal_approx(rig.slash_strength,1.0)
	rig.pose(0.,0.,false)
	source.cooldowns["shellbreaker"] = 3.0
	rig.pose(.07,0.,true)
	var shell: bool = rig.actual_shell and is_equal_approx(rig.slash_strength,1.18)
	print("VIREX_ATTACK rigid_error ",rigid_error," displacement ",start.distance_to(release)," finite ",finite," timing ",no_early," special ",shatter," ordinary ",ordinary," shell ",shell)
	var motion_error := 0.0
	var motion_finite := true
	for speed in [50.0,85.0,100.0]:
		for w in [.25,.5,1.0]:
			for i in range(1200):
				rig.locomotion_pose(i*.001,speed,w,0.0)
				var one: Vector2=rig.artwork.to_local(node.to_global(a))
				var two: Vector2=rig.artwork.to_local(node.to_global(b))
				motion_error=maxf(motion_error,absf(one.distance_to(two)-original))
				motion_finite=motion_finite and one.is_finite() and two.is_finite()
	print("VIREX_GLIDE rigid_error ",motion_error," finite ",motion_finite)
	quit(0 if rigid_error < .01 and motion_error < .01 and finite and motion_finite and start.distance_to(release) > 15.0 and no_early and shatter and ordinary and shell else 1)
