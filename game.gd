extends Node2D


# =========================================================
# CHARACTER SCENE
# =========================================================

var character_scene = preload(
	"res://character/Character.tscn"
)


# =========================================================
# CHARACTER DATA
# =========================================================


# =========================================================
# VESPER
# =========================================================

var veyra_data = preload("res://Data/Veyra.tres")
var zekrin_data = preload("res://Data/Zekrin.tres")
var melora_data = preload("res://Data/Melora.tres")
var tharos_data = preload("res://Data/Tharos.tres")
var aurex_data = preload("res://Data/Aurex.tres")


# =========================================================
# ANTTALOPE
# =========================================================

var kaelor_data = preload("res://Data/Kaelor.tres")
var syrra_data = preload("res://Data/Syrra.tres")
var droven_data = preload("res://Data/Droven.tres")
var nyxis_data = preload("res://Data/Nyxis.tres")
var velkara_data = preload("res://Data/Velkara.tres")


# =========================================================
# LEPIDRA
# =========================================================

var lunara_data = preload("res://Data/Lunara.tres")
var vorren_data = preload("res://Data/Vorren.tres")
var noctren_data = preload("res://Data/Noctren.tres")
var solvyr_data = preload("res://Data/Solvyr.tres")
var mavros_data = preload("res://Data/Mavros.tres")


# =========================================================
# FORMICARA
# =========================================================

var karnyx_data = preload("res://Data/Karnyx.tres")
var raxen_data = preload("res://Data/Raxen.tres")
var vexira_data = preload("res://Data/Vexira.tres")
var tarsik_data = preload("res://Data/Tarsik.tres")
var myraxa_data = preload("res://Data/Myraxa.tres")


# =========================================================
# CARAPHEX
# =========================================================

var brontis_data = preload("res://Data/Brontis.tres")
var kharvos_data = preload("res://Data/Kharvos.tres")
var virex_data = preload("res://Data/Virex.tres")
var ignivar_data = preload("res://Data/Ignivar.tres")
var aurelia_data = preload("res://Data/Aurelia.tres")


# =========================================================
# SCOLYRA
# =========================================================

var mordrax_data = preload("res://Data/Mordrax.tres")
var scyrix_data = preload("res://Data/Scyrix.tres")
var nyzara_data = preload("res://Data/Nyzara.tres")
var veltrix_data = preload("res://Data/Veltrix.tres")
var thesira_data = preload("res://Data/Thesira.tres")


# =========================================================
# FULL ROSTER
# =========================================================

var full_roster: Array[CharacterData] = []


# =========================================================
# PLACEMENT GRID SETTINGS
# =========================================================

const GRID_COLUMNS: int = preload("res://scripts/board_layout.gd").LANES
const GRID_ROWS: int = preload("res://scripts/board_layout.gd").DEPTH


# =========================================================
# FALLBACK POSITIONS
# =========================================================

var fallback_player_positions = [
	preload("res://scripts/board_layout.gd").cell_center(Vector2i(0, 0)),
	preload("res://scripts/board_layout.gd").cell_center(Vector2i(1, 0)),
	preload("res://scripts/board_layout.gd").cell_center(Vector2i(2, 0)),
	preload("res://scripts/board_layout.gd").cell_center(Vector2i(3, 1))
]


var fallback_enemy_positions = [
	preload("res://scripts/board_layout.gd").cell_center(Vector2i(0, 0), true),
	preload("res://scripts/board_layout.gd").cell_center(Vector2i(1, 0), true),
	preload("res://scripts/board_layout.gd").cell_center(Vector2i(2, 0), true),
	preload("res://scripts/board_layout.gd").cell_center(Vector2i(3, 0), true)
]


# =========================================================
# GAME STATE
# =========================================================

var combat_over: bool = false

var winner_label: Label
var score_label: Label
var hud: PanelContainer
var hud_content: VBoxContainer
var roster_panel: GridContainer
var roster_rows: Array[Dictionary] = []
var results_panel: VBoxContainer
var mobile_battle := false
var horizontal_arena := false
var horizontal_side_panels: Array[PanelContainer] = []
var horizontal_team_lists: Array[VBoxContainer] = []
var horizontal_score_panel: PanelContainer
var horizontal_close: Button
var horizontal_touch_min := 100.0
var horizontal_label_font := 28
var horizontal_small_font := 25
var previous_battle_canvas := Transform2D.IDENTITY
var mobile_results_scroll: ScrollContainer
const BattleStats = preload("res://scripts/combat_statistics.gd")
const CombatPace = preload("res://scripts/combat_pace_preview.gd")
# Zero (normal launch) leaves all existing timing untouched. Debug local
# benchmarks may request one of the explicit preview speeds before entering.
var combat_preview_pace_override: float = 0.0
var combat_preview_simulated_seconds: float = 0.0
const ALLY_COLOR := Color("#7de3ff")
const ENEMY_COLOR := Color("#ffb580")



# =========================================================
# BATTLE LEDGER STATE
# =========================================================

var selected_battle_character: Node = null

const CHARACTER_CLICK_RADIUS: float = 80.0

var ledger_panel: PanelContainer
var ledger_title_label: Label
var ledger_stats_label: Label
var ledger_effects_label: Label

var last_ledger_title: String = ""
var last_ledger_stats: String = ""
var last_ledger_effects: String = ""

var selected_character_was_defeated: bool = false


# =========================================================
# GAME START
# =========================================================

func _ready() -> void:
	# The PvP host swaps this script for a derived network battle. Never scale
	# that scene or an active planning timer. A player may explicitly select
	# the offline VS AI preview; command-line overrides are debug-only.
	var preview := 0.0
	var networked := multiplayer.has_multiplayer_peer() and not (multiplayer.multiplayer_peer is OfflineMultiplayerPeer)
	if get_script().resource_path == "res://game.gd" and not networked and not GameState.between_round_phase_active:
		if GameState.ai_challenge_active and GameState.ai_combat_preview_pace < 1.0:
			preview = GameState.ai_combat_preview_pace
		if OS.is_debug_build():
			var debug_pace := combat_preview_pace_override if combat_preview_pace_override > 0.0 else CombatPace.requested_pace()
			if debug_pace > 0.0:
				preview = debug_pace
	set_physics_process(CombatPace.begin(get_instance_id(), preview))
	RenderingServer.set_default_clear_color(Color("171e2b"))
	if GameState.current_round == 1:
		BattleStats.reset()


	add_child(preload("res://scripts/arena_board.gd").new())

	create_full_roster()


	print("====================")
	print("ROUND ", GameState.current_round)
	print("====================")


	create_battle_ui()


	var player_team = (
		GameState.selected_team
	)


	# =====================================================
	# FALLBACK PLAYER TEAM
	# =====================================================

	if player_team.size() != 4:

		player_team = [
			veyra_data,
			zekrin_data,
			melora_data,
			aurex_data
		]


	# =====================================================
	# CREATE OPPONENT TEAM
	# =====================================================

	if GameState.enemy_team.size() != 4:
		if GameState.ai_challenge_active and GameState.ai_difficulty == "extreme":
			GameState.enemy_team = AIOpponent.create_counter_team(player_team, full_roster)
		else:
			GameState.enemy_team = create_random_enemy_team(player_team)

	# AI Challenge upgrades are applied through the same saved-upgrade
	# pipeline used by player characters.
	if GameState.current_round == 1:
		AIOpponent.ensure_initial_upgrades()


	var enemy_team = (
		GameState.enemy_team
	)


	# =====================================================
	# CREATE OPPONENT FORMATION
	# =====================================================

	if not formation_valid(enemy_team, GameState.enemy_placements, true):
		if GameState.ai_challenge_active and GameState.ai_difficulty == "extreme":
			GameState.enemy_placements = AIOpponent.create_counter_formation(enemy_team)
		else:
			create_random_enemy_placement(enemy_team)


	repair_player_formation(player_team)
	GameState.remember_enemy_formation()

	# =====================================================
	# DEBUG TEAM INFO
	# =====================================================

	print("PLAYER TEAM:")


	for character in player_team:

		print(
			character.character_name
		)


	print("ENEMY TEAM:")


	for character in enemy_team:

		print(
			character.character_name
		)


	# =====================================================
	# SCORE
	# =====================================================

	update_score_label()


	# =====================================================
	# SPAWN PLAYER
	# =====================================================

	spawn_player_team(
		player_team
	)


	# =====================================================
	# SPAWN OPPONENT
	# =====================================================

	spawn_enemy_team(
		enemy_team
	)
	var battlefield = get_node("HexBattlefield")
	for unit in get_tree().get_nodes_in_group("Characters"):
		if unit.get_parent() == self:
			battlefield.register(unit)
			_add_roster_entry(unit)
	if mobile_battle:
		_layout_battle_hud.call_deferred()


# =========================================================
# CREATE FULL ROSTER
# =========================================================

func create_full_roster() -> void:

	full_roster = [

		# Vesper
		veyra_data,
		zekrin_data,
		melora_data,
		tharos_data,
		aurex_data,

		# Anttalope
		kaelor_data,
		syrra_data,
		droven_data,
		nyxis_data,
		velkara_data,

		# Lepidra
		lunara_data,
		vorren_data,
		noctren_data,
		solvyr_data,
		mavros_data,

		# Formicara
		karnyx_data,
		raxen_data,
		vexira_data,
		tarsik_data,
		myraxa_data,

		# Caraphex
		brontis_data,
		kharvos_data,
		virex_data,
		ignivar_data,
		aurelia_data,

		# Scolyra
		mordrax_data,
		scyrix_data,
		nyzara_data,
		veltrix_data,
		thesira_data
	]


# =========================================================
# GAME LOOP
# =========================================================

func _physics_process(delta: float) -> void:
	if CombatPace.advance(get_instance_id(), delta):
		combat_preview_simulated_seconds += delta

func _exit_tree() -> void:
	if mobile_battle:
		get_viewport().canvas_transform = previous_battle_canvas
	CombatPace.restore(get_instance_id())

func _process(
	_delta: float
) -> void:

	update_battle_ledger()


	if combat_over:
		return


	check_for_winner()


# =========================================================
# BATTLEFIELD CLICK DETECTION
# =========================================================

func _unhandled_input(
	event: InputEvent
) -> void:

	if not event is InputEventMouseButton:
		return


	if event.button_index != MOUSE_BUTTON_LEFT:
		return


	if not event.pressed:
		return


	if not combat_over and (hud.visible or horizontal_arena):
		if mobile_battle:
			# Use the tap event itself rather than a potentially stale mouse
			# position and invert the visual-only camera transformation.
			select_character_at_mouse(get_viewport().canvas_transform.affine_inverse() * event.position)
		else:
			select_character_at_mouse()


# =========================================================
# SELECT CHARACTER AT MOUSE
# =========================================================

func select_character_at_mouse(mouse_position: Vector2 = Vector2.INF) -> void:
	if mouse_position == Vector2.INF:
		mouse_position = get_global_mouse_position()


	var closest_character: Node = null

	var closest_distance: float = (
		CHARACTER_CLICK_RADIUS
	)


	for character in get_tree().get_nodes_in_group(
		"Characters"
	):

		if not is_instance_valid(
			character
		) or character.get_parent() != self:
			continue


		if not character.is_alive:
			continue


		var distance: float = (
			mouse_position.distance_to(
				character.global_position
			)
		)


		if distance <= closest_distance:

			closest_distance = (
				distance
			)

			closest_character = (
				character
			)


	if closest_character == null:

		selected_battle_character = null
		var board = get_node_or_null("HexBattlefield")
		if is_instance_valid(board):
			board.inspect_unit(null)

		selected_character_was_defeated = false

		ledger_title_label.text = "Select a unit to inspect"
		ledger_stats_label.text = ""
		ledger_effects_label.text = ""

		return


	_select_battle_unit(closest_character)


# =========================================================
# PLAYER TEAM SPAWNING
# =========================================================

func spawn_player_team(
	roster: Array
) -> void:

	for i in range(
		roster.size()
	):

		var character_data = (
			roster[i]
		)


		var character = (
			character_scene.instantiate()
		)


		character.character_data = (
			character_data
		)

		character.team_id = 1


		character.name = (
			"Team1_Character"
			+ str(i + 1)
		)


		if GameState.player_placements.has(
			character_data.character_name
		):

			var grid_position: Vector2i = (
				GameState.player_placements[
					character_data.character_name
				]
			)


			character.position = (
				player_grid_to_world_position(
					grid_position
				)
			)


			print(
				character_data.character_name,
				" spawning at player grid ",
				grid_position,
				" -> battlefield ",
				character.position
			)


		else:

			character.position = (
				fallback_player_positions[i]
			)


			print(
				character_data.character_name,
				" has no saved player placement. ",
				"Using fallback position."
			)


		add_child(
			character
		)


# =========================================================
# OPPONENT TEAM SPAWNING
# =========================================================

func spawn_enemy_team(
	roster: Array
) -> void:

	for i in range(
		roster.size()
	):

		var character_data = (
			roster[i]
		)


		var character = (
			character_scene.instantiate()
		)


		character.character_data = (
			character_data
		)

		character.team_id = 2


		character.name = (
			"Team2_Character"
			+ str(i + 1)
		)


		if GameState.enemy_placements.has(
			character_data.character_name
		):

			var grid_position: Vector2i = (
				GameState.enemy_placements[
					character_data.character_name
				]
			)


			character.position = (
				enemy_grid_to_world_position(
					grid_position
				)
			)


			print(
				character_data.character_name,
				" spawning at opponent grid ",
				grid_position,
				" -> battlefield ",
				character.position
			)


		else:

			character.position = (
				fallback_enemy_positions[i]
			)


			print(
				character_data.character_name,
				" has no saved opponent placement. ",
				"Using fallback position."
			)


		add_child(
			character
		)


# =========================================================
# PLAYER GRID TO WORLD
# =========================================================

func player_grid_to_world_position(grid_position: Vector2i) -> Vector2:
	return preload("res://scripts/board_layout.gd").cell_center(grid_position)

func enemy_grid_to_world_position(grid_position: Vector2i) -> Vector2:
	return preload("res://scripts/board_layout.gd").cell_center(grid_position, true)

func formation_valid(team: Array, formation: Dictionary, enemy: bool) -> bool:
	var layout = preload("res://scripts/board_layout.gd")
	var used: Array[Vector2i] = []
	for data in team:
		var cell: Vector2i = formation.get(data.character_name, layout.INVALID)
		if not layout.is_valid(cell, enemy) or cell in used:
			return false
		used.append(cell)
	return used.size() == 4

func repair_player_formation(team: Array) -> void:
	var layout = preload("res://scripts/board_layout.gd")
	var fixed := {}
	var used: Array[Vector2i] = []
	for data in team:
		var cell: Vector2i = GameState.player_placements.get(data.character_name, layout.INVALID)
		if layout.is_valid(cell) and not cell in used:
			fixed[data.character_name] = cell
			used.append(cell)
	for data in team:
		if fixed.has(data.character_name):
			continue
		for cell in layout.all_cells():
			if not cell in used:
				fixed[data.character_name] = cell
				used.append(cell)
				break
	GameState.player_placements = fixed

func create_random_enemy_placement(
	enemy_team: Array
) -> void:

	GameState.enemy_placements.clear()


	var available_cells: Array[Vector2i] = []


	available_cells = preload("res://scripts/board_layout.gd").all_cells(true)

	available_cells.shuffle()


	for data in enemy_team:
		var cell: Vector2i = available_cells.pop_back()
		GameState.enemy_placements[data.character_name] = cell


	print("====================")
	print("OPPONENT FORMATION")
	print("====================")


	for character_name in GameState.enemy_placements:

		print(
			character_name,
			" placed at ",
			GameState.enemy_placements[
				character_name
			]
		)


	print("====================")


# =========================================================
# RANDOM ENEMY TEAM CREATION
# =========================================================

func create_random_enemy_team(
	player_team: Array
) -> Array:

	var available_characters = (
		full_roster.duplicate()
	)


	for character in player_team:

		available_characters.erase(
			character
		)


	available_characters.shuffle()


	var enemy_team: Array = []


	for i in range(4):

		enemy_team.append(
			available_characters[i]
		)


	return enemy_team


# =========================================================
# WINNER CHECK
# =========================================================

func check_for_winner() -> void:

	var team_1_alive: int = 0
	var team_2_alive: int = 0


	for character in get_tree().get_nodes_in_group(
		"Characters"
	):

		if not is_instance_valid(
			character
		):
			continue


		if not character.is_alive:
			continue


		if character.team_id == 1:

			team_1_alive += 1


		elif character.team_id == 2:

			team_2_alive += 1


	if (
		team_2_alive == 0
		and team_1_alive > 0
	):

		end_round(
			1
		)


	elif (
		team_1_alive == 0
		and team_2_alive > 0
	):

		end_round(
			2
		)


# =========================================================
# STOP ALL COMBAT PROCESSING
# =========================================================
#
# This runs immediately when a round ends.
#
# It prevents:
#
# - attacks after the winner is decided
# - poison ticks after the winner is decided
# - bleed ticks after the winner is decided
# - movement during the result screen
#
# This fixes the extra HP/DOT lines that were appearing
# after ROUND WIN / MATCH WIN was already printed.
# =========================================================

func stop_all_combat_processing() -> void:

	for character in get_tree().get_nodes_in_group(
		"Characters"
	):

		if not is_instance_valid(
			character
		):
			continue


		# Stop movement.
		character.velocity = Vector2.ZERO


		# Remove any DOT effects that were waiting
		# to activate after combat already ended.
		character.active_dots.clear()


		# Completely stop the character's combat loop.
		character.set_physics_process(
			false
		)


# =========================================================
# END ROUND
# =========================================================

func end_round(
	winning_team: int
) -> void:

	if combat_over:
		return


	# Lock the round immediately.
	combat_over = true


	# Stop all characters before anything else happens.
	stop_all_combat_processing()
	CombatPace.restore(get_instance_id())
	set_physics_process(false)


	GameState.record_round_winner(
		winning_team
	)
	GameState.last_round_winner = winning_team


	update_score_label()


	print("====================")


	print(
		"TEAM ",
		winning_team,
		" WINS ROUND ",
		GameState.current_round,
		"!"
	)


	print(
		"SCORE: ",
		GameState.player_round_wins,
		" - ",
		GameState.enemy_round_wins
	)


	print("====================")


	# =====================================================
	# MATCH COMPLETE
	# =====================================================

	if GameState.is_match_over():

		end_match()

		return


	# =====================================================
	# ROUND COMPLETE
	# =====================================================

	winner_label.text = (
		"TEAM "
		+ str(winning_team)
		+ " WINS ROUND "
		+ str(GameState.current_round)
		+ "!"
	)


	winner_label.visible = true
	if horizontal_arena:
		hud.show()
		horizontal_close.hide()
		ledger_panel.hide()


	await get_tree().create_timer(
		2.0
	).timeout


	# =====================================================
	# START BETWEEN-ROUND DECISION PHASE
	# =====================================================

	GameState.start_between_round_phase()


	get_tree().change_scene_to_file(
		"res://Scene/ReplacementSelect.tscn"
	)


# =========================================================
# END MATCH
# =========================================================

func end_match() -> void:
	var match_winner: int = GameState.get_match_winner()
	print("TEAM ", match_winner, " WINS THE MATCH!")
	winner_label.text = "VICTORY" if match_winner == 1 else "DEFEAT"
	winner_label.add_theme_color_override("font_color", ALLY_COLOR if match_winner == 1 else ENEMY_COLOR)
	winner_label.show()
	if horizontal_arena:
		hud.show()
		horizontal_close.hide()
		for panel in horizontal_side_panels:
			panel.hide()
	roster_panel.hide()
	hud_content.get_node("TeamHeadings").hide()
	ledger_panel.hide()
	selected_battle_character = null
	var board = get_node_or_null("HexBattlefield")
	if is_instance_valid(board):
		board.inspect_unit(null)
	_show_match_results()


func _show_match_results() -> void:
	if mobile_battle:
		mobile_results_scroll.show()
	results_panel.show()
	var profile_reward: Dictionary = GameState.settle_profile_match()
	if not profile_reward.is_empty():
		var reward_label := Label.new()
		reward_label.text = "LOCAL PROFILE • +%d XP  ·  +%d Nectar" % [profile_reward.xp, profile_reward.nectar]
		reward_label.add_theme_color_override("font_color", Color("#ffe4ae"))
		reward_label.add_theme_font_size_override("font_size", 26 if mobile_battle else 16)
		reward_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		results_panel.add_child(reward_label)
	elif GameState.ai_challenge_active and not GameState.profile_match_id.is_empty():
		var reward_note := Label.new()
		reward_note.text = "Local profile reward could not be saved."
		reward_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		results_panel.add_child(reward_note)
	var totals: Dictionary = BattleStats.summary()
	var summary := Label.new()
	summary.text = "MATCH TOTALS\n\nPlayer\n%d HP damage · %d HP restored\n\nOpponent\n%d HP damage · %d HP restored" % [
		totals[1]["damage"], totals[1]["healing"], totals[2]["damage"], totals[2]["healing"]
	]
	summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	summary.add_theme_font_size_override("font_size", 28 if mobile_battle else 17)
	results_panel.add_child(summary)
	var leader := Label.new()
	leader.text = BattleStats.contributor_text()
	leader.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	leader.add_theme_font_size_override("font_size", 26 if mobile_battle else 16)
	results_panel.add_child(leader)
	var note := Label.new()
	note.text = "HP damage excludes shield absorption and overkill. Contributor credits direct damage and effective healing; unattributed effects count in team totals."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_font_size_override("font_size", 24 if mobile_battle else 12)
	results_panel.add_child(note)
	var rematch := Button.new()
	rematch.text = "PLAY AGAIN"
	rematch.custom_minimum_size.y = 100 if mobile_battle else 42
	if mobile_battle:
		rematch.add_theme_font_size_override("font_size", 28)
	rematch.pressed.connect(func():
		if GameState.review_contract_active and GameState.start_review_contract():
			get_tree().change_scene_to_file("res://Scene/Placement.tscn")
		else:
			get_tree().change_scene_to_file("res://Scene/CharacterSelect.tscn")
	)
	results_panel.add_child(rematch)
	var menu := Button.new()
	menu.text = "MAIN MENU"
	menu.custom_minimum_size.y = 100 if mobile_battle else 42
	if mobile_battle:
		menu.add_theme_font_size_override("font_size", 28)
	menu.pressed.connect(func(): get_tree().change_scene_to_file("res://Scene/MainMenu.tscn"))
	results_panel.add_child(menu)
	if horizontal_arena:
		_horizontal_update_metrics()


# =========================================================
# CREATE BATTLE UI
# =========================================================

func create_battle_ui() -> void:
	mobile_battle = preload("res://scripts/web_viewport.gd").use_short_layout("--mobile-battle-test") and not has_signal("round_finished")
	# Opt-in review only. Neither desktop nor production mobile changes.
	horizontal_arena = mobile_battle and OS.is_debug_build() and "--horizontal-arena-review" in OS.get_cmdline_user_args()
	set_meta("horizontal_arena", horizontal_arena)
	hud = PanelContainer.new()
	hud.name = "BattleHUD"
	hud.z_index = 25
	hud.mouse_filter = Control.MOUSE_FILTER_STOP
	var frame := StyleBoxFlat.new()
	frame.bg_color = Color("#171e2bef")
	frame.border_color = Color("#836347")
	frame.set_border_width_all(1)
	frame.set_corner_radius_all(5)
	frame.content_margin_left = 13.0
	frame.content_margin_right = 13.0
	frame.content_margin_top = 12.0
	frame.content_margin_bottom = 12.0
	hud.add_theme_stylebox_override("panel", frame)
	if mobile_battle:
		# Only the render canvas is magnified. Keep unit/world transforms,
		# pathfinding and attack distances identical to the native battle.
		previous_battle_canvas = get_viewport().canvas_transform
		var ui_layer := CanvasLayer.new()
		ui_layer.name = "MobileBattleInterface"
		ui_layer.layer = 10
		add_child(ui_layer)
		ui_layer.add_child(hud)
		frame.content_margin_left = 14
		frame.content_margin_right = 14
		frame.content_margin_top = 10
		frame.content_margin_bottom = 10
	else:
		add_child(hud)
	hud_content = VBoxContainer.new()
	hud_content.add_theme_constant_override("separation", 8 if mobile_battle else 9)
	hud.add_child(hud_content)
	score_label = Label.new()
	score_label.name = "Score"
	score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	score_label.add_theme_font_size_override("font_size", 28 if mobile_battle else 21)
	score_label.add_theme_color_override("font_color", Color("#ffe4ae"))
	score_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hud_content.add_child(score_label)

	winner_label = Label.new()
	winner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	winner_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	winner_label.add_theme_font_size_override("font_size", 30 if mobile_battle else 25)
	winner_label.hide()
	hud_content.add_child(winner_label)

	var labels := HBoxContainer.new()
	labels.name = "TeamHeadings"
	hud_content.add_child(labels)
	for team in [1, 2]:
		var heading := Label.new()
		heading.text = "YOU  ·  ALLIES" if team == 1 else "OPPONENT"
		heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		heading.add_theme_color_override("font_color", ALLY_COLOR if team == 1 else ENEMY_COLOR)
		if mobile_battle:
			heading.add_theme_font_size_override("font_size", 27)
		labels.add_child(heading)
	roster_panel = GridContainer.new()
	roster_panel.columns = 2
	roster_panel.add_theme_constant_override("h_separation", 6)
	roster_panel.add_theme_constant_override("v_separation", 4)
	hud_content.add_child(roster_panel)

	create_battle_ledger()
	results_panel = VBoxContainer.new()
	results_panel.add_theme_constant_override("separation", 14)
	results_panel.hide()
	if mobile_battle:
		mobile_results_scroll = ScrollContainer.new()
		mobile_results_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		mobile_results_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		mobile_results_scroll.hide()
		hud_content.add_child(mobile_results_scroll)
		results_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mobile_results_scroll.add_child(results_panel)
	else:
		hud_content.add_child(results_panel)

	# Private PvP has its own host/guest roster, score and result UI.
	hud.visible = not has_signal("round_finished")
	if horizontal_arena:
		_create_horizontal_rosters(hud.get_parent())
		hud.hide()
	get_viewport().size_changed.connect(_layout_battle_hud)
	_layout_battle_hud()


func _horizontal_panel(parent: Node) -> PanelContainer:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#171e2bf5")
	style.border_color = Color("#b18448")
	style.set_border_width_all(2)
	style.set_corner_radius_all(9)
	style.content_margin_left = 12.0
	style.content_margin_right = 12.0
	style.content_margin_top = 10.0
	style.content_margin_bottom = 10.0
	panel.add_theme_stylebox_override("panel", style)
	parent.add_child(panel)
	return panel

func _create_horizontal_rosters(layer: Node) -> void:
	# Keep the existing ledger/results panel as an inspection overlay. HP
	# stays on two independent side panels, never above the units.
	hud_content.get_node("TeamHeadings").hide()
	roster_panel.hide()
	for team in [1, 2]:
		var panel := _horizontal_panel(layer)
		panel.name = "HorizontalAllies" if team == 1 else "HorizontalOpponent"
		var column := VBoxContainer.new()
		column.add_theme_constant_override("separation", 8)
		panel.add_child(column)
		var heading := Label.new()
		heading.text = "ALLIES" if team == 1 else "OPPONENT"
		heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		heading.add_theme_font_size_override("font_size", 25)
		heading.add_theme_color_override("font_color", ALLY_COLOR if team == 1 else ENEMY_COLOR)
		column.add_child(heading)
		horizontal_side_panels.append(panel)
		horizontal_team_lists.append(column)
	horizontal_score_panel = _horizontal_panel(layer)
	horizontal_score_panel.name = "HorizontalRoundScore"
	score_label.reparent(horizontal_score_panel, false)
	score_label.add_theme_font_size_override("font_size", 28)
	horizontal_close = Button.new()
	horizontal_close.text = "RETURN TO BATTLE"
	horizontal_close.custom_minimum_size.y = 100
	horizontal_close.add_theme_font_size_override("font_size", 28)
	hud_content.add_child(horizontal_close)
	hud_content.move_child(horizontal_close, 0)
	horizontal_close.pressed.connect(func():
		hud.hide()
		selected_battle_character = null
		selected_character_was_defeated = false
		var board = get_node_or_null("HexBattlefield")
		if is_instance_valid(board):
			board.inspect_unit(null)
	)
	# Place this overlay above both side panels, but let normal battle taps
	# through while it is hidden.
	hud.get_parent().move_child(hud, -1)

# The phone's CSS/native display points can be much smaller than its
# renderer framebuffer. Keep the side controls and overlay close action
# comfortable after Godot's viewport stretch and native display scale.
func _horizontal_point_scale() -> float:
	var point_height := float(DisplayServer.window_get_size().y)
	if OS.has_feature("web"):
		var browser = JavaScriptBridge.get_interface("window")
		if browser != null:
			point_height = float(browser.innerHeight)
			var visual = browser.visualViewport
			if visual != null and float(visual.height) > 0.0:
				point_height = minf(point_height, float(visual.height))
	elif preload("res://scripts/web_viewport.gd").is_native_handheld():
		point_height /= maxf(1.0, DisplayServer.screen_get_scale())
	return maxf(0.1, point_height / maxf(1.0, get_viewport_rect().size.y))

func _horizontal_button_metrics(button: Button) -> void:
	button.custom_minimum_size.y = horizontal_touch_min
	button.add_theme_font_size_override("font_size", horizontal_label_font)

func _horizontal_update_metrics() -> void:
	var point_scale := _horizontal_point_scale()
	horizontal_touch_min = maxf(100.0, ceil(44.0 / point_scale))
	horizontal_label_font = maxi(28, ceili(13.0 / point_scale))
	horizontal_small_font = maxi(25, ceili(12.0 / point_scale))
	for column in horizontal_team_lists:
		(column.get_child(0) as Label).add_theme_font_size_override("font_size", horizontal_small_font)
	for entry in roster_rows:
		_horizontal_button_metrics(entry.button)
	_horizontal_button_metrics(horizontal_close)
	score_label.add_theme_font_size_override("font_size", horizontal_label_font)
	ledger_title_label.add_theme_font_size_override("font_size", horizontal_label_font)
	ledger_stats_label.add_theme_font_size_override("font_size", horizontal_small_font)
	ledger_effects_label.add_theme_font_size_override("font_size", horizontal_small_font)
	for control in results_panel.get_children():
		if control is Button:
			_horizontal_button_metrics(control)
		elif control is Label:
			control.add_theme_font_size_override("font_size", horizontal_small_font)

func _horizontal_layout(safe: Rect2) -> void:
	# Rotate the existing calibrated arena texture and 32 world cells.
	# Crop outer decorative edges to free screen area; actual hex rectangle
	# and expected character envelope still fit. No world coords are changed.
	_horizontal_update_metrics()
	# Reserve enough lateral space for the long roster names at minimum
	# readable font sizes, including the panel padding.
	var side := maxf(maxf(225.0, safe.size.x * 0.135), horizontal_label_font * 5.8 + 30.0)
	var board_width := safe.size.x - side * 2.0 - 16.0
	var zoom := minf(board_width / 560.0, (safe.size.y - 100.0) / 340.0)
	var basis := Transform2D(Vector2(0, zoom), Vector2(-zoom, 0), Vector2.ZERO)
	basis.origin = safe.get_center() + Vector2(0, 24) - basis.basis_xform(Vector2(430, 355))
	get_viewport().canvas_transform = basis
	for i in range(2):
		var panel := horizontal_side_panels[i]
		panel.position = safe.position + Vector2(4 if i == 0 else safe.size.x - side + 4, 8)
		panel.size = Vector2(side - 8, safe.size.y - 16)
	horizontal_score_panel.position = safe.position + Vector2(side + 8, 6)
	horizontal_score_panel.size = Vector2(board_width, 74)
	hud.position = safe.position + Vector2(side + 8, 90)
	hud.size = Vector2(board_width, safe.size.y - 100)

func _layout_battle_hud() -> void:
	var viewport_size := get_viewport_rect().size
	if mobile_battle:
		var safe_rect := preload("res://scripts/web_viewport.gd").safe_viewport_rect(get_viewport_rect())
		viewport_size = safe_rect.size
		if horizontal_arena:
			_horizontal_layout(safe_rect)
			return
		var board_width := viewport_size.x * 0.45
		# Crop decorative ceiling and footer rather than stretching the art.
		# Retain the outer arena tiles and the full expected sprite envelope.
		var zoom := minf(viewport_size.y / 560.0, board_width / 460.0)
		var offset := safe_rect.position + Vector2(board_width * 0.5, viewport_size.y * 0.5) - Vector2(430, 355) * zoom
		get_viewport().canvas_transform = Transform2D(Vector2(zoom, 0), Vector2(0, zoom), offset)
		hud.position = safe_rect.position + Vector2(board_width + 6, 6)
		hud.size = Vector2(viewport_size.x - board_width - 12, viewport_size.y - 12)
		return
	hud.position = Vector2(680, 16)
	hud.size = Vector2(maxf(330.0, viewport_size.x - 700.0), maxf(640.0, viewport_size.y - 34.0))


func _add_roster_entry(unit: Node) -> void:
	var button := Button.new()
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.custom_minimum_size.y = 100 if mobile_battle else 32
	button.add_theme_font_size_override("font_size", 28 if mobile_battle else 13)
	button.add_theme_color_override("font_color", ALLY_COLOR if unit.team_id == 1 else ENEMY_COLOR)
	button.add_theme_color_override("font_hover_color", ALLY_COLOR if unit.team_id == 1 else ENEMY_COLOR)
	button.text = unit.get_character_name()
	var entry := {"unit": weakref(unit), "name": unit.get_character_name(), "team": unit.team_id, "button": button}
	roster_rows.append(entry)
	if horizontal_arena:
		_horizontal_button_metrics(button)
		horizontal_team_lists[unit.team_id - 1].add_child(button)
	else:
		roster_panel.add_child(button)
		# Units spawn as a player block and an opponent block; interleave their columns.
		var team_index: int = 0
		for row in roster_rows:
			if row["team"] == unit.team_id:
				team_index += 1
		roster_panel.move_child(button, mini(roster_panel.get_child_count() - 1, (team_index - 1) * 2 + unit.team_id - 1))
	button.pressed.connect(func():
		var character = entry["unit"].get_ref()
		if is_instance_valid(character) and character.is_alive and not combat_over:
			_select_battle_unit(character)
	)


func _update_roster() -> void:
	for entry in roster_rows:
		var button: Button = entry["button"]
		var unit = entry["unit"].get_ref()
		if not is_instance_valid(unit) or not unit.is_alive:
			button.text = entry["name"] + "  ·  KO"
			button.disabled = true
		else:
			button.text = ("%s\n%d/%d" if mobile_battle else "%s  %d/%d") % [entry["name"], unit.current_health, unit.max_health]
			button.disabled = combat_over


func _select_battle_unit(unit: Node) -> void:
	selected_battle_character = unit
	selected_character_was_defeated = false
	var board = get_node_or_null("HexBattlefield")
	if is_instance_valid(board):
		board.inspect_unit(unit)
	ledger_panel.show()
	if horizontal_arena:
		hud.show()
		horizontal_close.show()
	update_battle_ledger()
	if mobile_battle:
		_layout_battle_hud.call_deferred()


func create_battle_ledger() -> void:
	ledger_panel = PanelContainer.new()
	ledger_panel.name = "BattleLedger"
	ledger_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hud_content.add_child(ledger_panel)
	var ledger_content := VBoxContainer.new()
	ledger_panel.add_child(ledger_content)
	ledger_title_label = Label.new()
	ledger_title_label.text = "Select a unit to inspect"
	ledger_title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ledger_title_label.add_theme_font_size_override("font_size", 26 if mobile_battle else 18)
	ledger_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ledger_content.add_child(ledger_title_label)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	ledger_content.add_child(scroll)
	var details := VBoxContainer.new()
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	details.add_theme_constant_override("separation", 10)
	scroll.add_child(details)
	ledger_stats_label = Label.new()
	ledger_stats_label.add_theme_font_size_override("font_size", 26 if mobile_battle else 15)
	ledger_stats_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	details.add_child(ledger_stats_label)
	ledger_effects_label = Label.new()
	ledger_effects_label.add_theme_font_size_override("font_size", 24 if mobile_battle else 13)
	ledger_effects_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	details.add_child(ledger_effects_label)


# =========================================================
# UPDATE BATTLE LEDGER
# =========================================================

func update_battle_ledger() -> void:
	_update_roster()
	if selected_battle_character == null:
		return


	if not is_instance_valid(
		selected_battle_character
	):

		if not selected_character_was_defeated:

			selected_character_was_defeated = true


			ledger_title_label.text = (
				last_ledger_title
				+ " - DEFEATED"
			)


			ledger_stats_label.text = (
				last_ledger_stats
			)


			ledger_effects_label.text = (
				last_ledger_effects
			)


		return


	var character = (
		selected_battle_character
	)


	if character.character_data == null:
		return


	var team_text: String = (
		"PLAYER"
	)


	if character.team_id == 2:

		team_text = (
			"OPPONENT"
		)


	var character_name: String = (
		character.get_character_name()
	)


	var title_text: String = (
		character_name
		+ " - "
		+ team_text
	)


	if not character.is_alive:

		title_text += (
			" - DEFEATED"
		)


	ledger_title_label.text = (
		title_text
	)


	# =====================================================
	# CURRENT DAMAGE
	# =====================================================

	var current_damage: int = (
		character.damage
		+ character.fighter_momentum_bonus
		+ character.united_colony_damage_bonus
		+ character.get_temporary_damage_bonus()
	)


	# =====================================================
	# TARGET
	# =====================================================

	var target_name: String = (
		"None"
	)


	if (
		character.target != null
		and is_instance_valid(
			character.target
		)
	):

		if character.target.is_alive:

			target_name = (
				character.target.get_character_name()
			)


	# =====================================================
	# LIVE STATS
	# =====================================================

	var stats_text: String = (
		"Faction: "
		+ character.character_data.faction
		+ "\n"
		+ "Class: "
		+ character.character_data.class_role
		+ "\n"
		+ "HP: "
		+ str(character.current_health)
		+ " / "
		+ str(character.max_health)
		+ "\n"
		+ "Shield: "
		+ str(character.current_shield)
		+ "\n"
		+ "ATK: "
		+ str(current_damage)
		+ "\n"
		+ "Move Speed: "
		+ str(
			snapped(
				character.get_current_move_speed(),
				0.1
			)
		)
		+ "\n"
		+ "Range: "
		+ str(character.get_attack_range_hexes())
		+ " hexes"
		+ "\n"
		+ "Natural: "
		+ str(character.get_natural_attack_hexes())
		+ " hexes (amber = extended)"
		+ "\n"
		+ "Cooldown: "
		+ str(
			snapped(
				character.get_current_attack_cooldown(),
				0.01
			)
		)
		+ " sec"
		+ "\n"
		+ "Fire rate: "
		+ str(snapped(1.0 / maxf(0.01, character.get_current_attack_cooldown()), 0.01))
		+ " attacks/sec"
		+ "\n"
		+ "Target: "
		+ target_name
	)


	ledger_stats_label.text = (
		stats_text
	)


	var effects_text: String = (
		get_live_effect_text(
			character
		)
	)


	ledger_effects_label.text = (
		effects_text
	)


	last_ledger_title = (
		title_text
	)

	last_ledger_stats = (
		stats_text
	)

	last_ledger_effects = (
		effects_text
	)


# =========================================================
# LIVE EFFECT TEXT
# =========================================================

func get_live_effect_text(
	character: Node
) -> String:

	var lines: Array[String] = []


	var faction_name: String = (
		character.character_data.faction
	)


	# =====================================================
	# BASIC STARTING ABILITY
	# =====================================================

	var basic_id: String = (
		character.character_data.basic_ability_id
	)


	if basic_id != "":

		var basic_ability: Dictionary = (
			UpgradeDatabase.get_basic_ability(
				basic_id
			)
		)


		if not basic_ability.is_empty():

			if basic_ability.has(
				"name"
			):

				lines.append(
					"BASIC: "
					+ str(
						basic_ability["name"]
					)
				)


	# =====================================================
	# FACTION SYNERGY
	# =====================================================

	if faction_name == "Vesper":

		if character.faction_synergy_tier >= 4:

			lines.append(
				"TRAIT: Hive Mind"
			)

		elif character.faction_synergy_tier >= 2:

			lines.append(
				"TRAIT: Hive Bond"
			)


	elif faction_name == "Anttalope":

		if character.faction_synergy_tier >= 4:

			lines.append(
				"TRAIT: Perfect Hunt"
			)

		elif character.faction_synergy_tier >= 2:

			lines.append(
				"TRAIT: Hunter's Focus"
			)


	elif faction_name == "Lepidra":

		if character.faction_synergy_tier >= 4:

			lines.append(
				"TRAIT: Lunar Veil"
			)

		elif character.faction_synergy_tier >= 2:

			lines.append(
				"TRAIT: Veil of Dust"
			)


	elif faction_name == "Formicara":

		if character.faction_synergy_tier >= 4:

			lines.append(
				"TRAIT: United Colony"
			)

		elif character.faction_synergy_tier >= 2:

			lines.append(
				"TRAIT: Colony Discipline"
			)


	elif faction_name == "Caraphex":

		if character.faction_synergy_tier >= 4:

			lines.append(
				"TRAIT: Last Shell"
			)

		elif character.faction_synergy_tier >= 2:

			lines.append(
				"TRAIT: Reinforced Carapace"
			)


	elif faction_name == "Scolyra":

		if character.faction_synergy_tier >= 4:

			lines.append(
				"TRAIT: Predatory Frenzy"
			)

		elif character.faction_synergy_tier >= 2:

			lines.append(
				"TRAIT: Venomous Assault"
			)


	# =====================================================
	# CLASS SYNERGY
	# =====================================================

	if character.class_synergy_tier >= 2:

		var role_name: String = (
			character.character_data.class_role
		)


		if role_name == "Vanguard":

			if character.class_synergy_tier >= 4:

				lines.append(
					"CLASS: Fortress"
				)

			else:

				lines.append(
					"CLASS: Bulwark"
				)


		elif role_name == "Fighter":

			if character.class_synergy_tier >= 4:

				lines.append(
					"CLASS: War Machine"
				)

			else:

				lines.append(
					"CLASS: Battle Momentum"
				)


		elif role_name == "Assassin":

			if character.class_synergy_tier >= 4:

				lines.append(
					"CLASS: Execution Protocol"
				)

			else:

				lines.append(
					"CLASS: Shadow Rush"
				)


		elif role_name == "Marksman":

			if character.class_synergy_tier >= 4:

				lines.append(
					"CLASS: Deadeye"
				)

			else:

				lines.append(
					"CLASS: Steady Aim"
				)


		elif role_name == "Support":

			if character.class_synergy_tier >= 4:

				lines.append(
					"CLASS: Overwhelming Presence"
				)

			else:

				lines.append(
					"CLASS: Inspiring Presence"
				)


	# =====================================================
	# SUPPORT TEAM BUFF
	# =====================================================

	if character.support_synergy_tier >= 4:

		lines.append(
			"BUFF: Overwhelming Presence +10% AS"
		)


	elif character.support_synergy_tier >= 2:

		lines.append(
			"BUFF: Inspiring Presence +5% AS"
		)


	# =====================================================
	# FIGHTER MOMENTUM
	# =====================================================

	if character.fighter_momentum_bonus > 0:

		var momentum_name: String = (
			"Battle Momentum"
		)


		if character.class_synergy_tier >= 4:

			momentum_name = (
				"War Machine"
			)


		lines.append(
			momentum_name
			+ ": +"
			+ str(
				character.fighter_momentum_bonus
			)
			+ " ATK"
		)


	# =====================================================
	# MARKSMAN STACKS
	# =====================================================

	if character.steady_aim_stacks > 0:

		var aim_name: String = (
			"Steady Aim"
		)


		if character.class_synergy_tier >= 4:

			aim_name = (
				"Deadeye"
			)


		lines.append(
			aim_name
			+ ": "
			+ str(
				character.steady_aim_stacks
			)
			+ "/4 stacks"
		)


	# =====================================================
	# SHIELD
	# =====================================================

	if character.current_shield > 0:

		lines.append(
			"Shield: "
			+ str(
				character.current_shield
			)
			+ " HP"
		)


	# =====================================================
	# GENERIC DAMAGE BUFFS
	# =====================================================

	if character.damage_buffs.size() > 0:

		lines.append(
			"Temporary Damage Buff Active"
		)


	# =====================================================
	# GENERIC MOVE SPEED BUFFS
	# =====================================================

	if character.move_speed_buffs.size() > 0:

		lines.append(
			"Movement Speed Buff Active"
		)


	# =====================================================
	# GENERIC ATTACK SPEED BUFFS
	# =====================================================

	if character.attack_speed_buffs.size() > 0:

		lines.append(
			"Attack Speed Buff Active"
		)


	# =====================================================
	# DAMAGE REDUCTION BUFFS
	# =====================================================

	if character.damage_reduction_buffs.size() > 0:

		lines.append(
			"Damage Reduction Active"
		)


	# =====================================================
	# MOVEMENT SLOW
	# =====================================================

	if character.move_slow_effects.size() > 0:

		lines.append(
			"Movement Slow Active"
		)


	# =====================================================
	# ATTACK SPEED SLOW
	# =====================================================

	if character.attack_slow_effects.size() > 0:

		lines.append(
			"Attack Speed Slow Active"
		)


	# =====================================================
	# DAMAGE OVER TIME
	# =====================================================

	if character.active_dots.size() > 0:

		lines.append(
			"Damage Over Time Active"
		)


	# =====================================================
	# CORRODED
	# =====================================================

	if character.corrosion_timer > 0:

		lines.append(
			"Corroded"
		)


	# =====================================================
	# MARKED
	# =====================================================

	if character.marked_timer > 0:

		lines.append(
			"Marked"
		)


	# =====================================================
	# UNITED COLONY
	# =====================================================

	if character.united_colony_damage_bonus > 0:

		lines.append(
			"United Colony: +"
			+ str(
				character.united_colony_damage_bonus
			)
			+ " ATK"
		)


	# =====================================================
	# PLAYER UPGRADES
	# =====================================================

	var loadouts: Dictionary = GameState.character_upgrades if character.team_id == 1 else GameState.enemy_character_upgrades
	var upgrade_names: Array[String] = []
	for upgrade in loadouts.get(character.get_character_name(), []):
		if upgrade.has("name"):
			upgrade_names.append(str(upgrade["name"]))
	lines.append("UPGRADES: " + (", ".join(upgrade_names) if not upgrade_names.is_empty() else "None"))


	if lines.size() == 0:

		return (
			"No active effects."
		)


	return (
		"\n".join(
			lines
		)
	)


# =========================================================
# SCORE DISPLAY
# =========================================================

func update_score_label() -> void:

	if horizontal_arena:
		score_label.text = "ROUND %d · FIRST TO %d · %d — %d" % [GameState.current_round, GameState.wins_needed, GameState.player_round_wins, GameState.enemy_round_wins]
	else:
		score_label.text = "ROUND %d  ·  FIRST TO %d\nPLAYER  %d  —  %d  OPPONENT" % [GameState.current_round, GameState.wins_needed, GameState.player_round_wins, GameState.enemy_round_wins]
