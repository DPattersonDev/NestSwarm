extends RefCounted
## Single trusted writer, local prototype. Atomic same-directory file replacement
## and persisted match IDs make settlement idempotent across restarts.
## Not a multi-server database transaction or power-loss durability guarantee.
const Rating = preload("res://scripts/ranked_rating.gd")
const VERSION := 1
var path := ""
var state: Dictionary = {"version": VERSION, "ratings": {}, "matches": {}}


func open_store(file_path: String) -> Error:
	path = ProjectSettings.globalize_path(file_path)
	if not path.is_absolute_path() or not DirAccess.dir_exists_absolute(path.get_base_dir()):
		return ERR_FILE_BAD_PATH
	state = {"version": VERSION, "ratings": {}, "matches": {}}
	if not FileAccess.file_exists(path):
		return OK
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return FileAccess.get_open_error()
	var loaded = JSON.parse_string(file.get_as_text())
	file.close()
	if not loaded is Dictionary or not _whole_number(loaded.get("version")) or int(loaded.version) != VERSION or not loaded.get("ratings") is Dictionary or not loaded.get("matches") is Dictionary:
		return ERR_FILE_CORRUPT
	# JSON represents integral numbers as floats on reload; validate and normalize
	# them before comparing enum values, score arrays or prior records.
	for key in loaded.ratings:
		var value = loaded.ratings[key]
		if not key is String or not _whole_number(value):
			return ERR_FILE_CORRUPT
		loaded.ratings[key] = int(value)
	for key in loaded.matches:
		var entry = loaded.matches[key]
		if not key is String or not entry is Dictionary or not entry.get("accounts") is Array or entry.accounts.size() != 2 or entry.get("mode") not in ["casual", "ranked"] or not _whole_number(entry.get("winner")) or int(entry.winner) > 2 or not entry.get("reason") is String or entry.get("match_id") != key:
			return ERR_FILE_CORRUPT
		if not entry.accounts[0] is String or not entry.accounts[1] is String or entry.accounts[0].is_empty() or entry.accounts[1].is_empty() or entry.accounts[0] == entry.accounts[1]:
			return ERR_FILE_CORRUPT
		entry.winner = int(entry.winner)
		for field in ["score", "before", "after"]:
			if not entry.get(field) is Array or entry[field].size() != 2 or not _whole_number(entry[field][0]) or not _whole_number(entry[field][1]):
				return ERR_FILE_CORRUPT
			entry[field] = [int(entry[field][0]), int(entry[field][1])]
	loaded.version = VERSION
	state = loaded
	return OK


func _whole_number(value: Variant) -> bool:
	return (value is int or value is float) and value >= 0 and value == int(value)


func rating(account: String) -> int:
	return int(state.ratings.get(account, Rating.INITIAL_RATING))


## Only server-side match completion calls this. No network RPC exposes it.
## Result is {} on invalid/conflicting input or failed persistence.
func settle(match_id: String, mode: String, first: String, second: String, winner: int, score: Array, reason: String) -> Dictionary:
	if path.is_empty() or match_id.is_empty() or mode not in ["casual", "ranked"] or first.is_empty() or second.is_empty() or first == second or winner not in [0, 1, 2] or score.size() != 2:
		return {}
	for value in score:
		if (not value is int and not value is float) or value < 0 or value != int(value):
			return {}
	if state.matches.has(match_id):
		var existing: Dictionary = state.matches[match_id]
		if existing.mode != mode or existing.accounts != [first, second] or int(existing.winner) != winner or int(existing.score[0]) != int(score[0]) or int(existing.score[1]) != int(score[1]) or existing.reason != reason:
			return {}
		var duplicate: Dictionary = existing.duplicate(true)
		duplicate["duplicate"] = true
		return duplicate

	var before := [rating(first), rating(second)]
	var after := before.duplicate()
	if mode == "ranked":
		var expected := Rating.settle(before[0], before[1], 1.0 if winner == 1 else (0.0 if winner == 2 else 0.5))
		if expected.is_empty():
			return {}
		after = [expected.rating_a, expected.rating_b]
	var record := {"match_id": match_id, "mode": mode, "accounts": [first, second], "winner": winner, "score": score.duplicate(), "reason": reason, "before": before, "after": after}
	var next_state := state.duplicate(true)
	if mode == "ranked":
		next_state.ratings[first] = after[0]
		next_state.ratings[second] = after[1]
	next_state.matches[match_id] = record
	if _write_atomically(next_state) != OK:
		return {}
	state = next_state
	var result := record.duplicate(true)
	result["duplicate"] = false
	return result


func _write_atomically(next_state: Dictionary) -> Error:
	# Temp and destination must be on the same filesystem. Never delete/replace
	# the original before the write and flush succeed.
	var temp := path + ".tmp-" + Crypto.new().generate_random_bytes(8).hex_encode()
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(JSON.stringify(next_state))
	file.flush()
	var error := file.get_error()
	file.close()
	if error != OK:
		DirAccess.remove_absolute(temp)
		return error
	error = DirAccess.rename_absolute(temp, path)
	if error != OK:
		DirAccess.remove_absolute(temp)
	return error
