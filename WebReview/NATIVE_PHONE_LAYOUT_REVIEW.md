# Native phone layout and safe frame (review; reconstructed source)

Child of the responsive encyclopedia review. Core implementation reproduced
from the isolated local source edit commands after the cloud computer reset.
The earlier working checkout passed the listed tests, but hashes of those
local files were not retained. Retest this reconstructed commit before use.

Uses DisplayServer window pixel dimensions / screen_get_scale on native
iOS/Android, CSS viewport on Web, normal desktop behavior unchanged. Model
2532x1170 / 3 = 844x390 short phone; 2400x1080 / 2.75 short Android;
2360x1640 / 2 = 1180x820 tablet stays in non-short layout. Native display
safe area mapped from physical screen intersection into viewport coordinates.
A uniform native-only presentation frame protects top-level Control scenes.
Battle uses its existing presentation-only transform with native safe viewport
bounds. Native tablet Control scenes receive safe frame but tablet battle HUD
still follows desktop layout. iOS/Android platform and device orientation,
safe-area values, actual device scrolling and touch are unverified.

Prior working-checkout results using debug simulation of 844x390 logical
phone with 44pt side / 21pt bottom insets; desktop and modeled phone home
and encyclopedia bounds passed, five encyclopedia targets >=44 points.
Actual 4v4 fixed-step baseline and modeled phone traces identical at normal
and 75% (winner 2, frames 528/760, zero failures). Placement real tap/mouse
test exact formation carried to actual combat, zero failures (1091 frames).
Between-round real touch/mouse sacrifice/recruit/upgrade test zero failures.
The final home/difficulty 44pt target audit found seven small buttons:
five Home menu buttons, pace picker, Back to Play. Proposed native-only
100 logical-pixel heights were not verified before reset and are not included
in this reconstructed core. Integrate and retest separately.

Suggested commands:
  godot --headless --fixed-fps 60 --script res://tests/native_phone_layout_smoke.gd
  godot --headless --fixed-fps 60 --script res://tests/native_phone_layout_smoke.gd -- --native-phone-test
  godot --headless --fixed-fps 60 --script res://tests/mobile_battle_smoke.gd -- --native-comparison-size 100
  godot --headless --fixed-fps 60 --script res://tests/mobile_battle_smoke.gd -- --native-phone-test 100
  # repeat both 4v4 runs with 75
  godot --headless --fixed-fps 60 --script res://tests/mobile_placement_smoke.gd -- --native-phone-test
  godot --headless --fixed-fps 60 --script res://tests/mobile_round_controls_smoke.gd -- --native-phone-test

Godot official reference: https://docs.godotengine.org/en/4.6/classes/class_displayserver.html
Native app launch gating, account and other screens are separate release work.
