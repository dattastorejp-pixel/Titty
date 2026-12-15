class_name CombatManager
extends Node

## CombatManager
## Orchestrates waves, Elites, Mini-Bosses, and Multi-Phase Bosses using the strict
## 5 / 4 / 4 / 3 post-piece enemy action rule, Tetris/T-Spin Interrupts, Clutch Finishers,
## Balatro-style multiplicative Relics, 1-of-3 Drafts, Shrine Events, and Ascension rewards.

signal run_started(character_id: String, ascension_level: int)
signal wave_started(wave_number: int, enemies: Array)
signal wave_cleared(wave_number: int)
signal enemy_spawned(enemy_data: Dictionary)
signal enemy_damaged(enemy_uid: int, damage: BigNumber, element: int, is_crit: bool, source: String)
signal enemy_killed(enemy_data: Dictionary)
signal enemy_action_triggered(enemy_data: Dictionary, action_summary: String)
signal enemy_interrupted(delay_added: int, reason: String)
signal clutch_triggered(bonus_damage: BigNumber)
signal boss_phase_changed(enemy_data: Dictionary, phase_name: String)
signal player_stats_changed(hp: float, max_hp: float, shield: float, xp: float, xp_needed: float, level: int)
signal piece_counter_changed(pieces_sent: int, threshold: int, enemy_tier: int)
signal draft_ready(options: Array, rerolls_left: int)
signal shrine_ready(shrine_data: Dictionary)
signal burst_ready_changed(cooldown_remaining: float, max_cooldown: float)
signal run_ended(summary: Dictionary)
signal combat_log_event(message: String, color: Color)

const TIER_THRESHOLDS: Dictionary = {
	GameData.EnemyTier.NORMAL: 5,
	GameData.EnemyTier.ELITE: 4,
	GameData.EnemyTier.MINI_BOSS: 4,
	GameData.EnemyTier.BOSS: 3
}

var board: TetrisBoard
var weapon_engine: WeaponAndElementEngine

# Active Run State
var run_active: bool = false
var paused_for_modal: bool = false
var character_id: String = "ignis"
var character_data: Dictionary = {}
var ascension_level: int = 0
var ascension_mods: Dictionary = {}

var current_wave: int = 0
var active_enemies: Array[Dictionary] = []
var _next_enemy_uid: int = 1
var _bosses_defeated: int = 0

# Piece-Paced Enemy Action Tracking (5 / 4 / 4 / 3)
var pieces_sent: int = 0
var base_action_threshold: int = 5
var cycle_interrupt_delay: int = 0
var cycle_interrupt_weakened: bool = false
var _last_piece_clear_data: Dictionary = {}
var _has_pending_clear_result: bool = false
var _resolving_piece_lock: bool = false
var last_hard_drop_rows: int = 0

# Player Combat Stats
var player_hp: float = 120.0
var player_max_hp: float = 120.0
var player_shield: float = 0.0
var player_level: int = 1
var player_xp: float = 0.0
var player_xp_needed: float = 40.0
var burst_cooldown: float = 0.0
var burst_max_cooldown: float = 12.0

# Relics, Drafts & Run Currencies
var relics: Array[String] = []
var rerolls_left: int = 1
var wave_kills: int = 0
var total_kills: int = 0
var total_pieces_locked: int = 0
var total_lines_cleared: int = 0
var run_gold: BigNumber = BigNumber.zero()
var run_research: BigNumber = BigNumber.zero()
var run_score: BigNumber = BigNumber.zero()
var total_damage_dealt: BigNumber = BigNumber.zero()
var peak_multiplier: BigNumber = BigNumber.one()
var t_spin_count: int = 0
var synergies_triggered_count: int = 0
var evolutions_triggered_count: int = 0
var in_run_might_ranks: int = 0

var _current_draft_options: Array[Dictionary] = []
var _current_shrine_data: Dictionary = {}
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()


func bind_systems(p_board: TetrisBoard, p_weapon_engine: WeaponAndElementEngine) -> void:
	board = p_board
	weapon_engine = p_weapon_engine

	if not board.lines_cleared.is_connected(_on_lines_cleared):
		board.lines_cleared.connect(_on_lines_cleared)
	if not board.piece_settled.is_connected(_on_piece_settled):
		board.piece_settled.connect(_on_piece_settled)
	if not board.piece_locked.is_connected(_on_piece_locked):
		board.piece_locked.connect(_on_piece_locked)
	if not board.piece_held.is_connected(_on_piece_held):
		board.piece_held.connect(_on_piece_held)
	if not board.board_topped_out.is_connected(_on_board_topped_out):
		board.board_topped_out.connect(_on_board_topped_out)
	if not weapon_engine.weapon_evolved.is_connected(_on_weapon_evolved):
		weapon_engine.weapon_evolved.connect(_on_weapon_evolved)
	if not weapon_engine.synergy_triggered.is_connected(_on_synergy_triggered):
		weapon_engine.synergy_triggered.connect(_on_synergy_triggered)


func start_run(p_character_id: String = "", p_ascension: int = -1) -> void:
	character_id = p_character_id if not p_character_id.is_empty() else SaveManager.selected_character
	character_data = GameData.get_character_data(character_id)
	ascension_level = p_ascension if p_ascension >= 0 else SaveManager.selected_ascension
	ascension_mods = GameData.get_ascension_modifiers(ascension_level)

	var meta_mults: Dictionary = SaveManager.get_total_multipliers()
	var hp_mult: float = meta_mults["hp_mult"].to_float()
	player_max_hp = roundf(float(character_data["base_hp"]) * hp_mult)
	player_hp = player_max_hp
	player_shield = float(SaveManager.get_prestige_blessing_level("void_bastion")) * 8.0
	player_level = 1
	player_xp = 0.0
	player_xp_needed = 40.0
	burst_cooldown = 0.0

	relics.clear()
	rerolls_left = int(meta_mults["starting_rerolls"])
	current_wave = 0
	active_enemies.clear()
	_next_enemy_uid = 1
	_bosses_defeated = 0
	wave_kills = 0
	total_kills = 0
	total_pieces_locked = 0
	total_lines_cleared = 0
	pieces_sent = 0
	cycle_interrupt_delay = 0
	cycle_interrupt_weakened = false
	_last_piece_clear_data = {}
	_has_pending_clear_result = false
	_resolving_piece_lock = false
	last_hard_drop_rows = 0

	run_gold = BigNumber.zero()
	run_research = BigNumber.zero()
	run_score = BigNumber.zero()
	total_damage_dealt = BigNumber.zero()
	peak_multiplier = BigNumber.one()
	t_spin_count = 0
	synergies_triggered_count = 0
	evolutions_triggered_count = 0
	in_run_might_ranks = 0

	var start_piece: String = str(character_data["starting_weapon"])
	var bonus_lvls: int = int(meta_mults["starting_weapon_bonus_levels"])
	var synergies_on: bool = SaveManager.has_research("unlock_synergies")
	var base_summon_cap: int = 4 + (2 if character_id == "mirella" else 0)
	weapon_engine.reset_engine(start_piece, bonus_lvls, synergies_on, base_summon_cap)

	board.reset_board()
	_sync_board_configuration()

	run_active = true
	paused_for_modal = false

	run_started.emit(character_id, ascension_level)
	_emit_player_stats()
	burst_ready_changed.emit(burst_cooldown, burst_max_cooldown)

	# Heirloom Vault research grants an opening Relic Draft on Wave 1
	if SaveManager.has_research("unlock_starting_relic"):
		_open_draft_modal(true)
	else:
		start_next_wave()


func _sync_board_configuration() -> void:
	if board == null or weapon_engine == null:
		return
	var mut_enabled: bool = SaveManager.has_research("unlock_tile_mutations")
	var blessed_bonus: float = float(character_data.get("blessed_tile_chance_bonus", 0.0))
	var asc_grav: float = float(ascension_mods.get("gravity_mult", 1.0))
	var def_elem: int = int(character_data.get("starting_element", GameData.Element.NONE))
	var resist: float = 0.40 if relics.has("abyssal_anchor") else 0.0
	board.configure_run(
		mut_enabled,
		blessed_bonus,
		asc_grav,
		def_elem,
		weapon_engine.get_weapon_elements_map(),
		resist
	)


func _process(delta: float) -> void:
	if not run_active or paused_for_modal:
		return

	if burst_cooldown > 0.0:
		burst_cooldown = maxf(0.0, burst_cooldown - delta)
		burst_ready_changed.emit(burst_cooldown, burst_max_cooldown)

	# Vitality passive HP regen
	var vit_lvl: int = SaveManager.get_attribute_level("vitality")
	if vit_lvl > 0 and player_hp < player_max_hp:
		var regen: float = (0.4 + float(vit_lvl) * 0.25) * delta
		player_hp = minf(player_max_hp, player_hp + regen)

	# Drive Vampire Survivors-style auto weapons, DoTs, and Summons
	if not active_enemies.is_empty():
		var ctx: Dictionary = _build_combat_context(false, 1.0)
		var events: Array[Dictionary] = weapon_engine.step_auto_tick(delta, active_enemies, ctx)
		_resolve_engine_events(events)

	# Allow Burst hotkey
	if Input.is_action_just_pressed("trigger_burst"):
		trigger_player_burst()


func trigger_player_burst() -> bool:
	if not run_active or paused_for_modal or burst_cooldown > 0.0 or active_enemies.is_empty():
		return false

	burst_cooldown = burst_max_cooldown
	burst_ready_changed.emit(burst_cooldown, burst_max_cooldown)
	var ctx: Dictionary = _build_combat_context(true, 2.2)

	match character_id:
		"ignis":
			# Ember Cascade Burst: Fire hits all foes + cleanses 3 burned/cursed tiles
			var fire_hits: Array[Dictionary] = weapon_engine.fire_weapon("O", active_enemies, ctx, 2.2)
			_resolve_engine_events(fire_hits)
			board.cleanse_cursed_and_burned_cells(3)
			combat_log_event.emit("Ember Cascade Unleashed!", Color("#ff7a29"))
		"vex":
			# Chain Resonance Burst: Fires all equipped weapons simultaneously + resets combo decay
			for w_id in weapon_engine.equipped_weapons.keys():
				var hits: Array[Dictionary] = weapon_engine.fire_weapon(w_id, active_enemies, ctx, 1.4)
				_resolve_engine_events(hits)
			combat_log_event.emit("Chain Resonance Overdrive!", Color("#3ce6ff"))
		"mirella":
			# Grimoire Harvest Burst: Summons 2 Bone Imps + heals 15% HP
			weapon_engine.spawn_summon("bone_imp", ctx)
			weapon_engine.spawn_summon("bone_imp", ctx)
			player_hp = minf(player_max_hp, player_hp + player_max_hp * 0.15)
			_emit_player_stats()
			combat_log_event.emit("Grimoire Harvest Summoned!", Color("#6cff9c"))
		_:
			# Runic Bastion Burst: Grants +35 Shield, cleanses all curses, and fires Frost Wave
			player_shield += 35.0
			board.cleanse_cursed_and_burned_cells(-1)
			var ice_hits: Array[Dictionary] = weapon_engine.fire_weapon("J", active_enemies, ctx, 2.0)
			_resolve_engine_events(ice_hits)
			_emit_player_stats()
			combat_log_event.emit("Runic Bastion Activated!", Color("#f2b84b"))

	SfxSynth.play_clutch()
	return true


# --- Wave & Boss Spawning ---

func start_next_wave() -> void:
	if not run_active:
		return
	current_wave += 1
	wave_kills = 0
	pieces_sent = 0
	cycle_interrupt_delay = 0
	cycle_interrupt_weakened = false
	_last_piece_clear_data = {}
	_has_pending_clear_result = false
	_resolving_piece_lock = false
	active_enemies.clear()

	board.set_wave_gravity_scale(current_wave)
	board.board_paused = false
	paused_for_modal = false

	# Frostheart Locket wave start shield
	if relics.has("frostheart_locket"):
		player_shield += 15.0
		_emit_player_stats()

	_spawn_wave_roster(current_wave)
	_recalculate_piece_threshold()
	wave_started.emit(current_wave, active_enemies.duplicate(true))
	combat_log_event.emit("Wave %d — Enemies approach!" % current_wave, Color("#d99cff"))


func _spawn_wave_roster(wave: int) -> void:
	# Multi-Phase Boss every 10 waves
	if wave % 10 == 0:
		var boss_id: String = "boss_abyssal_wyrm" if (wave % 20 != 0) else "boss_void_architect"
		_spawn_enemy_instance(boss_id, wave)
		return

	# Mini-Boss every 5th non-10 wave (5, 15, 25...)
	if wave % 5 == 0:
		var mini_id: String = "miniboss_lich_lord" if _rng.randf() < 0.5 else "miniboss_iron_colossus"
		_spawn_enemy_instance(mini_id, wave)
		_spawn_enemy_instance("slime" if _rng.randf() < 0.5 else "goblin", wave)
		return

	# Normal wave + Elite chance
	var count: int = clampi(2 + int(floor(float(wave) / 3.0)), 2, 5)
	var normal_pool: Array[String] = []
	for e_id in GameData.ENEMIES.keys():
		var e_def: Dictionary = GameData.ENEMIES[e_id]
		if int(e_def["tier"]) == GameData.EnemyTier.NORMAL and wave >= int(e_def["min_wave"]):
			normal_pool.append(e_id)

	for _i in range(count):
		var chosen: String = normal_pool[_rng.randi_range(0, normal_pool.size() - 1)]
		_spawn_enemy_instance(chosen, wave)

	var elite_chance: float = (0.18 if wave >= 3 else 0.0) + float(ascension_mods.get("elite_rate_bonus", 0.0))
	if wave >= 3 and _rng.randf() < elite_chance:
		var elites: Array[String] = ["elite_warden", "elite_pyromancer", "elite_chrono_mage"]
		_spawn_enemy_instance(elites[_rng.randi_range(0, elites.size() - 1)], wave)


func _spawn_enemy_instance(enemy_id: String, wave: int) -> Dictionary:
	var stats: Dictionary = GameData.get_enemy_stats_for_wave(enemy_id, wave, ascension_level)
	var hp_bn: BigNumber = stats["hp"]
	var phases: Array = stats.get("phases", [])
	var first_interference: int = int(stats["interference"])
	var phase_name: String = ""
	if not phases.is_empty():
		first_interference = int(phases[0]["interference"])
		phase_name = str(phases[0]["name"])

	var inst: Dictionary = {
		"uid": _next_enemy_uid,
		"id": stats["id"],
		"name": stats["name"],
		"tier": int(stats["tier"]),
		"hp": hp_bn.duplicate_bn(),
		"max_hp": hp_bn.duplicate_bn(),
		"damage": float(stats["damage"]),
		"move_speed": float(stats["move_speed"]),
		"interference": first_interference,
		"interference_desc": stats["interference_desc"],
		"gold_reward": stats["gold_reward"],
		"research_reward": stats["research_reward"],
		"xp_reward": float(stats["xp_reward"]),
		"phases": phases,
		"current_phase_idx": 0,
		"current_phase_name": phase_name,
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
	_next_enemy_uid += 1
	active_enemies.append(inst)
	enemy_spawned.emit(inst)
	return inst


func _get_highest_alive_tier() -> int:
	var highest: int = GameData.EnemyTier.NORMAL
	for e in active_enemies:
		highest = max(highest, int(e["tier"]))
	return highest


func _recalculate_piece_threshold() -> void:
	var tier: int = _get_highest_alive_tier()
	base_action_threshold = int(TIER_THRESHOLDS.get(tier, 5))
	piece_counter_changed.emit(pieces_sent, get_effective_threshold(), tier)


func get_effective_threshold() -> int:
	return base_action_threshold + cycle_interrupt_delay


# --- Tetris Board Signal Handlers & Piece-Paced Combat ---

func _on_piece_settled(piece_data: Dictionary) -> void:
	if not run_active or paused_for_modal or active_enemies.is_empty():
		return
	var piece_id: String = str(piece_data.get("piece_id", ""))
	if piece_id.is_empty() or not weapon_engine.equipped_weapons.has(piece_id):
		return

	# Every settled tetromino fires exactly one reduced-strength attack for its shape.
	# A line clear's heavier attack is resolved immediately afterward by _on_lines_cleared.
	var ctx: Dictionary = _build_combat_context(false, 0.25)
	var hits: Array[Dictionary] = weapon_engine.fire_weapon(piece_id, active_enemies, ctx, 0.25)
	_resolve_engine_events(hits)
	combat_log_event.emit("%s Soft Attack!" % piece_id, Color("#9bdcff"))


func _on_piece_held(_held_id: String, swapped_in_id: String) -> void:
	if not run_active or paused_for_modal or active_enemies.is_empty():
		return
	if relics.has("phantom_tetrad") and weapon_engine.equipped_weapons.has(swapped_in_id):
		var ctx: Dictionary = _build_combat_context(false, 0.75)
		var hits: Array[Dictionary] = weapon_engine.fire_weapon(swapped_in_id, active_enemies, ctx, 0.75)
		_resolve_engine_events(hits)
		combat_log_event.emit("Phantom Tetrad Volley!", Color("#b5f8ff"))


func _on_lines_cleared(clear_data: Dictionary) -> void:
	if not run_active:
		_last_piece_clear_data = {}
		_has_pending_clear_result = false
		_resolving_piece_lock = false
		return

	var line_count: int = int(clear_data.get("line_count", 0))
	_last_piece_clear_data = clear_data.duplicate(true)
	_has_pending_clear_result = true
	if line_count <= 0:
		_last_piece_clear_data["line_count"] = 0
		_last_piece_clear_data["is_tetris"] = false
		_last_piece_clear_data["is_t_spin"] = false
		_emit_player_stats()
		return

	_resolving_piece_lock = true
	var combo: int = max(0, int(clear_data.get("combo", 0)))
	var is_tetris: bool = line_count >= 4 and bool(clear_data.get("is_tetris", false))
	var is_t_spin: bool = bool(clear_data.get("is_t_spin", false))
	total_lines_cleared += line_count

	# 1. Sanctified Line research: Tetris cleanses all Cursed/Burned cells
	if is_tetris and SaveManager.has_research("unlock_auto_cleanse"):
		var cleansed: int = board.cleanse_cursed_and_burned_cells(-1)
		if cleansed > 0:
			combat_log_event.emit("Sanctified Tetris cleansed %d hazards!" % cleansed, Color("#ffe159"))

	# 2. Process Blessed, Cursed, and Mutated tiles cleared
	var tile_bonus_mult: float = 1.0
	var tile_penalty_mult: float = 1.0
	var blessed_list: Array = clear_data.get("blessed_cleared", [])
	for mod in blessed_list:
		if int(mod) == GameData.TileModifierType.BLESSED_STARLIGHT:
			tile_bonus_mult *= 1.50
			_grant_xp(15.0)
		elif int(mod) == GameData.TileModifierType.BLESSED_VITALITY:
			player_hp = minf(player_max_hp, player_hp + 8.0)
			player_shield += 10.0

	var cursed_list: Array = clear_data.get("cursed_cleared", [])
	if not cursed_list.is_empty():
		for mod in cursed_list:
			if int(mod) == GameData.TileModifierType.CURSED_GLOOM:
				tile_penalty_mult = maxf(0.5, tile_penalty_mult - 0.20)
		if relics.has("graveyard_shift"):
			var g_ctx: Dictionary = _build_combat_context(false, 1.0)
			weapon_engine.spawn_summon("bone_imp", g_ctx)
			weapon_engine.spawn_summon("bone_imp", g_ctx)
			player_shield += player_max_hp * 0.05

	var mut_list: Array = clear_data.get("mutated_cleared", [])
	for mod in mut_list:
		if int(mod) == GameData.TileModifierType.MUT_VOLATILE:
			tile_bonus_mult *= 1.45
		elif int(mod) == GameData.TileModifierType.MUT_CONDUCTIVE:
			var s_ctx: Dictionary = _build_combat_context(false, 1.0)
			if _rng.randf() < 0.55:
				weapon_engine.spawn_summon("spark_turret", s_ctx)
		elif int(mod) == GameData.TileModifierType.MUT_OVERGROWN:
			_add_gold_reward(18.0)

	# 3. Character & Relic Clear Perks
	if relics.has("gilded_blueprint"):
		_add_gold_reward(10.0 * float(line_count))

	if character_id == "oakhaven":
		player_shield += float(line_count) * 4.5
	elif character_id == "vex" and (is_tetris or is_t_spin):
		burst_cooldown = maxf(0.0, burst_cooldown - 4.5)
		burst_ready_changed.emit(burst_cooldown, burst_max_cooldown)
	elif character_id == "mirella" and (is_t_spin or line_count >= 2):
		weapon_engine.spawn_summon("bone_imp", _build_combat_context(false, 1.0))

	if is_t_spin:
		t_spin_count += 1
		weapon_engine.spawn_summon("bone_imp", _build_combat_context(false, 1.0))

	# 4. Line Clear Direct Burst & Weapon Triggers
	if not active_enemies.is_empty():
		var line_mults: Array[float] = [0.0, 1.0, 2.2, 3.8, 6.5]
		var base_line_mult: float = line_mults[clampi(line_count, 1, 4)]
		if is_t_spin:
			base_line_mult += 1.8

		var combo_bonus_per_step: float = 0.20 + float(character_data.get("combo_mult_bonus", 0.0))
		if relics.has("metronome_sigil"):
			combo_bonus_per_step += 0.20
		var combo_mult: float = 1.0 + float(combo) * combo_bonus_per_step

		if line_count >= 2 and relics.has("cascade_joker"):
			base_line_mult *= 1.50
		var clear_hard_drop_rows: int = int(clear_data.get("hard_drop_rows", 0))
		if relics.has("tempo_prism") and clear_hard_drop_rows > 0:
			base_line_mult *= 1.60

		var total_scale: float = base_line_mult * combo_mult * tile_bonus_mult * tile_penalty_mult
		var force_crit: bool = is_tetris or is_t_spin
		var ctx: Dictionary = _build_combat_context(force_crit, total_scale)

		# Fire only equipped weapons whose piece types are represented in the cleared cells
		var triggered_pieces: Dictionary = {}
		for cell_info in clear_data.get("cleared_cells", []):
			var pid: String = str(cell_info.get("piece_id", ""))
			if weapon_engine.equipped_weapons.has(pid):
				triggered_pieces[pid] = true

		if not triggered_pieces.is_empty():
			var trigger_repeats: int = 2 if (line_count >= 2 and relics.has("cascade_joker")) else 1
			for _rep in range(trigger_repeats):
				for pid in triggered_pieces.keys():
					var hits: Array[Dictionary] = weapon_engine.fire_weapon(pid, active_enemies, ctx, total_scale)
					_resolve_engine_events(hits)

		# Ignis Ember Cascade passive on 2+ lines
		if character_id == "ignis" and line_count >= 2 and not active_enemies.is_empty():
			var nova_hits: Array[Dictionary] = weapon_engine.fire_weapon("L", active_enemies, ctx, 0.85 * total_scale)
			_resolve_engine_events(nova_hits)

	_emit_player_stats()


func _on_piece_locked(piece_data: Dictionary) -> void:
	var clear_data: Dictionary = _last_piece_clear_data if _has_pending_clear_result else {}
	_last_piece_clear_data = {}
	_has_pending_clear_result = false

	if not run_active or paused_for_modal:
		_resolving_piece_lock = false
		return

	_resolving_piece_lock = true
	total_pieces_locked += 1
	pieces_sent += 1

	var hard_drop_rows: int = int(piece_data.get("hard_drop_rows", 0))
	last_hard_drop_rows = hard_drop_rows
	var hex_hits: int = int(piece_data.get("adjacent_hex_hits", 0))

	# Chip damage from adjacent Hex Curses
	if hex_hits > 0:
		_damage_player(float(hex_hits) * 4.0)
		if not run_active:
			_resolving_piece_lock = false
			return

	# 1. Check CLUTCH! Finisher & INTERRUPT if lines were cleared on this piece
	var cleared_lines_now: int = int(clear_data.get("line_count", 0))
	var was_tetris: bool = cleared_lines_now >= 4 and bool(clear_data.get("is_tetris", false))
	var was_t_spin: bool = cleared_lines_now > 0 and bool(clear_data.get("is_t_spin", false))

	if cleared_lines_now > 0 and pieces_sent >= get_effective_threshold():
		# CLUTCH FINISHER!
		var total_clutch_dmg: BigNumber = BigNumber.from_float(50.0 * float(current_wave))
		if not active_enemies.is_empty():
			var clutch_ctx: Dictionary = _build_combat_context(true, 1.75)
			var front_weapon: String = str(character_data["starting_weapon"])
			var clutch_hits: Array[Dictionary] = weapon_engine.fire_weapon(front_weapon, active_enemies, clutch_ctx, 1.75)
			total_clutch_dmg = BigNumber.zero()
			for h in clutch_hits:
				if h.get("type", "") == "damage":
					total_clutch_dmg = total_clutch_dmg.add(h["damage"])
			_resolve_engine_events(clutch_hits)
		else:
			_add_gold_reward(25.0)
			run_score = run_score.add(total_clutch_dmg)
		SfxSynth.play_clutch()
		clutch_triggered.emit(total_clutch_dmg)
		combat_log_event.emit("CLUTCH FINISHER! (+%s)" % total_clutch_dmg.format(), Color("#ffe159"))

	# Interrupt check (Tetris +2 delay, T-Spin +1 delay, weakens pending interference)
	if (was_tetris or was_t_spin) and not active_enemies.is_empty():
		var delay_add: int = 2 if was_tetris else 1
		var new_delay: int = min(3, cycle_interrupt_delay + delay_add)
		var actual_added: int = new_delay - cycle_interrupt_delay
		cycle_interrupt_delay = new_delay
		cycle_interrupt_weakened = true
		var reason: String = "TETRIS INTERRUPT!" if was_tetris else "T-SPIN INTERRUPT!"
		SfxSynth.play_interrupt()
		enemy_interrupted.emit(actual_added, reason)
		combat_log_event.emit("%s (+%d Piece Delay)" % [reason, actual_added], Color("#63e0ff"))

	_resolving_piece_lock = false

	# 3. Check Wave Clear BEFORE Enemy Post-Threshold Action
	if active_enemies.is_empty():
		_handle_wave_cleared()
		return

	# 4. Strictly Post-Threshold Enemy Action (only AFTER 5 / 4 / 4 / 3 piece + all resolves)
	var eff_threshold: int = get_effective_threshold()
	piece_counter_changed.emit(pieces_sent, eff_threshold, _get_highest_alive_tier())

	if pieces_sent >= eff_threshold:
		_execute_post_threshold_enemy_actions()
		pieces_sent = 0
		cycle_interrupt_delay = 0
		cycle_interrupt_weakened = false
		_recalculate_piece_threshold()


func _execute_post_threshold_enemy_actions() -> void:
	if active_enemies.is_empty():
		return

	# Pick primary acting enemy (prioritize Boss -> Mini-Boss -> Elite -> front Normal)
	var acting_enemy: Dictionary = active_enemies[0]
	for e in active_enemies:
		if int(e["tier"]) > int(acting_enemy["tier"]):
			acting_enemy = e

	# Stunned enemies (e.g. Shatter) skip their interference once!
	if float(acting_enemy.get("stun_timer", 0.0)) > 0.0:
		combat_log_event.emit("%s is STUNNED and skips its action!" % acting_enemy["name"], Color("#8cf4ff"))
		return

	# Calculate incoming damage from alive enemies (reduced if Poisoned or Interrupted)
	var incoming_dmg: float = 0.0
	for e in active_enemies:
		var e_dmg: float = float(e["damage"])
		if float(e.get("poison_dps", 0.0)) > 0.0:
			e_dmg *= 0.82
		incoming_dmg += e_dmg * 0.45 if e != acting_enemy else e_dmg

	if cycle_interrupt_weakened:
		incoming_dmg *= 0.50

	_damage_player(incoming_dmg)
	if not run_active:
		return

	# Execute Interference unless Interrupted while weakened
	var action_label: String = "Strikes for %d DMG" % int(round(incoming_dmg))
	if cycle_interrupt_weakened:
		action_label += " (Interference Interrupted!)"
	else:
		var interf: int = int(acting_enemy["interference"])
		match interf:
			GameData.InterferenceType.GARBAGE_ROW:
				var rows: int = 2 if int(acting_enemy["tier"]) >= GameData.EnemyTier.MINI_BOSS else 1
				var curse_p: float = float(ascension_mods.get("curse_chance", 0.0)) + (0.25 if int(acting_enemy["tier"]) >= GameData.EnemyTier.ELITE else 0.0)
				board.inject_garbage_lines(rows, curse_p)
				action_label += " + %d Garbage Row!" % rows
			GameData.InterferenceType.STEAL_SWAP_NEXT:
				board.steal_or_shuffle_next_piece()
				action_label += " + Swapped Next Piece!"
			GameData.InterferenceType.MORPH_NEXT_PIECE:
				board.mutate_next_piece()
				action_label += " + Morphed Next Piece!"
			GameData.InterferenceType.FREEZE_CONTROLS:
				board.apply_freeze_debuff(1.5)
				action_label += " + Froze Controls!"
			GameData.InterferenceType.REVIVE_SUMMON:
				for ally in active_enemies:
					var heal_bn: BigNumber = ally["max_hp"].mul_float(0.18)
					ally["hp"] = BigNumber.min_val(ally["max_hp"], ally["hp"].add(heal_bn))
				if active_enemies.size() < 6:
					_spawn_enemy_instance("slime", max(1, current_wave - 1))
				action_label += " + Healed & Summoned Slime!"
			GameData.InterferenceType.ALTER_GRAVITY:
				board.set_gravity_multiplier(2.0, 3.5)
				action_label += " + Gravity Surge!"
			GameData.InterferenceType.CURSE_CELLS:
				var burn_cnt: int = 3 if int(acting_enemy["tier"]) >= GameData.EnemyTier.ELITE else 2
				board.apply_burn_cells(burn_cnt)
				action_label += " + Scorched %d Cells!" % burn_cnt

	SfxSynth.play_enemy_action()
	enemy_action_triggered.emit(acting_enemy, action_label)
	combat_log_event.emit("%s: %s" % [acting_enemy["name"], action_label], Color("#ff4769"))


# --- Damage Resolution & Balatro Multiplier Pipeline ---

func _build_combat_context(force_crit: bool, extra_scale: float) -> Dictionary:
	var meta: Dictionary = SaveManager.get_total_multipliers()
	var dmg_mult: BigNumber = meta["damage_mult"].duplicate_bn()
	dmg_mult = dmg_mult.mul_float(float(character_data.get("base_attack_mult", 1.0)))

	# Balatro-style multiplicative Relics
	if relics.has("void_multiplier"):
		dmg_mult = dmg_mult.mul_float(1.75)
	if relics.has("brimstone_ledger"):
		var fire_ranks: int = weapon_engine.get_weapon_level("O") + weapon_engine.get_weapon_level("L")
		dmg_mult = dmg_mult.mul_float(1.0 + float(fire_ranks) * 0.15)
	if relics.has("lichs_pact") and wave_kills > 0:
		dmg_mult = dmg_mult.mul_float(1.0 + float(wave_kills) * 0.12)
	if in_run_might_ranks > 0:
		dmg_mult = dmg_mult.mul_float(1.0 + float(in_run_might_ranks) * 0.15)
	if dmg_mult.gt(peak_multiplier):
		peak_multiplier = dmg_mult.duplicate_bn()

	var fire_mult: float = float(character_data.get("fire_damage_mult", 1.0))
	if SaveManager.has_research("unlock_inferno_nova"):
		fire_mult *= 1.35
	if relics.has("pyromaniacs_monocle"):
		fire_mult *= 1.35

	var crit_chance: float = 0.08
	if SaveManager.has_research("unlock_combo_overdrive") and board != null and board.combo_count > 0:
		crit_chance += float(board.combo_count) * 0.08

	var minion_power: float = float(character_data.get("minion_power_mult", 1.0))
	if relics.has("ossuary_bell"):
		minion_power *= 1.40

	var minion_speed: float = 1.35 if SaveManager.has_research("unlock_necromancer_legion") else 1.0

	return {
		"damage_mult": dmg_mult,
		"fire_damage_mult": fire_mult,
		"attack_speed_mult": float(meta["attack_speed_mult"]),
		"cooldown_mult": 0.75 if relics.has("tempo_prism") else 1.0,
		"aoe_mult": float(meta["aoe_mult"]),
		"mastery_mult": float(meta["mastery_mult"]),
		"synergy_mult": 1.45 if relics.has("prism_catalyst") else 1.0,
		"minion_power_mult": minion_power,
		"minion_speed_mult": minion_speed,
		"extra_max_minions": int(meta["extra_max_minions"]) + (2 if relics.has("soul_phylactery") else 0),
		"extra_chain_bounces": 2 if relics.has("storm_conduit") else 0,
		"crit_chance": crit_chance,
		"crit_mult": 1.85,
		"force_crit": force_crit,
		"extra_scale": extra_scale,
		"relics": relics
	}


func _resolve_engine_events(events: Array[Dictionary]) -> void:
	for ev in events:
		var ev_type: String = str(ev.get("type", ""))
		match ev_type:
			"damage":
				var uid: int = int(ev["enemy_uid"])
				var dmg: BigNumber = ev["damage"]
				_apply_damage_to_enemy(uid, dmg, int(ev.get("element", 0)), bool(ev.get("is_crit", false)), str(ev.get("source", "")))
			"synergy_support":
				var heal_amt: float = player_max_hp * float(ev.get("heal_pct", 0.04))
				player_hp = minf(player_max_hp, player_hp + heal_amt)
				player_shield += float(ev.get("shield_gain", 10.0))
				if board != null:
					board.apply_synergy_gravity_slow(float(ev.get("gravity_slow", 0.40)), 4.5)
				_emit_player_stats()
			"synergy_cleanse":
				if board != null:
					board.cleanse_cursed_and_burned_cells(int(ev.get("cleanse_count", 2)))
			"summon_expired":
				if relics.has("soul_phylactery"):
					player_hp = minf(player_max_hp, player_hp + 3.0)
					_emit_player_stats()


func _apply_damage_to_enemy(
	uid: int,
	dmg: BigNumber,
	elem: int,
	is_crit: bool,
	source: String
) -> void:
	for idx in range(active_enemies.size() - 1, -1, -1):
		var enemy: Dictionary = active_enemies[idx]
		if int(enemy["uid"]) != uid:
			continue

		enemy["hp"] = enemy["hp"].sub(dmg)
		total_damage_dealt = total_damage_dealt.add(dmg)
		run_score = run_score.add(dmg.mul_float(0.5).floor_val())
		enemy_damaged.emit(uid, dmg, elem, is_crit, source)

		# Check Multi-Phase Boss transitions
		var phases: Array = enemy.get("phases", [])
		if not phases.is_empty() and enemy["hp"].gt(BigNumber.zero()):
			var hp_ratio: float = enemy["hp"].div(enemy["max_hp"]).to_float()
			var cur_p_idx: int = int(enemy["current_phase_idx"])
			if cur_p_idx + 1 < phases.size():
				var next_phase: Dictionary = phases[cur_p_idx + 1]
				if hp_ratio <= float(next_phase["hp_threshold"]):
					enemy["current_phase_idx"] = cur_p_idx + 1
					enemy["current_phase_name"] = str(next_phase["name"])
					enemy["interference"] = int(next_phase["interference"])
					enemy["damage"] = float(enemy["damage"]) * 1.18
					SfxSynth.play_boss_phase()
					boss_phase_changed.emit(enemy, str(next_phase["name"]))
					combat_log_event.emit("BOSS PHASE: %s!" % next_phase["name"], Color("#ff59c7"))

		if enemy["hp"].lte(BigNumber.zero()):
			_handle_enemy_killed(idx)
		break


func _handle_enemy_killed(enemy_idx: int) -> void:
	var enemy: Dictionary = active_enemies[enemy_idx]
	active_enemies.remove_at(enemy_idx)
	wave_kills += 1
	total_kills += 1

	if int(enemy["tier"]) == GameData.EnemyTier.BOSS:
		_bosses_defeated += 1

	# Cinder Crown: Burning enemies explode on death!
	if relics.has("cinder_crown") and float(enemy.get("burn_dps", 0.0)) > 0.0 and not active_enemies.is_empty():
		var explode_bn: BigNumber = BigNumber.from_float(float(enemy["burn_dps"]) * 2.5)
		for other in active_enemies.duplicate():
			_apply_damage_to_enemy(int(other["uid"]), explode_bn, GameData.Element.FIRE, false, "RELIC_CINDER_CROWN")

	# Mirella passive heal on kill
	if character_id == "mirella":
		player_hp = minf(player_max_hp, player_hp + player_max_hp * 0.02)

	# Rewards scaled by Meta Fortune + Void Avarice + Gilded Blueprint
	var meta: Dictionary = SaveManager.get_total_multipliers()
	var relic_econ: float = 1.45 if relics.has("gilded_blueprint") else 1.0
	var gold_gain: BigNumber = enemy["gold_reward"].mul(meta["gold_mult"]).mul_float(relic_econ).floor_val()
	var rp_gain: BigNumber = enemy["research_reward"].mul(meta["research_mult"]).mul_float(relic_econ).floor_val()
	if SaveManager.has_research("unlock_ascension_boost"):
		rp_gain = rp_gain.mul_float(1.0 + float(ascension_level) * 0.25).floor_val()

	run_gold = run_gold.add(gold_gain)
	run_research = run_research.add(rp_gain)
	run_score = run_score.add(BigNumber.from_float(float(enemy["xp_reward"]) * 10.0))

	_grant_xp(float(enemy["xp_reward"]))
	enemy_killed.emit(enemy)
	_recalculate_piece_threshold()

	if active_enemies.is_empty() and run_active and not _resolving_piece_lock:
		_handle_wave_cleared()


func _add_gold_reward(base_amt: float) -> void:
	var meta: Dictionary = SaveManager.get_total_multipliers()
	var gain: BigNumber = BigNumber.from_float(base_amt).mul(meta["gold_mult"]).floor_val()
	run_gold = run_gold.add(gain)


func _grant_xp(amount: float) -> void:
	player_xp += amount
	while player_xp >= player_xp_needed:
		player_xp -= player_xp_needed
		player_level += 1
		player_xp_needed = roundf(player_xp_needed * 1.32 + 15.0)
		player_max_hp += 8.0
		player_hp = minf(player_max_hp, player_hp + 12.0)
		SfxSynth.play_upgrade_fanfare()
	_emit_player_stats()


func _damage_player(amount: float) -> void:
	if not run_active or amount <= 0.0:
		return
	var remaining: float = amount
	if player_shield > 0.0:
		var absorbed: float = minf(player_shield, remaining)
		player_shield -= absorbed
		remaining -= absorbed
	if remaining > 0.0:
		player_hp = maxf(0.0, player_hp - remaining)
		SfxSynth.play_player_hurt()

	_emit_player_stats()
	if player_hp <= 0.0:
		end_run(false)


func _emit_player_stats() -> void:
	player_stats_changed.emit(player_hp, player_max_hp, player_shield, player_xp, player_xp_needed, player_level)


func _on_board_topped_out() -> void:
	if run_active:
		combat_log_event.emit("BOARD OVERFLOW! The Abyss claims your grid...", Color("#ff3859"))
		end_run(false)


func _handle_wave_cleared() -> void:
	if not run_active:
		return
	paused_for_modal = true
	if board != null:
		board.board_paused = true

	SfxSynth.play_upgrade_fanfare()
	wave_cleared.emit(current_wave)

	# Every 4th wave (4, 8, 12...) opens a Shrine / Event node before continuing
	if current_wave % 4 == 0:
		_open_shrine_modal()
	else:
		_open_draft_modal(false)


# --- 1-of-3 Drafts & Shrine / Event Nodes ---

func _open_draft_modal(relics_only: bool = false) -> void:
	_current_draft_options = generate_draft_options(3, relics_only)
	draft_ready.emit(_current_draft_options, rerolls_left)


func generate_draft_options(count: int = 3, relics_only: bool = false) -> Array[Dictionary]:
	var pool: Array[Dictionary] = []

	if not relics_only:
		# Weapon unlock or level-up options
		for piece_id in GameData.PIECE_IDS:
			var cur_lvl: int = weapon_engine.get_weapon_level(piece_id)
			if cur_lvl == 0:
				var w_def: Dictionary = GameData.WEAPONS[piece_id]
				pool.append({
					"kind": "weapon_unlock",
					"piece_id": piece_id,
					"title": "Unlock %s (%s)" % [w_def["name"], piece_id],
					"subtitle": "NEW WEAPON",
					"desc": w_def["trigger_rule"],
					"icon_category": "weapons",
					"icon_id": "weapon_" + piece_id.to_lower()
				})
			elif cur_lvl < 8:
				var next_lvl: int = cur_lvl + 1
				var is_evo: bool = (next_lvl == 5)
				pool.append({
					"kind": "weapon_upgrade",
					"piece_id": piece_id,
					"title": "%s Lv.%d" % [weapon_engine.get_weapon_display_name(piece_id), next_lvl],
					"subtitle": "EVOLUTION!" if is_evo else "WEAPON UPGRADE",
					"desc": WeaponAndElementEngine.EVOLVED_NAMES.get(piece_id, "") + ": " + GameData.WEAPONS[piece_id]["evolution_desc"] if is_evo else GameData.WEAPONS[piece_id]["trigger_rule"],
					"icon_category": "weapons",
					"icon_id": "weapon_" + piece_id.to_lower()
				})

	# Relic / Joker options
	var available_relics: Array[Dictionary] = GameData.get_relic_pool(relics)
	for r in available_relics:
		pool.append({
			"kind": "relic",
			"relic_id": r["id"],
			"title": r["name"],
			"subtitle": "%s RELIC" % str(r["rarity"]).to_upper(),
			"desc": "%s — %s" % [r["stat"], r["desc"]],
			"icon_category": "relics",
			"icon_id": "relic_" + r["id"]
		})

	# Fallback sustain option if pool runs low
	if pool.size() < count:
		pool.append({
			"kind": "sustain",
			"title": "Abyssal Elixir",
			"subtitle": "RESTORATION",
			"desc": "Restore 40% Max HP, gain +25 Runic Shield, and cleanse 4 Cursed tiles.",
			"icon_category": "ui",
			"icon_id": "icon_heart"
		})

	pool.shuffle()
	return pool.slice(0, min(count, pool.size()))


func reroll_draft() -> Array[Dictionary]:
	if rerolls_left <= 0:
		return _current_draft_options
	rerolls_left -= 1
	_current_draft_options = generate_draft_options(3, false)
	draft_ready.emit(_current_draft_options, rerolls_left)
	return _current_draft_options


func apply_draft_choice(option_index: int) -> void:
	if option_index < 0 or option_index >= _current_draft_options.size():
		return
	var choice: Dictionary = _current_draft_options[option_index]
	match str(choice.get("kind", "")):
		"weapon_unlock", "weapon_upgrade":
			var pid: String = str(choice["piece_id"])
			weapon_engine.add_or_upgrade_weapon(pid, 1)
			weapon_engine.try_evolve_weapon(pid, relics)
		"relic":
			var rid: String = str(choice["relic_id"])
			if not relics.has(rid):
				relics.append(rid)
				if rid == "abyssal_anchor":
					player_max_hp += 30.0
					player_hp += 30.0
				elif rid == "frostheart_locket":
					player_shield += 15.0
		"sustain":
			player_hp = minf(player_max_hp, player_hp + player_max_hp * 0.40)
			player_shield += 25.0
			board.cleanse_cursed_and_burned_cells(4)

	_sync_board_configuration()
	_emit_player_stats()
	SfxSynth.play_upgrade_fanfare()
	start_next_wave()


func _open_shrine_modal() -> void:
	_current_shrine_data = generate_shrine_event()
	shrine_ready.emit(_current_shrine_data)


func generate_shrine_event() -> Dictionary:
	var shrines: Array[Dictionary] = [
		{
			"id": "elemental_forge",
			"title": "Elemental Forge",
			"desc": "An arcane anvil crackles with Fire, Ice, Lightning, and Nature runes.",
			"choices": [
				{"id": "upgrade_weapon", "label": "Temper Core -> +1 Level to Starting Weapon", "risk": false},
				{"id": "reforge", "label": "Infuse Random Weapon -> +1 Level & Check Evolution", "risk": false},
				{"id": "overclock", "label": "Overclock Forge -> Random Relic (Adds 2 Burned Cells)", "risk": true}
			]
		},
		{
			"id": "cursed_shrine",
			"title": "Cursed Shrine of the Abyss",
			"desc": "Whispering obsidian idols tempt you with forbidden relics and dark gold.",
			"choices": [
				{"id": "blood_relic", "label": "Blood Pact -> Lose 18% HP, Gain Random Relic + 50 Gold", "risk": true},
				{"id": "curse_gold", "label": "Plunder Vault -> +150 Gold & +15 RP (Adds 1 Garbage Row)", "risk": true},
				{"id": "summon_pact", "label": "Bind Choir -> Summon 2 Bone Imps & +15% Max HP", "risk": false}
			]
		},
		{
			"id": "sanctuary",
			"title": "Starlight Sanctuary",
			"desc": "A calm pocket of astral light restores weary Tetrad defenders.",
			"choices": [
				{"id": "rest_cleanse", "label": "Sanctuary Rest -> Heal 35% HP & Cleanse All Curses", "risk": false},
				{"id": "purify", "label": "Runic Ward -> Cleanse All Curses & Gain +35 Shield", "risk": false},
				{"id": "dice_bless", "label": "Fatespinner -> Gain +2 Draft Rerolls & +10% Shield", "risk": false}
			]
		}
	]
	return shrines[_rng.randi_range(0, shrines.size() - 1)]


func apply_shrine_choice(choice_id: String) -> void:
	match choice_id:
		"blood_relic":
			player_hp = maxf(1.0, player_hp - player_max_hp * 0.18)
			var r_pool: Array[Dictionary] = GameData.get_relic_pool(relics)
			if not r_pool.is_empty():
				relics.append(str(r_pool[_rng.randi_range(0, r_pool.size() - 1)]["id"]))
			_add_gold_reward(50.0)
		"upgrade_weapon":
			var start_w: String = str(character_data["starting_weapon"])
			weapon_engine.add_or_upgrade_weapon(start_w, 1)
			weapon_engine.try_evolve_weapon(start_w, relics)
		"rest_cleanse":
			player_hp = minf(player_max_hp, player_hp + player_max_hp * 0.35)
			player_shield += 20.0
			board.cleanse_cursed_and_burned_cells(-1)
		"purify":
			player_hp = minf(player_max_hp, player_hp + player_max_hp * 0.20)
			player_shield += 35.0
			board.cleanse_cursed_and_burned_cells(-1)
		"summon_pact":
			player_max_hp *= 1.15
			player_hp = minf(player_max_hp, player_hp + 20.0)
			var ctx: Dictionary = _build_combat_context(false, 1.0)
			weapon_engine.spawn_summon("bone_imp", ctx)
			weapon_engine.spawn_summon("bone_imp", ctx)
		"curse_gold":
			_add_gold_reward(150.0)
			run_research = run_research.add_float(15.0)
			board.inject_garbage_lines(1, 0.35)
		"reforge":
			var keys: Array = weapon_engine.equipped_weapons.keys()
			if not keys.is_empty():
				var pick: String = str(keys[_rng.randi_range(0, keys.size() - 1)])
				weapon_engine.add_or_upgrade_weapon(pick, 1)
				weapon_engine.try_evolve_weapon(pick, relics)
		"dice_bless":
			rerolls_left += 2
			player_shield += player_max_hp * 0.10
		"overclock":
			board.apply_burn_cells(2)
			var c_pool: Array[Dictionary] = GameData.get_relic_pool(relics)
			if not c_pool.is_empty():
				relics.append(str(c_pool[_rng.randi_range(0, c_pool.size() - 1)]["id"]))

	_sync_board_configuration()
	_emit_player_stats()
	SfxSynth.play_upgrade_fanfare()
	start_next_wave()


func _on_weapon_evolved(_piece_id: String, evolved_name: String) -> void:
	evolutions_triggered_count += 1
	combat_log_event.emit("EVOLUTION UNLOCKED: %s!" % evolved_name, Color("#ffe159"))


func _on_synergy_triggered(_syn_type: int, _target_ids: Array, vfx_data: Dictionary) -> void:
	synergies_triggered_count += 1
	combat_log_event.emit("SYNERGY: %s!" % str(vfx_data.get("name", "")), vfx_data.get("color", Color("#ff59c7")))


func get_in_run_upgrade_defs() -> Array[Dictionary]:
	var might_cost: BigNumber = BigNumber.from_float(45.0 * pow(1.45, float(in_run_might_ranks))).floor_val()
	return [
		{
			"id": "tactical_might",
			"name": "Arcane Might (+15% DMG)",
			"cost": might_cost,
			"desc": "Current Bonus: +%d%%" % (in_run_might_ranks * 15)
		},
		{
			"id": "field_mend",
			"name": "Vital Draught (+30 HP)",
			"cost": BigNumber.from_float(35.0),
			"desc": "Heal 30 HP immediately."
		},
		{
			"id": "rune_ward",
			"name": "Runic Ward (+25 Shield)",
			"cost": BigNumber.from_float(30.0),
			"desc": "Absorb incoming enemy strikes."
		},
		{
			"id": "purge_grid",
			"name": "Cleanse Grid (3 Tiles)",
			"cost": BigNumber.from_float(40.0),
			"desc": "Purify up to 3 Cursed/Burned cells."
		}
	]


func buy_in_run_upgrade(upgrade_id: String) -> bool:
	if not run_active or paused_for_modal:
		return false
	for u in get_in_run_upgrade_defs():
		if str(u["id"]) == upgrade_id:
			var cost: BigNumber = u["cost"]
			if run_gold.lt(cost):
				return false
			run_gold = run_gold.sub(cost)
			match upgrade_id:
				"tactical_might":
					in_run_might_ranks += 1
				"field_mend":
					player_hp = minf(player_max_hp, player_hp + 30.0)
				"rune_ward":
					player_shield += 25.0
				"purge_grid":
					board.cleanse_cursed_and_burned_cells(3)
			_emit_player_stats()
			SfxSynth.play_upgrade_fanfare()
			return true
	return false


func get_current_multiplier_breakdown() -> Dictionary:
	var ctx: Dictionary = _build_combat_context(false, 1.0)
	var base_mult: BigNumber = ctx["damage_mult"]
	var combo_val: int = max(0, board.combo_count) if board != null else 0
	var combo_step: float = 0.20 + float(character_data.get("combo_mult_bonus", 0.0)) + (0.20 if relics.has("metronome_sigil") else 0.0)
	var combo_mult: float = 1.0 + float(combo_val) * combo_step
	var start_w: String = str(character_data.get("starting_weapon", "L"))
	var base_power: float = float(weapon_engine.get_weapon_runtime_stats(start_w).get("power", 25.0)) if weapon_engine != null else 25.0
	var total_mult: BigNumber = base_mult.mul_float(combo_mult)
	if total_mult.gt(peak_multiplier):
		peak_multiplier = total_mult.duplicate_bn()
	return {
		"base_power": base_power,
		"total_mult": total_mult,
		"combo": combo_val,
		"t_spins": t_spin_count,
		"synergies": synergies_triggered_count,
		"evolutions": evolutions_triggered_count
	}


func get_archetype_tracker() -> Dictionary:
	var scores: Dictionary = {
		"inferno": 0,
		"combo": 0,
		"necromancer": 0
	}
	match int(character_data.get("archetype", GameData.BuildArchetype.GENERAL)):
		GameData.BuildArchetype.INFERNO:
			scores["inferno"] += 2
		GameData.BuildArchetype.COMBO:
			scores["combo"] += 2
		GameData.BuildArchetype.NECROMANCER:
			scores["necromancer"] += 2

	if weapon_engine != null:
		for pid in weapon_engine.equipped_weapons.keys():
			var w_arch: int = int(GameData.WEAPONS[pid]["archetype"])
			var lvl: int = int(weapon_engine.equipped_weapons[pid]["level"])
			match w_arch:
				GameData.BuildArchetype.INFERNO:
					scores["inferno"] += lvl
				GameData.BuildArchetype.COMBO:
					scores["combo"] += lvl
				GameData.BuildArchetype.NECROMANCER:
					scores["necromancer"] += lvl

	for rid in relics:
		if GameData.RELICS.has(rid):
			match int(GameData.RELICS[rid]["archetype"]):
				GameData.BuildArchetype.INFERNO:
					scores["inferno"] += 2
				GameData.BuildArchetype.COMBO:
					scores["combo"] += 2
				GameData.BuildArchetype.NECROMANCER:
					scores["necromancer"] += 2
	return scores


func end_run(victory: bool = false) -> void:
	if not run_active:
		return
	run_active = false
	paused_for_modal = true
	_last_piece_clear_data = {}
	_has_pending_clear_result = false
	_resolving_piece_lock = false
	if board != null:
		board.board_paused = true

	var boss_beaten: bool = _bosses_defeated > 0 or victory
	SaveManager.record_run_result(
		current_wave,
		total_kills,
		run_gold,
		run_research,
		total_damage_dealt,
		run_score,
		boss_beaten
	)

	var summary: Dictionary = {
		"victory": victory,
		"character_id": character_id,
		"ascension_level": ascension_level,
		"wave_reached": current_wave,
		"highest_wave": SaveManager.highest_wave_reached,
		"highest_ascension": SaveManager.highest_ascension_unlocked,
		"total_kills": total_kills,
		"pieces_locked": total_pieces_locked,
		"lines_cleared": total_lines_cleared,
		"t_spins": t_spin_count,
		"synergies_triggered": synergies_triggered_count,
		"evolutions_triggered": evolutions_triggered_count,
		"peak_multiplier": peak_multiplier.duplicate_bn(),
		"gold_earned": run_gold.duplicate_bn(),
		"research_earned": run_research.duplicate_bn(),
		"damage_dealt": total_damage_dealt.duplicate_bn(),
		"score": run_score.duplicate_bn(),
		"bosses_defeated": _bosses_defeated,
		"relics": relics.duplicate()
	}
	run_ended.emit(summary)
