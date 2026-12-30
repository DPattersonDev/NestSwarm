extends Control

const BUTTON_SIZE := Vector2(270, 48)
const PACE_OPTIONS := [1.0, 0.85, 0.75]
var pace_picker: OptionButton
const OPTIONS := [
	{"id": "easy", "name": "EASY", "detail": "Choose your opponent. No AI upgrades."},
	{"id": "medium", "name": "MEDIUM", "detail": "Random opponent. Uses upgrades, keeps its team."},
	{"id": "hard", "name": "HARD", "detail": "Random opponent. Strategic upgrades and sacrifices."},
	{"id": "extreme", "name": "EXTREME", "detail": "Builds a counter-team and makes deliberate decisions."}
]

func _ready() -> void:
	var phone_web := preload("res://scripts/web_viewport.gd").use_short_layout()
	var native_phone := phone_web and (preload("res://scripts/web_viewport.gd").is_native_handheld() or preload("res://scripts/web_viewport.gd").simulated_native_phone())
	var background := ColorRect.new()
	background.color = Color("#171e2b")
	add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(1040, 560) if phone_web else Vector2(560, 560)
	center.add_child(panel)

	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 12)
	panel.add_child(column)

	var title := Label.new()
	title.text = "PLAY VS AI"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 34)
	title.add_theme_color_override("font_color", Color("#ffe4ae"))
	column.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "Best of 7 • First to 4 round wins\nChoose an opponent difficulty"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 24 if phone_web else 16)
	column.add_child(subtitle)

	var pace_label := Label.new()
	pace_label.text = "COMBAT PACE (PREVIEW)"
	pace_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pace_label.add_theme_font_size_override("font_size", 24 if phone_web else 15)
	column.add_child(pace_label)
	pace_picker = OptionButton.new()
	pace_picker.name = "CombatPacePicker"
	pace_picker.custom_minimum_size = Vector2(440, 100 if native_phone else 68) if phone_web else Vector2(BUTTON_SIZE.x, 34)
	if phone_web:
		pace_picker.add_theme_font_size_override("font_size", 26)
	pace_picker.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	pace_picker.add_item("100% • Normal")
	pace_picker.add_item("85% • Slower")
	pace_picker.add_item("75% • Slower")
	pace_picker.select(0)
	column.add_child(pace_picker)
	var pace_note := Label.new()
	pace_note.text = "Offline battles only. Planning timers stay normal."
	pace_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pace_note.add_theme_font_size_override("font_size", 20 if phone_web else 13)
	column.add_child(pace_note)

	var option_parent: Container = column
	if phone_web:
		var grid := GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 12)
		grid.add_theme_constant_override("v_separation", 12)
		grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		column.add_child(grid)
		option_parent = grid
	for option in OPTIONS:
		var button := Button.new()
		button.text = option.name + "\n" + option.detail
		button.custom_minimum_size = Vector2(500, 100) if phone_web else BUTTON_SIZE
		button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		button.add_theme_font_size_override("font_size", 23 if phone_web else 15)
		button.pressed.connect(_on_difficulty_selected.bind(option.id))
		option_parent.add_child(button)

	var back := Button.new()
	back.text = "BACK TO PLAY"
	back.custom_minimum_size = Vector2(400, 100 if native_phone else 80) if phone_web else BUTTON_SIZE
	if phone_web:
		back.add_theme_font_size_override("font_size", 25)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back.pressed.connect(func(): get_tree().change_scene_to_file("res://Scene/PlayMenu.tscn"))
	column.add_child(back)

func _on_difficulty_selected(difficulty: String) -> void:
	var preview_pace: float = PACE_OPTIONS[pace_picker.selected] if is_instance_valid(pace_picker) else 1.0
	GameState.configure_ai_challenge(difficulty, preview_pace)
	get_tree().change_scene_to_file("res://Scene/CharacterSelect.tscn")
