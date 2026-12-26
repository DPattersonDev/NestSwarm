extends Resource
class_name CharacterData


# =========================================================
# IDENTITY
# =========================================================

@export var character_name: String = ""


# =========================================================
# CHARACTER ART
# =========================================================

# Temporary / final battle image used by the shared
# Character scene during combat.
#
# Characters without a texture assigned can continue
# using the current placeholder visual.
@export var battle_texture: Texture2D

# Opt in after the character artwork has been prepared for the shared clips.
@export var sprite_animations_enabled: bool = false


# =========================================================
# SYNERGY TRAITS
# =========================================================

# Character's faction.
#
# Examples:
# Vesper
# Anttalope
# Lepidra
# Formicara
# Caraphex
# Scolyra
@export var faction: String = ""


# Character's combat class.
#
# Vanguard
# Fighter
# Assassin
# Marksman
# Support
@export var class_role: String = ""


# =========================================================
# ABILITY IDS
# =========================================================

# Automatic starting ability owned by the character.
# This is always active and never appears as an upgrade.
@export var basic_ability_id: String = ""


# Character-specific Special upgrade.
# This starts locked, can appear in the upgrade pool,
# and is non-repeatable once selected.
@export var special_ability_id: String = ""


# =========================================================
# BASIC COMBAT STATS
# =========================================================

@export var max_health: int = 100
@export var damage: int = 10
@export var move_speed: float = 100.0

# Legacy pixel reach used by previews and pixel-distance abilities.
@export var attack_range: float = 70.0

# Optional authored natural range on the hex board. Zero keeps the current
# class default (1 melee, 2 support, 3 marksman). The pixel range above remains
# in use by preview and pixel-distance abilities; do not convert it implicitly.
@export_range(0, 8, 1) var attack_reach_hexes: int = 0

# Base seconds between basic attacks. Lower = faster.
@export var attack_cooldown: float = 1.0


# =========================================================
# ATTACK INFO
# =========================================================

# Temporary design information describing
# the character's basic attack style.
@export var basic_attack_style: String = ""


# Share the authored/default reach with combat, draft cards and other UI.
func get_natural_attack_hexes() -> int:
	if attack_reach_hexes > 0:
		return clampi(attack_reach_hexes, 1, 8)
	match class_role:
		"Marksman":
			return 3
		"Support":
			return 2
		_:
			return 1
