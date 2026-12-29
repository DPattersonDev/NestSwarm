extends SceneTree
func _initialize()->void:
	call_deferred("_test")
func _test()->void:
	var rig = load("res://Art/Rigs/Veyra/rig.gd").new()
	root.add_child(rig)
	await process_frame
	var rear_error := 0.0
	var lead_hold_error := 0.0
	var expected_rear := Vector2(129,407) - Vector2(224,421)
	var expected_lead := Vector2(300+25,414) - Vector2(224,421)
	var initial_tip := Vector2.ZERO
	var release_tip := Vector2.ZERO
	for i in range(221):
		var t := i/1000.
		rig.pose(t,0.,true)
		var rear: Vector2 = rig.to_local(rig.joints.far_lower.to_global(Vector2(129,407)-Vector2(151,344)))
		var lead: Vector2 = rig.to_local(rig.joints.near_lower.to_global(Vector2(300,414)-Vector2(267,337)))
		rear_error=maxf(rear_error,rear.distance_to(expected_rear))
		if i>=70 and i<=120: lead_hold_error=maxf(lead_hold_error,lead.distance_to(expected_lead))
		var spear_tip: Vector2 = rig.to_local(rig.joints.spear.to_global(Vector2(436,141)-Vector2(184,235)))
		if i==0:initial_tip=spear_tip
		if i==70:release_tip=spear_tip
	print("Weighted Veyra test: rear foot error=",rear_error," source px; held lead error=",lead_hold_error," px; forward spear-tip travel=",release_tip.x-initial_tip.x," px")
	if rear_error > 1.0 or lead_hold_error > 1.0 or release_tip.x-initial_tip.x < 30.:quit(1)
	else:quit()
