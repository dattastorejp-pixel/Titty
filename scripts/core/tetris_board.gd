class_name TetrisBoard
extends Node2D

## TetrisBoard
## 10x20 (+4 hidden buffer rows) SRS Tetris matrix with 7-Bag randomizer,
## Ghost piece projection, Hold slot, Next queue, Soft/Hard drop, Lock delay,
## T-Spin detection, Blessed/Cursed/Mutated/Burned cells, and Enemy Interference.

signal piece_settled(piece_data: Dictionary)
signal piece_locked(piece_data: Dictionary)
signal lines_cleared(clear_data: Dictionary)
signal piece_held(held_piece_id: String, swapped_in_id: String)
signal board_interference_applied(effect_name: String, details: Dictionary)
signal board_topped_out

const COLS: int = 10
const VISIBLE_ROWS: int = 20
const BUFFER_ROWS: int = 4
const TOTAL_ROWS: int = VISIBLE_ROWS + BUFFER_ROWS
const NEXT_QUEUE_SIZE: int = 4

const LOCK_DELAY_MAX: float = 0.52
const MAX_LOCK_RESETS: int = 15
const DAS_DELAY: float = 0.14
const ARR_INTERVAL: float = 0.032

@export var cell_size: int = 28
@export var base_fall_interval: float = 0.85
@export var well_bg_color: Color = Color(0.04, 0.03, 0.085, 0.60)

# Grid storage: grid[y][x] is either null or a Dictionary cell payload
var grid: Array = []

# Piece & Queue state
var bag: Array[String] = []
var next_queue: Array[Dictionary] = [] # [{"id": String, "element": int, "mimicked": bool}]
var hold_piece_id: String = ""
var hold_piece_element: int = GameData.Element.NONE
var can_hold: bool = true

var active_piece_id: String = ""
var active_piece_element: int = GameData.Element.NONE
var active_pos: Vector2i = Vector2i(3, 2)
var active_rot: int = 0
var last_action_was_rotate: bool = false
var last_kick_used: Vector2i = Vector2i.ZERO
var hard_drop_rows_this_piece: int = 0

# Timing & Input
var board_paused: bool = false
var game_over: bool = false
var fall_timer: float = 0.0
var lock_timer: float = 0.0
var lock_resets: int = 0
var is_grounded: bool = false

var _das_dir: int = 0
var _das_timer: float = 0.0
var _arr_timer: float = 0.0
var _soft_drop_timer: float = 0.0

# Run & Modifier configuration
var combo_count: int = -1
var wave_gravity_mult: float = 1.0
var ascension_gravity_mult: float = 1.0
var enemy_gravity_mult: float = 1.0
var enemy_gravity_timer: float = 0.0
var synergy_gravity_slow_mult: float = 1.0
var synergy_gravity_slow_timer: float = 0.0
var freeze_debuff_timer: float = 0.0
var freeze_mode: String = "rotation" # "rotation" or "horizontal"
var interference_resistance: float = 0.0 # e.g., Abyssal Anchor relic 0.40

var mutations_enabled: bool = false
var blessed_chance_bonus: float = 0.0
var default_spawn_element: int = GameData.Element.NONE
var weapon_elements: Dictionary = {} # piece_id -> GameData.Element

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _flash_rows: Array[int] = []
var _clear_anim_cells: Array[Dictionary] = []
var _flash_timer: float = 0.0
var _interference_flash_timer: float = 0.0
var _interference_flash_color: Color = Color("#ff4769")
var last_clear_result: Dictionary = {}


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_rng.randomize()
	reset_board()


func reset_board() -> void:
	grid.clear()
	for _y in range(TOTAL_ROWS):
		var row: Array = []
		row.resize(COLS)
		row.fill(null)
		grid.append(row)

	bag.clear()
	next_queue.clear()
	hold_piece_id = ""
	hold_piece_element = GameData.Element.NONE
	can_hold = true
	active_piece_id = ""
	active_piece_element = GameData.Element.NONE
	combo_count = -1
	game_over = false
	board_paused = false
	fall_timer = 0.0
	lock_timer = 0.0
	lock_resets = 0
	is_grounded = false
	enemy_gravity_mult = 1.0
	enemy_gravity_timer = 0.0
	synergy_gravity_slow_mult = 1.0
	synergy_gravity_slow_timer = 0.0
	freeze_debuff_timer = 0.0
	_flash_rows.clear()
	_clear_anim_cells.clear()
	_flash_timer = 0.0
	last_clear_result = {}

	_refill_next_queue()
	_spawn_next_piece()
	queue_redraw()


func configure_run(
	p_mutations_enabled: bool,
	p_blessed_bonus: float,
	p_ascension_gravity: float,
	p_default_element: int,
	p_weapon_elements: Dictionary,
	p_interference_resistance: float = 0.0
) -> void:
	mutations_enabled = p_mutations_enabled
	blessed_chance_bonus = p_blessed_bonus
	ascension_gravity_mult = maxf(0.5, p_ascension_gravity)
	default_spawn_element = p_default_element
	weapon_elements = p_weapon_elements.duplicate()
	interference_resistance = clampf(p_interference_resistance, 0.0, 0.75)


func get_board_pixel_size() -> Vector2:
	return Vector2(float(COLS * cell_size), float(VISIBLE_ROWS * cell_size))


func _process(delta: float) -> void:
	if _flash_timer > 0.0:
		_flash_timer = maxf(0.0, _flash_timer - delta)
		if _flash_timer <= 0.0:
			_flash_rows.clear()
			_clear_anim_cells.clear()
		queue_redraw()

	if _interference_flash_timer > 0.0:
		_interference_flash_timer = maxf(0.0, _interference_flash_timer - delta)
		queue_redraw()

	if board_paused or game_over or active_piece_id.is_empty():
		return

	# Tick timed modifiers
	if enemy_gravity_timer > 0.0:
		enemy_gravity_timer -= delta
		if enemy_gravity_timer <= 0.0:
			enemy_gravity_mult = 1.0
			enemy_gravity_timer = 0.0

	if synergy_gravity_slow_timer > 0.0:
		synergy_gravity_slow_timer -= delta
		if synergy_gravity_slow_timer <= 0.0:
			synergy_gravity_slow_mult = 1.0
			synergy_gravity_slow_timer = 0.0

	if freeze_debuff_timer > 0.0:
		freeze_debuff_timer = maxf(0.0, freeze_debuff_timer - delta)
		queue_redraw()

	_handle_continuous_input(delta)

	# Gravity tick
	var effective_interval: float = get_effective_fall_interval()
	fall_timer += delta
	while fall_timer >= effective_interval:
		fall_timer -= effective_interval
		if _try_move(Vector2i(0, 1)):
			last_action_was_rotate = false
		else:
			break

	# Grounded / Lock Delay check
	is_grounded = not _can_place(active_piece_id, active_pos + Vector2i(0, 1), active_rot)
	if is_grounded:
		lock_timer += delta
		if lock_timer >= LOCK_DELAY_MAX:
			_lock_active_piece()
	else:
		lock_timer = 0.0

	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if board_paused or game_over or active_piece_id.is_empty():
		return

	if event.is_action_pressed("move_left"):
		action_move_left()
		_das_dir = -1
		_das_timer = 0.0
		_arr_timer = 0.0
	elif event.is_action_pressed("move_right"):
		action_move_right()
		_das_dir = 1
		_das_timer = 0.0
		_arr_timer = 0.0
	elif event.is_action_pressed("rotate_cw"):
		action_rotate_cw()
	elif event.is_action_pressed("rotate_ccw"):
		action_rotate_ccw()
	elif event.is_action_pressed("hard_drop"):
		action_hard_drop()
	elif event.is_action_pressed("hold_piece"):
		action_hold()


func _handle_continuous_input(delta: float) -> void:
	var left_held: bool = Input.is_action_pressed("move_left")
	var right_held: bool = Input.is_action_pressed("move_right")
	var desired_dir: int = 0
	if left_held and not right_held:
		desired_dir = -1
	elif right_held and not left_held:
		desired_dir = 1

	if desired_dir == 0:
		_das_dir = 0
		_das_timer = 0.0
		_arr_timer = 0.0
	else:
		if desired_dir != _das_dir:
			_das_dir = desired_dir
			_das_timer = 0.0
			_arr_timer = 0.0
		else:
			_das_timer += delta
			if _das_timer >= DAS_DELAY:
				_arr_timer += delta
				while _arr_timer >= ARR_INTERVAL:
					_arr_timer -= ARR_INTERVAL
					if _das_dir < 0:
						action_move_left()
					else:
						action_move_right()

	if Input.is_action_pressed("soft_drop"):
		_soft_drop_timer += delta
		while _soft_drop_timer >= 0.045:
			_soft_drop_timer -= 0.045
			action_soft_drop()
	else:
		_soft_drop_timer = 0.0


# --- Public Control Actions (Keyboard, Gamepad, Mobile Touch) ---

func action_move_left() -> bool:
	if board_paused or game_over:
		return false
	if freeze_debuff_timer > 0.0 and freeze_mode == "horizontal":
		return false
	if _try_move(Vector2i(-1, 0)):
		last_action_was_rotate = false
		SfxSynth.play_move()
		queue_redraw()
		return true
	return false


func action_move_right() -> bool:
	if board_paused or game_over:
		return false
	if freeze_debuff_timer > 0.0 and freeze_mode == "horizontal":
		return false
	if _try_move(Vector2i(1, 0)):
		last_action_was_rotate = false
		SfxSynth.play_move()
		queue_redraw()
		return true
	return false


func action_soft_drop() -> bool:
	if board_paused or game_over:
		return false
	if _try_move(Vector2i(0, 1)):
		last_action_was_rotate = false
		fall_timer = 0.0
		SfxSynth.play_soft_drop()
		queue_redraw()
		return true
	return false


func action_hard_drop() -> void:
	if board_paused or game_over or active_piece_id.is_empty():
		return
	var rows_dropped: int = 0
	while _try_move(Vector2i(0, 1)):
		rows_dropped += 1
	if rows_dropped > 0:
		last_action_was_rotate = false
	hard_drop_rows_this_piece = rows_dropped
	SfxSynth.play_hard_drop()
	_lock_active_piece()


func action_rotate_cw() -> bool:
	return _try_rotate(1)


func action_rotate_ccw() -> bool:
	return _try_rotate(-1)


func action_hold() -> bool:
	if board_paused or game_over or not can_hold or active_piece_id.is_empty():
		return false
	can_hold = false
	var prev_active_id: String = active_piece_id
	var prev_active_elem: int = active_piece_element

	if hold_piece_id.is_empty():
		hold_piece_id = prev_active_id
		hold_piece_element = prev_active_elem
		_spawn_next_piece()
	else:
		var swapped_id: String = hold_piece_id
		var swapped_elem: int = hold_piece_element
		hold_piece_id = prev_active_id
		hold_piece_element = prev_active_elem
		_spawn_specific_piece(swapped_id, swapped_elem)

	SfxSynth.play_hold()
	piece_held.emit(hold_piece_id, active_piece_id)
	queue_redraw()
	return true


func get_effective_fall_interval() -> float:
	var combined_mult: float = wave_gravity_mult * ascension_gravity_mult * enemy_gravity_mult * synergy_gravity_slow_mult
	return clampf(base_fall_interval / maxf(0.25, combined_mult), 0.06, 2.0)


func apply_synergy_gravity_slow(slow_ratio: float, duration_sec: float) -> void:
	synergy_gravity_slow_mult = clampf(1.0 - slow_ratio, 0.35, 1.0)
	synergy_gravity_slow_timer = maxf(synergy_gravity_slow_timer, duration_sec)


func set_wave_gravity_scale(wave: int) -> void:
	wave_gravity_mult = 1.0 + minf(2.2, float(max(0, wave - 1)) * 0.065)


# --- Enemy Interference Methods ---

func inject_garbage_lines(count: int, curse_chance: float = 0.0) -> void:
	if game_over or count <= 0:
		return
	var effective_count: int = count
	if interference_resistance > 0.0 and count > 1:
		effective_count = max(1, int(round(float(count) * (1.0 - interference_resistance))))

	var pushed_out: bool = false
	for _line in range(effective_count):
		# Check if top hidden buffer row has blocks that would overflow
		for x in range(COLS):
			if grid[0][x] != null:
				pushed_out = true
		grid.remove_at(0)

		var gap_x: int = _rng.randi_range(0, COLS - 1)
		var new_row: Array = []
		new_row.resize(COLS)
		for x in range(COLS):
			if x == gap_x:
				new_row[x] = null
			else:
				var mod: int = GameData.TileModifierType.NONE
				if curse_chance > 0.0 and _rng.randf() < curse_chance:
					mod = GameData.TileModifierType.CURSED_GLOOM if _rng.randf() < 0.6 else GameData.TileModifierType.CURSED_HEX
				new_row[x] = {
					"piece_id": "G",
					"color": Color("#46405c"),
					"element": GameData.Element.NONE,
					"modifier": mod,
					"burned": false
				}
		grid.append(new_row)

	# Nudge active piece upward if overlapping newly shifted stack
	while not _can_place(active_piece_id, active_pos, active_rot) and active_pos.y > 0:
		active_pos.y -= 1

	_trigger_interference_flash(Color("#4be37b"))
	board_interference_applied.emit("garbage_lines", {"count": effective_count, "curse_chance": curse_chance})
	queue_redraw()

	if pushed_out and not _can_place(active_piece_id, active_pos, active_rot):
		_trigger_top_out()


func steal_or_shuffle_next_piece() -> void:
	if game_over or next_queue.is_empty():
		return
	var tricky: Array[String] = ["S", "Z"]
	var stolen_id: String = str(next_queue[0]["id"])
	var replacement: String = tricky[_rng.randi_range(0, tricky.size() - 1)]
	next_queue[0]["id"] = replacement
	next_queue[0]["element"] = weapon_elements.get(replacement, default_spawn_element)
	if next_queue.size() >= 3:
		# Also shuffle slots 1 and 2
		var temp: Dictionary = next_queue[1]
		next_queue[1] = next_queue[2]
		next_queue[2] = temp
	_trigger_interference_flash(Color("#ffd84d"))
	board_interference_applied.emit("steal_swap_next", {"stolen": stolen_id, "replacement": replacement})
	queue_redraw()


func mutate_next_piece() -> void:
	if game_over or next_queue.is_empty():
		return
	var current_next: String = str(next_queue[0]["id"])
	var candidates: Array[String] = []
	for p in GameData.PIECE_IDS:
		if p != current_next:
			candidates.append(p)
	var morphed: String = candidates[_rng.randi_range(0, candidates.size() - 1)]
	next_queue[0]["id"] = morphed
	next_queue[0]["element"] = weapon_elements.get(morphed, default_spawn_element)
	next_queue[0]["mimicked"] = true
	_trigger_interference_flash(Color("#ff3859"))
	board_interference_applied.emit("mutate_next", {"from": current_next, "to": morphed})
	queue_redraw()


func apply_freeze_debuff(pieces_or_duration: float = 1.5) -> void:
	if game_over:
		return
	var dur: float = maxf(0.6, pieces_or_duration * (1.0 - interference_resistance * 0.6))
	freeze_debuff_timer = maxf(freeze_debuff_timer, dur)
	freeze_mode = "rotation" if _rng.randf() < 0.7 else "horizontal"
	_trigger_interference_flash(Color("#63e0ff"))
	board_interference_applied.emit("freeze_debuff", {"duration": dur, "mode": freeze_mode})
	queue_redraw()


func set_gravity_multiplier(mult: float, pieces_or_duration: float = 3.5) -> void:
	if game_over:
		return
	var effective_mult: float = 1.0 + (mult - 1.0) * (1.0 - interference_resistance)
	var dur: float = maxf(1.2, pieces_or_duration * (1.0 - interference_resistance * 0.5))
	enemy_gravity_mult = maxf(enemy_gravity_mult, effective_mult)
	enemy_gravity_timer = maxf(enemy_gravity_timer, dur)
	_trigger_interference_flash(Color("#b83bff"))
	board_interference_applied.emit("gravity_surge", {"mult": effective_mult, "duration": dur})
	queue_redraw()


func apply_burn_cells(count: int) -> void:
	if game_over or count <= 0:
		return
	var occupied: Array[Vector2i] = []
	for y in range(BUFFER_ROWS, TOTAL_ROWS):
		for x in range(COLS):
			if grid[y][x] != null and not bool(grid[y][x].get("burned", false)):
				occupied.append(Vector2i(x, y))

	occupied.shuffle()
	var applied: int = 0
	for i in range(min(count, occupied.size())):
		var pos: Vector2i = occupied[i]
		grid[pos.y][pos.x]["burned"] = true
		if int(grid[pos.y][pos.x].get("modifier", GameData.TileModifierType.NONE)) == GameData.TileModifierType.NONE:
			if _rng.randf() < 0.45:
				grid[pos.y][pos.x]["modifier"] = GameData.TileModifierType.CURSED_HEX
		applied += 1

	# If board is nearly empty, inject 1 scorched garbage line so Dragon breath always matters
	if applied == 0:
		inject_garbage_lines(1, 0.45)
		for x in range(COLS):
			if grid[TOTAL_ROWS - 1][x] != null:
				grid[TOTAL_ROWS - 1][x]["burned"] = true
				applied += 1
				if applied >= count:
					break

	_trigger_interference_flash(Color("#ff7726"))
	board_interference_applied.emit("burn_cells", {"count": applied})
	queue_redraw()


func cleanse_cursed_and_burned_cells(max_count: int = -1) -> int:
	var cleansed: int = 0
	for y in range(TOTAL_ROWS):
		for x in range(COLS):
			if grid[y][x] == null:
				continue
			var cell: Dictionary = grid[y][x]
			var mod: int = int(cell.get("modifier", GameData.TileModifierType.NONE))
			var is_curse: bool = (mod == GameData.TileModifierType.CURSED_GLOOM or mod == GameData.TileModifierType.CURSED_HEX)
			var is_burned: bool = bool(cell.get("burned", false))
			if is_curse or is_burned:
				if is_curse:
					cell["modifier"] = GameData.TileModifierType.NONE
				if is_burned:
					cell["burned"] = false
				cleansed += 1
				if max_count > 0 and cleansed >= max_count:
					queue_redraw()
					return cleansed
	if cleansed > 0:
		queue_redraw()
	return cleansed


func count_active_curses_and_burns() -> Dictionary:
	var curses: int = 0
	var burns: int = 0
	for y in range(TOTAL_ROWS):
		for x in range(COLS):
			if grid[y][x] == null:
				continue
			var mod: int = int(grid[y][x].get("modifier", GameData.TileModifierType.NONE))
			if mod == GameData.TileModifierType.CURSED_GLOOM or mod == GameData.TileModifierType.CURSED_HEX:
				curses += 1
			if bool(grid[y][x].get("burned", false)):
				burns += 1
	return {"curses": curses, "burns": burns}


# --- Internal Grid, Bag, SRS & Lock Logic ---

func _refill_next_queue() -> void:
	while next_queue.size() < NEXT_QUEUE_SIZE:
		if bag.is_empty():
			for p in GameData.PIECE_IDS:
				bag.append(p)
			bag.shuffle()
		var next_id: String = bag.pop_front()
		var elem: int = int(weapon_elements.get(next_id, default_spawn_element))
		next_queue.append({
			"id": next_id,
			"element": elem,
			"mimicked": false
		})


func _spawn_next_piece() -> void:
	_refill_next_queue()
	var item: Dictionary = next_queue.pop_front()
	_refill_next_queue()
	_spawn_specific_piece(str(item["id"]), int(item["element"]))


func _spawn_specific_piece(piece_id: String, elem: int) -> void:
	active_piece_id = piece_id
	active_piece_element = elem
	active_rot = 0
	active_pos = Vector2i(3, BUFFER_ROWS - 2)
	last_action_was_rotate = false
	last_kick_used = Vector2i.ZERO
	hard_drop_rows_this_piece = 0
	fall_timer = 0.0
	lock_timer = 0.0
	lock_resets = 0

	if not _can_place(active_piece_id, active_pos, active_rot):
		# Try shifting up 1 row before declaring top-out
		if _can_place(active_piece_id, active_pos + Vector2i(0, -1), active_rot):
			active_pos.y -= 1
		else:
			_trigger_top_out()


func _trigger_top_out() -> void:
	if game_over:
		return
	game_over = true
	board_topped_out.emit()
	queue_redraw()


func _can_place(piece_id: String, pos: Vector2i, rot: int) -> bool:
	if piece_id.is_empty():
		return false
	var cells: Array = GameData.get_piece_cells(piece_id, rot)
	for offset in cells:
		var gx: int = pos.x + offset.x
		var gy: int = pos.y + offset.y
		if gx < 0 or gx >= COLS or gy < 0 or gy >= TOTAL_ROWS:
			return false
		if grid[gy][gx] != null:
			return false
	return true


func _try_move(delta_pos: Vector2i) -> bool:
	var target: Vector2i = active_pos + delta_pos
	if _can_place(active_piece_id, target, active_rot):
		active_pos = target
		if is_grounded and delta_pos.y == 0 and lock_resets < MAX_LOCK_RESETS:
			lock_timer = 0.0
			lock_resets += 1
		return true
	return false


func _try_rotate(dir: int) -> bool:
	if board_paused or game_over or active_piece_id.is_empty():
		return false
	if freeze_debuff_timer > 0.0 and freeze_mode == "rotation":
		return false

	var to_rot: int = posmod(active_rot + dir, 4)
	var kicks: Array = GameData.get_srs_kicks(active_piece_id, active_rot, to_rot)
	for kick in kicks:
		var test_pos: Vector2i = active_pos + kick
		if _can_place(active_piece_id, test_pos, to_rot):
			active_pos = test_pos
			active_rot = to_rot
			last_action_was_rotate = true
			last_kick_used = kick
			if is_grounded and lock_resets < MAX_LOCK_RESETS:
				lock_timer = 0.0
				lock_resets += 1
			SfxSynth.play_rotate()
			queue_redraw()
			return true
	return false


func get_ghost_y() -> int:
	if active_piece_id.is_empty():
		return active_pos.y
	var test_y: int = active_pos.y
	while _can_place(active_piece_id, Vector2i(active_pos.x, test_y + 1), active_rot):
		test_y += 1
	return test_y


func _evaluate_t_spin() -> Dictionary:
	if active_piece_id != "T" or not last_action_was_rotate:
		return {"is_t_spin": false, "is_t_spin_mini": false}

	# 4 diagonal corners around T center (active_pos + (1,1))
	var cx: int = active_pos.x + 1
	var cy: int = active_pos.y + 1
	var corners: Array[Vector2i] = [
		Vector2i(cx - 1, cy - 1), # 0: TL
		Vector2i(cx + 1, cy - 1), # 1: TR
		Vector2i(cx + 1, cy + 1), # 2: BR
		Vector2i(cx - 1, cy + 1)  # 3: BL
	]
	var occupied_corners: Array[bool] = []
	var count: int = 0
	for c in corners:
		var blocked: bool = (c.x < 0 or c.x >= COLS or c.y < 0 or c.y >= TOTAL_ROWS or grid[c.y][c.x] != null)
		occupied_corners.append(blocked)
		if blocked:
			count += 1

	if count < 3:
		return {"is_t_spin": false, "is_t_spin_mini": false}

	# Front corners depend on T rotation state
	var front_pair: Array[int] = [0, 1]
	match active_rot:
		0: front_pair = [0, 1]
		1: front_pair = [1, 2]
		2: front_pair = [2, 3]
		3: front_pair = [3, 0]

	var front_blocked: bool = occupied_corners[front_pair[0]] and occupied_corners[front_pair[1]]
	var is_mini: bool = (not front_blocked) and (abs(last_kick_used.x) != 1 or abs(last_kick_used.y) != 2)
	return {"is_t_spin": not is_mini, "is_t_spin_mini": is_mini}


func _roll_spawn_tile_modifier() -> int:
	if not mutations_enabled:
		# Oakhaven can still spawn occasional Blessed tiles early
		if blessed_chance_bonus > 0.0 and _rng.randf() < (0.04 * (1.0 + blessed_chance_bonus)):
			return GameData.TileModifierType.BLESSED_STARLIGHT if _rng.randf() < 0.55 else GameData.TileModifierType.BLESSED_VITALITY
		return GameData.TileModifierType.NONE

	var blessed_chance: float = 0.055 * (1.0 + blessed_chance_bonus)
	var mut_chance: float = 0.075
	var roll: float = _rng.randf()
	if roll < blessed_chance:
		return GameData.TileModifierType.BLESSED_STARLIGHT if _rng.randf() < 0.55 else GameData.TileModifierType.BLESSED_VITALITY
	elif roll < blessed_chance + mut_chance:
		var muts: Array[int] = [
			GameData.TileModifierType.MUT_VOLATILE,
			GameData.TileModifierType.MUT_CONDUCTIVE,
			GameData.TileModifierType.MUT_OVERGROWN
		]
		return muts[_rng.randi_range(0, muts.size() - 1)]
	return GameData.TileModifierType.NONE


func _lock_active_piece() -> void:
	if active_piece_id.is_empty():
		return

	var t_spin_info: Dictionary = _evaluate_t_spin()
	var cells: Array = GameData.get_piece_cells(active_piece_id, active_rot)
	var locked_coords: Array[Vector2i] = []
	var hex_hits: int = 0
	var piece_color: Color = GameData.PIECE_COLORS.get(active_piece_id, Color.WHITE)
	var piece_elem: int = weapon_elements.get(active_piece_id, active_piece_element)

	# Stamp piece into grid; up to 1 cell may inherit a Blessed/Mutated modifier
	var mod_cell_index: int = _rng.randi_range(0, cells.size() - 1)
	var rolled_mod: int = _roll_spawn_tile_modifier()

	for idx in range(cells.size()):
		var offset: Vector2i = cells[idx]
		var gx: int = active_pos.x + offset.x
		var gy: int = active_pos.y + offset.y
		if gy >= 0 and gy < TOTAL_ROWS and gx >= 0 and gx < COLS:
			grid[gy][gx] = {
				"piece_id": active_piece_id,
				"color": piece_color,
				"element": piece_elem,
				"modifier": rolled_mod if idx == mod_cell_index else GameData.TileModifierType.NONE,
				"burned": false
			}
			locked_coords.append(Vector2i(gx, gy))

	# Check adjacent Hex Curses triggered by locking next to them
	for pos in locked_coords:
		for dir in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var nx: int = pos.x + dir.x
			var ny: int = pos.y + dir.y
			if nx >= 0 and nx < COLS and ny >= 0 and ny < TOTAL_ROWS and grid[ny][nx] != null:
				if int(grid[ny][nx].get("modifier", GameData.TileModifierType.NONE)) == GameData.TileModifierType.CURSED_HEX:
					hex_hits += 1

	var locked_payload: Dictionary = {
		"piece_id": active_piece_id,
		"element": piece_elem,
		"cells": locked_coords,
		"hard_drop_rows": hard_drop_rows_this_piece,
		"is_t_spin": bool(t_spin_info["is_t_spin"]),
		"is_t_spin_mini": bool(t_spin_info["is_t_spin_mini"]),
		"adjacent_hex_hits": hex_hits
	}

	# Clear full rows BEFORE emitting piece_locked?
	# Wait: emit lines_cleared first if lines cleared, then piece_locked (or bundle lines_cleared inside CombatManager).
	# Resolve the board first, but hold all combat/reward signals until the clear animation finishes.
	last_clear_result = {}
	_process_line_clears(t_spin_info)
	locked_payload["line_count"] = int(last_clear_result.get("line_count", 0))

	if int(last_clear_result.get("line_count", 0)) > 0:
		active_piece_id = "" # Hide the locked piece while the cleared-row snapshot animates.
		var was_board_paused: bool = board_paused
		board_paused = true
		queue_redraw()
		await get_tree().create_timer(0.30).timeout
		board_paused = was_board_paused

	# Fire the settled piece's soft attack before resolving any line-clear heavy attack.
	piece_settled.emit(locked_payload)
	lines_cleared.emit(last_clear_result)
	piece_locked.emit(locked_payload)

	if not game_over:
		can_hold = true
		_spawn_next_piece()
		queue_redraw()


func _process_line_clears(t_spin_info: Dictionary) -> void:
	var full_rows: Array[int] = []
	for y in range(TOTAL_ROWS):
		var is_full: bool = true
		for x in range(COLS):
			if grid[y][x] == null:
				is_full = false
				break
		if is_full:
			full_rows.append(y)

	if full_rows.is_empty():
		combo_count = -1
		last_clear_result = {
			"line_count": 0,
			"rows": [],
			"is_tetris": false,
			"is_t_spin": false,
			"is_t_spin_mini": bool(t_spin_info.get("is_t_spin_mini", false)),
			"combo": -1,
			"hard_drop_rows": hard_drop_rows_this_piece,
			"cleared_cells": [],
			"blessed_cleared": [],
			"cursed_cleared": [],
			"mutated_cleared": [],
			"burned_cleared": 0,
			"volatile_chain_clears": 0
		}
		return

	combo_count += 1
	var cleared_cells: Array[Dictionary] = []
	var blessed_cleared: Array[int] = []
	var cursed_cleared: Array[int] = []
	var mutated_cleared: Array[int] = []
	var burned_cleared: int = 0
	var volatile_centers: Array[Vector2i] = []
	var starlight_centers: Array[Vector2i] = []
	var extra_combo_bonus: int = 0

	for row_y in full_rows:
		for x in range(COLS):
			var cell: Dictionary = grid[row_y][x]
			var mod: int = int(cell.get("modifier", GameData.TileModifierType.NONE))
			var is_burned: bool = bool(cell.get("burned", false))
			cleared_cells.append({
				"pos": Vector2i(x, row_y),
				"color": cell.get("color", Color.WHITE),
				"piece_id": cell.get("piece_id", "T"),
				"element": cell.get("element", GameData.Element.NONE),
				"modifier": mod,
				"burned": is_burned
			})
			if is_burned:
				burned_cleared += 1
			match mod:
				GameData.TileModifierType.BLESSED_STARLIGHT:
					blessed_cleared.append(mod)
					starlight_centers.append(Vector2i(x, row_y))
				GameData.TileModifierType.BLESSED_VITALITY:
					blessed_cleared.append(mod)
				GameData.TileModifierType.CURSED_GLOOM, GameData.TileModifierType.CURSED_HEX:
					cursed_cleared.append(mod)
				GameData.TileModifierType.MUT_VOLATILE:
					mutated_cleared.append(mod)
					volatile_centers.append(Vector2i(x, row_y))
				GameData.TileModifierType.MUT_CONDUCTIVE:
					mutated_cleared.append(mod)
					extra_combo_bonus += 1
				GameData.TileModifierType.MUT_OVERGROWN:
					mutated_cleared.append(mod)

	# Starlight Blessing cleanses adjacent Cursed/Burned tiles
	for sc in starlight_centers:
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				var nx: int = sc.x + dx
				var ny: int = sc.y + dy
				if nx >= 0 and nx < COLS and ny >= 0 and ny < TOTAL_ROWS and grid[ny][nx] != null:
					var adj_mod: int = int(grid[ny][nx].get("modifier", GameData.TileModifierType.NONE))
					if adj_mod == GameData.TileModifierType.CURSED_GLOOM or adj_mod == GameData.TileModifierType.CURSED_HEX:
						grid[ny][nx]["modifier"] = GameData.TileModifierType.NONE
					grid[ny][nx]["burned"] = false

	# Volatile Core explodes in a 3x3 grid radius
	var volatile_chain_clears: int = 0
	for vc in volatile_centers:
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				var nx: int = vc.x + dx
				var ny: int = vc.y + dy
				if nx >= 0 and nx < COLS and ny >= 0 and ny < TOTAL_ROWS and grid[ny][nx] != null:
					if not full_rows.has(ny):
						grid[ny][nx] = null
						volatile_chain_clears += 1

	# Remove cleared rows top-to-bottom and insert fresh empty rows at top
	full_rows.sort()
	for idx in range(full_rows.size() - 1, -1, -1):
		grid.remove_at(full_rows[idx])
	for _i in range(full_rows.size()):
		var empty_row: Array = []
		empty_row.resize(COLS)
		empty_row.fill(null)
		grid.insert(0, empty_row)

	combo_count += extra_combo_bonus
	var line_count: int = full_rows.size()
	var is_tetris: bool = line_count >= 4
	var is_t_spin: bool = bool(t_spin_info.get("is_t_spin", false))

	_flash_rows = full_rows.duplicate()
	_clear_anim_cells = cleared_cells.duplicate(true)
	_flash_timer = 0.30
	SfxSynth.play_line_clear(line_count, combo_count, is_t_spin)

	last_clear_result = {
		"line_count": line_count,
		"rows": full_rows,
		"is_tetris": is_tetris,
		"is_t_spin": is_t_spin,
		"is_t_spin_mini": bool(t_spin_info.get("is_t_spin_mini", false)),
		"combo": combo_count,
		"hard_drop_rows": hard_drop_rows_this_piece,
		"cleared_cells": cleared_cells,
		"blessed_cleared": blessed_cleared,
		"cursed_cleared": cursed_cleared,
		"mutated_cleared": mutated_cleared,
		"burned_cleared": burned_cleared,
		"volatile_chain_clears": volatile_chain_clears
	}


func _trigger_interference_flash(color: Color) -> void:
	_interference_flash_color = color
	_interference_flash_timer = 0.35


# --- Crisp Pixel Art Rendering ---

func _draw() -> void:
	var board_size: Vector2 = get_board_pixel_size()
	var cs: float = float(cell_size)

	# Semi-transparent dark abyssal dungeon board tint (reveals battle arena underneath)
	draw_rect(Rect2(Vector2.ZERO, board_size), well_bg_color, true)

	# Crisp pixel grid lines for clear cell reading over animated battle sprites
	var grid_line_col := Color(0.36, 0.29, 0.62, 0.44)
	for x in range(1, COLS):
		draw_line(Vector2(x * cs, 0.0), Vector2(x * cs, board_size.y), grid_line_col, 1.0)
	for y in range(1, VISIBLE_ROWS):
		draw_line(Vector2(0.0, y * cs), Vector2(board_size.x, y * cs), grid_line_col, 1.0)

	# Locked cells
	for gy in range(BUFFER_ROWS, TOTAL_ROWS):
		var vy: int = gy - BUFFER_ROWS
		for gx in range(COLS):
			var cell: Variant = grid[gy][gx]
			if cell == null:
				continue
			var pos_px: Vector2 = Vector2(float(gx) * cs, float(vy) * cs)
			_draw_pixel_block(pos_px, cs, cell)

	# Repaint the cleared cells from their captured snapshot while the clear animation plays.
	# The grid rows have already collapsed, but combat resolution waits until this visual completes.
	if _flash_timer > 0.0:
		var clear_alpha: float = clampf(_flash_timer / 0.30, 0.0, 1.0)
		for cell_info in _clear_anim_cells:
			var cell_pos: Vector2i = cell_info["pos"]
			if cell_pos.y >= BUFFER_ROWS and cell_pos.y < TOTAL_ROWS:
				var visual_pos := Vector2(float(cell_pos.x) * cs, float(cell_pos.y - BUFFER_ROWS) * cs)
				var cell_col: Color = cell_info.get("color", Color.WHITE)
				cell_col = cell_col.lerp(Color.WHITE, 0.35 + (1.0 - clear_alpha) * 0.65)
				cell_col.a = clear_alpha
				draw_rect(Rect2(visual_pos + Vector2(1.0, 1.0), Vector2(cs - 2.0, cs - 2.0)), cell_col, true)

	# High-contrast ghost piece projection
	if not game_over and not active_piece_id.is_empty() and bool(SaveManager.settings.get("show_ghost_piece", true)):
		var ghost_y: int = get_ghost_y()
		var ghost_outline: Color = GameData.PIECE_COLORS.get(active_piece_id, Color.WHITE)
		ghost_outline.a = 0.58
		var ghost_fill: Color = ghost_outline
		ghost_fill.a = 0.14
		for offset in GameData.get_piece_cells(active_piece_id, active_rot):
			var gx: int = active_pos.x + offset.x
			var gy: int = ghost_y + offset.y
			if gy >= BUFFER_ROWS and gy < TOTAL_ROWS:
				var vy: int = gy - BUFFER_ROWS
				var rect := Rect2(Vector2(gx * cs + 2.0, vy * cs + 2.0), Vector2(cs - 4.0, cs - 4.0))
				draw_rect(rect, ghost_fill, true)
				draw_rect(rect, ghost_outline, false, 2.0)

	# Active falling piece
	if not game_over and not active_piece_id.is_empty():
		var active_col: Color = GameData.PIECE_COLORS.get(active_piece_id, Color.WHITE)
		var elem: int = weapon_elements.get(active_piece_id, active_piece_element)
		for offset in GameData.get_piece_cells(active_piece_id, active_rot):
			var gx: int = active_pos.x + offset.x
			var gy: int = active_pos.y + offset.y
			if gy >= BUFFER_ROWS and gy < TOTAL_ROWS:
				var vy: int = gy - BUFFER_ROWS
				_draw_pixel_block(Vector2(gx * cs, vy * cs), cs, {
					"color": active_col,
					"element": elem,
					"modifier": GameData.TileModifierType.NONE,
					"burned": false
				})

	# Line clear flash highlight
	if _flash_timer > 0.0:
		var alpha: float = clampf(_flash_timer / 0.18, 0.0, 1.0)
		for row_y in _flash_rows:
			if row_y >= BUFFER_ROWS and row_y < TOTAL_ROWS:
				var vy: int = row_y - BUFFER_ROWS
				draw_rect(Rect2(0.0, vy * cs, board_size.x, cs), Color(1.0, 1.0, 1.0, alpha * 0.75), true)

	# Chunky pixel border + interference/freeze feedback
	var border_col: Color = Color("#634da3")
	if freeze_debuff_timer > 0.0:
		border_col = Color("#63e0ff")
	elif _interference_flash_timer > 0.0:
		border_col = _interference_flash_color
	draw_rect(Rect2(Vector2(-2, -2), board_size + Vector2(4, 4)), border_col, false, 3.0)


func _draw_pixel_block(pos: Vector2, cs: float, cell: Dictionary) -> void:
	var base_col: Color = cell.get("color", Color("#8d99b8"))
	var rect := Rect2(pos + Vector2(1.0, 1.0), Vector2(cs - 2.0, cs - 2.0))
	draw_rect(rect, base_col, true)
	# Crisp 16-bit bevel highlight & shadow
	draw_rect(Rect2(pos + Vector2(2.0, 2.0), Vector2(cs - 4.0, 3.0)), base_col.lightened(0.32), true)
	draw_rect(Rect2(pos + Vector2(2.0, cs - 5.0), Vector2(cs - 4.0, 3.0)), base_col.darkened(0.38), true)
	draw_rect(rect, Color("#141020"), false, 1.5)

	# Elemental corner pip
	var elem: int = int(cell.get("element", GameData.Element.NONE))
	if elem != GameData.Element.NONE and GameData.ELEMENTS.has(elem):
		var elem_col: Color = GameData.ELEMENTS[elem]["color"]
		draw_rect(Rect2(pos + Vector2(cs - 8.0, 3.0), Vector2(5.0, 5.0)), elem_col, true)

	# Tile Modifier icon overlay
	var mod: int = int(cell.get("modifier", GameData.TileModifierType.NONE))
	if mod != GameData.TileModifierType.NONE and GameData.TILE_MODIFIERS.has(mod):
		var mod_id: String = str(GameData.TILE_MODIFIERS[mod]["id"])
		var tex: Texture2D = AssetRegistry.get_tile_modifier_texture(mod_id)
		if tex != null:
			draw_texture_rect(tex, Rect2(pos + Vector2(4.0, 4.0), Vector2(cs - 8.0, cs - 8.0)), false)

	# Burned cell hazard border
	if bool(cell.get("burned", false)):
		draw_rect(Rect2(pos + Vector2(2.0, 2.0), Vector2(cs - 4.0, cs - 4.0)), Color("#ff5424"), false, 2.0)
		draw_rect(Rect2(pos + Vector2(4.0, cs - 8.0), Vector2(4.0, 4.0)), Color("#ffe14d"), true)
