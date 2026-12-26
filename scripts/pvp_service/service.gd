extends Node
## Local-only service prototype. Dedicated server owns the match state, offers,
## combat simulation, results and rating persistence. Clients only submit choices.
const Rules = preload("res://scripts/pvp_rules.gd")
const RatingStore = preload("res://scripts/pvp_service/rating_store.gd")
const BUILD := "nestswarm-local-service-v1"
const PORT := 24569
const MAX_PEERS := 8
const MATCH_WINS := 3
const MAX_ROUNDS := 9
const PLAN_MS := 60000
const AUTH_MS := 15000
const RESULT_MS := 1800
const SNAPSHOT_MS := 50

signal event_received(event: Dictionary)
signal snapshot_received(match_id: String, epoch: int, sequence: int, units: Array)
signal match_settled(result: Dictionary)

var server_mode := false
var accounts: Dictionary = {}
var store = RatingStore.new()
var sessions: Dictionary = {} # peer -> server-provisioned account
var account_peers: Dictionary = {}
var pending: Dictionary = {}
var queues: Dictionary = {"casual": [], "ranked": []}
var queued_at: Dictionary = {}
var active: Dictionary = {} # one battle at a time; GameState is global
var battle
var wins_needed := MATCH_WINS
var snapshot_sequence := 0
var snapshot_payload_bytes_max := 0
var last_snapshot_at := 0
var settled_count := 0


func _ready() -> void:
	multiplayer.peer_connected.connect(_peer_connected)
	multiplayer.peer_disconnected.connect(_peer_disconnected)


func start_server(provisioned: Dictionary, rating_path: String, port: int = PORT, local_test_wins: int = MATCH_WINS) -> Error:
	# There is deliberately no external listen-address parameter. Local plaintext
	# test credentials are not production auth; bind to loopback only.
	if provisioned.size() < 2 or provisioned.size() > 128 or port < 1024 or port > 65535 or local_test_wins < 1 or local_test_wins > MATCH_WINS:
		return ERR_INVALID_PARAMETER
	var tokens := {}
	for account in provisioned:
		if not account is String or account.is_empty() or account.length() > 64:
			return ERR_INVALID_PARAMETER
		var token = provisioned[account]
		if not token is String or token.length() < 16 or token.length() > 256 or tokens.has(token):
			return ERR_INVALID_PARAMETER
		tokens[token] = true
	var error: Error = store.open_store(rating_path)
	if error != OK:
		return error
	var peer := ENetMultiplayerPeer.new()
	peer.set_bind_ip("127.0.0.1")
	error = peer.create_server(port, MAX_PEERS)
	if error != OK:
		return error
	accounts = provisioned.duplicate()
	wins_needed = local_test_wins
	server_mode = true
	# A dedicated authority does not permit client-to-client RPC relaying.
	if multiplayer is SceneMultiplayer:
		multiplayer.server_relay = false
	multiplayer.multiplayer_peer = peer
	return OK


func start_client(port: int = PORT) -> Error:
	if port < 1024 or port > 65535 or server_mode:
		return ERR_INVALID_PARAMETER
	var peer := ENetMultiplayerPeer.new()
	var error := peer.create_client("127.0.0.1", port)
	if error == OK:
		multiplayer.multiplayer_peer = peer
	return error


func _peer_connected(peer: int) -> void:
	if server_mode:
		pending[peer] = Time.get_ticks_msec()


func _peer_disconnected(peer: int) -> void:
	if not server_mode:
		return
	pending.erase(peer)
	_remove_from_queue(peer)
	if sessions.has(peer):
		account_peers.erase(sessions[peer])
		sessions.erase(peer)
	var slot := _match_slot(peer)
	if slot == 0:
		_try_pair.call_deferred()
		return
	# No reconnect/migration in the prototype. Before a real battle starts, cancel
	# without rank effects; once started, a disconnect is the departing side's loss.
	if active.phase in ["settlement_failed", "finishing", "finish_pending"]:
		return
	if bool(active.started):
		_finish_match(3 - slot, "disconnect_forfeit")
	else:
		_cancel_match("Connection lost before combat; match cancelled.")


func _send(peer: int, event: Dictionary) -> void:
	if server_mode and multiplayer.get_peers().has(peer):
		client_event.rpc_id(peer, event)


func _error(peer: int, message: String) -> void:
	_send(peer, {"type": "error", "message": message})


@rpc("authority", "call_remote", "reliable")
func client_event(event: Dictionary) -> void:
	if not server_mode:
		event_received.emit(event)


@rpc("authority", "call_remote", "unreliable_ordered", 1)
func client_snapshot(match_id: String, epoch: int, sequence: int, packed: Array) -> void:
	if server_mode or packed.size() > 8:
		return
	var units: Array = []
	for row in packed:
		if not row is Array or row.size() != 9:
			return
		units.append({"id": "%d:%s" % [row[0], row[1]], "team": row[0], "character": row[1], "position": row[2], "hp": row[3], "max_hp": row[4], "shield": row[5], "alive": row[6], "facing": row[7], "pose": row[8]})
	snapshot_received.emit(match_id, epoch, sequence, units)


@rpc("any_peer", "call_remote", "reliable")
func authenticate(build: String, account: String, token: String) -> void:
	if not server_mode:
		return
	var peer := multiplayer.get_remote_sender_id()
	if sessions.has(peer):
		_error(peer, "Session already authenticated.")
		return
	if not pending.has(peer) or build != BUILD or account.length() > 64 or token.length() > 256 or not accounts.has(account) or accounts[account] != token or account_peers.has(account):
		_error(peer, "Authentication or build check failed.")
		return
	pending.erase(peer)
	sessions[peer] = account
	account_peers[account] = peer
	_send(peer, {"type": "authenticated", "account": account, "rating": store.rating(account), "build": BUILD})


@rpc("any_peer", "call_remote", "reliable")
func enter_queue(mode: String) -> void:
	if not server_mode:
		return
	var peer := multiplayer.get_remote_sender_id()
	if not sessions.has(peer):
		_error(peer, "Authentication required.")
		return
	if mode not in ["casual", "ranked"]:
		_error(peer, "Unknown queue.")
		return
	if _match_slot(peer) != 0 or queued_at.has(peer):
		_error(peer, "Already queued or in a match.")
		return
	if not active.is_empty() and active.phase == "settlement_failed":
		_error(peer, "Service settlement unavailable; operator intervention required.")
		return
	queues[mode].append(peer)
	queued_at[peer] = Time.get_ticks_msec()
	_send(peer, {"type": "queued", "mode": mode, "rating": store.rating(str(sessions[peer]))})
	_try_pair.call_deferred()


@rpc("any_peer", "call_remote", "reliable")
func cancel_queue() -> void:
	if not server_mode:
		return
	var peer := multiplayer.get_remote_sender_id()
	if not sessions.has(peer):
		_error(peer, "Authentication required.")
		return
	if not queued_at.has(peer):
		_error(peer, "Not queued.")
		return
	_remove_from_queue(peer)
	_send(peer, {"type": "queue_cancelled"})


func _remove_from_queue(peer: int) -> void:
	for queue in queues.values():
		queue.erase(peer)
	queued_at.erase(peer)


func _match_slot(peer: int) -> int:
	if active.is_empty():
		return 0
	return active.peers.find(peer) + 1


func _eligible_ranked(first: int, second: int, now: int) -> bool:
	var waited: int = maxi(now - int(queued_at[first]), now - int(queued_at[second]))
	var span := 200 + 50 * int(waited / 5000.0)
	return absi(store.rating(str(sessions[first])) - store.rating(str(sessions[second]))) <= span


func _try_pair() -> void:
	if not server_mode or not active.is_empty():
		return
	var best: Array = []
	var best_mode := ""
	var oldest := 9223372036854775807
	var now := Time.get_ticks_msec()
	# Separate queues. Prefer the oldest eligible pair across the two modes.
	for mode in ["casual", "ranked"]:
		var queue: Array = queues[mode]
		for i in range(queue.size()):
			var first: int = queue[i]
			if not sessions.has(first):
				continue
			for j in range(i + 1, queue.size()):
				var second: int = queue[j]
				if not sessions.has(second):
					continue
				if mode == "ranked" and not _eligible_ranked(first, second, now):
					continue
				var age: int = mini(int(queued_at[first]), int(queued_at[second]))
				if age < oldest:
					oldest = age
					best = [first, second]
					best_mode = mode
				break
	if best.size() != 2:
		return
	for peer in best:
		_remove_from_queue(peer)
	active = {
		"id": Crypto.new().generate_random_bytes(16).hex_encode(), "mode": best_mode,
		"peers": best, "accounts": [sessions[best[0]], sessions[best[1]]],
		"round": 1, "epoch": 0, "score": [0, 0], "phase": "", "started": false,
		"teams": {1: [], 2: []}, "cells": {1: [], 2: []}, "loadouts": {1: {}, 2: {}},
		"offers": {1: {}, 2: {}}, "ready": {}, "deadline": 0
	}
	_begin_planning()


func _begin_planning() -> void:
	if active.is_empty():
		return
	_remove_battle()
	active.phase = "planning"
	active.epoch += 1
	active.ready.clear()
	active.deadline = Time.get_ticks_msec() + PLAN_MS
	for slot in [1, 2]:
		# Only one's own previous formation, team, and server-generated offers.
		_send(active.peers[slot - 1], {
			"type": "planning", "match_id": active.id, "mode": active.mode,
			"slot": slot, "round": active.round, "epoch": active.epoch,
			"score": active.score, "wins_needed": wins_needed, "time_limit_ms": PLAN_MS,
			"team": active.teams[slot], "cells": active.cells[slot],
			"offers": _public_offers(active.offers[slot])
		})


func _public_offers(offers: Dictionary) -> Dictionary:
	var result := {}
	for character in offers:
		result[character] = []
		for entry in offers[character]:
			# Send display data and indices, not executable Resources.
			result[character].append({"id": entry.get("id", ""), "name": entry.get("name", ""), "description": entry.get("description", ""), "type": entry.get("type", "")})
	return result


@rpc("any_peer", "call_remote", "reliable")
func submit_decision(match_id: String, epoch: int, payload: Dictionary) -> void:
	if not server_mode:
		return
	var peer := multiplayer.get_remote_sender_id()
	var slot := _match_slot(peer)
	if not sessions.has(peer) or slot == 0 or active.id != match_id:
		_error(peer, "No such active player match.")
		return
	if active.phase != "planning" or epoch != int(active.epoch) or active.ready.has(slot):
		_error(peer, "Stale, duplicate or out-of-phase decision.")
		return
	if Time.get_ticks_msec() >= int(active.deadline):
		_error(peer, "Planning window expired.")
		return
	var problem := Rules.validate(payload, active.teams[slot], active.offers[slot])
	if not problem.is_empty():
		_error(peer, problem)
		return
	active.teams[slot] = payload.team.duplicate()
	active.cells[slot] = payload.cells.duplicate()
	for character in active.offers[slot]:
		if not active.loadouts[slot].has(character):
			active.loadouts[slot][character] = []
		active.loadouts[slot][character].append(active.offers[slot][character][payload.picks[character]].duplicate(true))
	active.ready[slot] = true
	_send(peer, {"type": "locked", "match_id": active.id, "epoch": active.epoch})
	if active.ready.size() == 2:
		_start_battle.call_deferred()


func _start_battle() -> void:
	if active.is_empty() or active.phase != "planning" or active.ready.size() != 2:
		return
	active.phase = "battle"
	active.started = true
	var game_state = get_tree().root.get_node("GameState")
	var database = get_tree().root.get_node("UpgradeDatabase")
	game_state.configure_standard_match()
	game_state.reset_match()
	game_state.current_round = int(active.round)
	game_state.player_round_wins = int(active.score[0])
	game_state.enemy_round_wins = int(active.score[1])
	for character in active.teams[1]:
		game_state.selected_team.append(database.get_character_data(character))
	for character in active.teams[2]:
		game_state.enemy_team.append(database.get_character_data(character))
	game_state.player_placements = Rules.formation(active.teams[1], active.cells[1])
	game_state.enemy_placements = Rules.formation(active.teams[2], active.cells[2])
	game_state.character_upgrades = active.loadouts[1].duplicate(true)
	game_state.enemy_character_upgrades = active.loadouts[2].duplicate(true)

	for peer in active.peers:
		_send(peer, {"type": "battle", "match_id": active.id, "epoch": active.epoch, "round": active.round, "score": active.score})
	battle = load("res://game.tscn").instantiate()
	battle.set_script(load("res://scripts/pvp_battle.gd"))
	battle.round_finished.connect(_round_finished)
	add_child(battle)
	# Dedicated authority is headless; clients receive only snapshots/results.
	for unit in get_tree().get_nodes_in_group("Characters"):
		if unit.get_parent() == battle:
			unit.debug_combat_logs = false
	battle.score_label.hide()
	battle.winner_label.hide()
	battle.ledger_panel.hide()
	snapshot_sequence = 0
	last_snapshot_at = 0


func _snapshot() -> Array:
	var result: Array = []
	if not is_instance_valid(battle):
		return result
	for unit in get_tree().get_nodes_in_group("Characters"):
		if unit.get_parent() != battle:
			continue
		result.append({"id": "%d:%s" % [unit.team_id, unit.get_character_name()], "character": unit.get_character_name(), "team": unit.team_id, "position": unit.position, "hp": unit.current_health, "max_hp": unit.max_health, "shield": unit.current_shield, "alive": unit.is_alive, "facing": unit.character_animation.facing, "pose": String(unit.character_animation.current_pose)})
	return result


func _wire_snapshot(units: Array) -> Array:
	# Do not serialize 8 copies of every dictionary key in each unreliable
	# packet. Compact fixed fields keep the 4v4 snapshot below the ENet MTU.
	var packed: Array = []
	for unit in units:
		packed.append([unit.team, unit.character, unit.position, unit.hp, unit.max_hp, unit.shield, unit.alive, unit.facing, unit.pose])
	return packed


func _round_finished(winner: int) -> void:
	if active.is_empty() or active.phase != "battle" or winner not in [0, 1, 2]:
		return
	active.phase = "round_result"
	if winner > 0:
		active.score[winner - 1] += 1
	var units := _snapshot()
	for peer in active.peers:
		_send(peer, {"type": "round_result", "match_id": active.id, "epoch": active.epoch, "round": active.round, "winner": winner, "score": active.score, "units": units})
	if maxi(int(active.score[0]), int(active.score[1])) >= wins_needed or int(active.round) >= MAX_ROUNDS:
		var match_winner := 0
		if active.score[0] != active.score[1]:
			match_winner = 1 if active.score[0] > active.score[1] else 2
		active.phase = "finish_pending"
		_finish_match.call_deferred(match_winner, "combat_result")
		return
	active.deadline = Time.get_ticks_msec() + RESULT_MS


func _next_round() -> void:
	if active.is_empty() or active.phase != "round_result":
		return
	active.round += 1
	var game_state = get_tree().root.get_node("GameState")
	var database = get_tree().root.get_node("UpgradeDatabase")
	# Rebuild each side's offers from its server-owned permanent loadout.
	game_state.character_upgrades = active.loadouts[1].duplicate(true)
	game_state.enemy_character_upgrades = active.loadouts[2].duplicate(true)
	for slot in [1, 2]:
		active.offers[slot] = {}
		for character in active.teams[slot]:
			var pool: Array = database.get_upgrade_pool(character, slot == 2)
			pool.shuffle()
			active.offers[slot][character] = pool.slice(0, mini(3, pool.size()))
	_begin_planning()


@rpc("any_peer", "call_remote", "reliable")
func forfeit(match_id: String) -> void:
	if not server_mode:
		return
	var peer := multiplayer.get_remote_sender_id()
	var slot := _match_slot(peer)
	if not sessions.has(peer) or slot == 0 or active.id != match_id or active.phase not in ["planning", "battle", "round_result"]:
		_error(peer, "No forfeitable match.")
		return
	# Client can concede only its own slot. The authority decides outcome.
	if bool(active.started):
		_finish_match(3 - slot, "voluntary_forfeit")
	else:
		_cancel_match("Match cancelled before combat.")


func _finish_match(winner: int, reason: String) -> void:
	if active.is_empty() or active.phase in ["finishing", "settlement_failed"]:
		return
	active.phase = "finishing"
	_remove_battle()
	var saved: Dictionary = store.settle(str(active.id), str(active.mode), str(active.accounts[0]), str(active.accounts[1]), winner, active.score, reason)
	if saved.is_empty():
		# Fail closed rather than report a successful rating change when persistence failed.
		active.phase = "settlement_failed"
		for peer in active.peers:
			_send(peer, {"type": "settlement_failed", "match_id": active.id, "message": "Result not persisted. Service paused."})
		push_error("LOCAL PVP settlement failed; service paused")
		return
	for slot in [1, 2]:
		_send(active.peers[slot - 1], {"type": "match_result", "match_id": saved.match_id, "mode": saved.mode, "winner": saved.winner, "score": saved.score, "reason": saved.reason, "slot": slot, "previous_rating": saved.before[slot - 1], "rating": saved.after[slot - 1]})
	settled_count += 1
	active.clear()
	match_settled.emit(saved)
	_try_pair.call_deferred()


func _cancel_match(message: String) -> void:
	if active.is_empty():
		return
	_remove_battle()
	for peer in active.peers:
		_send(peer, {"type": "match_cancelled", "match_id": active.id, "message": message})
	active.clear()
	_try_pair.call_deferred()


func _remove_battle() -> void:
	if is_instance_valid(battle):
		remove_child(battle)
		battle.queue_free()
	battle = null


func _process(_delta: float) -> void:
	if not server_mode:
		return
	var now := Time.get_ticks_msec()
	for peer in pending.keys():
		if now - int(pending[peer]) >= AUTH_MS:
			pending.erase(peer)
			multiplayer.multiplayer_peer.disconnect_peer(peer)
	if active.is_empty():
		_try_pair()
		return
	if active.phase == "planning" and now >= int(active.deadline):
		# No rated reward for an unplayed match. Once played, one remaining
		# responsive side wins a planning-timeout forfeit; both idle cancels.
		if bool(active.started) and active.ready.size() == 1:
			_finish_match(int(active.ready.keys()[0]), "planning_timeout")
		else:
			_cancel_match("Planning timed out; match cancelled.")
	elif active.phase == "battle" and now - last_snapshot_at >= SNAPSHOT_MS:
		last_snapshot_at = now
		snapshot_sequence += 1
		var packed := _wire_snapshot(_snapshot())
		snapshot_payload_bytes_max = maxi(snapshot_payload_bytes_max, var_to_bytes(packed).size())
		for peer in active.peers:
			if multiplayer.get_peers().has(peer):
				client_snapshot.rpc_id(peer, active.id, active.epoch, snapshot_sequence, packed)
	elif active.phase == "round_result" and now >= int(active.deadline):
		_next_round()
