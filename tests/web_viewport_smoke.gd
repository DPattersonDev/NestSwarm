extends SceneTree
const WebViewport = preload("res://scripts/web_viewport.gd")
var failures := 0

func check(ok: bool, detail: String) -> void:
	if not ok:
		failures += 1
		push_error(detail)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	check(WebViewport.is_short(340, 1020), "844x340 CSS, 2532x1020 DPR3 must take mobile path")
	check(WebViewport.is_short(320, 1280), "CSS 320 px must beat DPR4 framebuffer")
	check(not WebViewport.is_short(768, 2304), "CSS 768 px selects non-short landscape")
	check(not WebViewport.is_short(600, 1800), "CSS height 600 boundary")
	check(WebViewport.is_short(599.5, 1798), "CSS fractional short height")
	check(WebViewport.is_short(-1, 340), "Fallback for unavailable bridge")
	check(not WebViewport.is_short(-1, 1020), "Unavailable bridge preserves existing framebuffer fallback")
	check(ProjectSettings.get_setting("display/window/handheld/orientation") == DisplayServer.SCREEN_SENSOR_LANDSCAPE, "Native mobile uses sensor landscape")
	root.size = Vector2i(844, 340)
	change_scene_to_file("res://Scene/MainMenu.tscn")
	await scene_changed
	await process_frame
	var dbg := "--mobile-home-test" in OS.get_cmdline_user_args()
	var mobile: bool = current_scene._mobile_web_home_or_play()
	check(mobile == dbg, "Native headless short window only uses mobile with debug test flag")
	var bg = current_scene.get_node("Background")
	check(bg.stretch_mode == (TextureRect.STRETCH_KEEP_ASPECT_CENTERED if dbg else TextureRect.STRETCH_KEEP_ASPECT_COVERED), "Home art fit; original native cover preserved")
	check((current_scene.get_node_or_null("MobileArtMat") != null) == dbg, "Dark mat only on mobile")
	print("Web viewport smoke failures=", failures, ", mobile=", mobile)
	quit(1 if failures else 0)
