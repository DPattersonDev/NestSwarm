extends "res://scripts/main_menu.gd"

var summary: Label
var action: Button
var status: Label

func _ready() -> void:
	var menu := _menu_shell("STORE")
	_add_profile_summary(menu)
	summary = menu.find_child("ProfileSummary", true, false)
	var panel := PanelContainer.new()
	var style := _button_style(Color("#19131cee"), Color("#836347"))
	style.content_margin_left = 24
	style.content_margin_right = 24
	style.content_margin_top = 18
	style.content_margin_bottom = 18
	panel.add_theme_stylebox_override("panel", style)
	menu.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 9)
	panel.add_child(column)
	var message := Label.new()
	message.text = "REVIEW CONCEPT • GUEST / LOCAL NECTAR\nVESPER vs CARAPHEX\n\nPosition Veyra, Melora, Tharos and Aurex\nagainst Brontis and Kharvos up front; Aurelia and Ignivar behind.\nOne replayable round.\nNo XP, Nectar, rank or online rewards."
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message.add_theme_font_size_override("font_size", 16)
	message.add_theme_color_override("font_color", Color("#f2dcb8"))
	column.add_child(message)
	action = _menu_button("", _activate_contract, true)
	action.custom_minimum_size.x = 310
	column.add_child(action)
	status = Label.new()
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(status)
	var note := Label.new()
	note.text = "REAL-MONEY PURCHASES • UNAVAILABLE\nOnline wallet is separate and unaffected."
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.add_theme_font_size_override("font_size", 13)
	note.add_theme_color_override("font_color", Color("#f2dcb8"))
	column.add_child(note)
	_refresh()
	menu.add_child(_menu_button("BACK", func(): get_tree().change_scene_to_file("res://Scene/MainMenu.tscn")))

func _refresh() -> void:
	var p := PlayerProfile.progress()
	summary.text = "GUEST / LOCAL   •   LEVEL %d   •   %d NECTAR" % [p.level, p.nectar] if p.available else "GUEST / LOCAL PROFILE UNAVAILABLE"
	action.text = "PLAY TRIAL • OWNED" if PlayerProfile.owns_review_contract() else "UNLOCK TRIAL • 100 LOCAL NECTAR"
	action.disabled = not p.available or (not PlayerProfile.owns_review_contract() and p.nectar < PlayerProfile.REVIEW_CONTRACT_COST)
	status.text = "Permanent local unlock; replay without charge." if PlayerProfile.owns_review_contract() else ("Earn local Nectar in VS AI or explore Characters." if action.disabled else "One-time local unlock. Review/test price only.")

func _activate_contract() -> void:
	if PlayerProfile.owns_review_contract():
		if GameState.start_review_contract():
			get_tree().change_scene_to_file("res://Scene/Placement.tscn")
		return
	var result := PlayerProfile.unlock_review_contract()
	_refresh()
	if result not in ["unlocked", "already_owned"]:
		status.text = "Unlock failed. No local Nectar was deducted."
