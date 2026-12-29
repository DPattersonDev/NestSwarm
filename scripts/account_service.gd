extends Node
## Supabase Auth client for the optional online account.
## Guest XP/Nectar never leaves PlayerProfile; no client-side balance mutations.
signal account_changed
var _url := ""
var _key := ""
var _enabled := false
var _busy := false
var _access := ""
var _expires_at := 0
var _user_id := ""
var _profile: Dictionary = {}
var _identity_connected := false

func _ready() -> void:
	_url = str(ProjectSettings.get_setting("nestswarm/account_url", "")).trim_suffix("/")
	_key = str(ProjectSettings.get_setting("nestswarm/account_publishable_key", ""))
	_enabled = bool(ProjectSettings.get_setting("nestswarm/account_requests_enabled", false)) and _valid_config(_url, _key)

func _valid_config(url: String, key: String) -> bool:
	var host := RegEx.new()
	host.compile("^https://[a-z0-9]+\\.supabase\\.co$")
	var pub := RegEx.new()
	pub.compile("^sb_publishable_[a-zA-Z0-9_-]+$")
	return host.search(url) != null and pub.search(key) != null

func configured() -> bool:
	return _enabled

# Separate launch gate: only enable after a first-party HTTPS recovery page
# and mail delivery have been verified. No recovery token is accepted by the game.
func recovery_configured() -> bool:
	return configured() and bool(ProjectSettings.get_setting("nestswarm/account_recovery_enabled", false))

func request_password_recovery(email: String) -> Dictionary:
	if not recovery_configured() or _busy or signed_in():
		return _error("Password recovery is not available yet.")
	if not _valid_email(email):
		return _error("Enter your email address.")
	_busy = true
	var result := await _request("/auth/v1/recover", HTTPClient.METHOD_POST, {"email": email})
	_busy = false
	if int(result.get("code", 0)) in [0, 429] or int(result.get("code", 0)) >= 500:
		return _fail_for(result, "Password recovery is temporarily unavailable.")
	# Do not distinguish existing accounts from unknown addresses.
	return {"ok": true, "message": "If the address can receive a recovery link, check your email. Complete the reset on the official NestSwarm account page, then return here and sign in."}

func signed_in() -> bool:
	return _identity_connected and not _access.is_empty() and Time.get_ticks_msec() < _expires_at

func profile() -> Dictionary:
	return _profile.duplicate(true) if signed_in() else {}

func _process(_delta: float) -> void:
	# Volatile session, no refresh token persists. Re-authenticate after expiry.
	if not _access.is_empty() and Time.get_ticks_msec() >= _expires_at:
		_clear()
		account_changed.emit()

func _clear() -> void:
	_access = ""
	_expires_at = 0
	_user_id = ""
	_profile.clear()
	_identity_connected = false

func valid_display_name(name: String) -> bool:
	var pattern := RegEx.new()
	pattern.compile("^[A-Za-z0-9_]{3,24}$")
	return pattern.search(name) != null

func _valid_email(email: String) -> bool:
	return email.length() <= 254 and email.count("@") == 1 and not email.contains(" ") and email.get_slice("@", 0).length() > 0 and email.get_slice("@", 1).contains(".")

func _error(message: String) -> Dictionary:
	return {"ok": false, "message": message}

func _fail_for(result: Dictionary, fallback: String) -> Dictionary:
	if int(result.get("code", 0)) == 429:
		return _error("Too many attempts. Wait and try again.")
	if int(result.get("code", 0)) == 0:
		return _error("Cannot connect to account service. Guest play remains available.")
	var body = result.get("data")
	if body is Dictionary and body.get("error_code") == "email_not_confirmed":
		return _error("Confirm your email using the verification link, then sign in.")
	return _error(fallback)

func create_account(email: String, password: String, display_name: String) -> Dictionary:
	if not configured() or _busy or signed_in():
		return _error("Account service is not available for this request.")
	if not _valid_email(email) or password.length() < 10 or password.length() > 72 or not valid_display_name(display_name):
		return _error("Use a valid email, 3–24 letters/numbers/underscores, and a 10–72 character password.")
	_busy = true
	var result := await _request("/auth/v1/signup", HTTPClient.METHOD_POST, {"email": email, "password": password, "data": {"display_name": display_name}})
	_busy = false
	if not result.get("ok", false) and int(result.get("code", 0)) not in [400, 422]:
		return _fail_for(result, "Account service unavailable. Please try again later.")
	# Do not accept any session from signup, even if backend autoconfirm was
	# mistakenly enabled. Supabase hosted confirmation must be verified separately.
	return {"ok": true, "message": "If registration was accepted, check your email for its verification link. Return and sign in after confirming. If no email arrives, check your details or try signing in."}

func sign_in(email: String, password: String) -> Dictionary:
	if not configured() or _busy or signed_in():
		return _error("Account service is not available for this request.")
	if not _valid_email(email) or password.is_empty() or password.length() > 72:
		return _error("Enter your email and password.")
	_busy = true
	var result := await _request("/auth/v1/token?grant_type=password", HTTPClient.METHOD_POST, {"email": email, "password": password})
	if not result.get("ok", false):
		_busy = false
		return _fail_for(result, "Sign-in failed. Check credentials.")
	var session = result.get("data")
	if not session is Dictionary or not session.get("access_token") is String or session.access_token.is_empty() or not session.get("user") is Dictionary or not session.get("expires_in") is float and not session.get("expires_in") is int:
		_busy = false
		return _error("Account service returned an invalid session.")
	var user: Dictionary = session.user
	var expires: int = int(session.expires_in)
	# Confirmed email is a server-returned Auth field, never user_metadata.
	if not user.get("email_confirmed_at") is String or user.email_confirmed_at.is_empty() or not user.get("id") is String or not _valid_uuid(user.id) or expires <= 0 or expires > 86400:
		_busy = false
		return _error("Email confirmation is required before sign-in.")
	_access = session.access_token
	_expires_at = Time.get_ticks_msec() + expires * 1000
	_user_id = user.id
	# Confirm identity via authenticated user endpoint before exposing profile.
	var identity := await _request("/auth/v1/user", HTTPClient.METHOD_GET, {}, _access)
	var verified = identity.get("data")
	if not identity.get("ok", false) or not verified is Dictionary or verified.get("id") != _user_id or not verified.get("email_confirmed_at") is String or verified.email_confirmed_at.is_empty() or _access.is_empty():
		_clear()
		_busy = false
		return _error("Could not verify signed-in identity. Please sign in again.")
	_identity_connected = true
	var loaded := await _read_profile()
	_busy = false
	account_changed.emit()
	if not loaded:
		return {"ok": true, "message": "Signed in, but the online profile is temporarily unavailable."}
	return {"ok": true, "message": "Signed in. Online progression is separate from local play."}

func _valid_uuid(id: String) -> bool:
	var pattern := RegEx.new()
	pattern.compile("^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$")
	return pattern.search(id) != null

func reload_profile() -> Dictionary:
	if not signed_in() or _busy:
		return _error("Sign in first.")
	_busy = true
	var loaded := await _read_profile()
	_busy = false
	account_changed.emit()
	return {"ok": loaded, "message": "Online profile refreshed." if loaded else "Online profile is unavailable. Try again."}

func _read_profile() -> bool:
	_profile.clear()
	if not signed_in():
		return false
	var result := await _request("/rest/v1/player_profiles?select=id,display_name,online_xp,online_nectar&id=eq." + _user_id, HTTPClient.METHOD_GET, {}, _access)
	var rows = result.get("data")
	if not signed_in() or not result.get("ok", false) or not rows is Array or rows.size() != 1 or not rows[0] is Dictionary or rows[0].get("id") != _user_id:
		return false
	var row: Dictionary = rows[0]
	if not row.get("display_name") is String or not valid_display_name(row.display_name) or not _balance_valid(row.get("online_xp")) or not _balance_valid(row.get("online_nectar")):
		return false
	_profile = {"display_name": row.display_name, "xp": int(row.online_xp), "nectar": int(row.online_nectar)}
	return true

func _balance_valid(value: Variant) -> bool:
	return (value is int or value is float) and value >= 0 and value < 9007199254740992.0 and value == int(value)

func sign_out() -> Dictionary:
	if _busy:
		return _error("Wait for the current account request.")
	var token := _access
	_clear()
	account_changed.emit()
	if token.is_empty():
		return {"ok": true, "message": "Signed out on this device."}
	_busy = true
	var result := await _request("/auth/v1/logout?scope=local", HTTPClient.METHOD_POST, {}, token)
	_busy = false
	return {"ok": true, "message": "Signed out." if result.get("ok", false) else "Signed out on this device. Server sign-out could not be confirmed."}

## Only fixed Supabase paths are called. Publishable key is the application
## identifier; the user's access token is the Authorization header. No logs.
func _request(path: String, method: HTTPClient.Method, payload: Dictionary, token: String = "") -> Dictionary:
	if not configured() or not _valid_config(_url, _key):
		return {"ok": false, "code": 0}
	var request := HTTPRequest.new()
	request.timeout = 15.0
	request.max_redirects = 0
	request.body_size_limit = 1024 * 1024
	add_child(request)
	var headers := PackedStringArray(["apikey: " + _key, "Accept: application/json"])
	if not token.is_empty():
		headers.append("Authorization: Bearer " + token)
	if method != HTTPClient.METHOD_GET:
		headers.append("Content-Type: application/json")
	var started := request.request(_url + path, headers, method, JSON.stringify(payload) if method != HTTPClient.METHOD_GET else "")
	if started != OK:
		request.queue_free()
		return {"ok": false, "code": 0}
	var completed: Array = await request.request_completed
	request.queue_free()
	var code: int = int(completed[1])
	if completed[0] != HTTPRequest.RESULT_SUCCESS:
		return {"ok": false, "code": 0}
	var body: PackedByteArray = completed[3]
	var parsed = JSON.parse_string(body.get_string_from_utf8()) if not body.is_empty() else null
	return {"ok": code >= 200 and code < 300, "code": code, "data": parsed}
