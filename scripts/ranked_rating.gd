extends RefCounted
## Provisional, deterministic Elo rules. A future trusted match service must
## calculate and persist ratings from authoritative results; never from client RPCs.
const INITIAL_RATING := 1000
const K_FACTOR := 32
const MINIMUM_RATING := 0


static func expected_score(rating_a: int, rating_b: int) -> float:
	return 1.0 / (1.0 + pow(10.0, (float(rating_b) - float(rating_a)) / 400.0))


## result_a: 1 for a win, 0 for a loss, 0.5 for a draw.
## An empty result indicates invalid input. Changes are zero-sum, including the floor.
static func settle(rating_a: int, rating_b: int, result_a: float) -> Dictionary:
	if rating_a < MINIMUM_RATING or rating_b < MINIMUM_RATING:
		return {}
	if result_a != 1.0 and result_a != 0.0 and result_a != 0.5:
		return {}
	var delta := roundi(K_FACTOR * (result_a - expected_score(rating_a, rating_b)))
	delta = clampi(delta, MINIMUM_RATING - rating_a, rating_b - MINIMUM_RATING)
	return {"rating_a": rating_a + delta, "rating_b": rating_b - delta, "delta_a": delta, "delta_b": -delta}
