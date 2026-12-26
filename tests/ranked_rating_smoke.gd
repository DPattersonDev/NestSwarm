extends SceneTree
const Rating = preload("res://scripts/ranked_rating.gd")
var failures := 0


func _initialize() -> void:
	var win := Rating.settle(1000, 1000, 1.0)
	check(win.rating_a == 1016 and win.rating_b == 984, "Equal rating win")
	var loss := Rating.settle(1000, 1000, 0.0)
	check(loss.rating_a == 984 and loss.rating_b == 1016, "Equal rating loss")
	var draw := Rating.settle(1000, 1000, 0.5)
	check(draw.rating_a == 1000 and draw.rating_b == 1000, "Equal rating draw")
	var upset := Rating.settle(800, 1200, 1.0)
	var expected := Rating.settle(1200, 800, 1.0)
	check(upset.delta_a > expected.delta_a, "Upset earns higher rating gain")
	check(upset.rating_a + upset.rating_b == 2000, "Rating remains zero-sum")
	var floor := Rating.settle(0, 0, 1.0)
	check(floor.rating_a == 0 and floor.rating_b == 0, "Floor prevents negative ratings")
	check(Rating.settle(-1, 1000, 1.0).is_empty(), "Invalid starting rating rejected")
	check(Rating.settle(1000, 1000, 0.2).is_empty(), "Invalid result rejected")
	print("Ranked rating smoke: %s" % ("PASS" if failures == 0 else "FAIL"))
	quit(0 if failures == 0 else 1)


func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)
