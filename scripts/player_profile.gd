extends Node
## Local-only player progression. Never used by combat, draft or ranking.
## One trusted local writer; not an online account or cash wallet.
const VERSION := 1
const Catalog = preload("res://scripts/character_catalog.gd")
# Prototype rates, subject to design approval. Preserve historical amounts via
# a separate reward generation if future versions change these values.
const EXPLORATION_RATES := {"overview": 10, "story": 10}
const MAX_LEVEL := 25
const REVIEW_CONTRACT_ID := "vesper_caraphex_trial"
const REVIEW_CONTRACT_COST := 100
const DEFAULT_PATH := "user://nest_swarm_profile_v1.json"
const DIFFICULTIES := {"easy": [20, 40], "medium": [25, 50], "hard": [30, 60], "extreme": [35, 70]}
var _path := ""
var _profile: Dictionary = {}
var available := false

func _ready() -> void:
	open_profile(DEFAULT_PATH)

func _empty_profile() -> Dictionary:
	return {"version": VERSION, "total_xp": 0, "nectar": 0, "matches": {}}

func open_profile(path: String) -> Error:
	_path = ProjectSettings.globalize_path(path)
	available = false
	_profile = _empty_profile()
	if not FileAccess.file_exists(_path):
		available = DirAccess.dir_exists_absolute(_path.get_base_dir())
		return OK if available else ERR_FILE_BAD_PATH
	var file := FileAccess.open(_path, FileAccess.READ)
	if file == null:
		return FileAccess.get_open_error()
	var loaded = JSON.parse_string(file.get_as_text())
	file.close()
	if not loaded is Dictionary or loaded.get("version") != VERSION or not _whole(loaded.get("total_xp")) or not _whole(loaded.get("nectar")) or not loaded.get("matches") is Dictionary:
		push_warning("Player profile could not be read. Original save left untouched.")
		return ERR_FILE_CORRUPT
	var xp := 0
	var nectar := 0
	for key in loaded.matches:
		var entry = loaded.matches[key]
		if not key is String or key.is_empty() or not entry is Dictionary:
			return ERR_FILE_CORRUPT
		if not _whole(entry.get("player_wins")) or not _whole(entry.get("enemy_wins")) or not _whole(entry.get("xp")) or not _whole(entry.get("nectar")):
			return ERR_FILE_CORRUPT
		var expected := reward_for(str(entry.get("difficulty", "")), int(entry.player_wins), int(entry.enemy_wins))
		if expected.is_empty() or expected.xp != entry.xp or expected.nectar != entry.nectar:
			return ERR_FILE_CORRUPT
		xp += expected.xp
		nectar += expected.nectar
	# Gross earned Nectar stays reconciled with match ledger for older local previews.
	# Review-only entitlements deduct from available Nectar, never from gross earnings.
	if xp != loaded.total_xp or nectar != loaded.nectar:
		return ERR_FILE_CORRUPT
	var claims = loaded.get("exploration_claims", {})
	if not claims is Dictionary or claims.size() > 60:
		return ERR_FILE_CORRUPT
	var exploration_total := 0
	for key in claims:
		if not key is String or not _whole(claims[key]):
			return ERR_FILE_CORRUPT
		var parts: PackedStringArray = key.split(":")
		if parts.size() != 2 or exploration_reward_for(parts[0], parts[1]) <= 0 or claims[key] != exploration_reward_for(parts[0], parts[1]):
			return ERR_FILE_CORRUPT
		exploration_total += int(claims[key])
	var entitlements = loaded.get("review_entitlements", {})
	if not entitlements is Dictionary or entitlements.size() > 1:
		return ERR_FILE_CORRUPT
	if not entitlements.is_empty() and (entitlements.get(REVIEW_CONTRACT_ID) != REVIEW_CONTRACT_COST or nectar + exploration_total < REVIEW_CONTRACT_COST):
		return ERR_FILE_CORRUPT
	loaded.total_xp = int(loaded.total_xp)
	loaded.nectar = int(loaded.nectar)
	_profile = loaded
	available = true
	return OK

func _whole(value: Variant) -> bool:
	return (value is int or value is float) and value >= 0 and value < 9007199254740992.0 and value == int(value)

func reward_for(difficulty: String, player_wins: int, enemy_wins: int) -> Dictionary:
	if not DIFFICULTIES.has(difficulty) or min(player_wins, enemy_wins) < 0 or maxi(player_wins, enemy_wins) != 4 or mini(player_wins, enemy_wins) >= 4:
		return {}
	var victory := player_wins == 4
	var bonus: Array = DIFFICULTIES[difficulty]
	return {"difficulty": difficulty, "player_wins": player_wins, "enemy_wins": enemy_wins, "xp": 100 + player_wins * int(bonus[0]) + (int(bonus[1]) if victory else 0), "nectar": 20 + 5 * player_wins + (10 if victory else 0)}

func progress() -> Dictionary:
	var lifetime := int(_profile.get("total_xp", 0))
	var remaining := lifetime
	var level := 1
	var required := 250
	while level < MAX_LEVEL and remaining >= required:
		remaining -= required
		level += 1
		required = 250 + 50 * (level - 1)
	return {"level": level, "xp": remaining if level < MAX_LEVEL else 0, "next_xp": required if level < MAX_LEVEL else 0, "lifetime_xp": lifetime, "nectar": int(_profile.get("nectar", 0)) + _exploration_earned() - (REVIEW_CONTRACT_COST if owns_review_contract() else 0), "matches": _profile.get("matches", {}).size(), "available": available}

## Completed, legal four-win matches are the only match-payable events.
## Copy/flush/rename before changing memory. Repeated or conflicting IDs
## cannot mint additional XP/currency, even after restarting the app.
func settle(match_id: String, difficulty: String, player_wins: int, enemy_wins: int) -> Dictionary:
	if not available or match_id.is_empty():
		return {}
	var reward := reward_for(difficulty, player_wins, enemy_wins)
	if reward.is_empty():
		return {}
	if _profile.matches.has(match_id):
		var existing: Dictionary = _profile.matches[match_id]
		for key in reward:
			if existing.get(key) != reward[key]:
				return {}
		reward["duplicate"] = true
		return reward
	var next := _profile.duplicate(true)
	next.total_xp += reward.xp
	next.nectar += reward.nectar
	next.matches[match_id] = reward.duplicate(true)
	if _write_atomically(next) != OK:
		push_warning("Player profile reward save failed; no balance change was made.")
		return {}
	_profile = next
	reward["duplicate"] = false
	return reward

func _write_atomically(next: Dictionary) -> Error:
	var temp := _path + ".tmp-" + Crypto.new().generate_random_bytes(8).hex_encode()
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(JSON.stringify(next))
	file.flush()
	var error := file.get_error()
	file.close()
	if error == OK:
		error = DirAccess.rename_absolute(temp, _path)
	if error != OK:
		DirAccess.remove_absolute(temp)
	return error

# Local preview only. One permanent unlock, no receipt or online entitlement.
func owns_review_contract() -> bool:
	return available and _profile.get("review_entitlements", {}).has(REVIEW_CONTRACT_ID)

func unlock_review_contract() -> String:
	if not available:
		return "unavailable"
	if owns_review_contract():
		return "already_owned"
	if progress().nectar < REVIEW_CONTRACT_COST:
		return "insufficient"
	var next := _profile.duplicate(true)
	next["review_entitlements"] = {REVIEW_CONTRACT_ID: REVIEW_CONTRACT_COST}
	if _write_atomically(next) != OK:
		return "save_failed"
	_profile = next
	return "unlocked"

# Guest-local only. Claims are separate from match rewards and grant no XP.
func exploration_reward_for(character_id: String, section: String) -> int:
	if not EXPLORATION_RATES.has(section):
		return 0
	for clan in Catalog.CLANS:
		if character_id in Catalog.MEMBERS[clan]:
			if section == "story" and str(Catalog.stories().get(character_id, {}).get("biography", "")).strip_edges().is_empty():
				return 0
			return int(EXPLORATION_RATES[section])
	return 0

func _exploration_earned() -> int:
	var total := 0
	for amount in _profile.get("exploration_claims", {}).values():
		total += int(amount)
	return total

func exploration_claimed(character_id: String, section: String) -> bool:
	return _profile.get("exploration_claims", {}).has(character_id + ":" + section)

# An explicit local acknowledgment, not proof of reading. Atomic, idempotent,
# bounded to existing catalog entries; never transfers to an online account.
func claim_exploration(character_id: String, section: String) -> String:
	if not available:
		return "unavailable"
	var reward := exploration_reward_for(character_id, section)
	if reward <= 0:
		return "invalid"
	if exploration_claimed(character_id, section):
		return "already_claimed"
	var next := _profile.duplicate(true)
	if not next.has("exploration_claims"):
		next["exploration_claims"] = {}
	next.exploration_claims[character_id + ":" + section] = reward
	if _write_atomically(next) != OK:
		return "save_failed"
	_profile = next
	return "claimed"
