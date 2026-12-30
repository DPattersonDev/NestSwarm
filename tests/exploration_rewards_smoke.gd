extends SceneTree
var failures := 0
var profile: Node
const PATH := "user://exploration_test_only.json"
func _initialize() -> void:
 call_deferred("run")
func check(ok: bool, message: String) -> void:
 if not ok:
  failures += 1
  push_error(message)
func finish() -> void:
 print("EXPLORATION REWARD failures=", failures, " progress=", profile.progress())
 quit(1 if failures else 0)
func reach(path: String) -> bool:
 for tick in range(120):
  await process_frame
  if current_scene != null and current_scene.scene_file_path == path:
   await process_frame
   return true
 check(false, "Scene not reached: " + path)
 return false
func run() -> void:
 await process_frame
 profile = root.get_node("PlayerProfile")
 if "--reload" in OS.get_cmdline_user_args():
  check(profile.open_profile(PATH) == OK, "New process reload")
  check(profile.progress().nectar == 0 and profile.owns_review_contract(), "Local entitlement and claim spend persist")
  check(profile.claim_exploration("Veyra", "overview") == "already_claimed", "Restart duplicate denied")
  check(profile.claim_exploration("Veyra", "story") == "already_claimed", "Story duplicate denied")
  finish()
  return
 check(profile.open_profile(PATH) == OK, "Open isolated fixture")
 check(profile.progress().nectar == 0, "Empty wallet")
 var state = root.get_node("GameState")
 var team = state.selected_team.duplicate()
 var placements = state.player_placements.duplicate()
 change_scene_to_file("res://Scene/MainMenu.tscn")
 if not await reach("res://Scene/MainMenu.tscn"):
  finish()
  return
 current_scene._on_character_button_pressed()
 if not await reach("res://Scene/CharacterBrowser.tscn"):
  finish()
  return
 var browser = current_scene
 for i in range(10):
  browser.story_button.pressed.emit()
  browser.overview_button.pressed.emit()
  browser.next_button.pressed.emit()
  browser.previous_button.pressed.emit()
 check(profile.progress().nectar == 0, "No reward for toggling, navigation or opening")
 var overview: Button = browser.overview.get_node("ExplorationClaim")
 var story: Button = browser.story.get_node("ExplorationClaim")
 story.pressed.emit()
 check(profile.progress().nectar == 0, "Hidden story callback rejected")
 check(not overview.disabled and overview.text.contains("+10"), "Eligibility shown")
 overview.pressed.emit()
 overview.pressed.emit()
 check(profile.progress().nectar == 10 and overview.disabled, "Explicit acknowledgment earns only once")
 check(profile.progress().lifetime_xp == 0, "No XP")
 browser.story_button.pressed.emit()
 story.pressed.emit()
 check(profile.progress().nectar == 20 and story.disabled, "Separate read reward")
 browser.next_button.pressed.emit()
 story.pressed.emit()
 check(profile.progress().nectar == 20, "Stale button cannot claim another character")
 browser.previous_button.pressed.emit()
 check(browser.story.get_node("ExplorationClaim").disabled, "Claim badge survives switching")
 for section in ["overview", "story", "tutorial", ""]:
  check(profile.claim_exploration("Not-a-character", section) == "invalid", "Unknown ID denied")
 check(profile.claim_exploration("Veyra", "tutorial") == "invalid", "Unknown content type denied")
 check(profile.progress().nectar == 20, "Invalid entries mint nothing")
 check(state.selected_team == team and state.player_placements == placements, "No match-state mutations")
 # Return through the real menu to validate the wallet label.
 browser._go_back()
 await reach("res://Scene/MainMenu.tscn")
 check(current_scene.find_child("ProfileSummary", true, false).text.contains("20 LOCAL NECTAR"), "Home displays exploration earnings")
 check(profile.open_profile(PATH) == OK and profile.progress().nectar == 20, "Readback")
 # Earn 8 additional claims, then test spending exploration-only earnings.
 for character in ["Aurex", "Melora", "Tharos", "Zekrin"]:
  for section in ["overview", "story"]:
   check(profile.claim_exploration(character, section) == "claimed", "Independent legitimate catalog key")
 check(profile.progress().nectar == 100 and profile.progress().matches == 0 and profile.progress().lifetime_xp == 0, "Independent guest ledger")
 check(profile.unlock_review_contract() == "unlocked" and profile.progress().nectar == 0, "Exploration earned local Nectar can unlock local trial")
 check(profile.open_profile(PATH) == OK and profile.owns_review_contract(), "Exploration-only entitlement validates")
 # Corrupt invalid claims in a separate fixture, preserve source.
 var path := "user://exploration_invalid_only.json"
 var file := FileAccess.open(path, FileAccess.WRITE)
 file.store_string(JSON.stringify({"version":1,"total_xp":0,"nectar":0,"matches":{},"exploration_claims":{"Unknown:story":10}}))
 file.close()
 check(profile.open_profile(path) == ERR_FILE_CORRUPT and not profile.available, "Invalid persisted IDs rejected")
 check(profile.open_profile(PATH) == OK, "Restore legitimate profile")
 finish()
