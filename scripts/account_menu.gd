extends "res://scripts/main_menu.gd"

var email: LineEdit
var name_input: LineEdit
var password: LineEdit
var status: Label
var panel_column: VBoxContainer
var actions: Array[Button] = []
var waiting := false
var back_button: Button

func _ready() -> void:
	var menu := _menu_shell("PLAYER ACCOUNT")
	var panel := PanelContainer.new()
	var style := _button_style(Color("#19131cee"), Color("#836347"))
	style.content_margin_left = 18
	style.content_margin_right = 18
	style.content_margin_top = 14
	style.content_margin_bottom = 14
	panel.add_theme_stylebox_override("panel", style)
	menu.add_child(panel)
	panel_column = VBoxContainer.new()
	panel_column.custom_minimum_size.x = 320
	panel_column.add_theme_constant_override("separation", 8)
	panel.add_child(panel_column)
	_build_form()
	back_button = _menu_button("BACK TO MAIN MENU", func(): get_tree().change_scene_to_file("res://Scene/MainMenu.tscn"))
	menu.add_child(back_button)
	AccountService.account_changed.connect(_on_session_changed)

func _build_form(message: String = "") -> void:
	for node in panel_column.get_children():
		panel_column.remove_child(node)
		node.queue_free()
	actions.clear()
	var info := Label.new()
	info.text = "ONLINE ACCOUNT • OPTIONAL"
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info.add_theme_color_override("font_color", Color("#ffe4ae"))
	panel_column.add_child(info)
	if AccountService.signed_in():
		var data: Dictionary = AccountService.profile()
		var player := Label.new()
		player.text = "Signed in • " + str(data.display_name) if not data.is_empty() else "Signed in • Profile unavailable"
		player.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		panel_column.add_child(player)
		var balance := Label.new()
		balance.text = "Online profile: %d XP • %d online Nectar\nOnline earning is not enabled yet." % [data.xp,data.nectar] if not data.is_empty() else "Online profile temporarily unavailable."
		balance.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		panel_column.add_child(balance)
		_add_action("REFRESH PROFILE", _on_refresh)
		_add_action("SIGN OUT", _on_sign_out)
	else:
		name_input = _field("Display name (new accounts only)", false)
		name_input.name = "DisplayName"
		name_input.max_length = 24
		email = _field("Email address", false)
		email.name = "AccountEmail"
		email.max_length = 254
		email.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_EMAIL_ADDRESS
		password = _field("Password • 10+ characters", true)
		password.name = "AccountPassword"
		password.max_length = 72
		_add_action("SIGN IN", _on_sign_in, true)
		_add_action("CREATE ACCOUNT", _on_create)
		_add_action("FORGOT PASSWORD", _on_recover)
		actions.back().disabled = not AccountService.recovery_configured()
		if not AccountService.configured():
			for action in actions:
				action.disabled = true
			password.editable = false
			email.editable = false
			name_input.editable = false
	var note := Label.new()
	note.text = "Local guest XP and Nectar stay on this device. Online balances are separate and start at zero. Account deletion is not available yet."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size.x = 320
	note.add_theme_font_size_override("font_size", 13)
	panel_column.add_child(note)
	status = Label.new()
	status.name = "AccountStatus"
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.custom_minimum_size.x = 320
	status.add_theme_font_size_override("font_size", 14)
	status.add_theme_color_override("font_color", Color("#ffe4ae"))
	status.text = message if not message.is_empty() else ("Account setup in progress. Guest play is available." if not AccountService.configured() else "Verify your email before signing in.")
	panel_column.add_child(status)

func _field(hint: String, secret: bool) -> LineEdit:
	var field := LineEdit.new()
	field.placeholder_text = hint
	field.secret = secret
	field.custom_minimum_size = Vector2(320, 48)
	field.add_theme_font_size_override("font_size", 16)
	panel_column.add_child(field)
	return field

func _add_action(caption: String, callback: Callable, primary: bool = false) -> void:
	var button := _menu_button(caption, callback, primary)
	button.custom_minimum_size.x = 320
	panel_column.add_child(button)
	actions.append(button)

func _on_session_changed() -> void:
	if not waiting:
		_build_form("Session changed. Sign in again if needed.")

func _wait_for_request() -> void:
	waiting = true
	back_button.disabled = true
	for action in actions:
		action.disabled = true
	status.text = "Connecting…"

func _finish(result: Dictionary) -> void:
	waiting = false
	back_button.disabled = false
	_build_form(str(result.get("message", "Account action unavailable.")))

func _on_sign_in() -> void:
	if waiting:
		return
	_wait_for_request()
	var address := email.text.strip_edges()
	var credential := password.text
	password.clear()
	var result: Dictionary = await AccountService.sign_in(address, credential)
	credential = ""
	_finish(result)

func _on_create() -> void:
	if waiting:
		return
	_wait_for_request()
	var address := email.text.strip_edges()
	var credential := password.text
	var display_name := name_input.text.strip_edges()
	password.clear()
	var result: Dictionary = await AccountService.create_account(address, credential, display_name)
	credential = ""
	_finish(result)

func _on_recover() -> void:
	if waiting:
		return
	_wait_for_request()
	var address := email.text.strip_edges()
	password.clear()
	_finish(await AccountService.request_password_recovery(address))

func _on_refresh() -> void:
	if waiting:
		return
	_wait_for_request()
	_finish(await AccountService.reload_profile())

func _on_sign_out() -> void:
	if waiting:
		return
	_wait_for_request()
	_finish(await AccountService.sign_out())
