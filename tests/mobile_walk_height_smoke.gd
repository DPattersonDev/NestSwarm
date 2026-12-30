extends SceneTree
const Heights = preload("res://scripts/mobile_walk_height.gd")
const AnimationScript = preload("res://scripts/character_animation.gd")
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var animation := AnimationScript.new()
	var n := 0
	var failures := 0
	var scan_us := 0
	var lookup_us := 0
	var sample_pixels := 0
	for path in Heights.VALUES:
		var texture := load(path) as Texture2D
		if texture == null:
			failures += 1
			continue
		var start := Time.get_ticks_usec()
		var scanned: float = animation._scan_walk_figure_height(path, texture)
		scan_us += Time.get_ticks_usec() - start
		animation.visible_height_cache.erase(path)
		start = Time.get_ticks_usec()
		var cached: float = animation._measure_walk_figure_height(path, texture)
		lookup_us += Time.get_ticks_usec() - start
		if cached != scanned:
			print("MISMATCH ", path, " ", cached, " vs ", scanned)
			failures += 1
		n += 1
		sample_pixels += texture.get_width() / 4 * texture.get_height() / 2
	print("ATLAS HEIGHTS: ", n, " atlases, failures=", failures, " alpha samples approximate=", sample_pixels, " direct_scan_us=", scan_us, " lookup_us=", lookup_us)
	animation.free()
	quit(1 if failures or n != 30 else 0)
