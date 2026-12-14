extends Control

## GameUI Controller
## Responsive 3-zone HUD for TETRIS: ENDLESS DESCENT.
## Coordinates TetrisBoard, WeaponAndElementEngine, CombatManager, pixel VFX,
## floating combat popups, screen shake, mobile touch controls, Draft/Shrine/Pause/RunEnd modals.

@onready var weapon_engine: WeaponAndElementEngine = %WeaponAndElementEngine
@onready var combat_manager: CombatManager = %CombatManager
@onready var tetris_board: TetrisBoard = %TetrisBoard
@onready var board_shake_holder: Node2D = %BoardShakeHolder
@onready var vfx_layer: Control = %VFXLayer
@onready var popup_layer: Control = %PopupLayer

# Top Bar
@onready var top_wave_label: Label = %TopWaveLabel
@onready var top_gold_label: Label = %TopGoldLabel
@onready var top_rp_label: Label = %TopRpLabel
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

# Center Zone (Hold, Next Queue, Touch Controls)
@onready var hold_preview: Control = %HoldPreview
@onready var next_preview: Control = %NextPreview
@onready var board_status_banner: Label = %BoardStatusBanner
@onready var touch_controls_bar: HBoxContainer = %TouchControlsBar
@onready var touch_left_btn: Button = %TouchLeftBtn
@onready var touch_right_btn: Button = %TouchRightBtn
@onready var touch_soft_btn: Button = %TouchSoftBtn
@onready var touch_hard_btn: Button = %TouchHardBtn
@onready var touch_ccw_btn: Button = %TouchCcwBtn
@onready var touch_cw_btn: Button = %TouchCwBtn
@onready var touch_hold_btn: Button = %TouchHoldBtn
@onready var touch_burst_btn: Button = %TouchBurstBtn

# Right Zone
@onready var action_countdown_panel: PanelContainer = %ActionCountdownPanel
@onready var piece_counter_label: Label = %PieceCounterLabel
@onready var piece_counter_bar: ProgressBar = %PieceCounterBar
@onready var action_warning_label: Label = %ActionWarningLabel
@onready var boss_phase_label: Label = %BossPhaseLabel
@onready var enemies_list: VBoxContainer = %EnemiesList
@onready var tab_upgrades_btn: Button = %TabUpgradesBtn
@onready var tab_synergies_btn: Button = %TabSynergiesBtn
@onready var tab_log_btn: Button = %TabLogBtn
@onready var upgrades_list: VBoxContainer = %UpgradesList
@onready var synergies_panel: VBoxContainer = %SynergiesPanel
@onready var combat_log_list: VBoxContainer = %CombatLogList

# Modals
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

var _active_right_tab: String = "upgrades"
var _touch_visible: bool = false
var _held_touch_action: String = ""
var _held_touch_timer: float = 0.0
var _shake_intensity: float = 0.0
var _vfx_items: Array[Dictionary] = []
var _log_entries: Array[Dictionary] = []
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _ui_refresh_accum: float = 0.0
var _pause_open: bool = false


func _ready() -> void:
	_rng.randomize()
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_apply_hud_styles()
	_setup_touch_visibility()
	_bind_ui_buttons()
	_bind_combat_signals()

	hold_preview.draw.connect(_on_draw_hold_preview)
	next_preview.draw.connect(_on_draw_next_preview)
	vfx_layer.draw.connect(_on_draw_vfx)

	_switch_right_tab("upgrades")

	combat_manager.bind_systems(tetris_board, weapon_engine)
	combat_manager.start_run()
	_refresh_all_hud()


func _setup_touch_visibility() -> void:
	var is_mobile: bool = OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("ios")
	var auto_touch: bool = bool(SaveManager.settings.get("auto_touch_controls", true))
	_touch_visible = is_mobile and auto_touch
	touch_controls_bar.visible = _touch_visible
	touch_toggle_btn.text = "Touch: ON" if _touch_visible else "Touch: OFF"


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
	for p_name in ["%TopBarPanel", "%LeftZonePanel", "%CenterInfoPanel", "%RightZonePanel", "%HoldPanel", "%NextPanel"]:
		var p: PanelContainer = get_node_or_null(p_name) as PanelContainer
		if p != null:
			p.add_theme_stylebox_override("panel", _make_box(Color("#181329"), Color("#4b3b75"), 2, 8))

	for m_name in ["%DraftModalPanel", "%ShrineModalPanel", "%PauseModalPanel", "%RunEndModalPanel"]:
		var mp: PanelContainer = get_node_or_null(m_name) as PanelContainer
		if mp != null:
			mp.add_theme_stylebox_override("panel", _make_box(Color("#171128"), Color("#ffd447"), 3, 14))

	action_countdown_panel.add_theme_stylebox_override("panel", _make_box(Color("#221638"), Color("#ff4769"), 2, 8))

	_style_progress_bar(hp_bar, Color("#e03c55"))
	_style_progress_bar(xp_bar, Color("#3ce6ff"))
	_style_progress_bar(burst_bar, Color("#ffd447"))
	_style_progress_bar(piece_counter_bar, Color("#ff4769"))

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

	for t_btn in [touch_left_btn, touch_right_btn, touch_soft_btn, touch_hard_btn, touch_ccw_btn, touch_cw_btn, touch_hold_btn, touch_burst_btn]:
		_style_button(t_btn, Color("#241b42"), Color("#6d54a8"), Color("#ffffff"))


func _bind_ui_buttons() -> void:
	touch_toggle_btn.pressed.connect(_on_toggle_touch)
	hud_mute_btn.pressed.connect(_on_toggle_mute)
	extract_btn.pressed.connect(_on_extract_pressed)
	pause_btn.pressed.connect(_toggle_pause_modal)
	burst_btn.pressed.connect(func() -> void: combat_manager.trigger_player_burst())

	tab_upgrades_btn.pressed.connect(func() -> void: _switch_right_tab("upgrades"))
	tab_synergies_btn.pressed.connect(func() -> void: _switch_right_tab("synergies"))
	tab_log_btn.pressed.connect(func() -> void: _switch_right_tab("log"))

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
	combat_manager.enemy_spawned.connect(func(_e: Dictionary) -> void: _refresh_enemies_list())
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
	weapon_engine.summon_spawned.connect(func(_s: Dictionary) -> void: _refresh_summons_list())
	weapon_engine.summon_attacked.connect(func(_s: Dictionary, _h: Array) -> void: _refresh_summons_list())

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
		if not draft_modal_overlay.visible and not shrine_modal_overlay.visible and not run_end_overlay.visible:
			_toggle_pause_modal()


func _process(delta: float) -> void:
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

	# Screen shake decay
	if _shake_intensity > 0.0:
		_shake_intensity = maxf(0.0, _shake_intensity - delta * 28.0)
		if bool(SaveManager.settings.get("screen_shake", true)):
			board_shake_holder.position = Vector2(
				_rng.randf_range(-_shake_intensity, _shake_intensity),
				_rng.randf_range(-_shake_intensity, _shake_intensity)
			)
		else:
			board_shake_holder.position = Vector2.ZERO
	else:
		board_shake_holder.position = Vector2.ZERO

	# Tick VFX particles/beams
	if not _vfx_items.is_empty():
		for i in range(_vfx_items.size() - 1, -1, -1):
			_vfx_items[i]["age"] = float(_vfx_items[i]["age"]) + delta
			if float(_vfx_items[i]["age"]) >= float(_vfx_items[i]["duration"]):
				_vfx_items.remove_at(i)
		vfx_layer.queue_redraw()

	# Periodic lightweight HUD refresh (summon timers, enemy DoTs, upgrades affordability)
	_ui_refresh_accum += delta
	if _ui_refresh_accum >= 0.25:
		_ui_refresh_accum = 0.0
		_refresh_top_bar()
		_refresh_enemies_list()
		_refresh_summons_list()
		_refresh_board_status_banner()
		if _active_right_tab == "upgrades":
			_refresh_upgrades_tab()


func _refresh_all_hud() -> void:
	_refresh_top_bar()
	_refresh_hero_card()
	_refresh_multiplier_and_stats()
	_refresh_weapons_list()
	_refresh_relics_row()
	_refresh_summons_list()
	_refresh_enemies_list()
	_refresh_right_tab_content()
	_refresh_board_status_banner()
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
	hud_mute_btn.text = "SFX: OFF" if SfxSynth.is_muted() else "SFX: ON"
	pause_mute_btn.text = "SFX: OFF" if SfxSynth.is_muted() else "SFX: ON"
	extract_btn.disabled = combat_manager.current_wave < 10
	extract_btn.text = "CLAIM VICTORY" if combat_manager.current_wave >= 10 else "VICTORY AT W10"


func _refresh_hero_card() -> void:
	var cid: String = combat_manager.character_id
	var c_def: Dictionary = GameData.get_character_data(cid)
	hero_portrait.texture = AssetRegistry.get_character_texture(cid)
	hero_name_lvl_label.text = "%s  (Lv.%d)" % [str(c_def["name"]), combat_manager.player_level]
	hero_name_lvl_label.add_theme_color_override("font_color", c_def.get("accent_color", Color("#ffd447")))


func _on_player_stats_changed(hp: float, max_hp: float, shield: float, xp: float, xp_needed: float, level: int) -> void:
	hp_bar.max_value = maxf(1.0, max_hp)
	hp_bar.value = hp
	hp_label.text = "HP: %d / %d" % [int(ceil(hp)), int(ceil(max_hp))]
	shield_label.text = "Shield: %d" % int(round(shield))
	xp_bar.max_value = maxf(1.0, xp_needed)
	xp_bar.value = xp
	xp_label.text = "XP %d/%d  (Lv.%d)" % [int(xp), int(xp_needed), level]
	_refresh_hero_card()


func _refresh_multiplier_and_stats() -> void:
	var bd: Dictionary = combat_manager.get_current_multiplier_breakdown()
	score_label.text = "Score: %s" % combat_manager.run_score.format()
	multiplier_label.text = "Base %.0f  x  %s Mult" % [float(bd["base_power"]), bd["total_mult"].format()]
	combo_tspin_label.text = "Combo: %d  |  T-Spins: %d  |  Synergies: %d" % [
		int(bd["combo"]),
		int(bd["t_spins"]),
		int(bd["synergies"])
	]


func _on_burst_ready_changed(cd_remaining: float, max_cd: float) -> void:
	burst_bar.max_value = maxf(0.1, max_cd)
	burst_bar.value = max_cd - cd_remaining
	var ready: bool = cd_remaining <= 0.01
	burst_btn.disabled = not ready
	burst_btn.text = "BURST READY [E]" if ready else "BURST: %.1fs" % cd_remaining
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
		row.add_theme_stylebox_override("panel", _make_box(Color("#140f22"), Color("#ffd447") if is_evo else Color("#362b57"), 2 if is_evo else 1, 5))

		var hbox := HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 8)
		row.add_child(hbox)

		var icon := TextureRect.new()
		icon.custom_minimum_size = Vector2(24, 24)
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.texture = AssetRegistry.get_weapon_texture(pid)
		hbox.add_child(icon)

		var lbl := Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.text = "[%s] %s  Lv.%d" % [pid, str(st["name"]), int(st["level"])]
		lbl.add_theme_color_override("font_color", Color("#ffe159") if is_evo else elem_col)
		lbl.add_theme_font_size_override("font_size", 12)
		hbox.add_child(lbl)

		if is_evo:
			var evo_badge := Label.new()
			evo_badge.text = "EVOLVED"
			evo_badge.add_theme_color_override("font_color", Color("#ff59c7"))
			evo_badge.add_theme_font_size_override("font_size", 11)
			hbox.add_child(evo_badge)

		row.tooltip_text = "%s\nPower: %.0f | CD: %.2fs\n%s" % [
			str(st["name"]),
			float(st["power"]),
			float(st["cooldown"]),
			str(st["evolution_desc"] if is_evo else st["trigger_rule"])
		]
		weapons_list.add_child(row)


func _refresh_relics_row() -> void:
	for child in relics_flow.get_children():
		child.queue_free()

	relics_header_label.text = "RELICS & JOKERS (%d)" % combat_manager.relics.size()
	if combat_manager.relics.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.text = "None yet — clear a wave to draft!"
		empty_lbl.add_theme_color_override("font_color", Color("#7c7399"))
		empty_lbl.add_theme_font_size_override("font_size", 11)
		relics_flow.add_child(empty_lbl)
		return

	for rid in combat_manager.relics:
		var r_def: Dictionary = GameData.RELICS.get(rid, {})
		var frame := PanelContainer.new()
		frame.add_theme_stylebox_override("panel", _make_box(Color("#1d1633"), Color("#ffd447"), 1, 3))
		frame.tooltip_text = "%s [%s]\n%s\n%s" % [
			str(r_def.get("name", rid)),
			str(r_def.get("rarity", "Common")),
			str(r_def.get("stat", "")),
			str(r_def.get("desc", ""))
		]
		var icon := TextureRect.new()
		icon.custom_minimum_size = Vector2(26, 26)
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
		none_lbl.text = "No active summons (T-Spin or Mirella spawns)."
		none_lbl.add_theme_color_override("font_color", Color("#7c7399"))
		none_lbl.add_theme_font_size_override("font_size", 11)
		summons_list.add_child(none_lbl)
		return

	for s in weapon_engine.active_summons:
		var lbl := Label.new()
		lbl.text = "• %s  (%.0f DMG | %.1fs)" % [str(s["name"]), float(s["power"]), float(s["remaining_time"])]
		lbl.add_theme_color_override("font_color", s.get("color", Color("#6cff9c")))
		lbl.add_theme_font_size_override("font_size", 11)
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
		board_status_banner.text = "Grid Clear • Tetrises & T-Spins Interrupt Enemies!"
		board_status_banner.add_theme_color_override("font_color", Color("#9ee8ff"))
	else:
		board_status_banner.text = " | ".join(parts)
		board_status_banner.add_theme_color_override("font_color", Color("#ff7a8a"))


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
	piece_counter_label.text = "%s ACTION:  %d / %d Pieces%s" % [tier_name, sent, threshold, delay_str]
	piece_counter_bar.max_value = maxf(1.0, float(threshold))
	piece_counter_bar.value = float(sent)

	var final_piece_next: bool = (sent >= threshold - 1) and not combat_manager.active_enemies.is_empty()
	if final_piece_next:
		action_countdown_panel.add_theme_stylebox_override("panel", _make_box(Color("#3b1426"), Color("#ffd447"), 3, 8))
		action_warning_label.text = "FINAL PIECE BEFORE ACTION — CLEAR LINE FOR CLUTCH!"
		action_warning_label.add_theme_color_override("font_color", Color("#ffe159"))
	else:
		action_countdown_panel.add_theme_stylebox_override("panel", _make_box(Color("#201536"), Color("#ff4769"), 2, 8))
		var left_p: int = max(0, threshold - sent)
		action_warning_label.text = "Enemy strikes after %d more piece(s). Land Tetris / T-Spin to Interrupt!" % left_p
		action_warning_label.add_theme_color_override("font_color", Color("#d3c7eb"))


func _refresh_enemies_list() -> void:
	for child in enemies_list.get_children():
		child.queue_free()

	boss_phase_label.visible = false
	for enemy in combat_manager.active_enemies:
		var tier: int = int(enemy["tier"])
		if tier >= GameData.EnemyTier.MINI_BOSS and not str(enemy.get("current_phase_name", "")).is_empty():
			boss_phase_label.visible = true
			boss_phase_label.text = "%s — %s" % [str(enemy["name"]), str(enemy["current_phase_name"])]

		var border_col: Color = Color("#4b3b75")
		var tier_tag: String = "NORMAL"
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
			border_col = Color("#ff3859")
			tier_tag = "BOSS"
			tier_col = Color("#ff6b84")

		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _make_box(Color("#151024"), border_col, 2, 7))

		var hbox := HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 10)
		card.add_child(hbox)

		var portrait := TextureRect.new()
		var p_sz: int = 44 if tier >= GameData.EnemyTier.MINI_BOSS else 34
		portrait.custom_minimum_size = Vector2(p_sz, p_sz)
		portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		portrait.texture = AssetRegistry.get_enemy_texture(str(enemy["id"]))
		hbox.add_child(portrait)

		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_theme_constant_override("separation", 3)
		hbox.add_child(v)

		var top_row := HBoxContainer.new()
		v.add_child(top_row)
		var name_lbl := Label.new()
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_lbl.text = str(enemy["name"])
		name_lbl.add_theme_color_override("font_color", Color("#f7f2ff"))
		name_lbl.add_theme_font_size_override("font_size", 13)
		top_row.add_child(name_lbl)

		var t_lbl := Label.new()
		t_lbl.text = "[%s]" % tier_tag
		t_lbl.add_theme_color_override("font_color", tier_col)
		t_lbl.add_theme_font_size_override("font_size", 11)
		top_row.add_child(t_lbl)

		var hp_bn: BigNumber = enemy["hp"]
		var max_hp_bn: BigNumber = enemy["max_hp"]
		var ratio: float = clampf(hp_bn.div(max_hp_bn).to_float(), 0.0, 1.0)
		var bar := ProgressBar.new()
		bar.custom_minimum_size = Vector2(0, 14)
		bar.max_value = 100.0
		bar.value = ratio * 100.0
		bar.show_percentage = false
		_style_progress_bar(bar, tier_col if tier >= GameData.EnemyTier.ELITE else Color("#e0485c"))
		v.add_child(bar)

		var hp_lbl := Label.new()
		hp_lbl.text = "HP: %s / %s   •   ATK: %d" % [hp_bn.format(), max_hp_bn.format(), int(round(float(enemy["damage"])))]
		hp_lbl.add_theme_color_override("font_color", Color("#e2daf2"))
		hp_lbl.add_theme_font_size_override("font_size", 11)
		v.add_child(hp_lbl)

		var intent_lbl := Label.new()
		intent_lbl.text = "Intent: %s" % str(enemy["interference_desc"])
		intent_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		intent_lbl.add_theme_color_override("font_color", Color("#ffa3b3"))
		intent_lbl.add_theme_font_size_override("font_size", 11)
		v.add_child(intent_lbl)

		var status_parts: Array[String] = []
		if float(enemy.get("burn_dps", 0.0)) > 0.0:
			status_parts.append("Burn %.0f/s" % float(enemy["burn_dps"]))
		if float(enemy.get("poison_dps", 0.0)) > 0.0:
			status_parts.append("Poison %.0f/s" % float(enemy["poison_dps"]))
		if float(enemy.get("chill_timer", 0.0)) > 0.0:
			status_parts.append("Chill %.1fs" % float(enemy["chill_timer"]))
		if float(enemy.get("shock_timer", 0.0)) > 0.0:
			status_parts.append("Shock %.1fs" % float(enemy["shock_timer"]))
		if float(enemy.get("stun_timer", 0.0)) > 0.0:
			status_parts.append("STUNNED %.1fs" % float(enemy["stun_timer"]))
		if float(enemy.get("armor_shred", 0.0)) > 0.0:
			status_parts.append("Shred +%.0f%%" % (float(enemy["armor_shred"]) * 100.0))

		if not status_parts.is_empty():
			var st_lbl := Label.new()
			st_lbl.text = " • ".join(status_parts)
			st_lbl.add_theme_color_override("font_color", Color("#63e0ff"))
			st_lbl.add_theme_font_size_override("font_size", 11)
			v.add_child(st_lbl)

		enemies_list.add_child(card)


func _switch_right_tab(tab_id: String) -> void:
	_active_right_tab = tab_id
	upgrades_list.visible = (tab_id == "upgrades")
	synergies_panel.visible = (tab_id == "synergies")
	combat_log_list.visible = (tab_id == "log")

	_style_button(tab_upgrades_btn, Color("#3d2a1b") if tab_id == "upgrades" else Color("#19132b"), Color("#ffd447") if tab_id == "upgrades" else Color("#4b3b75"))
	_style_button(tab_synergies_btn, Color("#1f2e4d") if tab_id == "synergies" else Color("#19132b"), Color("#3ce6ff") if tab_id == "synergies" else Color("#4b3b75"))
	_style_button(tab_log_btn, Color("#301e47") if tab_id == "log" else Color("#19132b"), Color("#ff59c7") if tab_id == "log" else Color("#4b3b75"))
	_refresh_right_tab_content()


func _refresh_right_tab_content() -> void:
	if _active_right_tab == "upgrades":
		_refresh_upgrades_tab()
	elif _active_right_tab == "synergies":
		_refresh_synergies_tab()
	else:
		_refresh_log_tab()


func _refresh_upgrades_tab() -> void:
	for child in upgrades_list.get_children():
		child.queue_free()

	var defs: Array[Dictionary] = combat_manager.get_in_run_upgrade_defs()
	for u in defs:
		var cost: BigNumber = u["cost"]
		var can_afford: bool = combat_manager.run_gold.gte(cost) and combat_manager.run_active and not combat_manager.paused_for_modal
		var row := PanelContainer.new()
		row.add_theme_stylebox_override("panel", _make_box(Color("#151024"), Color("#3c3061"), 1, 6))

		var hbox := HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 8)
		row.add_child(hbox)

		var tv := VBoxContainer.new()
		tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hbox.add_child(tv)

		var n_lbl := Label.new()
		n_lbl.text = str(u["name"])
		n_lbl.add_theme_color_override("font_color", Color("#ffe159"))
		n_lbl.add_theme_font_size_override("font_size", 12)
		tv.add_child(n_lbl)

		var d_lbl := Label.new()
		d_lbl.text = str(u["desc"])
		d_lbl.add_theme_color_override("font_color", Color("#bdb4d6"))
		d_lbl.add_theme_font_size_override("font_size", 11)
		tv.add_child(d_lbl)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(96, 34)
		btn.text = "%s G" % cost.format()
		btn.disabled = not can_afford
		_style_button(btn, Color("#3d2a18"), Color("#ffd447"), Color("#fff0a8"))
		var uid: String = str(u["id"])
		btn.pressed.connect(func() -> void:
			if combat_manager.buy_in_run_upgrade(uid):
				_refresh_top_bar()
				_refresh_multiplier_and_stats()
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
	arch_lbl.add_theme_font_size_override("font_size", 12)
	arch_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	synergies_panel.add_child(arch_lbl)

	for syn_type in [
		GameData.SynergyType.PLASMA_EXPLOSION,
		GameData.SynergyType.FROZEN_FOREST,
		GameData.SynergyType.WILDFIRE,
		GameData.SynergyType.SHATTER
	]:
		var syn: Dictionary = GameData.SYNERGIES[syn_type]
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _make_box(Color("#151024"), syn["color"], 1, 6))

		var hbox := HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 8)
		card.add_child(hbox)

		var icon := TextureRect.new()
		icon.custom_minimum_size = Vector2(26, 26)
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.texture = AssetRegistry.get_synergy_texture(str(syn["id"]))
		hbox.add_child(icon)

		var lbl := Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.text = str(syn["desc"])
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.add_theme_color_override("font_color", Color("#e6dff7"))
		lbl.add_theme_font_size_override("font_size", 11)
		hbox.add_child(lbl)

		synergies_panel.add_child(card)


func _refresh_log_tab() -> void:
	for child in combat_log_list.get_children():
		child.queue_free()

	for idx in range(_log_entries.size() - 1, -1, -1):
		var entry: Dictionary = _log_entries[idx]
		var lbl := Label.new()
		lbl.text = str(entry["msg"])
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.add_theme_color_override("font_color", entry["col"])
		lbl.add_theme_font_size_override("font_size", 11)
		combat_log_list.add_child(lbl)


# --- Signal Handlers, VFX & Floating Popups ---

func _on_run_started(_cid: String, _asc: int) -> void:
	_log_entries.clear()
	_refresh_all_hud()


func _on_wave_started(_wave_num: int, _enemies: Array) -> void:
	_refresh_all_hud()
	_spawn_floating_popup("WAVE %d!" % _wave_num, Vector2(140, 220), Color("#d99cff"), 18)


func _on_enemy_damaged(_uid: int, damage: BigNumber, element: int, is_crit: bool, source: String) -> void:
	if source.begins_with("DOT_") and _rng.randf() > 0.35:
		return
	var col: Color = GameData.ELEMENTS[element]["color"] if GameData.ELEMENTS.has(element) else Color("#ffffff")
	if is_crit:
		col = Color("#ffe159")
	var txt: String = "%s%s" % [damage.format(1), "!" if is_crit else ""]
	var pos := Vector2(_rng.randf_range(40.0, 240.0), _rng.randf_range(70.0, 240.0))
	_spawn_floating_popup(txt, pos, col, 15 if is_crit else 12)


func _on_enemy_killed(enemy_data: Dictionary) -> void:
	_add_vfx_burst(Vector2(_rng.randf_range(60.0, 220.0), _rng.randf_range(80.0, 260.0)), Color("#ff8329"), 28.0, 0.35)
	_on_combat_log_event("Slain: %s" % str(enemy_data["name"]), Color("#6cff9c"))
	_refresh_enemies_list()


func _on_enemy_action_triggered(enemy_data: Dictionary, action_summary: String) -> void:
	_shake_intensity = maxf(_shake_intensity, 6.5)
	_spawn_floating_popup("ENEMY STRIKE!", Vector2(140, 140), Color("#ff4769"), 16)
	_add_vfx_burst(Vector2(140, 280), Color("#ff3859"), 55.0, 0.45)
	_refresh_enemies_list()
	_refresh_board_status_banner()


func _on_enemy_interrupted(_delay_added: int, reason: String) -> void:
	_shake_intensity = maxf(_shake_intensity, 4.5)
	_spawn_floating_popup(reason, Vector2(140, 180), Color("#3ce6ff"), 18)
	_add_vfx_burst(Vector2(140, 180), Color("#3ce6ff"), 60.0, 0.40)


func _on_clutch_triggered(bonus_dmg: BigNumber) -> void:
	_shake_intensity = maxf(_shake_intensity, 7.5)
	_spawn_floating_popup("CLUTCH! +%s" % bonus_dmg.format(), Vector2(140, 120), Color("#ffe159"), 20)
	_add_vfx_burst(Vector2(140, 260), Color("#ffe159"), 70.0, 0.45)


func _on_boss_phase_changed(_enemy: Dictionary, phase_name: String) -> void:
	_shake_intensity = maxf(_shake_intensity, 8.0)
	_spawn_floating_popup(phase_name, Vector2(140, 95), Color("#ff59c7"), 16)
	_refresh_enemies_list()


func _on_board_lines_cleared(clear_data: Dictionary) -> void:
	var line_count: int = int(clear_data.get("line_count", 0))
	if line_count <= 0:
		return
	var combo: int = max(0, int(clear_data.get("combo", 0)))
	if line_count >= 4:
		_shake_intensity = maxf(_shake_intensity, 6.0)
		_spawn_floating_popup("TETRIS!", Vector2(140, 260), Color("#3ce6ff"), 20)
	elif bool(clear_data.get("is_t_spin", false)):
		_shake_intensity = maxf(_shake_intensity, 5.0)
		_spawn_floating_popup("T-SPIN!", Vector2(140, 260), Color("#b85cff"), 18)
	elif combo > 0:
		_spawn_floating_popup("COMBO x%d" % (combo + 1), Vector2(140, 290), Color("#ffd447"), 14)

	for r in clear_data.get("rows", []):
		var vy: float = float(int(r) - TetrisBoard.BUFFER_ROWS) * float(tetris_board.cell_size) + 14.0
		_add_vfx_beam(Vector2(0, vy), Vector2(280, vy), Color("#ffffff"), 0.25)

	_refresh_multiplier_and_stats()


func _on_board_interference_applied(effect_name: String, _details: Dictionary) -> void:
	_shake_intensity = maxf(_shake_intensity, 4.0)
	_spawn_floating_popup(effect_name.to_upper().replace("_", " "), Vector2(140, 320), Color("#ff6b84"), 13)
	next_preview.queue_redraw()
	_refresh_board_status_banner()


func _on_weapon_fired(piece_id: String, _hit_events: Array, vfx_data: Dictionary) -> void:
	var elem: int = int(vfx_data.get("element", GameData.Element.NONE))
	var col: Color = GameData.ELEMENTS[elem]["color"] if GameData.ELEMENTS.has(elem) else GameData.PIECE_COLORS.get(piece_id, Color.WHITE)
	if piece_id == "I":
		var y_pos: float = _rng.randf_range(60.0, 480.0)
		_add_vfx_beam(Vector2(10, y_pos), Vector2(270, y_pos), col, 0.22)
	elif piece_id == "Z":
		var p1 := Vector2(_rng.randf_range(30.0, 120.0), _rng.randf_range(100.0, 440.0))
		var p2 := Vector2(_rng.randf_range(160.0, 260.0), _rng.randf_range(80.0, 420.0))
		_add_vfx_beam(p1, p2, Color("#ffe138"), 0.18)
	else:
		var center := Vector2(_rng.randf_range(40.0, 240.0), _rng.randf_range(80.0, 440.0))
		_add_vfx_burst(center, col, 32.0 if bool(vfx_data.get("evolved", false)) else 20.0, 0.24)


func _on_synergy_triggered(_syn_type: int, _targets: Array, vfx_data: Dictionary) -> void:
	var col: Color = vfx_data.get("color", Color("#ff59c7"))
	var syn_name: String = str(vfx_data.get("name", "SYNERGY"))
	_spawn_floating_popup(syn_name.to_upper() + "!", Vector2(140, 200), col, 17)
	_add_vfx_burst(Vector2(140, 280), col, 64.0, 0.40)
	_refresh_multiplier_and_stats()


func _on_combat_log_event(message: String, color: Color) -> void:
	_log_entries.append({"msg": message, "col": color})
	if _log_entries.size() > 36:
		_log_entries.remove_at(0)
	if _active_right_tab == "log":
		_refresh_log_tab()


func _add_vfx_burst(pos: Vector2, col: Color, max_r: float, dur: float) -> void:
	_vfx_items.append({"kind": "burst", "pos": pos, "color": col, "radius": max_r, "duration": dur, "age": 0.0})


func _add_vfx_beam(from_p: Vector2, to_p: Vector2, col: Color, dur: float) -> void:
	_vfx_items.append({"kind": "beam", "from": from_p, "to": to_p, "color": col, "duration": dur, "age": 0.0})


func _on_draw_vfx() -> void:
	for item in _vfx_items:
		var t: float = clampf(float(item["age"]) / float(item["duration"]), 0.0, 1.0)
		var alpha: float = 1.0 - t
		var col: Color = item["color"]
		col.a = alpha
		if item["kind"] == "burst":
			var r: float = lerpf(4.0, float(item["radius"]), t)
			vfx_layer.draw_arc(item["pos"], r, 0.0, TAU, 16, col, 3.0)
			vfx_layer.draw_rect(Rect2(item["pos"] - Vector2(4, 4), Vector2(8, 8)), col, true)
		elif item["kind"] == "beam":
			vfx_layer.draw_line(item["from"], item["to"], col, 4.0 * alpha + 1.0)


func _spawn_floating_popup(text_val: String, local_pos: Vector2, col: Color, font_sz: int = 14) -> void:
	var lbl := Label.new()
	lbl.text = text_val
	lbl.position = local_pos - Vector2(60.0, 12.0)
	lbl.custom_minimum_size = Vector2(120, 24)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_color_override("font_outline_color", Color("#141020"))
	lbl.add_theme_constant_override("outline_size", 3)
	lbl.add_theme_font_size_override("font_size", font_sz)
	popup_layer.add_child(lbl)

	var tw: Tween = create_tween()
	tw.set_parallel(true)
	tw.tween_property(lbl, "position:y", lbl.position.y - 38.0, 0.72).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.72).set_delay(0.15)
	tw.chain().tween_callback(lbl.queue_free)


# --- Hold & Next Queue Pixel Previews ---

func _on_draw_hold_preview() -> void:
	var sz: Vector2 = hold_preview.size
	hold_preview.draw_rect(Rect2(Vector2.ZERO, sz), Color("#0e0b18"), true)
	if tetris_board.hold_piece_id.is_empty():
		return
	_draw_mini_tetromino(hold_preview, tetris_board.hold_piece_id, tetris_board.hold_piece_element, sz * 0.5, 13.0, false)


func _on_draw_next_preview() -> void:
	var sz: Vector2 = next_preview.size
	next_preview.draw_rect(Rect2(Vector2.ZERO, sz), Color("#0e0b18"), true)
	var queue: Array[Dictionary] = tetris_board.next_queue
	var slot_h: float = sz.y / 4.0
	for i in range(min(4, queue.size())):
		var item: Dictionary = queue[i]
		var center := Vector2(sz.x * 0.5, slot_h * (float(i) + 0.5))
		_draw_mini_tetromino(next_preview, str(item["id"]), int(item["element"]), center, 11.0, bool(item.get("mimicked", false)))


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
	draft_modal_overlay.visible = true
	draft_reroll_btn.text = "REROLL DRAFT (%d left)" % rerolls_left
	draft_reroll_btn.disabled = rerolls_left <= 0

	for child in draft_cards_row.get_children():
		child.queue_free()

	for idx in range(options.size()):
		var opt: Dictionary = options[idx]
		var kind: String = str(opt.get("kind", ""))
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
	_pause_open = not _pause_open
	pause_modal_overlay.visible = _pause_open
	combat_manager.paused_for_modal = _pause_open
	tetris_board.board_paused = _pause_open


func _on_toggle_touch() -> void:
	_touch_visible = not _touch_visible
	touch_controls_bar.visible = _touch_visible
	touch_toggle_btn.text = "Touch: ON" if _touch_visible else "Touch: OFF"


func _on_toggle_mute() -> void:
	SfxSynth.toggle_mute()
	_refresh_top_bar()


func _on_extract_pressed() -> void:
	if combat_manager.current_wave >= 10:
		combat_manager.end_run(true)


func _on_run_ended(summary: Dictionary) -> void:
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

	var can_p: bool = SaveManager.can_prestige()
	var pending: BigNumber = SaveManager.calculate_pending_void_shards()
	run_end_prestige_btn.disabled = not can_p
	run_end_prestige_btn.text = "ABYSSAL REBIRTH (+%s Shards)" % pending.format() if can_p else "PRESTIGE (REACH W5)"


func _on_run_end_prestige() -> void:
	if not SaveManager.can_prestige():
		return
	var gained: BigNumber = SaveManager.perform_prestige_rebirth()
	if gained.gte(BigNumber.one()):
		SfxSynth.play_prestige_fanfare()
		run_end_prestige_btn.disabled = true
		run_end_prestige_btn.text = "REBIRTHED! (+%s Void Shards)" % gained.format()


func _go_to_main_menu() -> void:
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
