extends Node
## Keep existing Control scenes in a native-handheld safe frame.
## A separate native battle canvas/HUD mapping handles the Node2D battle.
const ViewportLayout = preload("res://scripts/web_viewport.gd")
func _ready() -> void:
	if not ViewportLayout.is_native_handheld() and not ViewportLayout.simulated_native_phone():
		return
	get_tree().scene_changed.connect(_fit_scene)
	get_tree().root.size_changed.connect(func(): _fit_scene.call_deferred())

func _fit_scene() -> void:
	var scene = get_tree().current_scene
	if scene is Control:
		fit_control(scene)

static func fit_control(scene: Control) -> void:
	var viewport := scene.get_viewport_rect()
	var safe := ViewportLayout.safe_viewport_rect(viewport)
	var frame := ViewportLayout.safe_frame_transform(viewport, safe)
	scene.pivot_offset = Vector2.ZERO
	scene.scale = frame.get_scale()
	scene.position = frame.origin
