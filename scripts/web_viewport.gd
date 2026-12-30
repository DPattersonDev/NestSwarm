extends RefCounted
## Browser rendering may have a larger framebuffer than the actual touch
## viewport. Mobile decisions use CSS pixels, not the canvas backing size.
const SHORT_HEIGHT := 600.0

static func is_short(css_height: float, backing_height: float) -> bool:
	return (css_height if css_height > 0.0 else backing_height) < SHORT_HEIGHT

static func use_short_layout(debug_flag: String = "") -> bool:
	var backing_height := float(DisplayServer.window_get_size().y)
	if OS.has_feature("web"):
		var browser = JavaScriptBridge.get_interface("window")
		if browser != null:
			# innerHeight is CSS px, independent of canvas pixel ratio.
			var css_height := float(browser.innerHeight)
			var visual_viewport = browser.visualViewport
			if visual_viewport != null and float(visual_viewport.height) > 0.0:
				css_height = minf(css_height, float(visual_viewport.height))
			return is_short(css_height, backing_height)
		# Only for an unavailable bridge, preserve the previous fallback.
		return is_short(-1.0, backing_height)
	# Keep normal desktop behavior unchanged. Existing debug-only flags still
	# allow native test scenes to exercise their mobile path.
	return not debug_flag.is_empty() and OS.is_debug_build() and debug_flag in OS.get_cmdline_user_args() and is_short(-1.0, backing_height)
