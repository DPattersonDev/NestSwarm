extends SceneTree
## Run explicitly in a dedicated process, not from the public-facing Play menu.
const Service = preload("res://scripts/pvp_service/service.gd")


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	var account_file := ""
	var rating_file := ""
	var port := Service.PORT
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--accounts="):
			account_file = argument.trim_prefix("--accounts=")
		elif argument.begins_with("--ratings="):
			rating_file = argument.trim_prefix("--ratings=")
		elif argument.begins_with("--port="):
			port = int(argument.trim_prefix("--port="))
	if account_file.is_empty() or rating_file.is_empty():
		push_error("Provide --accounts=<local JSON> and --ratings=<local JSON path>.")
		quit(1)
		return
	var file := FileAccess.open(account_file, FileAccess.READ)
	if file == null:
		push_error("Cannot open local account configuration.")
		quit(1)
		return
	var accounts = JSON.parse_string(file.get_as_text())
	file.close()
	if not accounts is Dictionary:
		push_error("Invalid local account configuration.")
		quit(1)
		return
	var service := Service.new()
	service.name = "PvpService"
	root.add_child(service)
	var error := service.start_server(accounts, rating_file, port)
	if error != OK:
		push_error("Local PvP service unavailable: %s" % error_string(error))
		quit(1)
		return
	print("LOCAL PVP READY (loopback only) port=", port)
