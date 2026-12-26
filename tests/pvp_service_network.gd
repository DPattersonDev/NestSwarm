extends SceneTree
## Run 3 separate processes: server, a, b (see LOCAL_PVP_SERVICE.md).
## Test server uses first-to-two for shorter natural combats, never a forced winner.
const Service = preload("res://scripts/pvp_service/service.gd")
const RatingStore = preload("res://scripts/pvp_service/rating_store.gd")
var service
var role := ""
var token := ""
var account_file := ""
var rating_file := ""
var port := Service.PORT
var started := 0
var finished_at := 0
var phase := ""
var expected_mode := "casual"
var mixed_wait_until := 0
var match_id := ""
var epoch := -1
var slot := 0
var valid_decision: Dictionary = {}
var deliberate_errors := 0
var expected_errors := 0
var test_wins := 2
var required_wins := 2
var verified_upgrade_rounds := 0
var saw_snapshot := false
var saw_round_result := false
var verified_rounds := 0
var sequence := -1
var failures := 0
var done := false
var server_records: Array = []
var saw_mixed_queues := false


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--role="): role = arg.trim_prefix("--role=")
		elif arg.begins_with("--token="): token = arg.trim_prefix("--token=")
		elif arg.begins_with("--accounts="): account_file = arg.trim_prefix("--accounts=")
		elif arg.begins_with("--ratings="): rating_file = arg.trim_prefix("--ratings=")
		elif arg.begins_with("--port="): port = int(arg.trim_prefix("--port="))
		elif arg.begins_with("--test-wins="): test_wins = int(arg.trim_prefix("--test-wins="))
	call_deferred("run")


func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error("%s: %s" % [role, message])
		done = true
		quit(1)


func run() -> void:
	started = Time.get_ticks_msec()
	service = Service.new()
	service.name = "PvpService"
	root.add_child(service)
	if role == "server":
		var file := FileAccess.open(account_file, FileAccess.READ)
		if file == null:
			check(false, "Missing test account configuration")
			return
		var accounts = JSON.parse_string(file.get_as_text())
		file.close()
		if not accounts is Dictionary:
			check(false, "Invalid test account configuration")
			return
		# Server-only test configuration. Physics time is accelerated with matching
		# tick frequency, but wins still come from real combat, never client claims.
		Engine.time_scale = 3.0
		Engine.physics_ticks_per_second = 180
		Engine.max_physics_steps_per_frame = 24
		service.match_settled.connect(_settled)
		check(service.start_server(accounts, rating_file, port, test_wins) == OK, "Server start")
		check(not service.multiplayer.server_relay, "Dedicated authority disables client relay")
		print("LOCAL SERVICE TEST READY")
		return

	check(role in ["a", "b"] and token.length() >= 16, "Test client role/token")
	service.event_received.connect(_event)
	service.snapshot_received.connect(_snapshot_received)
	service.multiplayer.connected_to_server.connect(_connected)
	service.multiplayer.connection_failed.connect(func(): check(false, "Connection failed"))
	service.multiplayer.server_disconnected.connect(func():
		if not done: check(false, "Service disconnected before results"))
	check(service.start_client(port) == OK, "Client start")


func _connected() -> void:
	phase = "reject_before_auth"
	if role == "a":
		service.enter_queue.rpc_id(1, "ranked")
	else:
		service.authenticate.rpc_id(1, Service.BUILD, role, "invalid-credential-not-real")


func _event(event: Dictionary) -> void:
	if done:
		return
	match str(event.get("type", "")):
		"error":
			if phase == "reject_before_auth":
				check("Authentication" in str(event.message), "Unauthorized request rejected")
				phase = "authenticating"
				service.authenticate.rpc_id(1, Service.BUILD, role, token)
			elif phase == "invalid_decisions":
				deliberate_errors += 1
				if deliberate_errors == expected_errors:
					phase = "await_lock"
					service.submit_decision.rpc_id(1, match_id, epoch, valid_decision)
			else:
				check(false, "Unexpected service error: %s" % event.message)
		"authenticated":
			check(phase == "authenticating" and event.account == role and int(event.rating) == 1000, "Server-issued authenticated rating")
			phase = "initial_queue"
			service.enter_queue.rpc_id(1, "casual" if role == "a" else "ranked")
		"queued":
			if phase == "initial_queue" and role == "b":
				check(event.mode == "ranked", "Ranked queue is separate")
				phase = "mixed_queue"
				mixed_wait_until = Time.get_ticks_msec() + 3500
			else:
				check(event.mode == expected_mode, "Correct queue type")
				phase = "queued"
		"queue_cancelled":
			check(role == "b" and phase == "cancel_mixed", "Can cancel prior ranked queue")
			phase = "queueing_casual"
			service.enter_queue.rpc_id(1, "casual")
		"planning":
			check(phase != "mixed_queue" and event.mode == expected_mode, "No pairing across queue types")
			check(not event.has("opponent_team") and not event.has("opponent_cells") and not event.has("opponent_offers"), "Planning keeps opponent formation private")
			match_id = event.match_id
			epoch = int(event.epoch)
			slot = int(event.slot)
			required_wins = int(event.wins_needed)
			sequence = -1
			saw_snapshot = false
			saw_round_result = false
			var team: Array = event.team.duplicate()
			if team.is_empty():
				team = ["Veyra", "Aurex", "Melora", "Tharos"] if role == "a" else ["Droven", "Kaelor", "Nyxis", "Syrra"]
			var cells: Array = event.cells.duplicate() if event.cells.size() == 4 else [12, 13, 14, 15]
			var picks := {}
			for character in event.offers:
				check(event.offers[character].size() > 0, "Server-owned upgrade choices present")
				picks[character] = 0
			valid_decision = {"team": team, "cells": cells, "picks": picks}
			if int(event.round) > 1:
				check(event.team.size() == 4 and event.offers.size() == 4, "Round two retains team and gets per-character upgrade offers")
				verified_upgrade_rounds += 1
			if role == "a" and int(event.round) == 1:
				phase = "invalid_decisions"
				deliberate_errors = 0
				expected_errors = 3
				# Bad epoch, duplicate cell, and fabricated stats/result input.
				service.submit_decision.rpc_id(1, match_id, epoch - 1, valid_decision)
				var bad := valid_decision.duplicate(true)
				bad.cells = [12, 12, 14, 15]
				service.submit_decision.rpc_id(1, match_id, epoch, bad)
				bad = valid_decision.duplicate(true)
				bad["rating"] = 99999
				bad["winner"] = slot
				service.submit_decision.rpc_id(1, match_id, epoch, bad)
			elif role == "a":
				phase = "invalid_decisions"
				deliberate_errors = 0
				expected_errors = 2
				var bad := valid_decision.duplicate(true)
				bad.picks[bad.team[0]] = 999
				service.submit_decision.rpc_id(1, match_id, epoch, bad)
				bad = valid_decision.duplicate(true)
				bad.team[0] = "Mordrax"
				service.submit_decision.rpc_id(1, match_id, epoch, bad)
			else:
				phase = "await_lock"
				service.submit_decision.rpc_id(1, match_id, epoch, valid_decision)
		"locked":
			check(event.match_id == match_id and int(event.epoch) == epoch and phase == "await_lock", "Validated decision acknowledged")
			phase = "locked"
		"battle":
			check(phase == "locked" and event.match_id == match_id, "Battle starts only after valid lock-in")
			check(get_nodes_in_group("Characters").is_empty(), "Client never spawns authoritative combat")
			phase = "battle"
		"round_result":
			check(phase == "battle" and event.match_id == match_id and int(event.epoch) == epoch and saw_snapshot, "Authority reports natural combat result after snapshots")
			check(event.winner in [0, 1, 2] and not event.units.is_empty(), "Authority result and final unit state")
			saw_round_result = true
			verified_rounds += 1
			phase = "round_result"
		"match_result":
			check(phase == "round_result" and saw_round_result and event.mode == expected_mode and event.match_id == match_id and event.reason == "combat_result", "Match outcome came from real server combat")
			check(int(event.previous_rating) == 1000, "No fake rating accepted before ranked result")
			if expected_mode == "casual":
				check(int(event.rating) == 1000, "Casual does not affect rating")
				expected_mode = "ranked"
				phase = "queueing_ranked"
				service.enter_queue.rpc_id(1, "ranked")
			else:
				var expected := 1000
				if int(event.winner) > 0:
					expected += 16 if int(event.winner) == int(event.slot) else -16
				check(int(event.rating) == expected, "Only server's ranked result changes Elo")
				check(verified_rounds >= 2 * required_wins, "Both modes used real authority rounds")
				if required_wins >= 2:
					check(verified_upgrade_rounds >= 2, "Both modes exercised server-owned between-round decisions")
				print("LOCAL SERVICE CLIENT ", role, " PASS rank=", event.rating, " winner_slot=", event.winner, " rounds=", verified_rounds, " upgrade_rounds=", verified_upgrade_rounds)
				done = true
				_finish_client()
		_:
			check(false, "Unexpected event: " + str(event))


func _finish_client() -> void:
	# Let the reliable match result acknowledgement flush; close the actual peer
	# before exiting, rather than dropping the process while packets are in flight.
	await create_timer(0.25).timeout
	service.multiplayer.multiplayer_peer.close()
	await process_frame
	quit(0 if failures == 0 else 1)


func _snapshot_received(id: String, snapshot_epoch: int, seq: int, units: Array) -> void:
	if done or phase != "battle" or id != match_id or snapshot_epoch != epoch or seq <= sequence:
		return
	sequence = seq
	var sides := {}
	for unit in units:
		if unit.has("team") and unit.has("position") and unit.has("hp") and unit.has("max_hp"):
			sides[unit.team] = true
	if sides.has(1) and sides.has(2):
		saw_snapshot = true


func _settled(record: Dictionary) -> void:
	server_records.append(record)
	print("LOCAL SERVICE server settled ", record.mode, " result=", record.winner, " rating=", record.after)
	if server_records.size() != 2:
		return
	check(saw_mixed_queues, "Server observed both queues simultaneously without a cross-mode match")
	check(server_records[0].mode == "casual" and server_records[1].mode == "ranked", "Separate casual/ranked match records")
	check(server_records[0].before == server_records[0].after, "Casual record did not mutate rating")
	var saved = RatingStore.new()
	check(saved.open_store(rating_file) == OK and saved.state.matches.size() == 2, "Atomic results survive restart")
	var ranked: Dictionary = server_records[1]
	var before := [saved.rating("a"), saved.rating("b")]
	var retry: Dictionary = saved.settle(ranked.match_id, ranked.mode, ranked.accounts[0], ranked.accounts[1], ranked.winner, ranked.score, ranked.reason)
	check(retry.get("duplicate", false) and [saved.rating("a"), saved.rating("b")] == before, "Repeated result cannot double-award")
	check(saved.settle(ranked.match_id, ranked.mode, ranked.accounts[0], ranked.accounts[1], (int(ranked.winner) + 1) % 3, ranked.score, ranked.reason).is_empty(), "Conflicting duplicate rejected")
	check(before[0] + before[1] == 2000, "Ranked rating is conserved")
	check(service.snapshot_payload_bytes_max > 0 and service.snapshot_payload_bytes_max < 1200, "Compact snapshots below wire packet budget")
	print("LOCAL SERVICE max packed snapshot bytes=", service.snapshot_payload_bytes_max)
	finished_at = Time.get_ticks_msec() + 1500


func _process(_delta: float) -> bool:
	if started == 0 or done or not is_instance_valid(service):
		return false
	var now := Time.get_ticks_msec()
	if now - started > 180000:
		check(false, "Integration timeout, phase=" + phase)
	if role == "server" and not service.queues.casual.is_empty() and not service.queues.ranked.is_empty():
		check(service.active.is_empty(), "Mixed mode queue isolation")
		saw_mixed_queues = true
	if role == "b" and phase == "mixed_queue" and now >= mixed_wait_until:
		phase = "cancel_mixed"
		service.cancel_queue.rpc_id(1)
	if role == "server" and finished_at > 0 and now >= finished_at:
		print("LOCAL SERVICE SERVER PASS persisted both modes and idempotent ranked settlement")
		done = true
		quit(0 if failures == 0 else 1)
	return false
