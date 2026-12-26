extends "res://scripts/main_menu.gd"


func _ready() -> void:
	var menu := _menu_shell("RANKED")
	var panel := PanelContainer.new()
	var style := _button_style(Color("#19131cee"), Color("#836347"))
	style.content_margin_left = 24
	style.content_margin_right = 24
	style.content_margin_top = 20
	style.content_margin_bottom = 20
	panel.add_theme_stylebox_override("panel", style)
	menu.add_child(panel)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	panel.add_child(column)
	var status := Label.new()
	status.text = "Ranked matchmaking is in development."
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status.add_theme_font_size_override("font_size", 19)
	status.add_theme_color_override("font_color", Color("#ffe4ae"))
	column.add_child(status)

	var detail := Label.new()
	detail.text = "Competitive matches will require an online matchmaking and verified results service. Private casual matches do not affect rank."
	detail.custom_minimum_size.x = 320
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	detail.add_theme_color_override("font_color", Color("#f2dcb8"))
	column.add_child(detail)

	var find_match := _menu_button("FIND MATCH • UNAVAILABLE", func(): pass)
	find_match.disabled = true
	find_match.custom_minimum_size.x = 310
	column.add_child(find_match)
	menu.add_child(_menu_button("BACK", func(): get_tree().change_scene_to_file("res://Scene/PlayMenu.tscn")))
