extends Node

var _passed: int = 0
var _failed: int = 0
var _failures: Array[String] = []
var _saved_backup_raw: String = ""
var _had_existing_save: bool = false


func _ready() -> void:
	SfxSynth.set_muted(true)
	_backup_user_save()
	_execute_all_tests.call_deferred()


func _execute_all_tests() -> void:
	await _run_test("1. Board line clearing & no-clear signal", _test_board_line_clearing)
	await _run_test("2. T-Spin detection", _test_t_spin_detection)
	await _run_test("3. Piece collision & SRS rotation", _test_piece_collision_and_rotation)
	await _run_test("4. Hold & next-piece queue", _test_hold_and_next_queue)
	await _run_test("5. Weapon attack triggers & stale clear isolation", _test_weapon_attack_triggers)
	await _run_test("6. Enemy damage, 5/4/4/3 actions, Interrupt & Clutch", _test_enemy_damage_and_actions)
	await _run_test("7. Weapon evolution", _test_weapon_evolution)
	await _run_test("8. Elemental status effects & synergies", _test_elements_and_synergies)
	await _run_test("9. Synergy research unlock gating", _test_synergy_unlock_gating)
	await _run_test("10. Research purchases & prerequisites", _test_research_purchases)
	await _run_test("11. Meta upgrades & multipliers", _test_meta_upgrades)
	await _run_test("12. Save and load round-trip", _test_save_load)
	await _run_test("13. Prestige rebirth & Void Blessings", _test_prestige)
	await _run_test("14. Prestige checkpoint, reload, legacy saves & rapid confirm", _test_prestige_checkpoint_and_legacy_saves)
	await _run_test("15. Native high-density pixel asset dimensions", _test_high_density_asset_dimensions)

	_restore_user_save()

	print("")
	print("=== TETRIS: ENDLESS DESCENT REGRESSION SUITE ===")
	print("Passed: %d | Failed: %d" % [_passed, _failed])
	if _failed > 0:
		for msg in _failures:
			push_error(msg)
			print("FAIL: " + msg)
		get_tree().quit(1)
	else:
		print("ALL REGRESSION TESTS PASSED")
		get_tree().quit(0)


func _run_test(label: String, fn: Callable) -> void:
	var before_fails: int = _failed
	await fn.call()
	if _failed == before_fails:
		_passed += 1
		print("[PASS] " + label)
	else:
		print("[FAIL] " + label)


func _assert_true(cond: bool, message: String) -> void:
	if not cond:
		_failed += 1
		_failures.append(message)


func _assert_eq(actual: Variant, expected: Variant, message: String) -> void:
	if actual != expected:
		_failed += 1
		_failures.append("%s (expected=%s, actual=%s)" % [message, str(expected), str(actual)])


func _backup_user_save() -> void:
	if FileAccess.file_exists(SaveManager.SAVE_PATH):
		_had_existing_save = true
		var f: FileAccess = FileAccess.open(SaveManager.SAVE_PATH, FileAccess.READ)
		if f != null:
			_saved_backup_raw = f.get_as_text()
			f.close()


func _restore_user_save() -> void:
	if _had_existing_save:
		var f: FileAccess = FileAccess.open(SaveManager.SAVE_PATH, FileAccess.WRITE)
		if f != null:
			f.store_string(_saved_backup_raw)
			f.close()
		SaveManager.load_game()
	else:
		SaveManager.reset_to_defaults()
		SaveManager.save_game()


func _make_harness() -> Dictionary:
	var board := TetrisBoard.new()
	var engine := WeaponAndElementEngine.new()
	var combat := CombatManager.new()
	add_child(board)
	add_child(engine)
	add_child(combat)
	combat.bind_systems(board, engine)
	return {"board": board, "engine": engine, "combat": combat}


func _free_harness(h: Dictionary) -> void:
	for k in ["combat", "engine", "board"]:
		var n: Node = h.get(k, null)
		if n != null:
			remove_child(n)
			n.free()


func _test_high_density_asset_dimensions() -> void:
	var hero: Texture2D = AssetRegistry.get_character_texture("ignis")
	var standard_enemy: Texture2D = AssetRegistry.get_enemy_texture("slime")
	var boss: Texture2D = AssetRegistry.get_enemy_texture("boss_abyssal_wyrm")
	_assert_eq(hero.get_width(), 16, "Playable character art preserves its 16px source width")
	_assert_eq(hero.get_height(), 16, "Playable character art preserves its 16px source height")
	_assert_eq(standard_enemy.get_width(), 16, "Standard enemy art preserves its 16px source width")
	_assert_eq(boss.get_width(), 16, "Boss art preserves its 16px source width")
	_assert_eq(boss.get_height(), 16, "Boss art preserves its 16px source height")


func _hard_drop_and_wait(board: TetrisBoard) -> void:
	board.action_hard_drop()
	await get_tree().create_timer(0.35).timeout

func _make_cell(piece_id: String = "L", elem: int = GameData.Element.NONE) -> Dictionary:
	return {
		"piece_id": piece_id,
		"color": GameData.PIECE_COLORS.get(piece_id, Color.WHITE),
		"element": elem,
		"modifier": GameData.TileModifierType.NONE,
		"burned": false
	}


func _fill_row_except(board: TetrisBoard, row_y: int, missing_cols: Array[int], piece_id: String = "G") -> void:
	for x in range(TetrisBoard.COLS):
		if missing_cols.has(x):
			board.grid[row_y][x] = null
		else:
			board.grid[row_y][x] = _make_cell(piece_id)


func _test_board_line_clearing() -> void:
	SaveManager.reset_to_defaults()
	var board := TetrisBoard.new()
	add_child(board)

	var clear_events: Array[Dictionary] = []
	board.lines_cleared.connect(func(d: Dictionary) -> void: clear_events.append(d.duplicate(true)))

	# 1. No-clear piece must explicitly emit line_count = 0
	board.active_piece_id = "O"
	board.active_rot = 0
	board.active_pos = Vector2i(3, TetrisBoard.TOTAL_ROWS - 2)
	await _hard_drop_and_wait(board)
	_assert_eq(clear_events.size(), 1, "No-clear lock must emit lines_cleared")
	_assert_eq(int(clear_events[0]["line_count"]), 0, "No-clear lock must resolve line_count = 0")
	_assert_eq(bool(clear_events[0]["is_tetris"]), false, "No-clear lock must have is_tetris = false")
	_assert_eq(bool(clear_events[0]["is_t_spin"]), false, "No-clear lock must have is_t_spin = false")
	_assert_eq(int(board.last_clear_result["line_count"]), 0, "board.last_clear_result must reflect 0")

	# 2. Single line clear via I-piece horizontal at bottom row
	board.reset_board()
	clear_events.clear()
	var bottom_y: int = TetrisBoard.TOTAL_ROWS - 1
	_fill_row_except(board, bottom_y, [0, 1, 2, 3], "L")
	board.active_piece_id = "I"
	board.active_rot = 0 # horizontal cells at y+1 -> pos.y = bottom_y - 1
	board.active_pos = Vector2i(0, bottom_y - 1)
	await _hard_drop_and_wait(board)
	_assert_eq(clear_events.size(), 1, "1-line clear emits once")
	_assert_eq(int(clear_events[0]["line_count"]), 1, "Single row clear reports line_count = 1")
	_assert_eq(int(clear_events[0]["combo"]), 0, "First clear sets combo = 0")

	# 3. Consecutive clear increments combo; subsequent no-clear resets combo to -1
	_fill_row_except(board, bottom_y, [0, 1, 2, 3], "L")
	board.active_piece_id = "I"
	board.active_rot = 0
	board.active_pos = Vector2i(0, bottom_y - 1)
	await _hard_drop_and_wait(board)
	_assert_eq(int(clear_events[1]["combo"]), 1, "Consecutive clear increments combo to 1")

	board.active_piece_id = "O"
	board.active_rot = 0
	board.active_pos = Vector2i(0, 4)
	await _hard_drop_and_wait(board)
	_assert_eq(int(clear_events[2]["line_count"]), 0, "Subsequent no-clear resolves line_count = 0")
	_assert_eq(board.combo_count, -1, "No-clear resets combo_count to -1")

	# 4. 4-line Tetris clear
	board.reset_board()
	clear_events.clear()
	for dy in range(4):
		_fill_row_except(board, bottom_y - dy, [0], "L")
	board.active_piece_id = "I"
	board.active_rot = 1 # vertical at x+2, rows y+0..y+3 -> pos.x = -2
	board.active_pos = Vector2i(-2, bottom_y - 3)
	await _hard_drop_and_wait(board)
	_assert_eq(int(clear_events[0]["line_count"]), 4, "4-row fill resolves line_count = 4")
	_assert_true(bool(clear_events[0]["is_tetris"]), "4-row clear sets is_tetris = true")

	remove_child(board)
	board.free()


func _test_t_spin_detection() -> void:
	SaveManager.reset_to_defaults()
	var board := TetrisBoard.new()
	add_child(board)

	var clear_events: Array[Dictionary] = []
	board.lines_cleared.connect(func(d: Dictionary) -> void: clear_events.append(d.duplicate(true)))

	# Build a clean T-Spin Double overhang in bottom two rows:
	# T at pos=(3, TOTAL_ROWS-3), rot=2 occupies (3,R-2),(4,R-2),(5,R-2),(4,R-1)
	# Center is (4, R-2). 4 corners: (3,R-3),(5,R-3),(5,R-1),(3,R-1).
	var r1: int = TetrisBoard.TOTAL_ROWS - 1
	var r2: int = TetrisBoard.TOTAL_ROWS - 2
	var r3: int = TetrisBoard.TOTAL_ROWS - 3
	_fill_row_except(board, r1, [4], "G")
	_fill_row_except(board, r2, [3, 4, 5], "G")
	board.grid[r3][3] = _make_cell("G") # overhang top-left corner -> 3 of 4 corners blocked, front corners (3,r1),(5,r1) both blocked!

	board.active_piece_id = "T"
	board.active_rot = 1
	board.active_pos = Vector2i(3, r3)
	var rotated: bool = board.action_rotate_cw()
	_assert_true(rotated, "T-piece should rotate into T-slot")
	await _hard_drop_and_wait(board)
	_assert_eq(clear_events.size(), 1, "T-Spin lock emits clear result")
	_assert_eq(int(clear_events[0]["line_count"]), 2, "T-Spin Double clears 2 rows")
	_assert_true(bool(clear_events[0]["is_t_spin"]), "3-corner + front blocked after rotate detects T-Spin")

	# Locking T without rotating must NOT be a T-Spin
	board.reset_board()
	clear_events.clear()
	_fill_row_except(board, r1, [3, 4, 5], "G")
	board.grid[r3][3] = _make_cell("G")
	board.grid[r3][5] = _make_cell("G")
	board.active_piece_id = "T"
	board.active_rot = 2
	board.active_pos = Vector2i(3, r3 - 4)
	board.last_action_was_rotate = false
	await _hard_drop_and_wait(board)
	_assert_eq(bool(clear_events[0]["is_t_spin"]), false, "Dropping T without last_action_was_rotate is not a T-Spin")

	remove_child(board)
	board.free()


func _test_piece_collision_and_rotation() -> void:
	SaveManager.reset_to_defaults()
	var board := TetrisBoard.new()
	add_child(board)

	board.active_piece_id = "T"
	board.active_rot = 0
	board.active_pos = Vector2i(0, 6)
	_assert_eq(board.action_move_left(), false, "Left wall blocks moving past column 0")

	board.active_pos = Vector2i(TetrisBoard.COLS - 3, 6)
	_assert_eq(board.action_move_right(), false, "Right wall blocks moving past column 9")

	# Occupied cell collision
	board.grid[7][4] = _make_cell("G")
	board.active_pos = Vector2i(1, 6)
	_assert_eq(board.action_move_right(), false, "Occupied grid cell blocks horizontal move")

	# SRS wall kick against left wall: I-piece vertical at left edge kicks right when rotating to horizontal
	board.reset_board()
	board.active_piece_id = "I"
	board.active_rot = 3 # vertical at x+1 -> x=0 requires pos.x = -1
	board.active_pos = Vector2i(-1, 8)
	var kicked: bool = board.action_rotate_cw()
	_assert_true(kicked, "SRS wall kick allows I-piece rotation at left wall")
	_assert_true(board.active_pos.x >= 0, "SRS wall kick shifts I-piece inside bounds")

	remove_child(board)
	board.free()


func _test_hold_and_next_queue() -> void:
	SaveManager.reset_to_defaults()
	var board := TetrisBoard.new()
	add_child(board)

	_assert_eq(board.next_queue.size(), TetrisBoard.NEXT_QUEUE_SIZE, "Next queue starts full")
	var first_active: String = board.active_piece_id
	var expected_next: String = str(board.next_queue[0]["id"])

	_assert_true(board.action_hold(), "First hold succeeds")
	_assert_eq(board.hold_piece_id, first_active, "Hold slot stores previous active piece")
	_assert_eq(board.active_piece_id, expected_next, "Next piece spawns into active slot")
	_assert_eq(board.next_queue.size(), TetrisBoard.NEXT_QUEUE_SIZE, "Next queue refills to 4 after hold")
	_assert_eq(board.action_hold(), false, "Cannot hold twice on the same piece")

	await _hard_drop_and_wait(board)
	_assert_true(board.can_hold, "Locking a piece re-enables hold")
	var second_active: String = board.active_piece_id
	_assert_true(board.action_hold(), "Hold swap succeeds after lock")
	_assert_eq(board.active_piece_id, first_active, "Swapped-in piece matches held piece")
	_assert_eq(board.hold_piece_id, second_active, "Hold slot updates to swapped-out piece")

	remove_child(board)
	board.free()


func _test_weapon_attack_triggers() -> void:
	SaveManager.reset_to_defaults()
	var h: Dictionary = _make_harness()
	var board: TetrisBoard = h["board"]
	var engine: WeaponAndElementEngine = h["engine"]
	var combat: CombatManager = h["combat"]

	combat.start_run("vex", 0) # starts with "I" weapon, no Ignis 2-line nova passive
	combat.active_enemies.clear()
	combat._spawn_enemy_instance("slime", 1)
	var enemy: Dictionary = combat.active_enemies[0]
	enemy["hp"] = BigNumber.from_float(50000.0)
	enemy["max_hp"] = BigNumber.from_float(50000.0)

	var fired_weapons: Array[String] = []
	engine.weapon_fired.connect(func(pid: String, _hits: Array, _vfx: Dictionary) -> void: fired_weapons.append(pid))

	# A. step_auto_tick must NOT auto-fire equipped weapons
	var start_hp: BigNumber = enemy["hp"].duplicate_bn()
	combat._process(5.0)
	_assert_eq(fired_weapons.size(), 0, "step_auto_tick/_process must not auto-fire equipped weapons")
	_assert_true(enemy["hp"].eq(start_hp), "No damage dealt during idle ticks without DoTs/summons")

	# B. Every settled I piece fires one soft attack, even without a clear.
	board.active_piece_id = "I"
	board.active_rot = 0
	board.active_pos = Vector2i(0, 5)
	await _hard_drop_and_wait(board)
	_assert_eq(fired_weapons.size(), 1, "Settling an I piece without a clear fires one soft attack")
	_assert_eq(fired_weapons[0], "I", "Soft attack matches the settled piece shape")
	_assert_true(enemy["hp"].lt(start_hp), "Settled-piece soft attack deals damage")

	# C. A line clear fires the soft attack first, then the heavy clear attack.
	fired_weapons.clear()
	var bottom_y: int = TetrisBoard.TOTAL_ROWS - 1
	_fill_row_except(board, bottom_y, [0, 1, 2, 3], "G")
	board.active_piece_id = "I"
	board.active_rot = 0
	board.active_pos = Vector2i(0, bottom_y - 1)
	var hp_before_1line: BigNumber = enemy["hp"].duplicate_bn()
	await _hard_drop_and_wait(board)
	_assert_eq(fired_weapons.size(), 2, "1-line clear fires one soft and one heavy I attack")
	_assert_eq(fired_weapons[0], "I", "Soft attack uses the settled I piece")
	_assert_eq(fired_weapons[1], "I", "Heavy clear attack uses the represented I cells")
	var dmg_1line: BigNumber = hp_before_1line.sub(enemy["hp"])
	# D. Clearing 4 lines preserves damage scaling (dmg_4line > dmg_1line)
	fired_weapons.clear()
	board.reset_board()
	enemy["hp"] = BigNumber.from_float(50000.0)
	var hp_before_4: BigNumber = enemy["hp"].duplicate_bn()
	for dy in range(4):
		_fill_row_except(board, bottom_y - dy, [0], "G")
	board.active_piece_id = "I"
	board.active_rot = 1
	board.active_pos = Vector2i(-2, bottom_y - 3)
	await _hard_drop_and_wait(board)
	var dmg_4line: BigNumber = hp_before_4.sub(enemy["hp"])
	_assert_eq(fired_weapons.size(), 2, "4-line clear fires one soft I attack and one heavy I attack")
	_assert_true(dmg_4line.gt(dmg_1line.mul_float(2.0)), "Multi-line Tetris clear scales damage up")

	# E. Stale line-clear check: immediate no-clear piece at threshold must NOT reuse Tetris/T-Spin or fire Clutch!
	fired_weapons.clear()
	var clutch_hits: Array[BigNumber] = []
	var interrupt_events: Array[String] = []
	combat.clutch_triggered.connect(func(d: BigNumber) -> void: clutch_hits.append(d))
	combat.enemy_interrupted.connect(func(_del: int, r: String) -> void: interrupt_events.append(r))
	combat.pieces_sent = combat.get_effective_threshold() - 1 # next piece reaches threshold
	board.active_piece_id = "O"
	board.active_rot = 0
	board.active_pos = Vector2i(6, 5)
	await _hard_drop_and_wait(board)
	_assert_eq(fired_weapons.size(), 0, "Unequipped O piece does not fire a soft attack after the Tetris")
	_assert_eq(clutch_hits.size(), 0, "No-clear piece at threshold after Tetris must NOT trigger Clutch")
	_assert_eq(interrupt_events.size(), 0, "No-clear piece after Tetris must NOT trigger Interrupt")

	# F. Multiple equipped weapons only fire when justified by current cleared cells (no fallback firing!)
	engine.add_or_upgrade_weapon("L", 1)
	fired_weapons.clear()
	board.reset_board()
	_fill_row_except(board, bottom_y, [0, 1, 2], "T")
	board.active_piece_id = "T" # unequipped!
	board.active_rot = 0 # (1,0),(0,1),(1,1),(2,1) -> fills cols 0,1,2 of bottom_y
	board.active_pos = Vector2i(0, bottom_y - 1)
	await _hard_drop_and_wait(board)
	_assert_eq(fired_weapons.size(), 0, "Clearing row with only unequipped T cells fires 0 weapons (no fallback)")

	# L fires one soft attack; the heavy clear attack also fires I and L.
	fired_weapons.clear()
	board.reset_board()
	_fill_row_except(board, bottom_y, [0, 1, 2], "I")
	board.active_piece_id = "L"
	board.active_rot = 0 # (2,0),(0,1),(1,1),(2,1)
	board.active_pos = Vector2i(0, bottom_y - 1)
	await _hard_drop_and_wait(board)
	_assert_true(fired_weapons.has("I") and fired_weapons.has("L"), "Row with both I and L cells fires both equipped weapons")
	_assert_eq(fired_weapons.size(), 3, "One L soft attack plus two represented heavy-clear attacks fire")

	# G. DoTs and active summons continue working during step_auto_tick
	combat.paused_for_modal = false
	combat.active_enemies.clear()
	combat._spawn_enemy_instance("slime", 1)
	var dot_enemy: Dictionary = combat.active_enemies[0]
	dot_enemy["hp"] = BigNumber.from_float(5000.0)
	dot_enemy["max_hp"] = BigNumber.from_float(5000.0)
	dot_enemy["burn_dps"] = 40.0
	dot_enemy["burn_timer"] = 4.0
	engine.spawn_summon("bone_imp", combat._build_combat_context(false, 1.0))
	var hp_before_tick: BigNumber = dot_enemy["hp"].duplicate_bn()
	combat._process(0.6)
	combat._process(0.7)
	_assert_true(dot_enemy["hp"].lt(hp_before_tick), "Active summons and Burn DoTs continue dealing timed damage")

	# H. Manual Burst remains functional
	fired_weapons.clear()
	combat.burst_cooldown = 0.0
	var burst_ok: bool = combat.trigger_player_burst()
	_assert_true(burst_ok, "Manual Burst activates when off cooldown")
	_assert_true(fired_weapons.size() >= 2, "Vex Burst fires all equipped weapons")
	_assert_eq(combat.trigger_player_burst(), false, "Manual Burst enforces cooldown")

	_free_harness(h)


func _test_enemy_damage_and_actions() -> void:
	SaveManager.reset_to_defaults()
	var h: Dictionary = _make_harness()
	var board: TetrisBoard = h["board"]
	var combat: CombatManager = h["combat"]

	combat.start_run("oakhaven", 0)
	combat.active_enemies.clear()
	combat._spawn_enemy_instance("slime", 1) # Normal tier -> threshold 5
	combat._recalculate_piece_threshold()
	_assert_eq(combat.get_effective_threshold(), 5, "Normal enemy threshold is 5")

	var actions: Array[String] = []
	combat.enemy_action_triggered.connect(func(_e: Dictionary, summary: String) -> void: actions.append(summary))

	var hp_start: float = combat.player_hp
	# Send 4 non-clearing pieces -> must NOT trigger enemy action yet
	for _i in range(4):
		board.active_piece_id = "O"
		board.active_rot = 0
		board.active_pos = Vector2i(0, 4)
		await _hard_drop_and_wait(board)
	_assert_eq(actions.size(), 0, "Enemy must NOT act before 5th piece")
	_assert_eq(combat.pieces_sent, 4, "pieces_sent tracks 4 pieces")
	_assert_eq(combat.player_hp, hp_start, "Player takes no enemy action damage before threshold")

	# 5th piece triggers enemy action and resets pieces_sent to 0
	board.active_piece_id = "O"
	board.active_rot = 0
	board.active_pos = Vector2i(4, 4)
	await _hard_drop_and_wait(board)
	_assert_eq(actions.size(), 1, "Enemy acts strictly after 5th piece")
	_assert_eq(combat.pieces_sent, 0, "pieces_sent resets to 0 after enemy action")
	_assert_true(combat.player_hp < hp_start, "Enemy action deals damage to player")

	# Elite = 4, Mini-Boss = 4, Boss = 3
	combat.active_enemies.clear()
	combat._spawn_enemy_instance("elite_warden", 4)
	combat._recalculate_piece_threshold()
	_assert_eq(combat.base_action_threshold, 4, "Elite threshold is 4")

	combat.active_enemies.clear()
	combat._spawn_enemy_instance("miniboss_lich_lord", 5)
	combat._recalculate_piece_threshold()
	_assert_eq(combat.base_action_threshold, 4, "Mini-Boss threshold is 4")

	combat.active_enemies.clear()
	combat._spawn_enemy_instance("boss_abyssal_wyrm", 10)
	combat._recalculate_piece_threshold()
	_assert_eq(combat.base_action_threshold, 3, "Boss threshold is 3")

	# Tetris Interrupt extends threshold by +2 and Clutch Finisher fires on threshold line clear
	board.reset_board()
	combat.pieces_sent = 2 # next piece is 3rd (threshold = 3)
	var clutch_events: Array[BigNumber] = []
	var interrupt_events: Array[String] = []
	combat.clutch_triggered.connect(func(d: BigNumber) -> void: clutch_events.append(d))
	combat.enemy_interrupted.connect(func(_del: int, r: String) -> void: interrupt_events.append(r))
	var bottom_y: int = TetrisBoard.TOTAL_ROWS - 1
	for dy in range(4):
		_fill_row_except(board, bottom_y - dy, [0], "G")
	board.active_piece_id = "I"
	board.active_rot = 1
	board.active_pos = Vector2i(-2, bottom_y - 3)
	await _hard_drop_and_wait(board)
	_assert_eq(clutch_events.size(), 1, "Line clear on exact threshold piece triggers Clutch Finisher")
	_assert_eq(interrupt_events.size(), 1, "Tetris clear triggers Interrupt")
	_assert_eq(combat.get_effective_threshold(), 5, "Boss threshold extended from 3 to 5 by Tetris Interrupt")
	_assert_eq(combat.pieces_sent, 3, "Boss does not act at 3 because Interrupt extended threshold to 5")

	_free_harness(h)


func _test_weapon_evolution() -> void:
	var engine := WeaponAndElementEngine.new()
	add_child(engine)
	engine.reset_engine("I", 0, false, 4)

	var evolved_events: Array[String] = []
	engine.weapon_evolved.connect(func(pid: String, evo_name: String) -> void: evolved_events.append(pid + ":" + evo_name))

	var lv1_stats: Dictionary = engine.get_weapon_runtime_stats("I")
	_assert_eq(bool(lv1_stats["evolved"]), false, "Lv.1 weapon is not evolved")
	engine.add_or_upgrade_weapon("I", 4) # Lv.1 -> Lv.5
	var lv5_stats: Dictionary = engine.get_weapon_runtime_stats("I")
	_assert_true(bool(lv5_stats["evolved"]), "Weapon evolves at Lv.5")
	_assert_eq(evolved_events.size(), 1, "weapon_evolved signal emits once")
	_assert_eq(engine.get_weapon_display_name("I"), WeaponAndElementEngine.EVOLVED_NAMES["I"], "Evolved display name updates")
	_assert_true(float(lv5_stats["power"]) > float(lv1_stats["power"]) * 2.0, "Evolution boosts weapon power")

	remove_child(engine)
	engine.free()


func _test_elements_and_synergies() -> void:
	var engine := WeaponAndElementEngine.new()
	add_child(engine)
	engine.reset_engine("L", 0, true, 4) # Fire starting weapon, synergies enabled
	engine.add_or_upgrade_weapon("Z", 1) # Lightning weapon
	engine.add_or_upgrade_weapon("J", 1) # Ice weapon
	engine.add_or_upgrade_weapon("S", 1) # Nature weapon

	var synergies_fired: Array[int] = []
	engine.synergy_triggered.connect(func(syn_type: int, _t: Array, _vfx: Dictionary) -> void: synergies_fired.append(syn_type))

	var ctx: Dictionary = {
		"damage_mult": BigNumber.one(),
		"fire_damage_mult": 1.0,
		"aoe_mult": 1.0,
		"mastery_mult": 1.0,
		"synergy_mult": 1.0,
		"crit_chance": 0.0,
		"crit_mult": 1.85,
		"force_crit": false,
		"relics": []
	}

	var enemy := {
		"uid": 1,
		"name": "Dummy",
		"tier": GameData.EnemyTier.NORMAL,
		"hp": BigNumber.from_float(10000.0),
		"max_hp": BigNumber.from_float(10000.0),
		"active_elements": {},
		"burn_dps": 0.0,
		"burn_timer": 0.0,
		"poison_dps": 0.0,
		"poison_timer": 0.0,
		"chill_timer": 0.0,
		"shock_timer": 0.0,
		"stun_timer": 0.0,
		"armor_shred": 0.0
	}
	var enemies: Array[Dictionary] = [enemy]

	# Fire + Lightning -> Plasma Explosion
	engine.fire_weapon("L", enemies, ctx, 1.0)
	_assert_true(float(enemy["burn_dps"]) > 0.0 and float(enemy["burn_timer"]) > 0.0, "Fire applies Burn DoT")
	engine.fire_weapon("L", enemies, ctx, 1.0)
	engine.fire_weapon("Z", enemies, ctx, 1.0)
	_assert_true(float(enemy["shock_timer"]) > 0.0, "Lightning applies Shock")
	_assert_true(synergies_fired.has(GameData.SynergyType.PLASMA_EXPLOSION), "Fire + Lightning triggers Plasma Explosion")
	_assert_true(float(enemy["armor_shred"]) > 0.0, "Plasma Explosion shreds enemy armor")

	# Verify zero-stack leftover keys cannot trigger phantom synergy when hitting with Fire alone
	synergies_fired.clear()
	enemy["active_elements"] = {GameData.Element.LIGHTNING: 0}
	engine.fire_weapon("L", enemies, ctx, 1.0)
	engine.fire_weapon("L", enemies, ctx, 1.0)
	_assert_eq(synergies_fired.size(), 0, "Zero-stack leftover element must not trigger phantom synergy")

	# Ice + Nature -> Frozen Forest
	synergies_fired.clear()
	enemy["active_elements"] = {}
	engine.fire_weapon("J", enemies, ctx, 1.0)
	engine.fire_weapon("J", enemies, ctx, 1.0)
	_assert_true(float(enemy["chill_timer"]) > 0.0, "Ice applies Chill")
	engine.fire_weapon("S", enemies, ctx, 1.0)
	_assert_true(float(enemy["poison_dps"]) > 0.0, "Nature applies Poison")
	_assert_true(synergies_fired.has(GameData.SynergyType.FROZEN_FOREST), "Ice + Nature triggers Frozen Forest")

	# Fire + Nature -> Wildfire
	synergies_fired.clear()
	enemy["active_elements"] = {}
	engine.fire_weapon("L", enemies, ctx, 1.0)
	engine.fire_weapon("L", enemies, ctx, 1.0)
	engine.fire_weapon("S", enemies, ctx, 1.0)
	_assert_true(synergies_fired.has(GameData.SynergyType.WILDFIRE), "Fire + Nature triggers Wildfire")

	# Ice + Lightning -> Shatter (stuns enemy)
	synergies_fired.clear()
	enemy["active_elements"] = {}
	engine.fire_weapon("J", enemies, ctx, 1.0)
	engine.fire_weapon("J", enemies, ctx, 1.0)
	engine.fire_weapon("Z", enemies, ctx, 1.0)
	_assert_true(synergies_fired.has(GameData.SynergyType.SHATTER), "Ice + Lightning triggers Shatter")
	_assert_true(float(enemy["stun_timer"]) > 0.0, "Shatter applies stun")

	remove_child(engine)
	engine.free()


func _test_synergy_unlock_gating() -> void:
	SaveManager.reset_to_defaults()
	var h: Dictionary = _make_harness()
	var engine: WeaponAndElementEngine = h["engine"]
	var combat: CombatManager = h["combat"]

	# 1. Without unlock_synergies purchased, synergies MUST be disabled
	_assert_eq(SaveManager.has_research("unlock_synergies"), false, "Fresh save does not have unlock_synergies")
	combat.start_run("ignis", 0)
	_assert_eq(engine.unlocked_synergies_enabled, false, "CombatManager disables synergies when research is locked")

	combat.active_enemies.clear()
	combat._spawn_enemy_instance("slime", 1)
	var enemy: Dictionary = combat.active_enemies[0]
	enemy["hp"] = BigNumber.from_float(10000.0)
	enemy["max_hp"] = BigNumber.from_float(10000.0)
	engine.add_or_upgrade_weapon("Z", 1)
	var ctx: Dictionary = combat._build_combat_context(false, 1.0)
	engine.fire_weapon("L", combat.active_enemies, ctx, 1.0)
	engine.fire_weapon("L", combat.active_enemies, ctx, 1.0)
	engine.fire_weapon("Z", combat.active_enemies, ctx, 1.0)
	_assert_eq(combat.synergies_triggered_count, 0, "Synergies must NOT trigger before unlock_synergies is purchased")
	_assert_true(float(enemy["burn_dps"]) > 0.0 and float(enemy["shock_timer"]) > 0.0, "Base Fire/Lightning effects still apply when synergies are locked")

	# 2. Purchasing unlock_synergies enables synergies on next run
	SaveManager.research_points = BigNumber.from_float(20.0)
	_assert_true(SaveManager.unlock_research_node("unlock_synergies"), "Can purchase unlock_synergies with 15+ RP")
	combat.start_run("ignis", 0)
	_assert_eq(engine.unlocked_synergies_enabled, true, "CombatManager enables synergies after unlock_synergies is purchased")

	combat.active_enemies.clear()
	combat._spawn_enemy_instance("slime", 1)
	combat.active_enemies[0]["hp"] = BigNumber.from_float(10000.0)
	combat.active_enemies[0]["max_hp"] = BigNumber.from_float(10000.0)
	engine.add_or_upgrade_weapon("Z", 1)
	ctx = combat._build_combat_context(false, 1.0)
	engine.fire_weapon("L", combat.active_enemies, ctx, 1.0)
	engine.fire_weapon("L", combat.active_enemies, ctx, 1.0)
	engine.fire_weapon("Z", combat.active_enemies, ctx, 1.0)
	_assert_true(combat.synergies_triggered_count >= 1, "Synergies trigger properly once unlock_synergies is unlocked")

	_free_harness(h)


func _test_research_purchases() -> void:
	SaveManager.reset_to_defaults()
	SaveManager.research_points = BigNumber.from_float(100.0)

	# Prerequisite check: unlock_starting_relic requires unlock_synergies
	_assert_eq(SaveManager.can_unlock_research("unlock_starting_relic"), false, "Research prerequisite blocks purchase")
	_assert_eq(SaveManager.unlock_research_node("unlock_starting_relic"), false, "Cannot buy research before prereq")

	# Purchase unlock_synergies (cost 15 RP)
	_assert_true(SaveManager.unlock_research_node("unlock_synergies"), "Purchasing unlock_synergies succeeds")
	_assert_true(SaveManager.has_research("unlock_synergies"), "Research recorded as unlocked")
	_assert_true(SaveManager.research_points.eq(BigNumber.from_float(85.0)), "RP deducted accurately (100 - 15 = 85)")

	# Now unlock_starting_relic (cost 45 RP) is purchasable
	_assert_true(SaveManager.can_unlock_research("unlock_starting_relic"), "Prereq satisfied unlocks next node")
	_assert_true(SaveManager.unlock_research_node("unlock_starting_relic"), "Purchasing child research succeeds")
	_assert_true(SaveManager.research_points.eq(BigNumber.from_float(40.0)), "RP deducted accurately (85 - 45 = 40)")


func _test_meta_upgrades() -> void:
	SaveManager.reset_to_defaults()
	SaveManager.gold = BigNumber.from_float(200.0)
	var before_mult: BigNumber = SaveManager.get_total_multipliers()["damage_mult"]
	var cost: BigNumber = GameData.get_meta_attribute_cost("attack", 0)
	_assert_true(SaveManager.upgrade_meta_attribute("attack"), "Meta attack upgrade succeeds with enough gold")
	_assert_eq(SaveManager.get_attribute_level("attack"), 1, "Attack meta level increments to 1")
	_assert_true(SaveManager.gold.eq(BigNumber.from_float(200.0).sub(cost)), "Gold deducted by exact upgrade cost")
	var after_mult: BigNumber = SaveManager.get_total_multipliers()["damage_mult"]
	_assert_true(after_mult.gt(before_mult), "Damage multiplier increases after attack upgrade")


func _test_save_load() -> void:
	SaveManager.reset_to_defaults()
	SaveManager.gold = BigNumber.from_float(777.0)
	SaveManager.research_points = BigNumber.from_float(50.0)
	SaveManager.unlock_research_node("unlock_synergies")
	SaveManager.upgrade_meta_attribute("vitality")
	SaveManager.highest_wave_reached = 12
	SaveManager.highest_ascension_unlocked = 2
	SaveManager.save_game()

	var saved_gold: BigNumber = SaveManager.gold.duplicate_bn()
	SaveManager.reset_to_defaults()
	_assert_eq(SaveManager.has_research("unlock_synergies"), false, "reset_to_defaults clears research in memory")

	SaveManager.load_game()
	_assert_true(SaveManager.has_research("unlock_synergies"), "load_game restores unlock_synergies")
	_assert_eq(SaveManager.get_attribute_level("vitality"), 1, "load_game restores vitality level")
	_assert_eq(SaveManager.highest_wave_reached, 12, "load_game restores highest_wave_reached")
	_assert_eq(SaveManager.highest_ascension_unlocked, 2, "load_game restores highest_ascension_unlocked")
	_assert_true(SaveManager.gold.eq(saved_gold), "load_game restores BigNumber gold")


func _test_prestige() -> void:
	SaveManager.reset_to_defaults()
	# 1. Below Wave 5 cannot rebirth
	SaveManager.highest_wave_reached = 3
	_assert_eq(SaveManager.can_prestige(), false, "Cannot prestige before reaching Wave 5")
	_assert_eq(SaveManager.get_prestige_status()["reason"], "below_wave_5", "Below Wave 5 status explains Wave 5 required")

	# Wave 5 with tiny gold yields 0 shards -> cannot rebirth yet, reason = need_more_progression
	SaveManager.highest_wave_reached = 5
	SaveManager.lifetime_gold = BigNumber.from_float(10.0)
	_assert_eq(SaveManager.can_prestige(), false, "Wave 5 with 0 pending shards cannot rebirth")
	_assert_eq(SaveManager.get_prestige_status()["reason"], "need_more_progression", "Wave 5 with 0 shards reports need_more_progression")

	# 2 & 3. Reaching Wave 5+ with progression grants exact Void Shards
	SaveManager.highest_wave_reached = 12
	SaveManager.lifetime_gold = BigNumber.from_float(10000.0)
	SaveManager.lifetime_damage = BigNumber.from_float(50000.0)
	SaveManager.total_runs = 3
	SaveManager.total_kills = 95
	SaveManager.highest_ascension_unlocked = 1
	SaveManager.gold = BigNumber.from_float(1000.0)
	SaveManager.unlock_character("vex")
	SaveManager.research_points = BigNumber.from_float(40.0)
	SaveManager.unlock_research_node("unlock_synergies")
	SaveManager.upgrade_meta_attribute("attack")

	_assert_true(SaveManager.can_prestige(), "Can prestige after reaching Wave 12")
	var pending: BigNumber = SaveManager.calculate_pending_void_shards()
	_assert_true(pending.gte(BigNumber.one()), "Pending Void Shards >= 1")
	_assert_eq(SaveManager.get_prestige_status()["reason"], "eligible", "Eligible status reported")

	var gained: BigNumber = SaveManager.perform_prestige_rebirth()
	_assert_true(gained.eq(pending), "perform_prestige_rebirth awards calculated Void Shards")
	_assert_true(SaveManager.void_shards.eq(pending), "void_shards updated with granted reward")
	_assert_eq(SaveManager.prestige_count, 1, "Prestige count increments to 1")

	# 9 & 10. Reset vs preserved state
	_assert_eq(SaveManager.get_attribute_level("attack"), 0, "Prestige resets meta attributes")
	_assert_true(SaveManager.research_points.is_zero(), "Prestige resets Research Points to 0")
	_assert_true(SaveManager.gold.eq(BigNumber.from_float(100.0 + 150.0)), "Starting gold follows 100 + prestige_count * 150")
	_assert_true(SaveManager.has_research("unlock_synergies"), "Prestige preserves unlocked research")
	_assert_true(SaveManager.is_character_unlocked("vex"), "Prestige preserves unlocked characters")
	_assert_eq(SaveManager.highest_ascension_unlocked, 1, "Prestige preserves Ascension unlocks")
	_assert_eq(SaveManager.highest_wave_reached, 12, "Prestige preserves highest_wave_reached")
	_assert_true(SaveManager.lifetime_gold.eq(BigNumber.from_float(10000.0)), "Prestige preserves lifetime_gold")
	_assert_true(SaveManager.lifetime_damage.eq(BigNumber.from_float(50000.0)), "Prestige preserves lifetime_damage")
	_assert_eq(SaveManager.total_runs, 3, "Prestige preserves total_runs")
	_assert_eq(SaveManager.total_kills, 95, "Prestige preserves total_kills")

	# 4. Immediate repeat rebirth without new progression grants zero additional shards
	_assert_eq(SaveManager.can_prestige(), false, "Cannot immediately rebirth again without new progression")
	_assert_true(SaveManager.calculate_pending_void_shards().is_zero(), "Pending shards drop to 0 after rebirth")
	_assert_eq(SaveManager.get_prestige_status()["reason"], "need_more_progression", "Post-rebirth status reports need_more_progression")
	var repeat_gain: BigNumber = SaveManager.perform_prestige_rebirth()
	_assert_true(repeat_gain.is_zero(), "Second immediate rebirth grants 0 shards")
	_assert_eq(SaveManager.prestige_count, 1, "Prestige count stays 1 on blocked repeat rebirth")

	# Purchasing Meta Attribute with rebirth starting gold alone does NOT allow free rebirth
	_assert_true(SaveManager.upgrade_meta_attribute("attack"), "Can spend starting gold on meta attribute")
	_assert_eq(SaveManager.can_prestige(), false, "Menu attribute upgrade without new run progress grants 0 shards")

	_assert_true(SaveManager.upgrade_prestige_blessing("void_might"), "Can spend Void Shards on Void Might blessing")
	_assert_eq(SaveManager.get_prestige_blessing_level("void_might"), 1, "Void Might blessing level increments")


func _test_prestige_checkpoint_and_legacy_saves() -> void:
	# 5. Reloading the game does not allow the same reward to be claimed again
	var shards_before_reload: BigNumber = SaveManager.void_shards.duplicate_bn()
	var blessings_before: int = SaveManager.get_prestige_blessing_level("void_might")
	SaveManager.reset_to_defaults()
	SaveManager.load_game()
	_assert_true(SaveManager.void_shards.eq(shards_before_reload), "Reload preserves remaining void_shards")
	_assert_eq(SaveManager.get_prestige_blessing_level("void_might"), blessings_before, "Reload preserves Prestige Blessings")
	_assert_eq(SaveManager.prestige_count, 1, "Reload preserves prestige_count")
	_assert_eq(SaveManager.can_prestige(), false, "Reloading does not re-enable previous rebirth reward")
	_assert_true(SaveManager.perform_prestige_rebirth().is_zero(), "Rebirth after reload grants 0 without new progression")

	# 6. New progression after rebirth generates another legitimate reward
	SaveManager.record_run_result(18, 45, BigNumber.from_float(40000.0), BigNumber.from_float(60.0), BigNumber.from_float(200000.0), BigNumber.from_float(50000.0), true)
	_assert_true(SaveManager.can_prestige(), "New progression after rebirth unlocks a new reward")
	var second_pending: BigNumber = SaveManager.calculate_pending_void_shards()
	_assert_true(second_pending.gte(BigNumber.one()), "Second rebirth pending >= 1")

	# 7. Rapid / repeated confirmation clicks in MainMenu cannot duplicate rewards
	var menu_scene: PackedScene = load("res://scenes/main_menu.tscn")
	var menu: Control = menu_scene.instantiate()
	get_tree().root.add_child(menu)
	menu._populate_prestige_tab()
	_assert_eq(menu.perform_rebirth_btn.disabled, false, "MainMenu button enabled when eligible")
	menu._on_perform_rebirth_pressed()
	_assert_true(menu.prestige_confirm_overlay.visible, "Confirmation modal opens for eligible rebirth")
	menu._on_confirm_prestige_pressed()
	menu._on_confirm_prestige_pressed()
	_assert_eq(SaveManager.prestige_count, 2, "Double confirmation click only performs 1 rebirth")
	_assert_true(SaveManager.void_shards.eq(shards_before_reload.add(second_pending)), "Double confirmation click grants exact single reward")
	_assert_eq(menu.perform_rebirth_btn.disabled, true, "MainMenu button disables immediately after rebirth")
	_assert_eq(menu.perform_rebirth_btn.text, "NEED MORE PROGRESSION FOR SHARDS", "MainMenu button updates to progression message after rebirth")
	get_tree().root.remove_child(menu)
	menu.free()

	# 8a. Existing legacy save WITHOUT prestige_checkpoint and prestige_count == 0 keeps earned pending shards
	var legacy_zero: Dictionary = {
		"schema_version": 1,
		"currencies": {
			"gold": BigNumber.from_float(500.0).to_dict(),
			"research_points": BigNumber.zero().to_dict(),
			"void_shards": BigNumber.zero().to_dict(),
			"lifetime_gold": BigNumber.from_float(10000.0).to_dict(),
			"lifetime_damage": BigNumber.from_float(20000.0).to_dict()
		},
		"highest_wave_reached": 12,
		"highest_ascension_unlocked": 0,
		"prestige_count": 0
	}
	var f0 := FileAccess.open(SaveManager.SAVE_PATH, FileAccess.WRITE)
	f0.store_string(JSON.stringify(legacy_zero))
	f0.close()
	SaveManager.load_game()
	_assert_true(SaveManager.can_prestige(), "Legacy save with prestige_count == 0 retains eligible first rebirth")
	_assert_true(SaveManager.calculate_pending_void_shards().gte(BigNumber.one()), "Legacy pre-prestige save calculates positive shards")

	# 8b. Existing legacy save WITHOUT prestige_checkpoint and prestige_count > 0 blocks re-claiming prior progression
	var legacy_rebirthed: Dictionary = {
		"schema_version": 1,
		"currencies": {
			"gold": BigNumber.from_float(400.0).to_dict(),
			"research_points": BigNumber.zero().to_dict(),
			"void_shards": BigNumber.from_float(3.0).to_dict(),
			"lifetime_gold": BigNumber.from_float(10000.0).to_dict(),
			"lifetime_damage": BigNumber.from_float(20000.0).to_dict()
		},
		"highest_wave_reached": 12,
		"highest_ascension_unlocked": 0,
		"prestige_count": 2
	}
	var f1 := FileAccess.open(SaveManager.SAVE_PATH, FileAccess.WRITE)
	f1.store_string(JSON.stringify(legacy_rebirthed))
	f1.close()
	SaveManager.load_game()
	_assert_eq(SaveManager.prestige_count, 2, "Legacy save preserves prestige_count")
	_assert_eq(SaveManager.can_prestige(), false, "Legacy save with prestige_count > 0 initializes checkpoint and blocks immediate exploit")
	_assert_true(SaveManager.calculate_pending_void_shards().is_zero(), "Legacy save pending shards start at 0 until new progression")
	# New progression on migrated legacy save earns shards normally
	SaveManager.record_run_result(18, 30, BigNumber.from_float(30000.0), BigNumber.from_float(40.0), BigNumber.from_float(100000.0), BigNumber.from_float(40000.0), false)
	_assert_true(SaveManager.can_prestige(), "Legacy migrated save earns shards after new progression")
