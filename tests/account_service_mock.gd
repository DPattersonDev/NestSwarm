extends "res://scripts/account_service.gd"
## Deliberately synthetic protocol fixtures. Never contacts the real service.
var responses: Array[Dictionary] = []
var calls: Array[Dictionary] = []

func configured() -> bool:
	return true

func recovery_configured() -> bool:
	return true

func _request(path: String, method: HTTPClient.Method, payload: Dictionary, token: String = "") -> Dictionary:
	calls.append({"path": path, "method": method, "payload": payload.duplicate(true), "token": token})
	await get_tree().process_frame
	return responses.pop_front() if not responses.is_empty() else {"ok": false, "code": 0}
