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
