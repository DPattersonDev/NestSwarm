extends SceneTree
var failures := 0
func check(ok: bool, detail: String) -> void:
 if not ok:
  failures += 1
  push_error(detail)
func _initialize() -> void:
 call_deferred("run")
func run() -> void:
 var narrow := "--narrow" in OS.get_cmdline_user_args()
 root.size = Vector2i(568, 260) if narrow else Vector2i(844, 340)
 change_scene_to_file("res://Scene/CharacterBrowser.tscn")
 await scene_changed
 await process_frame
 var browser = current_scene
 check(browser.mobile_browser, "Mobile path")
 var bounds := root.get_visible_rect()
 for name in ["BackButton", "PreviousCharacter", "NextCharacter", "OverviewTab", "StoryTab"]:
  var btn = browser.find_child(name, true, false)
  check(btn != null, "Control present: " + name)
  if btn != null:
   check(bounds.encloses(btn.get_global_rect()), "Control clipped: " + name)
   check(root.get_final_transform().basis_xform(btn.get_global_transform().basis_xform(btn.size)).y >= 44, "Touch target >=44: " + name)
 check(bounds.encloses(browser.portrait.get_global_rect()), "Portrait in visible bounds")
 check(browser.portrait.texture != null, "Real character art")
 check(browser.details_scroll.size.y >= 200, "Scrollable details viewport")
 for i in browser.roster.size():
  browser._select_index(i)
  await process_frame
  check(browser.details_scroll.get_h_scroll_bar().max_value <= browser.details_scroll.size.x + 1, "Overview horizontal clipping " + browser.current_character().character_name)
  browser.story_button.pressed.emit()
  await process_frame
  check(browser.details_scroll.get_h_scroll_bar().max_value <= browser.details_scroll.size.x + 1, "Story horizontal clipping " + browser.current_character().character_name)
  browser.overview_button.pressed.emit()
 print("Mobile encyclopedia failures=", failures, " portrait=", browser.portrait.get_global_rect(), " details=", browser.details_scroll.get_global_rect())
 quit(1 if failures else 0)
