extends RefCounted
## Named visual profiles from the approved 30-character art/motion review.
## All numbers are cosmetic; never use these for combat stats or collision.
# stride Hz, lift, sway, forward lean, walk rhythm, attack type, attack color, recoil
const PROFILES := {
	"Veyra": [5.7, 1.4, 0.012, 0.01, "march", "thrust", "fbc85d", 2.0],
	"Zekrin": [10.5, 1.0, 0.045, 0.10, "skitter", "stab", "aff36c", 2.9],
	"Tharos": [8.4, 3.4, 0.04, 0.05, "bound", "hook", "ffb44d", 3.1],
	"Aurex": [6.9, 1.5, 0.018, 0.02, "steady", "needle", "b8ec76", 1.8],
	"Melora": [5.4, 3.2, 0.014, 0.0, "hover", "nectar", "ffcd69", 0.9],
	"Droven": [5.0, 1.7, 0.024, 0.015, "heavy", "chop", "82c4a0", 2.5],
	"Kaelor": [7.8, 2.2, 0.033, 0.09, "bound", "cross", "f4ab72", 3.3],
	"Syrra": [8.8, 2.1, 0.04, 0.09, "spring", "scythe", "9ddf9b", 3.4],
	"Nyxis": [6.1, 1.2, 0.015, 0.02, "steady", "acid", "61efdb", 1.6],
	"Velkara": [5.8, 2.7, 0.018, 0.0, "glide", "crescent", "df9dac", 1.1],
	"Brontis": [4.6, 0.75, 0.010, 0.015, "heavy", "ram", "9caaf8", 2.9],
	"Kharvos": [5.8, 1.9, 0.037, 0.025, "heavy", "hammer", "ed9f59", 3.6],
	"Virex": [9.0, 1.5, 0.049, 0.09, "skitter", "pick", "78d6cf", 2.6],
	"Ignivar": [5.5, 0.9, 0.010, 0.015, "steady", "shell", "ff9a4e", 4.2],
	"Aurelia": [5.2, 2.2, 0.023, 0.0, "hover", "lantern", "a3f6e5", 1.0],
	"Karnyx": [5.4, 1.0, 0.012, 0.015, "march", "guard_spear", "d7b684", 2.2],
	"Raxen": [7.3, 2.0, 0.035, 0.055, "march", "poleaxe", "d9b06f", 3.0],
	"Vexira": [9.6, 1.1, 0.028, 0.09, "skitter", "rapier", "e6c59b", 2.6],
	"Tarsik": [6.0, 1.15, 0.015, 0.02, "steady", "dart", "edba7d", 2.0],
	"Myraxa": [5.6, 1.9, 0.024, 0.0, "march", "signal", "e2bb75", 0.8],
	"Vorren": [5.2, 1.5, 0.012, 0.0, "glide", "guard", "d4dcff", 1.9],
	"Mavros": [8.0, 2.2, 0.052, 0.04, "syncopated", "spear_sweep", "bdccff", 2.8],
	"Noctren": [10.8, 1.4, 0.034, 0.07, "glide", "saber", "adb8ff", 2.9],
	"Solvyr": [6.7, 1.8, 0.017, 0.0, "glide", "arrow", "d8c9ff", 1.5],
	"Lunara": [5.1, 3.0, 0.014, 0.0, "hover", "moon", "d8eeff", 0.8],
	"Mordrax": [5.9, 1.4, 0.025, 0.025, "heavy", "venom_punch", "7fd480", 2.8],
	"Scyrix": [9.1, 2.5, 0.050, 0.08, "bound", "cleaver", "f27a82", 3.6],
	"Nyzara": [11.2, 1.0, 0.054, 0.11, "skitter", "chain", "c7a9f7", 3.0],
	"Veltrix": [7.1, 1.4, 0.018, 0.025, "steady", "crossbow", "b5e86d", 2.0],
	"Thesira": [8.0, 1.9, 0.026, 0.025, "spring", "vial", "e5be6b", 1.0],
}
const FALLBACK := [7.0, 2.0, 0.025, 0.02, "march", "slash", "ffe0a0", 2.0]

static func profile(character_name: String) -> Array:
	return PROFILES.get(character_name, FALLBACK)

static func attack_kind(character_name: String) -> String:
	return str(profile(character_name)[5])

static func attack_tint(character_name: String) -> Color:
	return Color(str(profile(character_name)[6]))

# Local x/y offset in artwork pixels, torso tilt in radians, horizontal squash.
# Three named hand-authored key poses: anticipation (.04), real release (.07),
# follow-through (.14). Rest at 0/.22. These are applied only to the atlas sprite
# and never change a CharacterBody2D position, collision, attack timer or hit.
const CHOREOGRAPHY := {
	# Measured spear thrust; shield-leading weight shift.
	"Veyra": [Vector4(-5,1,-0.045,0.98), Vector4(11,-2,0.025,1.06), Vector4(5,-1,0.015,1.02)],
	# Low stinger stab with compact wrist/torso recoil; one real hit.
	"Zekrin": [Vector4(-3,3,-0.20,0.93), Vector4(10,-4,0.18,1.04), Vector4(3,1,-0.10,0.97)],
	# Twin hooks: wind high, cut diagonally down, finish ascending.
	"Tharos": [Vector4(-4,-4,-0.24,0.96), Vector4(7,2,0.25,1.05), Vector4(4,-4,-0.17,1.03)],
	# Wrist needle launcher: precise flick, quick snap back.
	"Aurex": [Vector4(1,-2,-0.025,0.98), Vector4(2,-3,0.025,1.02), Vector4(-3,-1,-0.025,0.97)],
	# Nectar staff rise, gentle hover cast and settle.
	"Melora": [Vector4(-1,-5,-0.045,0.98), Vector4(3,-7,0.035,1.0), Vector4(0,-3,0.02,1.0)],
	# Heavy mantis gauntlets: raise, chop down with a weight dip.
	"Droven": [Vector4(-4,-5,-0.22,0.98), Vector4(6,4,0.23,1.05), Vector4(3,2,0.09,1.0)],
	# Twin swords cross from one diagonal into the other.
	"Kaelor": [Vector4(-4,0,0.25,0.98), Vector4(8,-2,-0.24,1.03), Vector4(4,2,0.14,1.02)],
	# Crouch / pounce / rise; visual-only offset, not a new combat jump.
	"Syrra": [Vector4(-3,6,-0.16,0.92), Vector4(10,-8,0.20,1.04), Vector4(5,2,-0.10,0.98)],
	# Shoulder acid rifle: plant, release, controlled stock recoil.
	"Nyxis": [Vector4(-1,2,0.02,0.97), Vector4(1,0,-0.025,1.0), Vector4(-5,1,-0.07,0.99)],
	# Floating crescents: side turn, toss and graceful follow-through.
	"Velkara": [Vector4(-3,-3,-0.13,0.9), Vector4(4,-4,0.13,1.05), Vector4(2,-2,0.05,0.96)],
	# Ram gauntlet / shield bash; broad grounded weight transfer.
	"Brontis": [Vector4(-6,4,-0.06,0.97), Vector4(12,2,0.17,1.08), Vector4(6,1,0.06,1.02)],
	# Seismic hammer overhead windup and emphatic downward impact.
	"Kharvos": [Vector4(-5,-8,-0.35,0.96), Vector4(8,5,0.31,1.06), Vector4(3,4,0.11,1.02)],
	# War pick: lift the point, drive precisely, pull back.
	"Virex": [Vector4(-2,-6,-0.28,0.95), Vector4(8,3,0.22,1.05), Vector4(1,-1,-0.09,1.0)],
	# Shoulder siege cannon: stationary release and heavy recoil.
	"Ignivar": [Vector4(2,2,0.03,1.0), Vector4(0,1,-0.025,1.02), Vector4(-9,-3,-0.14,0.94)],
	# Lantern rises in a small upward ward-cast gesture.
	"Aurelia": [Vector4(-2,-3,-0.09,0.96), Vector4(4,-5,0.1,1.02), Vector4(1,-2,0.03,1.0)],
	# Spear poke with shield held close, a different thrust from Veyra.
	"Karnyx": [Vector4(-3,3,-0.025,0.98), Vector4(7,1,0.05,1.04), Vector4(2,3,-0.035,1.0)],
	# Poleaxe: broad sweeping side cut and upward hook recovery.
	"Raxen": [Vector4(-5,1,-0.32,0.94), Vector4(8,-2,0.26,1.05), Vector4(6,-5,-0.17,0.98)],
	# Narrow thrusting sword: sharp fencing lunge, recoil to guarded pose.
	"Vexira": [Vector4(-4,3,0.08,0.95), Vector4(12,-2,0.01,1.03), Vector4(-2,0,-0.11,0.97)],
	# Dart launcher cycles from crouched aim to restrained barrel kick.
	"Tarsik": [Vector4(0,3,-0.035,0.96), Vector4(2,-1,0.035,1.02), Vector4(-4,2,0.02,0.97)],
	# Standard tilt and signal pulse, stable planted feet.
	"Myraxa": [Vector4(-1,2,-0.12,0.98), Vector4(3,-3,0.16,1.02), Vector4(0,0,-0.04,1.0)],
	# Forearm guards: glide in / brace / glide back.
	"Vorren": [Vector4(-3,-2,-0.08,0.92), Vector4(7,-3,0.15,1.04), Vector4(1,-1,-0.05,0.96)],
	# Double-ended spear spinning sweep: foreshortened turn and wide follow-through.
	# Avoid rotating the flat sprite upside-down; the existing atlas shows the weapon.
	"Mavros": [Vector4(-4,-4,-0.36,0.60), Vector4(8,-5,0.38,1.08), Vector4(4,-1,-0.29,0.73)],
	# Saber: quick up-cut into grounded side recovery.
	"Noctren": [Vector4(-3,3,0.21,0.91), Vector4(8,-5,-0.32,1.04), Vector4(2,-1,0.17,0.95)],
	# Longbow: draw back, extend, relax shoulders (no projectile duplication).
	"Solvyr": [Vector4(-5,-1,-0.05,0.94), Vector4(4,-2,0.02,1.05), Vector4(-2,-1,-0.02,0.98)],
	# Moon-disc arc above hand and slow graceful release.
	"Lunara": [Vector4(0,-6,-0.12,0.96), Vector4(3,-8,0.14,1.02), Vector4(-1,-4,0.04,0.98)],
	# Venom gauntlet punch: coil down, drive, recoil.
	"Mordrax": [Vector4(-4,4,-0.13,0.94), Vector4(9,2,0.18,1.05), Vector4(3,3,-0.06,1.0)],
	# Jagged cleaver: overhand windup, diagonal down-cut, heavy settle.
	"Scyrix": [Vector4(-5,-7,-0.32,0.92), Vector4(9,5,0.32,1.07), Vector4(4,2,0.11,1.0)],
	# Chain-blade rotating slash: compressed turn into wide arc, reverse recovery.
	"Nyzara": [Vector4(-3,-3,0.30,0.66), Vector4(9,-4,-0.37,1.08), Vector4(3,0,0.26,0.76)],
	# Repeating crossbow, cock then sharp bolt release and backward catch.
	"Veltrix": [Vector4(-2,2,-0.065,0.97), Vector4(2,-2,0.045,1.03), Vector4(-5,0,-0.08,0.96)],
	# Injector bracers: flick up and outward; brisk recover.
	"Thesira": [Vector4(-2,1,0.09,0.98), Vector4(4,-5,-0.15,1.02), Vector4(0,-1,0.05,0.98)],
}
const REST_POSE := Vector4(0.0, 0.0, 0.0, 1.0)
const ATTACK_LENGTH := 0.22

static func attack_pose(character_name: String, elapsed: float) -> Vector4:
	var poses: Array = CHOREOGRAPHY.get(character_name, CHOREOGRAPHY["Veyra"])
	var t: float = clampf(elapsed, 0.0, ATTACK_LENGTH)
	# Linear segments preserve the planned release at the actual .07 s hit event.
	if t <= 0.04:
		return REST_POSE.lerp(poses[0], t / 0.04)
	if t <= 0.07:
		return poses[0].lerp(poses[1], (t - 0.04) / 0.03)
	if t <= 0.14:
		return poses[1].lerp(poses[2], (t - 0.07) / 0.07)
	return poses[2].lerp(REST_POSE, (t - 0.14) / 0.08)
