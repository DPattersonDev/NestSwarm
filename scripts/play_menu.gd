extends "res://scripts/main_menu.gd"


func _ready() -> void:
	var menu := _menu_shell("PLAY")
	var buttons := VBoxContainer.new()
	buttons.add_theme_constant_override("separation", 9)
	menu.add_child(buttons)
	_add_mode(buttons, "VS AI", _on_ai_pressed, true)
	if not OS.has_feature("web") and not OS.has_feature("ios_compile_review"):
		_add_mode(buttons, "CASUAL PVP", _on_casual_pressed)
		_add_mode(buttons, "RANKED • IN DEVELOPMENT", _on_ranked_pressed)
		_add_mode(buttons, "LOCAL CUSTOM MATCH", _on_custom_pressed)
	_add_mode(buttons, "BACK", func(): get_tree().change_scene_to_file("res://Scene/MainMenu.tscn"))


func _add_mode(parent: VBoxContainer, caption: String, action: Callable, primary: bool = false) -> void:
	var button := _menu_button(caption, action, primary)
	button.custom_minimum_size.x = 310
	parent.add_child(button)


func _on_ai_pressed() -> void:
	get_tree().change_scene_to_file("res://Scene/AIChallenge.tscn")


func _on_casual_pressed() -> void:
	GameState.configure_standard_match()
	get_tree().change_scene_to_file("res://Scene/PrivatePvp.tscn")


func _on_ranked_pressed() -> void:
	get_tree().change_scene_to_file("res://Scene/Ranked.tscn")


func _on_custom_pressed() -> void:
	GameState.configure_standard_match()
	get_tree().change_scene_to_file("res://Scene/CharacterSelect.tscn")
