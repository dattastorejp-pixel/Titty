extends Control

## GameUI Controller
## Full-Width Battle-Under-Well mobile-first HUD for TETRIS: ENDLESS DESCENT.
## - Dungeon battle arena spans the central play area behind & around the well.
## - Hero + Summons/Totems fight from the left side; Enemies/Bosses fight from the right side.
## - Attack projectiles, beams, hit flashes, and floating damage/crit/interrupt popups
##   streak across & behind the semi-transparent 60%-dark Tetris well.
## - Unified top-center encounter panel displays 5/4/4/3 piece counter, intent, and enemy HP.
## - Ergonomic thumb touch controls (D-pad lower-left; DROP/Rot/BURST lower-right) + clean labels.

@onready var weapon_engine: WeaponAndElementEngine = %WeaponAndElementEngine
@onready var combat_manager: CombatManager = %CombatManager
@onready var tetris_board: TetrisBoard = %TetrisBoard
@onready var board_frame: Control = %BoardFrame
@onready var board_shake_holder: Node2D = %BoardShakeHolder
@onready var hold_next_container: VBoxContainer = %HoldNextContainer
@onready var battle_arena_stage: Control = %BattleArenaStage
@onready var battle_backdrop: Control = %BattleBackdrop
@onready var battle_actors_layer: Control = %BattleActorsLayer
@onready var vfx_layer: Control = %VFXLayer
@onready var popup_layer: Control = %PopupLayer

# Top Bar
@onready var top_wave_label: Label = %TopWaveLabel
@onready var top_gold_label: Label = %TopGoldLabel
@onready var top_rp_label: Label = %TopRpLabel
@onready var open_shop_btn: Button = %OpenShopBtn
@onready var open_synergies_btn: Button = %OpenSynergiesBtn
@onready var open_log_btn: Button = %OpenLogBtn
@onready var touch_toggle_btn: Button = %TouchToggleBtn
@onready var hud_mute_btn: Button = %HudMuteBtn
@onready var extract_btn: Button = %ExtractBtn
@onready var pause_btn: Button = %PauseBtn

# Left Zone
@onready var hero_portrait: TextureRect = %HudHeroPortrait
@onready var hero_name_lvl_label: Label = %HudHeroNameLvlLabel
@onready var hp_bar: ProgressBar = %HpBar
@onready var hp_label: Label = %HpLabel
@onready var shield_label: Label = %ShieldLabel
@onready var xp_bar: ProgressBar = %XpBar
@onready var xp_label: Label = %XpLabel
@onready var score_label: Label = %ScoreLabel
@onready var multiplier_label: Label = %MultiplierLabel
@onready var combo_tspin_label: Label = %ComboTSpinLabel
@onready var burst_btn: Button = %BurstBtn
@onready var burst_bar: ProgressBar = %BurstBar
@onready var weapons_list: VBoxContainer = %WeaponsList
@onready var relics_flow: HFlowContainer = %RelicsFlow
@onready var relics_header_label: Label = %RelicsHeaderLabel
@onready var summons_list: VBoxContainer = %SummonsList

# Unified Top-Center Encounter Panel + Playfield
@onready var action_countdown_panel: PanelContainer = %ActionCountdownPanel
@onready var piece_counter_label: Label = %PieceCounterLabel
@onready var piece_counter_bar: ProgressBar = %PieceCounterBar
@onready var action_warning_label: Label = %ActionWarningLabel
@onready var boss_phase_label: Label = %BossPhaseLabel
@onready var enemies_list: HBoxContainer = %EnemiesList
@onready var board_status_banner: Label = %BoardStatusBanner
@onready var hold_title: Label = %HoldTitle
@onready var hold_preview: Control = %HoldPreview
@onready var next_preview: Control = %NextPreview
@onready var controls_hint: Label = %ControlsHint
@onready var touch_controls_bar: HBoxContainer = %TouchControlsBar
@onready var touch_left_btn: Button = %TouchLeftBtn
@onready var touch_right_btn: Button = %TouchRightBtn
@onready var touch_soft_btn: Button = %TouchSoftBtn
@onready var touch_hard_btn: Button = %TouchHardBtn
@onready var touch_ccw_btn: Button = %TouchCcwBtn
@onready var touch_cw_btn: Button = %TouchCwBtn
@onready var touch_hold_btn: Button = %TouchHoldBtn
@onready var touch_burst_btn: Button = %TouchBurstBtn

# Drawer Modal (Gold Shop / Synergies / Combat Log)
@onready var drawer_modal_overlay: ColorRect = %DrawerModalOverlay
@onready var drawer_modal_panel: PanelContainer = %DrawerModalPanel
@onready var tab_upgrades_btn: Button = %TabUpgradesBtn
@onready var tab_synergies_btn: Button = %TabSynergiesBtn
@onready var tab_log_btn: Button = %TabLogBtn
@onready var drawer_gold_label: Label = %DrawerGoldLabel
@onready var drawer_close_btn: Button = %DrawerCloseBtn
@onready var upgrades_list: VBoxContainer = %UpgradesList
@onready var synergies_panel: VBoxContainer = %SynergiesPanel
@onready var combat_log_list: VBoxContainer = %CombatLogList

# Other Modals
@onready var draft_modal_overlay: ColorRect = %DraftModalOverlay
@onready var draft_cards_row: HBoxContainer = %DraftCardsRow
@onready var draft_reroll_btn: Button = %DraftRerollBtn

@onready var shrine_modal_overlay: ColorRect = %ShrineModalOverlay
@onready var shrine_title_label: Label = %ShrineTitleLabel
@onready var shrine_desc_label: Label = %ShrineDescLabel
@onready var shrine_choices_list: VBoxContainer = %ShrineChoicesList

@onready var pause_modal_overlay: ColorRect = %PauseModalOverlay
@onready var pause_resume_btn: Button = %PauseResumeBtn
@onready var pause_touch_btn: Button = %PauseTouchBtn
@onready var pause_mute_btn: Button = %PauseMuteBtn
@onready var pause_abandon_btn: Button = %PauseAbandonBtn
@onready var pause_menu_btn: Button = %PauseMenuBtn

@onready var run_end_overlay: ColorRect = %RunEndOverlay
@onready var run_end_title: Label = %RunEndTitle
@onready var run_end_stats_grid: GridContainer = %RunEndStatsGrid
@onready var run_end_prestige_btn: Button = %RunEndPrestigeBtn
@onready var run_end_retry_btn: Button = %RunEndRetryBtn
@onready var run_end_menu_btn: Button = %RunEndMenuBtn

var _active_drawer_tab: String = "upgrades"
var _drawer_open: bool = false
var _touch_visible: bool = false
var _held_touch_action: String = ""
var _held_touch_timer: float = 0.0
var _shake_intensity: float = 0.0
var _vfx_items: Array[Dictionary] = []
var _log_entries: Array[Dictionary] = []
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _ui_refresh_accum: float = 0.0
var _torch_anim_accum: float = 0.0
var _pause_open: bool = false
var _anim_time: float = 0.0
var _burst_cd_remaining: float = 0.0
var _well_rect: Rect2 = Rect2(320, 8, 250, 500)

# Live Battle Arena Actors (left = Hero + Summons, right = Enemies/Bosses)
var _hero_actor_root: Control = null
var _hero_sprite: TextureRect = null
var _hero_hp_fill: ColorRect = null
var _hero_lunge_offset: Vector2 = Vector2.ZERO
var _hero_hit_timer: float = 0.0
var _hero_idle_anim_accum: float = 0.0
var _hero_idle_frame: int = 0
var _enemy_actors: Dictionary = {} # uid -> {root, sprite, hp_fill, bar_w, base_pos, size, lunge_offset, hit_timer, flash_col, phase}
var _summon_actors: Dictionary = {} # uid -> {root, sprite, base_pos, pulse_timer, phase}


func _ready() -> void:
	_rng.randomize()
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_apply_hud_styles()
	_setup_touch_visibility()
	_bind_ui_buttons()
	_bind_combat_signals()
	_init_hero_actor()

	hold_preview.draw.connect(_on_draw_hold_preview)
	next_preview.draw.connect(_on_draw_next_preview)
	battle_backdrop.draw.connect(_on_draw_battle_backdrop)
	vfx_layer.draw.connect(_on_draw_vfx)
	battle_arena_stage.resized.connect(_update_arena_layout)

	_switch_drawer_tab("upgrades")

	combat_manager.bind_systems(tetris_board, weapon_engine)
	combat_manager.start_run()
	_refresh_all_hud()
	_update_arena_layout.call_deferred()


func _setup_touch_visibility() -> void:
	var is_mobile: bool = OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("ios")
	var auto_touch: bool = bool(SaveManager.settings.get("auto_touch_controls", true))
	_touch_visible = is_mobile and auto_touch
	_apply_touch_mode_labels()


func _apply_touch_mode_labels() -> void:
	touch_controls_bar.visible = _touch_visible
	controls_hint.visible = not _touch_visible
	touch_toggle_btn.text = "TOUCH: ON" if _touch_visible else "TOUCH: OFF"
	hold_title.text = "HOLD" if _touch_visible else "HOLD [C]"
	pause_btn.text = "PAUSE" if _touch_visible else "PAUSE [P]"
	if _burst_cd_remaining <= 0.01:
		burst_btn.text = "BURST READY [TAP]" if _touch_visible else "BURST READY [E]"


func _make_box(bg: Color, border: Color, border_w: int = 2, pad: int = 8) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(2)
	sb.content_margin_left = pad
	sb.content_margin_right = pad
	sb.content_margin_top = pad
	sb.content_margin_bottom = pad
	return sb


func _style_button(btn: Button, bg: Color, border: Color, text_col: Color = Color("#f4effa")) -> void:
	btn.add_theme_stylebox_override("normal", _make_box(bg, border, 2, 6))
	btn.add_theme_stylebox_override("hover", _make_box(bg.lightened(0.12), border.lightened(0.2), 2, 6))
	btn.add_theme_stylebox_override("pressed", _make_box(bg.darkened(0.16), Color("#ffd447"), 2, 6))
	btn.add_theme_stylebox_override("disabled", _make_box(Color("#151124"), Color("#2c2545"), 2, 6))
	btn.add_theme_color_override("font_color", text_col)
	btn.add_theme_color_override("font_hover_color", Color("#ffffff"))
	btn.add_theme_color_override("font_disabled_color", Color("#6a6185"))


func _style_touch_button(btn: Button, bg: Color, border: Color, text_col: Color = Color("#f4effa")) -> void:
	var bg_norm := Color(bg.r, bg.g, bg.b, 0.88)
	var bg_h := bg.lightened(0.14)
	var bg_hover := Color(bg_h.r, bg_h.g, bg_h.b, 0.94)
	var bg_p := bg.darkened(0.18)
	var bg_pressed := Color(bg_p.r, bg_p.g, bg_p.b, 0.98)
	var bg_disabled := Color(0.08, 0.06, 0.14, 0.72)
	btn.add_theme_stylebox_override("normal", _make_box(bg_norm, border, 3, 6))
	btn.add_theme_stylebox_override("hover", _make_box(bg_hover, border.lightened(0.2), 3, 6))
	btn.add_theme_stylebox_override("pressed", _make_box(bg_pressed, Color("#ffd447"), 3, 6))
	btn.add_theme_stylebox_override("disabled", _make_box(bg_disabled, Color("#3d3361"), 3, 6))
	btn.add_theme_color_override("font_color", text_col)
	btn.add_theme_color_override("font_hover_color", Color("#ffffff"))
	btn.add_theme_color_override("font_disabled_color", Color("#8a80ab"))


func _style_progress_bar(bar: ProgressBar, fill_col: Color, bg_col: Color = Color("#110d1f")) -> void:
	var bg := StyleBoxFlat.new()
	bg.bg_color = bg_col
	bg.border_color = Color("#3d3063")
	bg.set_border_width_all(1)
	var fill := StyleBoxFlat.new()
	fill.bg_color = fill_col
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill)


func _apply_hud_styles() -> void:
	for p_name in ["%TopBarPanel", "%LeftZonePanel", "%HoldPanel", "%NextPanel"]:
		var p: PanelContainer = get_node_or_null(p_name) as PanelContainer
		if p != null:
			p.add_theme_stylebox_override("panel", _make_box(Color("#171228"), Color("#4f3d7a"), 2, 6))

	for m_name in ["%DrawerModalPanel", "%DraftModalPanel", "%ShrineModalPanel", "%PauseModalPanel", "%RunEndModalPanel"]:
		var mp: PanelContainer = get_node_or_null(m_name) as PanelContainer
		if mp != null:
			mp.add_theme_stylebox_override("panel", _make_box(Color("#171128"), Color("#ffd447"), 3, 14))

	action_countdown_panel.add_theme_stylebox_override("panel", _make_box(Color("#18122b"), Color("#4f3d7a"), 2, 7))

	_style_progress_bar(hp_bar, Color("#e03c55"))
	_style_progress_bar(xp_bar, Color("#3ce6ff"))
	_style_progress_bar(burst_bar, Color("#ffd447"))
	_style_progress_bar(piece_counter_bar, Color("#e04568"))

	_style_button(open_shop_btn, Color("#3d2a1b"), Color("#ffd447"), Color("#fff0a8"))
	_style_button(open_synergies_btn, Color("#1b2a47"), Color("#3ce6ff"), Color("#c4f9ff"))
	_style_button(open_log_btn, Color("#2c1c42"), Color("#ff59c7"), Color("#ffd9f2"))
	_style_button(drawer_close_btn, Color("#3d1b2b"), Color("#ff4769"), Color("#ffd9df"))

	_style_button(touch_toggle_btn, Color("#221b3b"), Color("#4b3b75"))
	_style_button(hud_mute_btn, Color("#221b3b"), Color("#4b3b75"))
	_style_button(extract_btn, Color("#1f3a2e"), Color("#4be37b"), Color("#b8ffd0"))
	_style_button(pause_btn, Color("#2e2040"), Color("#a85cff"))
	_style_button(burst_btn, Color("#4a2648"), Color("#ffd447"), Color("#fff2b2"))
	_style_button(draft_reroll_btn, Color("#1c324a"), Color("#3ce6ff"), Color("#c4f9ff"))

	_style_button(pause_resume_btn, Color("#223a2c"), Color("#4be37b"))
	_style_button(pause_touch_btn, Color("#221b3b"), Color("#4b3b75"))
	_style_button(pause_mute_btn, Color("#221b3b"), Color("#4b3b75"))
	_style_button(pause_abandon_btn, Color("#451e2c"), Color("#ff4769"))
	_style_button(pause_menu_btn, Color("#221b3b"), Color("#4b3b75"))

	_style_button(run_end_prestige_btn, Color("#4d1c6b"), Color("#ff59c7"), Color("#ffe6fb"))
	_style_button(run_end_retry_btn, Color("#522638"), Color("#ffd447"), Color("#fff4c7"))
	_style_button(run_end_menu_btn, Color("#221b3b"), Color("#4b3b75"))

	# Ergonomic mobile touch overlay styling (3px borders + translucent contrast above battle arena)
	for d_btn in [touch_left_btn, touch_right_btn, touch_soft_btn, touch_hold_btn]:
		_style_touch_button(d_btn, Color("#241c42"), Color("#866bd1"), Color("#f8f4ff"))
	_style_touch_button(touch_hard_btn, Color("#18487a"), Color("#56ccff"), Color("#ebfcff"))
	_style_touch_button(touch_ccw_btn, Color("#2a1e52"), Color("#9977e6"), Color("#ffffff"))
	_style_touch_button(touch_cw_btn, Color("#2a1e52"), Color("#9977e6"), Color("#ffffff"))
	_style_touch_button(touch_burst_btn, Color("#782522"), Color("#ff8847"), Color("#fff5d4"))


func _bind_ui_buttons() -> void:
	open_shop_btn.pressed.connect(func() -> void: _open_drawer_modal("upgrades"))
	open_synergies_btn.pressed.connect(func() -> void: _open_drawer_modal("synergies"))
	open_log_btn.pressed.connect(func() -> void: _open_drawer_modal("log"))
	drawer_close_btn.pressed.connect(_close_drawer_modal)

	touch_toggle_btn.pressed.connect(_on_toggle_touch)
	hud_mute_btn.pressed.connect(_on_toggle_mute)
	extract_btn.pressed.connect(_on_extract_pressed)
	pause_btn.pressed.connect(_toggle_pause_modal)
	burst_btn.pressed.connect(func() -> void: combat_manager.trigger_player_burst())

	tab_upgrades_btn.pressed.connect(func() -> void: _switch_drawer_tab("upgrades"))
	tab_synergies_btn.pressed.connect(func() -> void: _switch_drawer_tab("synergies"))
	tab_log_btn.pressed.connect(func() -> void: _switch_drawer_tab("log"))

	draft_reroll_btn.pressed.connect(func() -> void: combat_manager.reroll_draft())

	pause_resume_btn.pressed.connect(_toggle_pause_modal)
	pause_touch_btn.pressed.connect(_on_toggle_touch)
	pause_mute_btn.pressed.connect(_on_toggle_mute)
	pause_abandon_btn.pressed.connect(func() -> void:
		_pause_open = false
		pause_modal_overlay.visible = false
		combat_manager.end_run(combat_manager.current_wave >= 10)
	)
	pause_menu_btn.pressed.connect(_go_to_main_menu)

	run_end_prestige_btn.pressed.connect(_on_run_end_prestige)
	run_end_retry_btn.pressed.connect(func() -> void: get_tree().reload_current_scene())
	run_end_menu_btn.pressed.connect(_go_to_main_menu)

	# Touch control bindings (instant press + continuous hold for left/right/soft)
	touch_left_btn.button_down.connect(func() -> void:
		tetris_board.action_move_left()
		_held_touch_action = "left"
		_held_touch_timer = -0.14
	)
	touch_left_btn.button_up.connect(func() -> void:
		if _held_touch_action == "left":
			_held_touch_action = ""
	)
	touch_right_btn.button_down.connect(func() -> void:
		tetris_board.action_move_right()
		_held_touch_action = "right"
		_held_touch_timer = -0.14
	)
	touch_right_btn.button_up.connect(func() -> void:
		if _held_touch_action == "right":
			_held_touch_action = ""
	)
	touch_soft_btn.button_down.connect(func() -> void:
		tetris_board.action_soft_drop()
		_held_touch_action = "soft"
		_held_touch_timer = -0.05
	)
	touch_soft_btn.button_up.connect(func() -> void:
		if _held_touch_action == "soft":
			_held_touch_action = ""
	)
	touch_hard_btn.pressed.connect(func() -> void: tetris_board.action_hard_drop())
	touch_ccw_btn.pressed.connect(func() -> void: tetris_board.action_rotate_ccw())
	touch_cw_btn.pressed.connect(func() -> void: tetris_board.action_rotate_cw())
	touch_hold_btn.pressed.connect(func() -> void: tetris_board.action_hold())
	touch_burst_btn.pressed.connect(func() -> void: combat_manager.trigger_player_burst())


func _bind_combat_signals() -> void:
	combat_manager.run_started.connect(_on_run_started)
	combat_manager.wave_started.connect(_on_wave_started)
	combat_manager.enemy_spawned.connect(func(_e: Dictionary) -> void:
		_refresh_enemies_list()
		_sync_battle_actors()
	)
	combat_manager.enemy_damaged.connect(_on_enemy_damaged)
	combat_manager.enemy_killed.connect(_on_enemy_killed)
	combat_manager.enemy_action_triggered.connect(_on_enemy_action_triggered)
	combat_manager.enemy_interrupted.connect(_on_enemy_interrupted)
	combat_manager.clutch_triggered.connect(_on_clutch_triggered)
	combat_manager.boss_phase_changed.connect(_on_boss_phase_changed)
	combat_manager.player_stats_changed.connect(_on_player_stats_changed)
	combat_manager.piece_counter_changed.connect(_on_piece_counter_changed)
	combat_manager.draft_ready.connect(_on_draft_ready)
	combat_manager.shrine_ready.connect(_on_shrine_ready)
	combat_manager.burst_ready_changed.connect(_on_burst_ready_changed)
	combat_manager.run_ended.connect(_on_run_ended)
	combat_manager.combat_log_event.connect(_on_combat_log_event)

	weapon_engine.weapon_fired.connect(_on_weapon_fired)
	weapon_engine.synergy_triggered.connect(_on_synergy_triggered)
	weapon_engine.summon_spawned.connect(func(_s: Dictionary) -> void:
		_refresh_summons_list()
		_sync_battle_actors()
	)
	weapon_engine.summon_attacked.connect(_on_summon_attacked)

	tetris_board.piece_locked.connect(func(_pd: Dictionary) -> void:
		hold_preview.queue_redraw()
		next_preview.queue_redraw()
		_refresh_multiplier_and_stats()
	)
	tetris_board.piece_held.connect(func(_h: String, _s: String) -> void:
		hold_preview.queue_redraw()
		next_preview.queue_redraw()
	)
	tetris_board.lines_cleared.connect(_on_board_lines_cleared)
	tetris_board.board_interference_applied.connect(_on_board_interference_applied)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause_game"):
		if _drawer_open:
			_close_drawer_modal()
		elif not draft_modal_overlay.visible and not shrine_modal_overlay.visible and not run_end_overlay.visible:
			_toggle_pause_modal()


func _process(delta: float) -> void:
	_anim_time += delta

	# Continuous touch hold repeat
	if not _held_touch_action.is_empty() and not tetris_board.board_paused:
		_held_touch_timer += delta
		if _held_touch_timer >= 0.045:
			_held_touch_timer = 0.0
			match _held_touch_action:
				"left":
					tetris_board.action_move_left()
				"right":
					tetris_board.action_move_right()
				"soft":
					tetris_board.action_soft_drop()

	# Screen shake decay (shakes board + arena stage layers together)
	if _shake_intensity > 0.0:
		_shake_intensity = maxf(0.0, _shake_intensity - delta * 28.0)
		if bool(SaveManager.settings.get("screen_shake", true)):
			var shake_off := Vector2(
				_rng.randf_range(-_shake_intensity, _shake_intensity),
				_rng.randf_range(-_shake_intensity, _shake_intensity)
			)
			board_shake_holder.position = shake_off
			battle_actors_layer.position = shake_off * 0.6
			vfx_layer.position = shake_off * 0.6
		else:
			board_shake_holder.position = Vector2.ZERO
			battle_actors_layer.position = Vector2.ZERO
			vfx_layer.position = Vector2.ZERO
	else:
		board_shake_holder.position = Vector2.ZERO
		battle_actors_layer.position = Vector2.ZERO
		vfx_layer.position = Vector2.ZERO

	# Animate Battle Arena sprites on left & right of the well
	_step_battle_actor_animations(delta)

	# Ignis uses the first four cells of the uploaded atlas for a grounded idle loop.
	if combat_manager.character_id == "ignis":
		_hero_idle_anim_accum += delta
		if _hero_idle_anim_accum >= 0.18:
			_hero_idle_anim_accum = 0.0
			_hero_idle_frame = (_hero_idle_frame + 1) % 4
	else:
		_hero_idle_anim_accum = 0.0
		_hero_idle_frame = 0

	# Torch flicker pixel animation (~10 FPS)
	_torch_anim_accum += delta
	if _torch_anim_accum >= 0.10:
		_torch_anim_accum = 0.0
		battle_backdrop.queue_redraw()

	# Tick VFX particles/projectiles/beams
	if not _vfx_items.is_empty():
		for i in range(_vfx_items.size() - 1, -1, -1):
			_vfx_items[i]["age"] = float(_vfx_items[i]["age"]) + delta
			if float(_vfx_items[i]["age"]) >= float(_vfx_items[i]["duration"]):
				_vfx_items.remove_at(i)
		vfx_layer.queue_redraw()

	# Periodic lightweight HUD refresh (summon timers, enemy DoTs, shop badge)
	_ui_refresh_accum += delta
	if _ui_refresh_accum >= 0.25:
		_ui_refresh_accum = 0.0
		_refresh_top_bar()
		_refresh_enemies_list()
		_refresh_summons_list()
		_refresh_board_status_banner()
		_sync_battle_actors()
		if _drawer_open and _active_drawer_tab == "upgrades":
			_refresh_upgrades_tab()


# --- Full-Width Battle Arena Layout & Animated Sprites ---

func _init_hero_actor() -> void:
	_hero_actor_root = Control.new()
	_hero_actor_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hero_actor_root.size = Vector2(78, 86)

	var bar_bg := ColorRect.new()
	bar_bg.color = Color(0.07, 0.05, 0.12, 0.92)
	bar_bg.position = Vector2(15.0, 0.0)
	bar_bg.size = Vector2(48.0, 5.0)
	bar_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hero_actor_root.add_child(bar_bg)

	_hero_hp_fill = ColorRect.new()
	_hero_hp_fill.color = Color("#e03c55")
	_hero_hp_fill.position = Vector2(1.0, 1.0)
	_hero_hp_fill.size = Vector2(46.0, 3.0)
	_hero_hp_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar_bg.add_child(_hero_hp_fill)

	_hero_sprite = TextureRect.new()
	_hero_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_hero_sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_hero_sprite.position = Vector2(3.0, 10.0)
	_hero_sprite.size = Vector2(72, 72)
	_hero_sprite.pivot_offset = _hero_sprite.size * 0.5
	_hero_sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hero_actor_root.add_child(_hero_sprite)

	battle_actors_layer.add_child(_hero_actor_root)


func _update_arena_layout() -> void:
	if not is_instance_valid(battle_arena_stage):
		return
	var stage_sz: Vector2 = battle_arena_stage.size
	if stage_sz.x < 120.0 or stage_sz.y < 140.0:
		return

	var avail_w: float = maxf(180.0, stage_sz.x - 160.0)
	var avail_h: float = maxf(260.0, stage_sz.y - 8.0)
	var target_cs: int = clampi(
		int(floor(minf(avail_w / float(TetrisBoard.COLS), avail_h / float(TetrisBoard.VISIBLE_ROWS)))),
		18,
		28
	)
	if tetris_board.cell_size != target_cs:
		tetris_board.cell_size = target_cs
		tetris_board.queue_redraw()

	var board_px: Vector2 = tetris_board.get_board_pixel_size()
	board_frame.size = board_px
	var centered_pos := ((stage_sz - board_px) * 0.5).floor()
	board_frame.position = centered_pos
	_well_rect = Rect2(centered_pos, board_px)

	# Anchor Hold & Next column snugly beside upper-left of the Tetris well
	var hn_w: float = hold_next_container.size.x if hold_next_container.size.x > 10.0 else 78.0
	hold_next_container.position = Vector2(maxf(6.0, _well_rect.position.x - hn_w - 8.0), maxf(2.0, _well_rect.position.y))

	_reposition_battle_actors()
	battle_backdrop.queue_redraw()


func _get_floor_y() -> float:
	var stage_h: float = battle_arena_stage.size.y
	if stage_h < 100.0:
		return _well_rect.position.y + _well_rect.size.y * 0.78
	if _touch_visible:
		return minf(stage_h * 0.55, maxf(180.0, stage_h - 242.0))
	return stage_h * 0.77


func _get_hero_anchor() -> Vector2:
	var floor_y: float = _get_floor_y()
	var left_room: float = maxf(80.0, _well_rect.position.x - 96.0)
	var hx: float = clampf(left_room * 0.58, 60.0, maxf(68.0, _well_rect.position.x - 122.0))
	return Vector2(hx, floor_y - 22.0)


func _get_summon_anchor(index: int, total: int) -> Vector2:
	var hero_pos: Vector2 = _get_hero_anchor()
	var angle_step: float = 0.0 if total <= 1 else (float(index) / float(total - 1))
	var sx: float = maxf(28.0, hero_pos.x - 54.0 - float(index % 2) * 20.0 + angle_step * 28.0)
	var sy: float = hero_pos.y - 44.0 + float(index % 3) * 18.0
	return Vector2(sx, sy)


func _get_enemy_slot_anchor(index: int, total: int, tier: int) -> Vector2:
	var stage_w: float = maxf(_well_rect.end.x + 180.0, battle_arena_stage.size.x)
	var right_start: float = _well_rect.end.x + 56.0
	var right_end: float = maxf(right_start + 40.0, stage_w - 54.0)
	var floor_y: float = _get_floor_y()

	if total <= 1:
		var single_x: float = lerpf(right_start, right_end, 0.45)
		var y_off: float = -34.0 if tier >= GameData.EnemyTier.MINI_BOSS else -22.0
		return Vector2(single_x, floor_y + y_off)

	var frac: float = float(index) / float(max(1, total - 1))
	var ex: float = lerpf(right_start + 12.0, right_end - 8.0, frac)
	var row_shift: float = -46.0 if (index % 2 == 1) else -14.0
	if tier >= GameData.EnemyTier.MINI_BOSS:
		row_shift -= 12.0
	return Vector2(ex, floor_y + row_shift)


func _get_enemy_anchor_by_uid(uid: int) -> Vector2:
	if _enemy_actors.has(uid):
		var info: Dictionary = _enemy_actors[uid]
		return Vector2(info["base_pos"]) + Vector2(info["lunge_offset"])
	var stage_w: float = maxf(_well_rect.end.x + 180.0, battle_arena_stage.size.x)
	return Vector2((_well_rect.end.x + stage_w) * 0.5, _get_floor_y() - 24.0)


func _get_summon_texture(summon_id: String) -> Texture2D:
	match summon_id:
		"frost_wisp":
			return AssetRegistry.get_element_texture("ice")
		"spark_turret":
			return AssetRegistry.get_weapon_texture("Z")
		_:
			return AssetRegistry.get_element_texture("nature")


func _sync_battle_actors() -> void:
	if _hero_sprite != null:
		var cid: String = combat_manager.character_id
		_hero_sprite.texture = AssetRegistry.get_character_animation_frame(cid, "idle", _hero_idle_frame)
	if _hero_hp_fill != null:
		var ratio: float = clampf(combat_manager.player_hp / maxf(1.0, combat_manager.player_max_hp), 0.0, 1.0)
		_hero_hp_fill.size.x = 46.0 * ratio

	# Sync active enemies on right side of dungeon arena
	var live_enemy_uids: Dictionary = {}
	var total_e: int = combat_manager.active_enemies.size()
	for i in range(total_e):
		var enemy: Dictionary = combat_manager.active_enemies[i]
		var uid: int = int(enemy["uid"])
		var tier: int = int(enemy["tier"])
		live_enemy_uids[uid] = true

		var sprite_sz: float = 64.0
		if tier == GameData.EnemyTier.ELITE:
			sprite_sz = 74.0
		elif tier == GameData.EnemyTier.MINI_BOSS:
			sprite_sz = 90.0
		elif tier == GameData.EnemyTier.BOSS:
			sprite_sz = 108.0

		if not _enemy_actors.has(uid):
			var root := Control.new()
			root.mouse_filter = Control.MOUSE_FILTER_IGNORE
			root.size = Vector2(sprite_sz, sprite_sz + 12.0)

			var bar_w: float = maxf(44.0, sprite_sz * 0.72)
			var bar_x: float = (sprite_sz - bar_w) * 0.5
			var hp_bg := ColorRect.new()
			hp_bg.color = Color(0.07, 0.05, 0.12, 0.92)
			hp_bg.position = Vector2(bar_x, 0.0)
			hp_bg.size = Vector2(bar_w, 5.0)
			hp_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
			root.add_child(hp_bg)

			var hp_fill := ColorRect.new()
			hp_fill.color = Color("#ff4769") if tier >= GameData.EnemyTier.BOSS else (Color("#ffb35c") if tier >= GameData.EnemyTier.MINI_BOSS else Color("#e0485c"))
			hp_fill.position = Vector2(1.0, 1.0)
			hp_fill.size = Vector2(bar_w - 2.0, 3.0)
			hp_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
			hp_bg.add_child(hp_fill)

			var tex := TextureRect.new()
			tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tex.size = Vector2(sprite_sz, sprite_sz)
			tex.pivot_offset = tex.size * 0.5
			tex.position = Vector2(0.0, 8.0)
			tex.texture = AssetRegistry.get_enemy_texture(str(enemy["id"]))
			tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
			root.add_child(tex)

			battle_actors_layer.add_child(root)
			_enemy_actors[uid] = {
				"root": root,
				"sprite": tex,
				"hp_fill": hp_fill,
				"bar_w": bar_w - 2.0,
				"base_pos": _get_enemy_slot_anchor(i, total_e, tier),
				"size": sprite_sz,
				"lunge_offset": Vector2.ZERO,
				"hit_timer": 0.0,
				"flash_col": Color.WHITE,
				"phase": float(uid) * 1.37,
				"tier": tier
			}
		else:
			var info: Dictionary = _enemy_actors[uid]
			info["base_pos"] = _get_enemy_slot_anchor(i, total_e, tier)
			var hp_bn: BigNumber = enemy["hp"]
			var max_hp_bn: BigNumber = enemy["max_hp"]
			var ratio_e: float = clampf(hp_bn.div(max_hp_bn).to_float(), 0.0, 1.0)
			var fill: ColorRect = info["hp_fill"]
			fill.size.x = maxf(0.0, float(info["bar_w"]) * ratio_e)

			var tex_node: TextureRect = info["sprite"]
			if float(info["hit_timer"]) <= 0.0:
				if float(enemy.get("stun_timer", 0.0)) > 0.0:
					tex_node.modulate = Color("#c89cff")
				elif float(enemy.get("chill_timer", 0.0)) > 0.0:
					tex_node.modulate = Color("#82ecff")
				elif float(enemy.get("burn_dps", 0.0)) > 0.0:
					tex_node.modulate = Color("#ffad78")
				elif float(enemy.get("poison_dps", 0.0)) > 0.0:
					tex_node.modulate = Color("#9effa8")
				else:
					tex_node.modulate = Color.WHITE

	for old_uid in _enemy_actors.keys().duplicate():
		if not live_enemy_uids.has(old_uid):
			var old_info: Dictionary = _enemy_actors[old_uid]
			var r_node: Control = old_info["root"]
			if is_instance_valid(r_node):
				r_node.queue_free()
			_enemy_actors.erase(old_uid)

	# Sync active summons on left side beside hero
	var live_summon_uids: Dictionary = {}
	var total_s: int = weapon_engine.active_summons.size()
	for idx in range(total_s):
		var s: Dictionary = weapon_engine.active_summons[idx]
		var suid: int = int(s["uid"])
		live_summon_uids[suid] = true
		if not _summon_actors.has(suid):
			var s_root := Control.new()
			s_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
			s_root.size = Vector2(36, 36)

			var s_tex := TextureRect.new()
			s_tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			s_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			s_tex.size = Vector2(34, 34)
			s_tex.pivot_offset = s_tex.size * 0.5
			s_tex.texture = _get_summon_texture(str(s["id"]))
			s_tex.modulate = s.get("color", Color("#6cff9c"))
			s_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
			s_root.add_child(s_tex)

			battle_actors_layer.add_child(s_root)
			_summon_actors[suid] = {
				"root": s_root,
				"sprite": s_tex,
				"base_pos": _get_summon_anchor(idx, total_s),
				"pulse_timer": 0.0,
				"phase": float(suid) * 1.9
			}
		else:
			_summon_actors[suid]["base_pos"] = _get_summon_anchor(idx, total_s)

	for old_suid in _summon_actors.keys().duplicate():
		if not live_summon_uids.has(old_suid):
			var s_info: Dictionary = _summon_actors[old_suid]
			var sr: Control = s_info["root"]
			if is_instance_valid(sr):
				sr.queue_free()
			_summon_actors.erase(old_suid)


func _reposition_battle_actors() -> void:
	var total_e: int = combat_manager.active_enemies.size()
	for i in range(total_e):
		var e: Dictionary = combat_manager.active_enemies[i]
		var uid: int = int(e["uid"])
		if _enemy_actors.has(uid):
			_enemy_actors[uid]["base_pos"] = _get_enemy_slot_anchor(i, total_e, int(e["tier"]))

	var total_s: int = weapon_engine.active_summons.size()
	for idx in range(total_s):
		var s: Dictionary = weapon_engine.active_summons[idx]
		var suid: int = int(s["uid"])
		if _summon_actors.has(suid):
			_summon_actors[suid]["base_pos"] = _get_summon_anchor(idx, total_s)


func _step_battle_actor_animations(delta: float) -> void:
	if is_instance_valid(_hero_actor_root):
		var hero_base: Vector2 = _get_hero_anchor()
		var bob_y: float = sin(_anim_time * 3.2) * 3.0
		_hero_lunge_offset = _hero_lunge_offset.lerp(Vector2.ZERO, minf(1.0, delta * 12.0))
		_hero_actor_root.position = (hero_base + _hero_lunge_offset + Vector2(-39.0, -48.0 + bob_y)).round()
		var hero_hit: float = clampf(_hero_hit_timer / 0.30, 0.0, 1.0)
		var hero_breath: float = sin(_anim_time * 3.6) * 0.022
		_hero_sprite.scale = Vector2(1.0 + hero_breath + hero_hit * 0.07, 1.0 + hero_breath - hero_hit * 0.13)
		if _hero_hit_timer > 0.0:
			_hero_hit_timer = maxf(0.0, _hero_hit_timer - delta)
			_hero_sprite.modulate = Color("#ff6b84") if int(floor(_hero_hit_timer * 20.0)) % 2 == 0 else Color.WHITE
		else:
			_hero_sprite.modulate = Color.WHITE

	for suid in _summon_actors.keys():
		var info: Dictionary = _summon_actors[suid]
		var s_root: Control = info["root"]
		if not is_instance_valid(s_root):
			continue
		var phase: float = float(info["phase"])
		var hover := Vector2(cos(_anim_time * 2.4 + phase) * 3.0, sin(_anim_time * 4.2 + phase) * 4.5)
		var pulse_t: float = maxf(0.0, float(info["pulse_timer"]) - delta)
		info["pulse_timer"] = pulse_t
		var scale_f: float = 1.0 + pulse_t * 1.3
		s_root.scale = Vector2(scale_f, scale_f)
		s_root.position = (Vector2(info["base_pos"]) + hover - Vector2(18.0, 18.0)).round()

	for uid in _enemy_actors.keys():
		var info: Dictionary = _enemy_actors[uid]
		var e_root: Control = info["root"]
		var e_tex: TextureRect = info["sprite"]
		if not is_instance_valid(e_root):
			continue
		var phase: float = float(info["phase"])
		var sz: float = float(info["size"])
		var bob_y: float = sin(_anim_time * 2.8 + phase) * 3.5
		var lunge: Vector2 = Vector2(info["lunge_offset"]).lerp(Vector2.ZERO, minf(1.0, delta * 11.0))
		info["lunge_offset"] = lunge
		var ht: float = float(info["hit_timer"])
		if ht > 0.0:
			ht = maxf(0.0, ht - delta)
			info["hit_timer"] = ht
			e_tex.modulate = Color.WHITE if int(floor(ht * 24.0)) % 2 == 0 else info["flash_col"]
		var hit_weight: float = clampf(ht / 0.22, 0.0, 1.0)
		var idle_breath: float = sin(_anim_time * 2.6 + phase) * 0.018
		var boss_weight: float = 1.25 if int(info.get("tier", 0)) >= GameData.EnemyTier.BOSS else 1.0
		e_tex.scale = Vector2(
			1.0 + idle_breath + hit_weight * 0.09 * boss_weight,
			1.0 + idle_breath - hit_weight * 0.14 * boss_weight
		)
		e_root.position = (Vector2(info["base_pos"]) + lunge + Vector2(-sz * 0.5, -sz * 0.5 - 8.0 + bob_y)).round()


func _on_draw_battle_backdrop() -> void:
	var sz: Vector2 = battle_backdrop.size
	if sz.x <= 8.0 or sz.y <= 8.0:
		return

	var floor_y: float = _get_floor_y()

	# 1. Back Dungeon Wall Base
	battle_backdrop.draw_rect(Rect2(0.0, 0.0, sz.x, floor_y), Color("#100d1f"), true)

	# 2. Staggered Pixel Stone Brick Masonry
	var brick_w: float = 36.0
	var brick_h: float = 18.0
	var row_idx: int = 0
	var y_cur: float = 0.0
	while y_cur < floor_y:
		var x_off: float = -brick_w * 0.5 if (row_idx % 2 == 1) else 0.0
		var x_cur: float = x_off
		var col_idx: int = 0
		while x_cur < sz.x:
			var shade: int = (row_idx * 7 + col_idx * 13) % 5
			var b_col: Color = Color("#161229") if shade == 0 else (Color("#1c1733") if shade <= 2 else Color("#141024"))
			var rect := Rect2(x_cur + 1.0, y_cur + 1.0, brick_w - 2.0, brick_h - 2.0)
			battle_backdrop.draw_rect(rect, b_col, true)
			battle_backdrop.draw_line(
				Vector2(rect.position.x, rect.position.y),
				Vector2(rect.end.x, rect.position.y),
				Color("#251f42"),
				1.0
			)
			x_cur += brick_w
			col_idx += 1
		y_cur += brick_h
		row_idx += 1

	# 3. Recessed Arched Dungeon Doorways (left & right flank background depth)
	var left_arch_x: float = clampf(_well_rect.position.x * 0.36, 48.0, maxf(54.0, _well_rect.position.x - 140.0))
	var right_arch_x: float = clampf(lerpf(_well_rect.end.x, sz.x, 0.58), _well_rect.end.x + 70.0, sz.x - 60.0)
	for ax in [left_arch_x, right_arch_x]:
		var aw: float = 64.0
		var ah: float = 128.0
		var ay: float = floor_y - ah
		battle_backdrop.draw_rect(Rect2(ax - aw * 0.5, ay, aw, ah), Color("#0a0714"), true)
		battle_backdrop.draw_rect(Rect2(ax - aw * 0.5 - 4.0, ay - 4.0, aw + 8.0, ah + 4.0), Color("#2b234a"), false, 3.0)

	# 4. Subtle Pixel Moss Accents Along Upper Wall
	var moss_spots: Array[Vector2] = [
		Vector2(sz.x * 0.14, 18.0),
		Vector2(sz.x * 0.28, 34.0),
		Vector2(sz.x * 0.72, 22.0),
		Vector2(sz.x * 0.87, 36.0)
	]
	for mp in moss_spots:
		battle_backdrop.draw_rect(Rect2(mp.x, mp.y, 12.0, 5.0), Color("#234f3b"), true)
		battle_backdrop.draw_rect(Rect2(mp.x + 4.0, mp.y + 5.0, 6.0, 6.0), Color("#2e6b4c"), true)

	# 5. Flickering Pixel Wall Torches with Warm Ambient Glow Halos
	var flicker: float = sin(_anim_time * 11.0) * 1.8 + cos(_anim_time * 17.0) * 1.1
	var torch_y: float = floor_y - 104.0
	var torch_xs: Array[float] = [
		maxf(28.0, _well_rect.position.x - 105.0),
		minf(sz.x - 28.0, _well_rect.end.x + 44.0),
		minf(sz.x - 24.0, sz.x - 44.0)
	]
	for tx in torch_xs:
		var glow_r: float = 46.0 + flicker * 2.5
		battle_backdrop.draw_circle(Vector2(tx, torch_y - 4.0), glow_r, Color(1.0, 0.50, 0.14, 0.08))
		battle_backdrop.draw_circle(Vector2(tx, torch_y - 4.0), glow_r * 0.52, Color(1.0, 0.65, 0.22, 0.14))
		# Sconce & handle
		battle_backdrop.draw_rect(Rect2(tx - 3.0, torch_y, 6.0, 16.0), Color("#4a3428"), true)
		battle_backdrop.draw_rect(Rect2(tx - 5.0, torch_y - 2.0, 10.0, 4.0), Color("#635978"), true)
		# Pixel flame
		battle_backdrop.draw_rect(Rect2(tx - 5.0, torch_y - 12.0, 10.0, 10.0), Color("#ff6e24"), true)
		battle_backdrop.draw_rect(Rect2(tx - 3.0, torch_y - 16.0 - flicker * 0.5, 6.0, 9.0), Color("#ffd447"), true)
		battle_backdrop.draw_rect(Rect2(tx - 1.5, torch_y - 12.0, 3.0, 5.0), Color("#fff8d6"), true)

	# 6. Cobblestone Dungeon Floor Across Full Arena Width
	battle_backdrop.draw_rect(Rect2(0.0, floor_y, sz.x, sz.y - floor_y), Color("#141024"), true)
	var tile_w: float = 44.0
	var tile_h: float = 20.0
	var fy: float = floor_y + 2.0
	var f_row: int = 0
	while fy < sz.y:
		var fx: float = -tile_w * 0.4 if (f_row % 2 == 1) else 0.0
		var f_col: int = 0
		while fx < sz.x:
			var t_shade: int = (f_row * 5 + f_col * 11) % 4
			var f_col_c: Color = Color("#241e3c") if t_shade == 0 else (Color("#1d1833") if t_shade <= 2 else Color("#18142b"))
			var tile_r := Rect2(fx + 1.0, fy + 1.0, tile_w - 2.0, tile_h - 2.0)
			battle_backdrop.draw_rect(tile_r, f_col_c, true)
			battle_backdrop.draw_line(
				Vector2(tile_r.position.x, tile_r.position.y),
				Vector2(tile_r.end.x, tile_r.position.y),
				Color("#332b54"),
				1.0
			)
			fx += tile_w
			f_col += 1
		fy += tile_h
		f_row += 1

	# Crisp floor trim line
	battle_backdrop.draw_line(Vector2(0.0, floor_y), Vector2(sz.x, floor_y), Color("#463973"), 2.0)

	# Faint arcane rune circle centered under the well clash zone
	var clash_center := Vector2(_well_rect.get_center().x, floor_y + 26.0)
	battle_backdrop.draw_arc(clash_center, 72.0, 0.0, TAU, 24, Color(0.28, 0.72, 0.96, 0.14), 2.0)

	# 7. Ground Shadows Under Hero, Summons & Enemies
	var hero_pos: Vector2 = _get_hero_anchor()
	battle_backdrop.draw_rect(Rect2(hero_pos.x - 24.0, hero_pos.y + 26.0, 48.0, 8.0), Color(0.0, 0.0, 0.0, 0.55), true)
	for uid in _enemy_actors.keys():
		var e_info: Dictionary = _enemy_actors[uid]
		var ep: Vector2 = Vector2(e_info["base_pos"])
		var esz: float = float(e_info["size"])
		battle_backdrop.draw_rect(Rect2(ep.x - esz * 0.34, ep.y + esz * 0.34, esz * 0.68, 8.0), Color(0.0, 0.0, 0.0, 0.55), true)


# --- HUD Refresh Methods ---

func _refresh_all_hud() -> void:
	_refresh_top_bar()
	_refresh_hero_card()
	_refresh_multiplier_and_stats()
	_refresh_weapons_list()
	_refresh_relics_row()
	_refresh_summons_list()
	_refresh_enemies_list()
	_refresh_drawer_content()
	_refresh_board_status_banner()
	_sync_battle_actors()
	hold_preview.queue_redraw()
	next_preview.queue_redraw()


func _refresh_top_bar() -> void:
	var asc: int = combat_manager.ascension_level
	top_wave_label.text = "WAVE %d  •  %s" % [
		combat_manager.current_wave,
		"ASCENSION %d" % asc if asc > 0 else "DEPTH 0"
	]
	top_gold_label.text = "Gold: %s" % combat_manager.run_gold.format()
	top_rp_label.text = "RP: %s" % combat_manager.run_research.format()
	drawer_gold_label.text = "Gold: %s" % combat_manager.run_gold.format()

	var affordable_count: int = 0
	for u in combat_manager.get_in_run_upgrade_defs():
		if combat_manager.run_gold.gte(u["cost"]):
			affordable_count += 1
	open_shop_btn.text = "SHOP (%d)" % affordable_count if affordable_count > 0 else "SHOP"

	hud_mute_btn.text = "SFX: OFF" if SfxSynth.is_muted() else "SFX: ON"
	pause_mute_btn.text = "SFX: OFF" if SfxSynth.is_muted() else "SFX: ON"
	extract_btn.disabled = combat_manager.current_wave < 10
	extract_btn.text = "CLAIM VICTORY" if combat_manager.current_wave >= 10 else "VICTORY W10"


func _refresh_hero_card() -> void:
	var cid: String = combat_manager.character_id
	var c_def: Dictionary = GameData.get_character_data(cid)
	hero_portrait.texture = AssetRegistry.get_character_texture(cid)
	hero_name_lvl_label.text = "%s (Lv.%d)" % [str(c_def["name"]), combat_manager.player_level]
	hero_name_lvl_label.add_theme_color_override("font_color", c_def.get("accent_color", Color("#ffd447")))


func _on_player_stats_changed(hp: float, max_hp: float, shield: float, xp: float, xp_needed: float, level: int) -> void:
	hp_bar.max_value = maxf(1.0, max_hp)
	hp_bar.value = hp
	hp_label.text = "HP: %d / %d" % [int(ceil(hp)), int(ceil(max_hp))]
	shield_label.text = "Shield: %d" % int(round(shield))
	xp_bar.max_value = maxf(1.0, xp_needed)
	xp_bar.value = xp
	xp_label.text = "XP %d/%d (Lv.%d)" % [int(xp), int(xp_needed), level]
	if _hero_hp_fill != null:
		_hero_hp_fill.size.x = 46.0 * clampf(hp / maxf(1.0, max_hp), 0.0, 1.0)
	_refresh_hero_card()


func _refresh_multiplier_and_stats() -> void:
	var bd: Dictionary = combat_manager.get_current_multiplier_breakdown()
	score_label.text = "Score: %s" % combat_manager.run_score.format()
	multiplier_label.text = "Base %.0f  x  %s Mult" % [float(bd["base_power"]), bd["total_mult"].format()]
	combo_tspin_label.text = "Combo: %d | T-Spins: %d | Syn: %d" % [
		int(bd["combo"]),
		int(bd["t_spins"]),
		int(bd["synergies"])
	]


func _on_burst_ready_changed(cd_remaining: float, max_cd: float) -> void:
	_burst_cd_remaining = cd_remaining
	burst_bar.max_value = maxf(0.1, max_cd)
	burst_bar.value = max_cd - cd_remaining
	var ready: bool = cd_remaining <= 0.01
	burst_btn.disabled = not ready
	if ready:
		burst_btn.text = "BURST READY [TAP]" if _touch_visible else "BURST READY [E]"
	else:
		burst_btn.text = "BURST: %.1fs" % cd_remaining
	touch_burst_btn.disabled = not ready
	touch_burst_btn.text = "BURST" if ready else "%.0fs" % ceil(cd_remaining)


func _refresh_weapons_list() -> void:
	for child in weapons_list.get_children():
		child.queue_free()

	for pid in weapon_engine.equipped_weapons.keys():
		var st: Dictionary = weapon_engine.get_weapon_runtime_stats(pid)
		var is_evo: bool = bool(st.get("is_evolved", false))
		var elem: int = int(st.get("element", GameData.Element.NONE))
		var elem_col: Color = GameData.ELEMENTS[elem]["color"] if GameData.ELEMENTS.has(elem) else Color("#b8aed4")

		var row := PanelContainer.new()
		row.add_theme_stylebox_override("panel", _make_box(Color("#140f22"), Color("#ffd447") if is_evo else Color("#362b57"), 2 if is_evo else 1, 4))

		var hbox := HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 6)
		row.add_child(hbox)

		var icon := TextureRect.new()
		icon.custom_minimum_size = Vector2(20, 20)
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.texture = AssetRegistry.get_weapon_texture(pid)
		hbox.add_child(icon)

		var lbl := Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.text = "[%s] %s Lv.%d" % [pid, str(st["name"]), int(st["level"])]
		lbl.clip_text = true
		lbl.add_theme_color_override("font_color", Color("#ffe159") if is_evo else elem_col)
		lbl.add_theme_font_size_override("font_size", 11)
		hbox.add_child(lbl)

		if is_evo:
			var evo_badge := Label.new()
			evo_badge.text = "EVO"
			evo_badge.add_theme_color_override("font_color", Color("#ff59c7"))
			evo_badge.add_theme_font_size_override("font_size", 10)
			hbox.add_child(evo_badge)

		row.tooltip_text = "%s\nPower: %.0f\n%s" % [
			str(st["name"]),
			float(st["power"]),
			str(st["evolution_desc"] if is_evo else st["trigger_rule"])
		]
		weapons_list.add_child(row)


func _refresh_relics_row() -> void:
	for child in relics_flow.get_children():
		child.queue_free()

	relics_header_label.text = "RELICS & JOKERS (%d)" % combat_manager.relics.size()
	if combat_manager.relics.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.text = "Clear a wave to draft!"
		empty_lbl.add_theme_color_override("font_color", Color("#7c7399"))
		empty_lbl.add_theme_font_size_override("font_size", 11)
		relics_flow.add_child(empty_lbl)
		return

	for rid in combat_manager.relics:
		var r_def: Dictionary = GameData.RELICS.get(rid, {})
		var frame := PanelContainer.new()
		frame.add_theme_stylebox_override("panel", _make_box(Color("#1d1633"), Color("#ffd447"), 1, 2))
		frame.tooltip_text = "%s [%s]\n%s\n%s" % [
			str(r_def.get("name", rid)),
			str(r_def.get("rarity", "Common")),
			str(r_def.get("stat", "")),
			str(r_def.get("desc", ""))
		]
		var icon := TextureRect.new()
		icon.custom_minimum_size = Vector2(24, 24)
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.texture = AssetRegistry.get_relic_texture(rid)
		frame.add_child(icon)
		relics_flow.add_child(frame)


func _refresh_summons_list() -> void:
	for child in summons_list.get_children():
		child.queue_free()

	if weapon_engine.active_summons.is_empty():
		var none_lbl := Label.new()
		none_lbl.text = "None active (T-Spin spawns)."
		none_lbl.add_theme_color_override("font_color", Color("#7c7399"))
		none_lbl.add_theme_font_size_override("font_size", 10)
		summons_list.add_child(none_lbl)
		return

	for s in weapon_engine.active_summons:
		var lbl := Label.new()
		lbl.text = "• %s (%.0f DMG | %.1fs)" % [str(s["name"]), float(s["power"]), float(s["remaining_time"])]
		lbl.add_theme_color_override("font_color", s.get("color", Color("#6cff9c")))
		lbl.add_theme_font_size_override("font_size", 10)
		summons_list.add_child(lbl)


func _refresh_board_status_banner() -> void:
	var counts: Dictionary = tetris_board.count_active_curses_and_burns()
	var parts: Array[String] = []
	if tetris_board.freeze_debuff_timer > 0.0:
		parts.append("FROST-LOCK %.1fs" % tetris_board.freeze_debuff_timer)
	if tetris_board.enemy_gravity_timer > 0.0:
		parts.append("GRAVITY x%.1f (%.1fs)" % [tetris_board.enemy_gravity_mult, tetris_board.enemy_gravity_timer])
	if int(counts["curses"]) > 0:
		parts.append("Cursed: %d" % int(counts["curses"]))
	if int(counts["burns"]) > 0:
		parts.append("Burned: %d" % int(counts["burns"]))
	if parts.is_empty():
		board_status_banner.text = "TETRIS & T-SPINS INTERRUPT ENEMIES!"
		board_status_banner.add_theme_color_override("font_color", Color("#9ee8ff"))
	else:
		board_status_banner.text = "ACTIVE BOARD DEBUFFS: " + " | ".join(parts)
		board_status_banner.add_theme_color_override("font_color", Color("#ff8c9e"))


func _on_piece_counter_changed(sent: int, threshold: int, tier: int) -> void:
	var tier_name: String = "MONSTER"
	match tier:
		GameData.EnemyTier.ELITE:
			tier_name = "ELITE"
		GameData.EnemyTier.MINI_BOSS:
			tier_name = "MINI-BOSS"
		GameData.EnemyTier.BOSS:
			tier_name = "BOSS"

	var delay_str: String = ""
	if combat_manager.cycle_interrupt_delay > 0:
		delay_str = " (+%d Delay)" % combat_manager.cycle_interrupt_delay
	piece_counter_label.text = "%s ACTION: %d / %d Pieces%s" % [tier_name, sent, threshold, delay_str]
	piece_counter_bar.max_value = maxf(1.0, float(threshold))
	piece_counter_bar.value = float(sent)

	var lead_intent: String = "Strikes after %d pieces" % threshold
	if not combat_manager.active_enemies.is_empty():
		var lead_e: Dictionary = combat_manager.active_enemies[0]
		lead_intent = "%s (%s)" % [str(lead_e.get("interference_desc", "")), str(lead_e.get("name", ""))]

	var final_piece_next: bool = (sent >= threshold - 1) and not combat_manager.active_enemies.is_empty()
	if final_piece_next:
		action_countdown_panel.add_theme_stylebox_override("panel", _make_box(Color("#241736"), Color("#ffd447"), 2, 7))
		action_warning_label.text = "FINAL PIECE — CLEAR LINE FOR CLUTCH!"
		action_warning_label.add_theme_color_override("font_color", Color("#ffe159"))
	else:
		action_countdown_panel.add_theme_stylebox_override("panel", _make_box(Color("#18122b"), Color("#4f3d7a"), 2, 7))
		action_warning_label.text = "INTENT: %s" % lead_intent
		action_warning_label.add_theme_color_override("font_color", Color("#ffa8b8"))


func _refresh_enemies_list() -> void:
	for child in enemies_list.get_children():
		child.queue_free()

	boss_phase_label.visible = false
	if combat_manager.active_enemies.is_empty():
		var calm_lbl := Label.new()
		calm_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		calm_lbl.text = "Wave Cleared — Preparing next encounter..."
		calm_lbl.add_theme_color_override("font_color", Color("#9ee8ff"))
		calm_lbl.add_theme_font_size_override("font_size", 11)
		enemies_list.add_child(calm_lbl)
		return

	var total_enemies: int = combat_manager.active_enemies.size()
	for idx in range(total_enemies):
		var enemy: Dictionary = combat_manager.active_enemies[idx]
		var tier: int = int(enemy["tier"])
		if tier >= GameData.EnemyTier.MINI_BOSS and not str(enemy.get("current_phase_name", "")).is_empty():
			boss_phase_label.visible = true
			boss_phase_label.text = str(enemy["current_phase_name"])

		var border_col: Color = Color("#433569")
		var tier_tag: String = ""
		var tier_col: Color = Color("#b8aed4")
		if tier == GameData.EnemyTier.ELITE:
			border_col = Color("#a85cff")
			tier_tag = "ELITE"
			tier_col = Color("#d99cff")
		elif tier == GameData.EnemyTier.MINI_BOSS:
			border_col = Color("#ff8329")
			tier_tag = "MINI-BOSS"
			tier_col = Color("#ffb35c")
		elif tier == GameData.EnemyTier.BOSS:
			border_col = Color("#ff4f70")
			tier_tag = "BOSS"
			tier_col = Color("#ff7d96")

		var is_lead: bool = (idx == 0)
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.size_flags_stretch_ratio = 1.35 if (is_lead and total_enemies > 1) else 1.0
		card.add_theme_stylebox_override("panel", _make_box(Color("#130e21"), border_col, 1, 4))

		var hbox := HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 6)
		card.add_child(hbox)

		var portrait := TextureRect.new()
		portrait.custom_minimum_size = Vector2(28, 28)
		portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		portrait.texture = AssetRegistry.get_enemy_texture(str(enemy["id"]))
		hbox.add_child(portrait)

		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_theme_constant_override("separation", 2)
		hbox.add_child(v)

		var top_row := HBoxContainer.new()
		top_row.add_theme_constant_override("separation", 4)
		v.add_child(top_row)

		var name_lbl := Label.new()
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_lbl.text = str(enemy["name"])
		name_lbl.clip_text = true
		name_lbl.add_theme_color_override("font_color", Color("#f7f2ff"))
		name_lbl.add_theme_font_size_override("font_size", 11)
		top_row.add_child(name_lbl)

		if not tier_tag.is_empty():
			var t_lbl := Label.new()
			t_lbl.text = tier_tag
			t_lbl.add_theme_color_override("font_color", tier_col)
			t_lbl.add_theme_font_size_override("font_size", 10)
			top_row.add_child(t_lbl)

		var hp_bn: BigNumber = enemy["hp"]
		var max_hp_bn: BigNumber = enemy["max_hp"]
		var ratio: float = clampf(hp_bn.div(max_hp_bn).to_float(), 0.0, 1.0)
		var bar := ProgressBar.new()
		bar.custom_minimum_size = Vector2(0, 7)
		bar.max_value = 100.0
		bar.value = ratio * 100.0
		bar.show_percentage = false
		_style_progress_bar(bar, tier_col if tier >= GameData.EnemyTier.ELITE else Color("#e0485c"))
		v.add_child(bar)

		var status_parts: Array[String] = []
		if float(enemy.get("burn_dps", 0.0)) > 0.0:
			status_parts.append("Burn %.0f/s" % float(enemy["burn_dps"]))
		if float(enemy.get("poison_dps", 0.0)) > 0.0:
			status_parts.append("Psn %.0f/s" % float(enemy["poison_dps"]))
		if float(enemy.get("chill_timer", 0.0)) > 0.0:
			status_parts.append("Chill %.1fs" % float(enemy["chill_timer"]))
		if float(enemy.get("shock_timer", 0.0)) > 0.0:
			status_parts.append("Shock %.1fs" % float(enemy["shock_timer"]))
		if float(enemy.get("stun_timer", 0.0)) > 0.0:
			status_parts.append("STUN %.1fs" % float(enemy["stun_timer"]))
		if float(enemy.get("armor_shred", 0.0)) > 0.0:
			status_parts.append("Shred +%.0f%%" % (float(enemy["armor_shred"]) * 100.0))

		var info_lbl := Label.new()
		info_lbl.clip_text = true
		var status_suffix: String = (" • " + status_parts[0]) if not status_parts.is_empty() else ""
		info_lbl.text = "%s / %s HP • ATK %d%s" % [
			hp_bn.format(0),
			max_hp_bn.format(0),
			int(round(float(enemy["damage"]))),
			status_suffix
		]
		info_lbl.add_theme_color_override("font_color", Color("#8ceaff") if not status_parts.is_empty() else Color("#d3c7eb"))
		info_lbl.add_theme_font_size_override("font_size", 10)
		v.add_child(info_lbl)

		card.tooltip_text = "%s\nHP: %s / %s | ATK: %d\nIntent: %s%s" % [
			str(enemy["name"]),
			hp_bn.format(),
			max_hp_bn.format(),
			int(round(float(enemy["damage"]))),
			str(enemy["interference_desc"]),
			("\nEffects: " + ", ".join(status_parts)) if not status_parts.is_empty() else ""
		]
		enemies_list.add_child(card)


# --- Drawer Modal (Gold Shop / Synergies / Combat Log) ---

func _open_drawer_modal(tab_id: String) -> void:
	if draft_modal_overlay.visible or shrine_modal_overlay.visible or run_end_overlay.visible or _pause_open:
		return
	_drawer_open = true
	drawer_modal_overlay.visible = true
	combat_manager.paused_for_modal = true
	tetris_board.board_paused = true
	_switch_drawer_tab(tab_id)


func _close_drawer_modal() -> void:
	_drawer_open = false
	drawer_modal_overlay.visible = false
	if not draft_modal_overlay.visible and not shrine_modal_overlay.visible and not run_end_overlay.visible and not _pause_open:
		combat_manager.paused_for_modal = false
		tetris_board.board_paused = false
	_refresh_top_bar()


func _switch_drawer_tab(tab_id: String) -> void:
	_active_drawer_tab = tab_id
	upgrades_list.visible = (tab_id == "upgrades")
	synergies_panel.visible = (tab_id == "synergies")
	combat_log_list.visible = (tab_id == "log")

	_style_button(tab_upgrades_btn, Color("#3d2a1b") if tab_id == "upgrades" else Color("#19132b"), Color("#ffd447") if tab_id == "upgrades" else Color("#4b3b75"))
	_style_button(tab_synergies_btn, Color("#1f2e4d") if tab_id == "synergies" else Color("#19132b"), Color("#3ce6ff") if tab_id == "synergies" else Color("#4b3b75"))
	_style_button(tab_log_btn, Color("#301e47") if tab_id == "log" else Color("#19132b"), Color("#ff59c7") if tab_id == "log" else Color("#4b3b75"))
	_refresh_drawer_content()


func _refresh_drawer_content() -> void:
	if _active_drawer_tab == "upgrades":
		_refresh_upgrades_tab()
	elif _active_drawer_tab == "synergies":
		_refresh_synergies_tab()
	else:
		_refresh_log_tab()


func _refresh_upgrades_tab() -> void:
	for child in upgrades_list.get_children():
		child.queue_free()

	var modal_blocked: bool = _pause_open or draft_modal_overlay.visible or shrine_modal_overlay.visible or run_end_overlay.visible
	var defs: Array[Dictionary] = combat_manager.get_in_run_upgrade_defs()
	for u in defs:
		var cost: BigNumber = u["cost"]
		var can_afford: bool = combat_manager.run_gold.gte(cost) and combat_manager.run_active and not modal_blocked
		var row := PanelContainer.new()
		row.add_theme_stylebox_override("panel", _make_box(Color("#151024"), Color("#ffd447") if can_afford else Color("#3c3061"), 1, 8))

		var hbox := HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 10)
		row.add_child(hbox)

		var tv := VBoxContainer.new()
		tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hbox.add_child(tv)

		var n_lbl := Label.new()
		n_lbl.text = str(u["name"])
		n_lbl.add_theme_color_override("font_color", Color("#ffe159"))
		n_lbl.add_theme_font_size_override("font_size", 13)
		tv.add_child(n_lbl)

		var d_lbl := Label.new()
		d_lbl.text = str(u["desc"])
		d_lbl.add_theme_color_override("font_color", Color("#bdb4d6"))
		d_lbl.add_theme_font_size_override("font_size", 11)
		tv.add_child(d_lbl)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(110, 36)
		btn.text = "%s G" % cost.format()
		btn.disabled = not can_afford
		_style_button(btn, Color("#3d2a18"), Color("#ffd447"), Color("#fff0a8"))
		var uid: String = str(u["id"])
		btn.pressed.connect(func() -> void:
			var was_paused: bool = combat_manager.paused_for_modal
			combat_manager.paused_for_modal = false
			var bought: bool = combat_manager.buy_in_run_upgrade(uid)
			combat_manager.paused_for_modal = was_paused
			if bought:
				_refresh_top_bar()
				_refresh_multiplier_and_stats()
				_refresh_board_status_banner()
				_refresh_upgrades_tab()
		)
		hbox.add_child(btn)
		upgrades_list.add_child(row)


func _refresh_synergies_tab() -> void:
	for child in synergies_panel.get_children():
		child.queue_free()

	var scores: Dictionary = combat_manager.get_archetype_tracker()
	var arch_lbl := Label.new()
	arch_lbl.text = "Build Lean — Inferno: %d  |  Combo: %d  |  Necromancer: %d" % [
		int(scores["inferno"]),
		int(scores["combo"]),
		int(scores["necromancer"])
	]
	arch_lbl.add_theme_color_override("font_color", Color("#ffd447"))
	arch_lbl.add_theme_font_size_override("font_size", 13)
	arch_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	synergies_panel.add_child(arch_lbl)

	var syn_status_lbl := Label.new()
	var syn_unlocked: bool = weapon_engine.unlocked_synergies_enabled
	syn_status_lbl.text = "Elemental Synergies: ACTIVE" if syn_unlocked else "Elemental Synergies: LOCKED (Unlock Elemental Fusion in Research)"
	syn_status_lbl.add_theme_color_override("font_color", Color("#6cff9c") if syn_unlocked else Color("#ff8799"))
	syn_status_lbl.add_theme_font_size_override("font_size", 11)
	synergies_panel.add_child(syn_status_lbl)

	for syn_type in [
		GameData.SynergyType.PLASMA_EXPLOSION,
		GameData.SynergyType.FROZEN_FOREST,
		GameData.SynergyType.WILDFIRE,
		GameData.SynergyType.SHATTER
	]:
		var syn: Dictionary = GameData.SYNERGIES[syn_type]
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _make_box(Color("#151024"), syn["color"], 1, 8))

		var hbox := HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 10)
		card.add_child(hbox)

		var icon := TextureRect.new()
		icon.custom_minimum_size = Vector2(28, 28)
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.texture = AssetRegistry.get_synergy_texture(str(syn["id"]))
		hbox.add_child(icon)

		var lbl := Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.text = str(syn["desc"])
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.add_theme_color_override("font_color", Color("#e6dff7"))
		lbl.add_theme_font_size_override("font_size", 12)
		hbox.add_child(lbl)

		synergies_panel.add_child(card)


func _refresh_log_tab() -> void:
	for child in combat_log_list.get_children():
		child.queue_free()

	if _log_entries.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.text = "No combat events logged yet."
		empty_lbl.add_theme_color_override("font_color", Color("#7c7399"))
		empty_lbl.add_theme_font_size_override("font_size", 12)
		combat_log_list.add_child(empty_lbl)
		return

	for idx in range(_log_entries.size() - 1, -1, -1):
		var entry: Dictionary = _log_entries[idx]
		var lbl := Label.new()
		lbl.text = str(entry["msg"])
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.add_theme_color_override("font_color", entry["col"])
		lbl.add_theme_font_size_override("font_size", 12)
		combat_log_list.add_child(lbl)


# --- Signal Handlers, Arena Animations, VFX & Floating Popups ---

func _on_run_started(_cid: String, _asc: int) -> void:
	_log_entries.clear()
	_refresh_all_hud()


func _on_wave_started(_wave_num: int, _enemies: Array) -> void:
	_refresh_all_hud()
	_spawn_floating_popup(
		"WAVE %d!" % _wave_num,
		Vector2(_well_rect.get_center().x, _well_rect.position.y + _well_rect.size.y * 0.28),
		Color("#d99cff"),
		18
	)


func _on_enemy_damaged(uid: int, damage: BigNumber, element: int, is_crit: bool, source: String) -> void:
	var col: Color = GameData.ELEMENTS[element]["color"] if GameData.ELEMENTS.has(element) else Color("#ffffff")
	if is_crit:
		col = Color("#ffe159")

	if _enemy_actors.has(uid):
		var info: Dictionary = _enemy_actors[uid]
		info["hit_timer"] = 0.22
		info["flash_col"] = col
		info["lunge_offset"] = Vector2(12.0, -4.0)

	if source.begins_with("DOT_") and _rng.randf() > 0.35:
		return

	var elem_tag: String = ""
	if element != GameData.Element.NONE and GameData.ELEMENTS.has(element) and _rng.randf() < 0.45:
		elem_tag = str(GameData.ELEMENTS[element]["name"]).to_upper() + "! "
	var txt: String = "%s%s%s" % ["CRIT! " if is_crit else elem_tag, damage.format(0), "!" if is_crit else ""]
	var target_pos: Vector2 = _get_enemy_anchor_by_uid(uid) + Vector2(_rng.randf_range(-16.0, 16.0), _rng.randf_range(-44.0, -20.0))
	_spawn_floating_popup(txt, target_pos, col, 15 if is_crit else 12)


func _on_enemy_killed(enemy_data: Dictionary) -> void:
	var uid: int = int(enemy_data.get("uid", -1))
	var death_pos: Vector2 = _get_enemy_anchor_by_uid(uid)
	_add_vfx_burst(death_pos, Color("#ff8329"), 38.0, 0.38)
	_on_combat_log_event("Slain: %s" % str(enemy_data["name"]), Color("#6cff9c"))
	_refresh_enemies_list()
	_sync_battle_actors()


func _on_enemy_action_triggered(enemy_data: Dictionary, _action_summary: String) -> void:
	_shake_intensity = maxf(_shake_intensity, 6.5)
	_hero_hit_timer = 0.30
	_hero_lunge_offset = Vector2(-12.0, 0.0)

	var uid: int = int(enemy_data.get("uid", -1))
	if _enemy_actors.has(uid):
		_enemy_actors[uid]["lunge_offset"] = Vector2(-28.0, 0.0)

	var src: Vector2 = _get_enemy_anchor_by_uid(uid)
	var dst: Vector2 = _get_hero_anchor()
	_add_vfx_projectile(src, dst, Color("#ff3859"), 10.0, 0.24)
	_add_vfx_burst(dst, Color("#ff3859"), 46.0, 0.40)
	_spawn_floating_popup("ENEMY STRIKE!", dst + Vector2(0.0, -52.0), Color("#ff4769"), 15)
	_refresh_enemies_list()
	_refresh_board_status_banner()


func _on_enemy_interrupted(_delay_added: int, reason: String) -> void:
	_shake_intensity = maxf(_shake_intensity, 4.5)
	var mid: Vector2 = Vector2(_well_rect.get_center().x, _well_rect.position.y + _well_rect.size.y * 0.38)
	for uid in _enemy_actors.keys():
		_enemy_actors[uid]["lunge_offset"] = Vector2(20.0, -6.0)
		_enemy_actors[uid]["hit_timer"] = 0.26
		_enemy_actors[uid]["flash_col"] = Color("#3ce6ff")
	_spawn_floating_popup(reason, mid, Color("#3ce6ff"), 18)
	_add_vfx_burst(mid, Color("#3ce6ff"), 66.0, 0.42)


func _on_clutch_triggered(bonus_dmg: BigNumber) -> void:
	_shake_intensity = maxf(_shake_intensity, 7.5)
	var clash: Vector2 = Vector2(_well_rect.get_center().x, _well_rect.position.y + _well_rect.size.y * 0.44)
	_hero_lunge_offset = Vector2(26.0, -8.0)
	_spawn_floating_popup("CLUTCH! +%s" % bonus_dmg.format(0), clash, Color("#ffe159"), 20)
	_add_vfx_burst(clash, Color("#ffe159"), 74.0, 0.45)


func _on_boss_phase_changed(_enemy: Dictionary, phase_name: String) -> void:
	_shake_intensity = maxf(_shake_intensity, 8.0)
	var top_pos: Vector2 = Vector2(_well_rect.get_center().x, _well_rect.position.y + _well_rect.size.y * 0.22)
	_spawn_floating_popup(phase_name, top_pos, Color("#ff59c7"), 16)
	_refresh_enemies_list()


func _on_board_lines_cleared(clear_data: Dictionary) -> void:
	var line_count: int = int(clear_data.get("line_count", 0))
	if line_count <= 0:
		return
	var combo: int = max(0, int(clear_data.get("combo", 0)))
	var banner_pos := Vector2(_well_rect.get_center().x, _well_rect.position.y + _well_rect.size.y * 0.46)
	if line_count >= 4:
		_shake_intensity = maxf(_shake_intensity, 6.0)
		_spawn_floating_popup("TETRIS!", banner_pos, Color("#3ce6ff"), 20)
	elif bool(clear_data.get("is_t_spin", false)):
		_shake_intensity = maxf(_shake_intensity, 5.0)
		_spawn_floating_popup("T-SPIN!", banner_pos, Color("#b85cff"), 18)
	elif combo > 0:
		_spawn_floating_popup("COMBO x%d" % (combo + 1), banner_pos + Vector2(0.0, 26.0), Color("#ffd447"), 14)

	for r in clear_data.get("rows", []):
		var vy: float = _well_rect.position.y + float(int(r) - TetrisBoard.BUFFER_ROWS) * float(tetris_board.cell_size) + float(tetris_board.cell_size) * 0.5
		_add_vfx_beam(Vector2(_well_rect.position.x, vy), Vector2(_well_rect.end.x, vy), Color("#ffffff"), 0.24)

	_refresh_multiplier_and_stats()


func _on_board_interference_applied(effect_name: String, _details: Dictionary) -> void:
	_shake_intensity = maxf(_shake_intensity, 4.0)
	_spawn_floating_popup(
		effect_name.to_upper().replace("_", " "),
		Vector2(_well_rect.get_center().x, _well_rect.position.y + _well_rect.size.y * 0.62),
		Color("#ff6b84"),
		13
	)
	next_preview.queue_redraw()
	_refresh_board_status_banner()


func _on_weapon_fired(piece_id: String, hit_events: Array, vfx_data: Dictionary) -> void:
	var elem: int = int(vfx_data.get("element", GameData.Element.NONE))
	var col: Color = GameData.ELEMENTS[elem]["color"] if GameData.ELEMENTS.has(elem) else GameData.PIECE_COLORS.get(piece_id, Color.WHITE)
	var hero_pos: Vector2 = _get_hero_anchor() + Vector2(22.0, -6.0)
	_hero_lunge_offset = Vector2(20.0, -4.0)

	# Cast arc right in front of Hero
	_add_vfx_arc(hero_pos, 32.0, col, 0.22)

	var target_pos: Vector2 = _get_enemy_anchor_by_uid(-1)
	if not hit_events.is_empty():
		var first_uid: int = int(hit_events[0].get("enemy_uid", -1))
		if first_uid > 0:
			target_pos = _get_enemy_anchor_by_uid(first_uid)
	elif not combat_manager.active_enemies.is_empty():
		target_pos = _get_enemy_anchor_by_uid(int(combat_manager.active_enemies[0]["uid"]))

	if piece_id == "I" or piece_id == "Z":
		_add_vfx_beam(hero_pos, target_pos, col, 0.24)
		_add_vfx_burst(target_pos, col, 30.0, 0.24)
	else:
		_add_vfx_projectile(hero_pos, target_pos, col, 12.0 if bool(vfx_data.get("evolved", false)) else 9.0, 0.20)
		_add_vfx_burst(target_pos, col, 36.0 if bool(vfx_data.get("evolved", false)) else 26.0, 0.28)


func _on_summon_attacked(summon_data: Dictionary, hit_events: Array) -> void:
	_refresh_summons_list()
	var suid: int = int(summon_data.get("uid", -1))
	var col: Color = summon_data.get("color", Color("#6cff9c"))
	var src: Vector2 = _get_hero_anchor() + Vector2(-24.0, -36.0)
	if _summon_actors.has(suid):
		_summon_actors[suid]["pulse_timer"] = 0.22
		src = Vector2(_summon_actors[suid]["base_pos"])
	var dst: Vector2 = _get_enemy_anchor_by_uid(int(hit_events[0].get("enemy_uid", -1))) if not hit_events.is_empty() else _get_enemy_anchor_by_uid(-1)
	_add_vfx_projectile(src, dst, col, 7.0, 0.18)
	_add_vfx_burst(dst, col, 18.0, 0.20)


func _on_synergy_triggered(_syn_type: int, _targets: Array, vfx_data: Dictionary) -> void:
	var col: Color = vfx_data.get("color", Color("#ff59c7"))
	var syn_name: String = str(vfx_data.get("name", "SYNERGY"))
	var center: Vector2 = Vector2(_well_rect.get_center().x, _well_rect.position.y + _well_rect.size.y * 0.42)
	_spawn_floating_popup(syn_name.to_upper() + "!", center, col, 17)
	_add_vfx_burst(center, col, 70.0, 0.42)
	_refresh_multiplier_and_stats()


func _on_combat_log_event(message: String, color: Color) -> void:
	_log_entries.append({"msg": message, "col": color})
	if _log_entries.size() > 36:
		_log_entries.remove_at(0)
	if _drawer_open and _active_drawer_tab == "log":
		_refresh_log_tab()


func _add_vfx_burst(pos: Vector2, col: Color, max_r: float, dur: float) -> void:
	_vfx_items.append({"kind": "burst", "pos": pos, "color": col, "radius": max_r, "duration": dur, "age": 0.0})


func _add_vfx_beam(from_p: Vector2, to_p: Vector2, col: Color, dur: float) -> void:
	_vfx_items.append({"kind": "beam", "from": from_p, "to": to_p, "color": col, "duration": dur, "age": 0.0})


func _add_vfx_projectile(from_p: Vector2, to_p: Vector2, col: Color, radius: float, dur: float) -> void:
	_vfx_items.append({"kind": "projectile", "from": from_p, "to": to_p, "color": col, "radius": radius, "duration": dur, "age": 0.0})


func _add_vfx_arc(pos: Vector2, radius: float, col: Color, dur: float) -> void:
	_vfx_items.append({"kind": "arc", "pos": pos, "color": col, "radius": radius, "duration": dur, "age": 0.0})


func _on_draw_vfx() -> void:
	for item in _vfx_items:
		var t: float = clampf(float(item["age"]) / float(item["duration"]), 0.0, 1.0)
		var alpha: float = 1.0 - t
		var col: Color = item["color"]
		col.a = alpha
		match item["kind"]:
			"burst":
				var r: float = lerpf(6.0, float(item["radius"]), t)
				vfx_layer.draw_arc(item["pos"], r, 0.0, TAU, 16, col, 3.0)
				vfx_layer.draw_rect(Rect2(item["pos"] - Vector2(5, 5), Vector2(10, 10)), col, true)
			"beam":
				vfx_layer.draw_line(item["from"], item["to"], col, 5.0 * alpha + 1.5)
				var core := Color.WHITE
				core.a = alpha * 0.85
				vfx_layer.draw_line(item["from"], item["to"], core, 2.0)
			"projectile":
				var cur_p: Vector2 = Vector2(item["from"]).lerp(Vector2(item["to"]), t)
				var prev_p: Vector2 = Vector2(item["from"]).lerp(Vector2(item["to"]), maxf(0.0, t - 0.16))
				var r_proj: float = float(item["radius"])
				var trail_col := col
				trail_col.a = alpha * 0.65
				vfx_layer.draw_line(prev_p, cur_p, trail_col, r_proj * 1.1)
				vfx_layer.draw_circle(cur_p, r_proj, col)
				var hot_core := Color("#fff8cc")
				hot_core.a = alpha
				vfx_layer.draw_circle(cur_p, r_proj * 0.5, hot_core)
			"arc":
				vfx_layer.draw_arc(item["pos"], float(item["radius"]), -PI * 0.42, PI * 0.42, 12, col, 3.5)


func _spawn_floating_popup(text_val: String, local_pos: Vector2, col: Color, font_sz: int = 14) -> void:
	var lbl := Label.new()
	lbl.text = text_val
	lbl.position = local_pos - Vector2(75.0, 12.0)
	lbl.custom_minimum_size = Vector2(150, 24)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_color_override("font_outline_color", Color("#0c0816"))
	lbl.add_theme_constant_override("outline_size", 4)
	lbl.add_theme_font_size_override("font_size", font_sz)
	popup_layer.add_child(lbl)

	var tw: Tween = create_tween()
	tw.set_parallel(true)
	tw.tween_property(lbl, "position:y", lbl.position.y - 36.0, 0.72).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.72).set_delay(0.15)
	tw.chain().tween_callback(lbl.queue_free)


# --- Hold & Next Queue Pixel Previews ---

func _on_draw_hold_preview() -> void:
	var sz: Vector2 = hold_preview.size
	hold_preview.draw_rect(Rect2(Vector2.ZERO, sz), Color("#0e0b18"), true)
	if tetris_board.hold_piece_id.is_empty():
		return
	_draw_mini_tetromino(hold_preview, tetris_board.hold_piece_id, tetris_board.hold_piece_element, sz * 0.5, 11.5, false)


func _on_draw_next_preview() -> void:
	var sz: Vector2 = next_preview.size
	next_preview.draw_rect(Rect2(Vector2.ZERO, sz), Color("#0e0b18"), true)
	var queue: Array[Dictionary] = tetris_board.next_queue
	var slot_h: float = sz.y / 4.0
	for i in range(min(4, queue.size())):
		var item: Dictionary = queue[i]
		var center := Vector2(sz.x * 0.5, slot_h * (float(i) + 0.5))
		_draw_mini_tetromino(next_preview, str(item["id"]), int(item["element"]), center, 9.5, bool(item.get("mimicked", false)))


func _draw_mini_tetromino(canvas: Control, piece_id: String, elem: int, center: Vector2, cs: float, mimicked: bool) -> void:
	var cells: Array = GameData.get_piece_cells(piece_id, 0)
	var min_x: int = 99
	var max_x: int = -99
	var min_y: int = 99
	var max_y: int = -99
	for c in cells:
		min_x = min(min_x, c.x)
		max_x = max(max_x, c.x)
		min_y = min(min_y, c.y)
		max_y = max(max_y, c.y)
	var pw: float = float(max_x - min_x + 1) * cs
	var ph: float = float(max_y - min_y + 1) * cs
	var origin: Vector2 = center - Vector2(pw * 0.5, ph * 0.5)
	var base_col: Color = Color("#ff3859") if mimicked else GameData.PIECE_COLORS.get(piece_id, Color.WHITE)
	for c in cells:
		var rx: float = origin.x + float(c.x - min_x) * cs
		var ry: float = origin.y + float(c.y - min_y) * cs
		var rect := Rect2(rx + 1.0, ry + 1.0, cs - 2.0, cs - 2.0)
		canvas.draw_rect(rect, base_col, true)
		canvas.draw_rect(rect, Color("#141020"), false, 1.0)
		if elem != GameData.Element.NONE and GameData.ELEMENTS.has(elem):
			canvas.draw_rect(Rect2(rx + cs - 4.5, ry + 2.0, 3.0, 3.0), GameData.ELEMENTS[elem]["color"], true)


# --- Modals (1-of-3 Draft, Shrine Event, Pause, Run End) ---

func _on_draft_ready(options: Array, rerolls_left: int) -> void:
	_close_drawer_modal()
	draft_modal_overlay.visible = true
	draft_reroll_btn.text = "REROLL DRAFT (%d left)" % rerolls_left
	draft_reroll_btn.disabled = rerolls_left <= 0

	for child in draft_cards_row.get_children():
		child.queue_free()

	for idx in range(options.size()):
		var opt: Dictionary = options[idx]
		var subtitle: String = str(opt.get("subtitle", ""))
		var border_col: Color = Color("#ffd447") if "EVOLUTION" in subtitle or "LEGENDARY" in subtitle else Color("#3ce6ff")

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", _make_box(Color("#1e1636"), border_col, 2, 12))

		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 8)
		card.add_child(v)

		var sub_lbl := Label.new()
		sub_lbl.text = subtitle
		sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sub_lbl.add_theme_color_override("font_color", border_col)
		sub_lbl.add_theme_font_size_override("font_size", 12)
		v.add_child(sub_lbl)

		var icon := TextureRect.new()
		icon.custom_minimum_size = Vector2(56, 56)
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.texture = AssetRegistry.get_texture(str(opt.get("icon_category", "ui")), str(opt.get("icon_id", "icon_gold")))
		v.add_child(icon)

		var title_lbl := Label.new()
		title_lbl.text = str(opt.get("title", ""))
		title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		title_lbl.add_theme_color_override("font_color", Color("#ffffff"))
		title_lbl.add_theme_font_size_override("font_size", 15)
		v.add_child(title_lbl)

		var desc_lbl := Label.new()
		desc_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
		desc_lbl.text = str(opt.get("desc", ""))
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_lbl.add_theme_color_override("font_color", Color("#cfc5e8"))
		desc_lbl.add_theme_font_size_override("font_size", 12)
		v.add_child(desc_lbl)

		var pick_btn := Button.new()
		pick_btn.custom_minimum_size = Vector2(0, 38)
		pick_btn.text = "CHOOSE"
		_style_button(pick_btn, Color("#2f2254"), border_col, Color("#fff7d6"))
		var choice_idx: int = idx
		pick_btn.pressed.connect(func() -> void:
			draft_modal_overlay.visible = false
			combat_manager.apply_draft_choice(choice_idx)
			_refresh_all_hud()
		)
		v.add_child(pick_btn)
		draft_cards_row.add_child(card)


func _on_shrine_ready(shrine_data: Dictionary) -> void:
	_close_drawer_modal()
	shrine_modal_overlay.visible = true
	shrine_title_label.text = str(shrine_data.get("title", "Abyssal Shrine"))
	shrine_desc_label.text = str(shrine_data.get("desc", ""))

	for child in shrine_choices_list.get_children():
		child.queue_free()

	for c in shrine_data.get("choices", []):
		var is_risk: bool = bool(c.get("risk", false))
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0, 46)
		btn.text = str(c.get("label", ""))
		_style_button(
			btn,
			Color("#3d1828") if is_risk else Color("#1c2f42"),
			Color("#ff4769") if is_risk else Color("#6cff9c"),
			Color("#ffd9df") if is_risk else Color("#e8fff0")
		)
		var cid: String = str(c.get("id", ""))
		btn.pressed.connect(func() -> void:
			shrine_modal_overlay.visible = false
			combat_manager.apply_shrine_choice(cid)
			_refresh_all_hud()
		)
		shrine_choices_list.add_child(btn)


func _toggle_pause_modal() -> void:
	_close_drawer_modal()
	_pause_open = not _pause_open
	pause_modal_overlay.visible = _pause_open
	combat_manager.paused_for_modal = _pause_open
	tetris_board.board_paused = _pause_open


func _on_toggle_touch() -> void:
	_touch_visible = not _touch_visible
	_apply_touch_mode_labels()
	_update_arena_layout.call_deferred()


func _on_toggle_mute() -> void:
	SfxSynth.toggle_mute()
	_refresh_top_bar()


func _on_extract_pressed() -> void:
	if combat_manager.current_wave >= 10:
		combat_manager.end_run(true)


func _on_run_ended(summary: Dictionary) -> void:
	_close_drawer_modal()
	draft_modal_overlay.visible = false
	shrine_modal_overlay.visible = false
	pause_modal_overlay.visible = false
	run_end_overlay.visible = true

	var victory: bool = bool(summary.get("victory", false))
	run_end_title.text = "VICTORY! THE ABYSS BOWS" if victory else "DESCENT ENDED"
	run_end_title.add_theme_color_override("font_color", Color("#ffe159") if victory else Color("#ff5978"))

	for child in run_end_stats_grid.get_children():
		child.queue_free()

	var rows: Array[Array] = [
		["Wave Reached", "%d (Best: %d)" % [int(summary["wave_reached"]), int(summary["highest_wave"])]],
		["Ascension Tier", "Ascension %d (Max: %d)" % [int(summary["ascension_level"]), int(summary["highest_ascension"])]],
		["Total Damage Dealt", summary["damage_dealt"].format()],
		["Peak Multiplier", "x%s" % summary["peak_multiplier"].format()],
		["Final Score", summary["score"].format()],
		["Enemies Slain", "%d  (Bosses: %d)" % [int(summary["total_kills"]), int(summary["bosses_defeated"])]],
		["T-Spins & Synergies", "%d T-Spins  •  %d Synergies" % [int(summary["t_spins"]), int(summary["synergies_triggered"])]],
		["Weapon Evolutions", "%d Unlocked" % int(summary["evolutions_triggered"])],
		["Permanent Gold Earned", "+%s Gold" % summary["gold_earned"].format()],
		["Permanent Research Earned", "+%s RP" % summary["research_earned"].format()]
	]

	for pair in rows:
		var k_lbl := Label.new()
		k_lbl.text = str(pair[0])
		k_lbl.add_theme_color_override("font_color", Color("#b8aed4"))
		k_lbl.add_theme_font_size_override("font_size", 13)
		run_end_stats_grid.add_child(k_lbl)

		var v_lbl := Label.new()
		v_lbl.text = str(pair[1])
		v_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		v_lbl.add_theme_color_override("font_color", Color("#ffe159"))
		v_lbl.add_theme_font_size_override("font_size", 13)
		run_end_stats_grid.add_child(v_lbl)

	_refresh_run_end_prestige_button()


func _refresh_run_end_prestige_button() -> void:
	var status: Dictionary = SaveManager.get_prestige_status()
	var can_p: bool = bool(status["eligible"])
	var pending: BigNumber = status["pending_shards"]
	var reason: String = str(status["reason"])
	run_end_prestige_btn.disabled = not can_p
	if can_p:
		run_end_prestige_btn.text = "ABYSSAL REBIRTH (+%s Shards)" % pending.format()
	elif reason == "below_wave_5":
		run_end_prestige_btn.text = "PRESTIGE (REACH W5)"
	else:
		run_end_prestige_btn.text = "REBIRTH (NEED MORE PROGRESS)"


func _on_run_end_prestige() -> void:
	if run_end_prestige_btn.disabled or not SaveManager.can_prestige():
		_refresh_run_end_prestige_button()
		return
	run_end_prestige_btn.disabled = true
	var gained: BigNumber = SaveManager.perform_prestige_rebirth()
	if gained.gte(BigNumber.one()):
		SfxSynth.play_prestige_fanfare()
		run_end_prestige_btn.text = "REBIRTHED! (+%s Void Shards)" % gained.format()
	else:
		_refresh_run_end_prestige_button()


func _go_to_main_menu() -> void:
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
