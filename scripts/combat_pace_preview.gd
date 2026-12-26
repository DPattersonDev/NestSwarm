extends RefCounted
## Opt-in local battle preview; never affects planning or network matches.
## The scope owns both scaled SceneTree time and a combat timestamp advanced
## once per physics step, so cooldown/ability timestamps share the same pace.
const OPTIONS := [1.0, 0.85, 0.75]
static var _owner_id: int = 0
static var _previous_scale: float = 1.0
static var _timestamp: float = 0.0

static func requested_pace() -> float:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--combat-pace="):
			var pace := arg.trim_prefix("--combat-pace=").to_float()
			return pace if pace in OPTIONS else 0.0
	return 0.0

static func begin(owner_id: int, pace: float) -> bool:
	if owner_id == 0 or _owner_id != 0 or pace not in OPTIONS:
		return false
	_owner_id = owner_id
	_previous_scale = Engine.time_scale
	_timestamp = float(Time.get_ticks_msec()) / 1000.0
	Engine.time_scale = _previous_scale * pace
	return true

static func advance(owner_id: int, delta: float) -> bool:
	if owner_id != _owner_id or _owner_id == 0:
		return false
	_timestamp += delta
	return true

static func now(owner_id: int) -> float:
	if owner_id == _owner_id and _owner_id != 0:
		return _timestamp
	return float(Time.get_ticks_msec()) / 1000.0

static func restore(owner_id: int) -> void:
	if owner_id != _owner_id or _owner_id == 0:
		return
	Engine.time_scale = _previous_scale
	_owner_id = 0
