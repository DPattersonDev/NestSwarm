extends RefCounted
## Phone decisions use CSS pixels on Web and logical screen points on native.
## A high-DPI framebuffer is not physical touch geometry.
const SHORT_HEIGHT := 600.0

static func is_short(css_height: float, backing_height: float) -> bool:
	return (css_height if css_height > 0.0 else backing_height) < SHORT_HEIGHT

static func is_native_handheld() -> bool:
	return OS.has_feature("ios") or OS.has_feature("android")

static func is_native_phone(pixel_size: Vector2, screen_scale: float) -> bool:
	if pixel_size.x <= 0.0 or pixel_size.y <= 0.0:
		return false
	var logical_size := pixel_size / maxf(1.0, screen_scale)
	# Use the shorter dimension to survive either landscape direction or a
	# transient size report before the forced orientation takes effect.
	return minf(logical_size.x, logical_size.y) < SHORT_HEIGHT

static func simulated_native_phone() -> bool:
	return OS.is_debug_build() and "--native-phone-test" in OS.get_cmdline_user_args()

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
	if is_native_handheld():
		var pixels := Vector2(DisplayServer.window_get_size())
		if pixels.x <= 0.0 or pixels.y <= 0.0:
			pixels = Vector2(DisplayServer.screen_get_size())
		return is_native_phone(pixels, DisplayServer.screen_get_scale())
	if simulated_native_phone():
		return is_native_phone(Vector2(2532, 1170), 3.0)
	# Keep normal desktop behavior unchanged. Existing debug-only flags still
	# allow native test scenes to exercise their mobile path.
	return not debug_flag.is_empty() and OS.is_debug_build() and debug_flag in OS.get_cmdline_user_args() and is_short(-1.0, backing_height)

# DisplayServer's native safe region is physical display pixels; Godot's
# canvas may use different logical dimensions. Translate the intersection
# into the viewport's existing coordinate space, not world combat positions.
static func map_safe_rect(window_px: Rect2, display_safe_px: Rect2, viewport: Rect2) -> Rect2:
	if window_px.size.x <= 0.0 or window_px.size.y <= 0.0:
		return viewport
	var visible := window_px.intersection(display_safe_px)
	if visible.size.x < window_px.size.x * 0.5 or visible.size.y < window_px.size.y * 0.5:
		# An empty or stale platform measurement should not collapse the UI.
		return viewport
	var ratio := viewport.size / window_px.size
	return Rect2(viewport.position + (visible.position - window_px.position) * ratio, visible.size * ratio)

static func safe_viewport_rect(viewport: Rect2) -> Rect2:
	if simulated_native_phone():
		# Model 44pt left/right and 21pt home-indicator insets on 844x390.
		return map_safe_rect(Rect2(0, 0, 2532, 1170), Rect2(132, 0, 2268, 1107), viewport)
	if not is_native_handheld():
		return viewport
	var window_px := Rect2(Vector2(DisplayServer.window_get_position()), Vector2(DisplayServer.window_get_size()))
	var safe_px := Rect2(DisplayServer.get_display_safe_area())
	return map_safe_rect(window_px, safe_px, viewport)

static func safe_frame_transform(viewport: Rect2, safe: Rect2) -> Transform2D:
	var fit := minf(safe.size.x / maxf(viewport.size.x, 1.0), safe.size.y / maxf(viewport.size.y, 1.0))
	return Transform2D(Vector2(fit, 0), Vector2(0, fit), safe.get_center() - viewport.get_center() * fit)
