extends Control

const BUTTON_SIZE := Vector2(270, 48)
const OPTIONS := [
	{"id": "easy", "name": "EASY", "detail": "Choose your opponent. No AI upgrades."},
	{"id": "medium", "name": "MEDIUM", "detail": "Random opponent. Uses upgrades, keeps its team."},
	{"id": "hard", "name": "HARD", "detail": "Random opponent. Strategic upgrades and sacrifices."},
	{"id": "extreme", "name": "EXTREME", "detail": "Builds a counter-team and makes deliberate decisions."}
]

func _ready() -> void:
	var background := ColorRect.new()
	background.color = Color("#171e2b")
	add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(560, 560)
	center.add_child(panel)

	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 12)
	panel.add_child(column)

	var title := Label.new()
	title.text = "AI CHALLENGE"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 34)
	title.add_theme_color_override("font_color", Color("#ffe4ae"))
	column.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "Best of 7 • First to 4 round wins\nChoose an opponent difficulty"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 16)
	column.add_child(subtitle)

	for option in OPTIONS:
		var button := Button.new()
		button.text = option.name + "\n" + option.detail
		button.custom_minimum_size = BUTTON_SIZE
		button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		button.add_theme_font_size_override("font_size", 15)
		button.pressed.connect(_on_difficulty_selected.bind(option.id))
		column.add_child(button)

	var back := Button.new()
	back.text = "BACK TO MAIN MENU"
	back.custom_minimum_size = BUTTON_SIZE
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back.pressed.connect(func(): get_tree().change_scene_to_file("res://Scene/MainMenu.tscn"))
	column.add_child(back)

func _on_difficulty_selected(difficulty: String) -> void:
	GameState.configure_ai_challenge(difficulty)
	get_tree().change_scene_to_file("res://Scene/CharacterSelect.tscn")
