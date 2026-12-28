extends "res://scripts/main_menu.gd"


func _ready() -> void:
	var menu := _menu_shell("STORE")
	_add_profile_summary(menu)
	var panel := PanelContainer.new()
	var style := _button_style(Color("#19131cee"), Color("#836347"))
	style.content_margin_left = 30
	style.content_margin_right = 30
	style.content_margin_top = 24
	style.content_margin_bottom = 24
	panel.add_theme_stylebox_override("panel", style)
	menu.add_child(panel)

	var message := Label.new()
	message.text = "LOCAL NECTAR SHOP\nGuest balance stays on this device.\nNo items available yet.\n\nREAL-MONEY PURCHASES\nNot available in this local preview."
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message.add_theme_font_size_override("font_size", 16)
	message.add_theme_color_override("font_color", Color("#f2dcb8"))
	panel.add_child(message)

	menu.add_child(_menu_button("BACK", func(): get_tree().change_scene_to_file("res://Scene/MainMenu.tscn")))
