extends SceneTree
const MOCK = preload("res://tests/account_service_mock.gd")
const USER_ID := "01020304-0506-0708-090a-0b0c0d0e0f10"
const OTHER_ID := "01020304-0506-0708-090a-0b0c0d0e0f11"
var failures := 0
var service: Node

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func button(node: Node, caption: String) -> Button:
	if node is Button and node.text == caption:
		return node
	for child in node.get_children():
		var result := button(child, caption)
		if result != null:
			return result
	return null

func label_contains(node: Node, snippet: String) -> bool:
	if node is Label and node.text.contains(snippet):
		return true
	for child in node.get_children():
		if label_contains(child, snippet):
			return true
	return false

func fixture(ok: bool, code: int, data = null) -> Dictionary:
	return {"ok": ok, "code": code, "data": data}

func session(verified: bool = true) -> Dictionary:
	return {"access_token": "mock_access_token", "refresh_token": "mock_unused_refresh", "expires_in": 3600, "user": {"id": USER_ID, "email_confirmed_at": "2026-12-28T00:00:00Z" if verified else null}}

func click(caption: String) -> void:
	var action := button(current_scene, caption)
	check(action != null and not action.disabled, "Button available: " + caption)
	if action != null and not action.disabled:
		action.pressed.emit()
	for _i in range(15):
		await process_frame

func fill() -> void:
	current_scene.find_child("DisplayName", true, false).text = "TestBee"
	current_scene.find_child("AccountEmail", true, false).text = "fixture@example.invalid"
	var password: LineEdit = current_scene.find_child("AccountPassword", true, false)
	check(password.secret, "Password field masked")
	password.text = "mock-pass-12345"

func run() -> void:
	root.size = Vector2i(1152, 760)
	await process_frame
	service = root.get_node("AccountService")
	var offline_before: Dictionary = root.get_node("PlayerProfile").progress()
	check(not service.configured(), "Real account requests disabled pending launch configuration")
	check(not service._valid_config("http://abc.supabase.co", "sb_publishable_fake") and not service._valid_config("https://example.com", "sb_publishable_fake") and not service._valid_config("https://abc.supabase.co", "sb_secret_fake"), "Reject insecure URL, arbitrary host and secret key")
	check(service._valid_config("https://abc.supabase.co", "sb_publishable_fixture"), "Publishable HTTPS configuration accepted")
	change_scene_to_file("res://Scene/MainMenu.tscn")
	for _i in range(3):
		await process_frame
	await click("PLAYER ACCOUNT")
	check(current_scene.scene_file_path == "res://Scene/AccountMenu.tscn", "Real menu navigation")
	check(label_contains(current_scene, "Local guest XP and Nectar"), "Distinct wallet explanation visible")
	check(button(current_scene, "CREATE ACCOUNT").disabled and button(current_scene, "SIGN IN").disabled and button(current_scene, "FORGOT PASSWORD").disabled, "Unconfigured flow refuses requests")
	await click("BACK TO MAIN MENU")
	check(button(current_scene, "PLAY") != null, "Guest play remains accessible")
	# Inject explicit mock at the same autoload node; actual GUI and service
	# validation/session logic are used, but transport responses are fixtures.
	service.set_script(MOCK)
	await click("PLAYER ACCOUNT")
	check(button(current_scene,"SIGN IN") != null, "Mock-configured real GUI")
	fill()
	service.responses.append(fixture(true, 200, {}))
	await click("FORGOT PASSWORD")
	check(not service.signed_in() and service.calls.back().path == "/auth/v1/recover" and service.calls.back().payload == {"email":"fixture@example.invalid"}, "Recovery uses email only, no session")
	var recovery_note: String = current_scene.find_child("AccountStatus", true, false).text
	fill()
	service.responses.append(fixture(false, 422, {"error_code":"user_not_found"}))
	await click("FORGOT PASSWORD")
	check(current_scene.find_child("AccountStatus", true, false).text == recovery_note, "Recovery is non-enumerating")
	fill()
	service.responses.append(fixture(false, 429))
	await click("FORGOT PASSWORD")
	check(current_scene.find_child("AccountStatus", true, false).text.contains("Too many attempts"), "Recovery rate limit visible")
	fill()
	service.responses.append(fixture(true, 200, session()))
	await click("CREATE ACCOUNT")
	check(not service.signed_in(), "Signup session ignored, confirmation required")
	check(service.calls.back().path == "/auth/v1/signup" and service.calls.back().payload.data.display_name == "TestBee", "Correct signup REST JSON path")
	check(current_scene.find_child("AccountStatus", true, false).text.contains("verification link"), "Verification instructions visible")
	check(current_scene.find_child("AccountPassword", true, false).text.is_empty(), "Password cleared after signup")
	var signup_note: String = current_scene.find_child("AccountStatus", true, false).text
	fill()
	service.responses.append(fixture(false, 422, {"error_code":"user_already_exists"}))
	await click("CREATE ACCOUNT")
	check(current_scene.find_child("AccountStatus", true, false).text == signup_note and not service.signed_in(), "Signup duplicate does not reveal account existence")
	fill()
	service.responses.append(fixture(false, 400, {"error_code":"email_not_confirmed"}))
	await click("SIGN IN")
	check(not service.signed_in() and current_scene.find_child("AccountStatus", true, false).text.contains("Confirm your email"), "Unconfirmed login handled")
	fill()
	service.responses.append(fixture(true, 200, session(false)))
	await click("SIGN IN")
	check(not service.signed_in(), "Unverified session even if returned by backend refused")
	fill()
	service.responses.append(fixture(false, 429))
	await click("SIGN IN")
	check(current_scene.find_child("AccountStatus", true, false).text.contains("Too many attempts"), "Rate limit visible")
	fill()
	service.responses.append(fixture(true, 200, session()))
	service.responses.append(fixture(true, 200, {"id": USER_ID,"email_confirmed_at":"2026-12-28"}))
	service.responses.append(fixture(true, 200, [{"id":USER_ID,"display_name":"TestBee","online_xp":0,"online_nectar":0}]))
	await click("SIGN IN")
	check(service.signed_in() and service.profile().display_name == "TestBee", "Verified user/password/read-only self profile")
	check(service.calls[-3].path == "/auth/v1/token?grant_type=password" and service.calls[-2].path == "/auth/v1/user", "Password endpoint then server identity check")
	check(service.calls.back().path.contains("id=eq." + USER_ID) and service.calls.back().token == "mock_access_token" and service.calls.back().method == HTTPClient.METHOD_GET, "Profile read scoped and authorized")
	check(service.profile().nectar == 0 and root.get_node("PlayerProfile").progress() == offline_before, "Offline wallet never imported")
	check(button(current_scene, "SIGN OUT") != null and label_contains(current_scene, "0 online Nectar"), "Actual signed-in screen has explicit online wallet")
	service.responses.append(fixture(true, 200, [{"id":OTHER_ID,"display_name":"WrongBee","online_xp":99,"online_nectar":99}]))
	await click("REFRESH PROFILE")
	check(service.profile().is_empty() and service.signed_in(), "Cross-user profile response rejected")
	service.responses.append(fixture(false, 0))
	await click("SIGN OUT")
	check(not service.signed_in() and service.profile().is_empty(), "Local credentials cleared even if server logout fails")
	check(current_scene.find_child("AccountStatus", true, false).text.contains("could not be confirmed"), "Honest remote logout failure")
	check(service.calls.back().path == "/auth/v1/logout?scope=local", "Local-session server logout endpoint")
	# Successful sign-in again, then force elapsed expiration without credential storage.
	fill()
	service.responses.append(fixture(true, 200, session()))
	service.responses.append(fixture(true, 200, {"id":USER_ID,"email_confirmed_at":"2026-12-28"}))
	service.responses.append(fixture(true, 200, [{"id":USER_ID,"display_name":"TestBee","online_xp":0,"online_nectar":0}]))
	await click("SIGN IN")
	service._expires_at = 0
	await process_frame
	await process_frame
	check(not service.signed_in() and service.profile().is_empty() and button(current_scene, "SIGN IN") != null, "Expired session cleared; UI returns to sign-in")
	print("ACCOUNT_PROTOCOL_MOCK failures=", failures, " transport_calls=", service.calls.size(), " (NO live requests)")
	quit(0 if failures == 0 else 1)
