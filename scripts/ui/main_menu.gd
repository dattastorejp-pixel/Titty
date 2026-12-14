extends Control

## MainMenu Controller
## Manages Character Select, Ascension/Danger selection, Meta-Progression
## (Attributes, Research Lab, Abyssal Rebirth Prestige & Blessings),
## Audio Mute, and the Art Prompts & Asset Status modal.

@onready var gold_label: Label = %GoldLabel
@onready var research_label: Label = %ResearchLabel
@onready var void_shard_label: Label = %VoidShardLabel
@onready var best_run_label: Label = %BestRunLabel
@onready var mute_button: Button = %MuteButton
@onready var asset_status_button: Button = %AssetStatusButton

@onready var gold_icon: TextureRect = %GoldIcon
@onready var research_icon: TextureRect = %ResearchIcon
@onready var void_shard_icon: TextureRect = %VoidShardIcon

@onready var character_grid: GridContainer = %CharacterGrid
@onready var hero_portrait: TextureRect = %HeroPortrait
@onready var hero_name_label: Label = %HeroNameLabel
@onready var hero_archetype_label: Label = %HeroArchetypeLabel
@onready var hero_weapon_icon: TextureRect = %HeroWeaponIcon
@onready var hero_weapon_label: Label = %HeroWeaponLabel
@onready var hero_passive_label: Label = %HeroPassiveLabel
@onready var hero_multipliers_label: Label = %HeroMultipliersLabel

@onready var ascension_dec_btn: Button = %AscensionDecBtn
@onready var ascension_inc_btn: Button = %AscensionIncBtn
@onready var ascension_title_label: Label = %AscensionTitleLabel
@onready var ascension_summary_label: Label = %AscensionSummaryLabel
@onready var start_descent_btn: Button = %StartDescentBtn

@onready var tab_attributes_btn: Button = %TabAttributesBtn
@onready var tab_research_btn: Button = %TabResearchBtn
@onready var tab_prestige_btn: Button = %TabPrestigeBtn
@onready var attributes_list: VBoxContainer = %AttributesList
@onready var research_list: VBoxContainer = %ResearchList
@onready var prestige_container: VBoxContainer = %PrestigeContainer
@onready var prestige_stats_label: Label = %PrestigeStatsLabel
@onready var pending_shards_label: Label = %PendingShardsLabel
@onready var perform_rebirth_btn: Button = %PerformRebirthBtn
@onready var blessings_list: VBoxContainer = %BlessingsList

@onready var asset_modal_overlay: ColorRect = %AssetModalOverlay
@onready var asset_summary_label: Label = %AssetSummaryLabel
@onready var asset_report_list: VBoxContainer = %AssetReportList
@onready var asset_filter_all_btn: Button = %AssetFilterAllBtn
@onready var asset_filter_disk_btn: Button = %AssetFilterDiskBtn
@onready var asset_filter_proc_btn: Button = %AssetFilterProcBtn
@onready var close_asset_modal_btn: Button = %CloseAssetModalBtn

@onready var prestige_confirm_overlay: ColorRect = %PrestigeConfirmOverlay
@onready var prestige_confirm_desc: Label = %PrestigeConfirmDesc
@onready var prestige_cancel_btn: Button = %PrestigeCancelBtn
@onready var prestige_confirm_btn: Button = %PrestigeConfirmBtn

var _active_meta_tab: String = "attributes"
var _asset_filter_mode: String = "all"


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_apply_pixel_theme_styles()
	_bind_signals()
	_load_static_icons()
	_switch_meta_tab("attributes")
	_refresh_all()


func _bind_signals() -> void:
	SaveManager.save_updated.connect(_refresh_all)
	SaveManager.prestige_completed.connect(_on_prestige_completed)

	mute_button.pressed.connect(_on_mute_pressed)
	asset_status_button.pressed.connect(_on_open_asset_modal)
	close_asset_modal_btn.pressed.connect(func() -> void: asset_modal_overlay.visible = false)

	asset_filter_all_btn.pressed.connect(func() -> void: _set_asset_filter("all"))
	asset_filter_disk_btn.pressed.connect(func() -> void: _set_asset_filter("disk"))
	asset_filter_proc_btn.pressed.connect(func() -> void: _set_asset_filter("proc"))

	ascension_dec_btn.pressed.connect(func() -> void: _change_ascension(-1))
	ascension_inc_btn.pressed.connect(func() -> void: _change_ascension(1))
	start_descent_btn.pressed.connect(_on_start_descent_pressed)

	tab_attributes_btn.pressed.connect(func() -> void: _switch_meta_tab("attributes"))
	tab_research_btn.pressed.connect(func() -> void: _switch_meta_tab("research"))
	tab_prestige_btn.pressed.connect(func() -> void: _switch_meta_tab("prestige"))

	perform_rebirth_btn.pressed.connect(_on_perform_rebirth_pressed)
	prestige_cancel_btn.pressed.connect(func() -> void: prestige_confirm_overlay.visible = false)
	prestige_confirm_btn.pressed.connect(_on_confirm_prestige_pressed)


func _load_static_icons() -> void:
	gold_icon.texture = AssetRegistry.get_ui_texture("gold")
	research_icon.texture = AssetRegistry.get_ui_texture("research")
	void_shard_icon.texture = AssetRegistry.get_ui_texture("prestige")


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
	btn.add_theme_stylebox_override("normal", _make_box(bg, border, 2, 8))
	btn.add_theme_stylebox_override("hover", _make_box(bg.lightened(0.12), border.lightened(0.2), 2, 8))
	btn.add_theme_stylebox_override("pressed", _make_box(bg.darkened(0.15), Color("#ffd447"), 2, 8))
	btn.add_theme_stylebox_override("disabled", _make_box(Color("#151124"), Color("#2c2545"), 2, 8))
	btn.add_theme_color_override("font_color", text_col)
	btn.add_theme_color_override("font_hover_color", Color("#ffffff"))
	btn.add_theme_color_override("font_disabled_color", Color("#6a6185"))


func _apply_pixel_theme_styles() -> void:
	var panel_nodes: Array[String] = [
		"%HeaderPanel", "%DescentPanel", "%MetaPanel", "%SelectedHeroBanner",
		"%AscensionBox", "%PrestigeBanner", "%AssetModalPanel", "%PrestigeConfirmPanel"
	]
	for p_name in panel_nodes:
		var node: PanelContainer = get_node_or_null(p_name) as PanelContainer
		if node != null:
			var is_modal: bool = (p_name == "%AssetModalPanel" or p_name == "%PrestigeConfirmPanel" or p_name == "%PrestigeBanner")
			var border_col: Color = Color("#a85cff") if is_modal else Color("#4b3b75")
			node.add_theme_stylebox_override("panel", _make_box(Color("#181329"), border_col, 3 if is_modal else 2, 10))

	_style_button(start_descent_btn, Color("#6b263c"), Color("#ffd447"), Color("#fff4c7"))
	_style_button(mute_button, Color("#221b3b"), Color("#4b3b75"))
	_style_button(asset_status_button, Color("#221b3b"), Color("#3ce6ff"), Color("#c4f9ff"))
	_style_button(ascension_dec_btn, Color("#221b3b"), Color("#4b3b75"))
	_style_button(ascension_inc_btn, Color("#221b3b"), Color("#4b3b75"))
	_style_button(perform_rebirth_btn, Color("#4c1e66"), Color("#ff59c7"), Color("#ffe6fb"))
	_style_button(close_asset_modal_btn, Color("#3a1b33"), Color("#ff4769"))
	_style_button(prestige_cancel_btn, Color("#221b3b"), Color("#4b3b75"))
	_style_button(prestige_confirm_btn, Color("#5c1c6e"), Color("#ffd447"), Color("#fff7d6"))


func _refresh_all() -> void:
	_refresh_header()
	_refresh_character_grid()
	_refresh_selected_hero_banner()
	_refresh_ascension_panel()
	_refresh_meta_tabs()


func _refresh_header() -> void:
	gold_label.text = SaveManager.gold.format()
	research_label.text = "%s RP" % SaveManager.research_points.format()
	void_shard_label.text = "%s Shards" % SaveManager.void_shards.format()
	best_run_label.text = "Best Wave: %d  |  Ascension: %d  |  Rebirths: %d" % [
		SaveManager.highest_wave_reached,
		SaveManager.highest_ascension_unlocked,
		SaveManager.prestige_count
	]
	mute_button.text = "SFX: OFF" if SfxSynth.is_muted() else "SFX: ON"


func _refresh_character_grid() -> void:
	for child in character_grid.get_children():
		child.queue_free()

	var order: Array[String] = ["ignis", "vex", "mirella", "oakhaven"]
	for char_id in order:
		var def: Dictionary = GameData.get_character_data(char_id)
		var unlocked: bool = SaveManager.is_character_unlocked(char_id)
		var is_selected: bool = (SaveManager.selected_character == char_id)
		var cost_bn: BigNumber = BigNumber.from_float(float(def["unlock_cost_gold"]))
		var can_afford: bool = SaveManager.gold.gte(cost_bn)
		var accent: Color = def.get("accent_color", Color("#ffd447"))

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var border_col: Color = Color("#ffd447") if is_selected else (accent if unlocked else Color("#3c3259"))
		var bg_col: Color = Color("#281f47") if is_selected else Color("#151124")
		card.add_theme_stylebox_override("panel", _make_box(bg_col, border_col, 3 if is_selected else 2, 8))

		var hbox := HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 10)
		card.add_child(hbox)

		var portrait := TextureRect.new()
		portrait.custom_minimum_size = Vector2(48, 48)
		portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		portrait.texture = AssetRegistry.get_character_texture(char_id)
		if not unlocked:
			portrait.modulate = Color(0.45, 0.45, 0.55, 1.0)
		hbox.add_child(portrait)

		var info_v := VBoxContainer.new()
		info_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_v.add_theme_constant_override("separation", 3)
		hbox.add_child(info_v)

		var name_lbl := Label.new()
		name_lbl.text = str(def["name"])
		name_lbl.add_theme_color_override("font_color", accent if unlocked else Color("#9e94ba"))
		name_lbl.add_theme_font_size_override("font_size", 14)
		info_v.add_child(name_lbl)

		var sub_lbl := Label.new()
		sub_lbl.text = "%s  •  Weapon: %s" % [str(def["title"]), str(def["starting_weapon"])]
		sub_lbl.add_theme_color_override("font_color", Color("#b8aed4"))
		sub_lbl.add_theme_font_size_override("font_size", 11)
		info_v.add_child(sub_lbl)

		var action_btn := Button.new()
		action_btn.custom_minimum_size = Vector2(0, 26)
		if is_selected:
			action_btn.text = "SELECTED"
			action_btn.disabled = true
			_style_button(action_btn, Color("#3e2e66"), Color("#ffd447"), Color("#ffd447"))
		elif unlocked:
			action_btn.text = "SELECT HERO"
			_style_button(action_btn, Color("#241b40"), accent, Color("#ffffff"))
		else:
			action_btn.text = "UNLOCK (%s G)" % cost_bn.format()
			action_btn.disabled = not can_afford
			_style_button(action_btn, Color("#402a1a"), Color("#ffd447"), Color("#ffe159"))

		action_btn.pressed.connect(func() -> void: _on_character_action(char_id))
		info_v.add_child(action_btn)

		character_grid.add_child(card)


func _refresh_selected_hero_banner() -> void:
	var cid: String = SaveManager.selected_character
	var def: Dictionary = GameData.get_character_data(cid)
	var accent: Color = def.get("accent_color", Color("#ffd447"))
	var start_w: String = str(def["starting_weapon"])
	var w_def: Dictionary = GameData.WEAPONS.get(start_w, GameData.WEAPONS["T"])

	hero_portrait.texture = AssetRegistry.get_character_texture(cid)
	hero_name_label.text = "%s — %s" % [str(def["name"]), str(def["title"])]
	hero_name_label.add_theme_color_override("font_color", accent)

	var arch_name: String = "Versatile Guardian"
	match int(def["archetype"]):
		GameData.BuildArchetype.INFERNO:
			arch_name = "Archetype: INFERNO"
		GameData.BuildArchetype.COMBO:
			arch_name = "Archetype: COMBO"
		GameData.BuildArchetype.NECROMANCER:
			arch_name = "Archetype: NECROMANCER"
	hero_archetype_label.text = "%s  |  Base HP: %d" % [arch_name, int(def["base_hp"])]

	hero_weapon_icon.texture = AssetRegistry.get_weapon_texture(start_w)
	hero_weapon_label.text = "Starting Weapon [%s]: %s" % [start_w, str(w_def["name"])]
	hero_passive_label.text = "%s: %s" % [str(def["passive_name"]), str(def["passive_desc"])]

	var mults: Dictionary = SaveManager.get_total_multipliers()
	hero_multipliers_label.text = "Active Meta Power:  DMG x%s   |   HP x%s   |   Gold/RP x%s   |   Atk Spd %.0f%%" % [
		mults["damage_mult"].format(),
		mults["hp_mult"].format(),
		mults["gold_mult"].format(),
		float(mults["attack_speed_mult"]) * 100.0
	]


func _refresh_ascension_panel() -> void:
	var asc: int = SaveManager.selected_ascension
	var max_unlocked: int = SaveManager.highest_ascension_unlocked
	var mods: Dictionary = GameData.get_ascension_modifiers(asc)

	ascension_title_label.text = "%s  (Unlocked: %d / %d)" % [str(mods["title"]), max_unlocked, GameData.MAX_ASCENSION_LEVEL]
	ascension_summary_label.text = "%s\nBeat Wave 10 Boss (or reach Wave 10) at your highest Ascension to unlock the next tier." % str(mods["summary"])
	ascension_dec_btn.disabled = asc <= 0
	ascension_inc_btn.disabled = asc >= max_unlocked


func _switch_meta_tab(tab_id: String) -> void:
	_active_meta_tab = tab_id
	attributes_list.visible = (tab_id == "attributes")
	research_list.visible = (tab_id == "research")
	prestige_container.visible = (tab_id == "prestige")

	_style_button(
		tab_attributes_btn,
		Color("#312554") if tab_id == "attributes" else Color("#19132b"),
		Color("#ffd447") if tab_id == "attributes" else Color("#4b3b75")
	)
	_style_button(
		tab_research_btn,
		Color("#1e3154") if tab_id == "research" else Color("#19132b"),
		Color("#3ce6ff") if tab_id == "research" else Color("#4b3b75")
	)
	_style_button(
		tab_prestige_btn,
		Color("#3d1c54") if tab_id == "prestige" else Color("#19132b"),
		Color("#ff59c7") if tab_id == "prestige" else Color("#4b3b75")
	)
	_refresh_meta_tabs()


func _refresh_meta_tabs() -> void:
	_populate_attributes_list()
	_populate_research_list()
	_populate_prestige_tab()


func _populate_attributes_list() -> void:
	for child in attributes_list.get_children():
		child.queue_free()

	var order: Array[String] = ["attack", "vitality", "fortune", "engineering", "mastery"]
	for attr_id in order:
		var def: Dictionary = GameData.META_ATTRIBUTES[attr_id]
		var lvl: int = SaveManager.get_attribute_level(attr_id)
		var max_lvl: int = int(def["max_level"])
		var cost: BigNumber = GameData.get_meta_attribute_cost(attr_id, lvl)
		var can_buy: bool = SaveManager.can_upgrade_attribute(attr_id)

		var row_panel := PanelContainer.new()
		row_panel.add_theme_stylebox_override("panel", _make_box(Color("#151124"), Color("#3e3163"), 2, 8))

		var hbox := HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 10)
		row_panel.add_child(hbox)

		var text_v := VBoxContainer.new()
		text_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text_v.add_theme_constant_override("separation", 2)
		hbox.add_child(text_v)

		var title_lbl := Label.new()
		title_lbl.text = "%s   [Lv. %d / %d]" % [str(def["name"]), lvl, max_lvl]
		title_lbl.add_theme_color_override("font_color", Color("#ffd447"))
		title_lbl.add_theme_font_size_override("font_size", 14)
		text_v.add_child(title_lbl)

		var desc_lbl := Label.new()
		desc_lbl.text = str(def["desc"])
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_lbl.add_theme_color_override("font_color", Color("#c6bddb"))
		desc_lbl.add_theme_font_size_override("font_size", 12)
		text_v.add_child(desc_lbl)

		var buy_btn := Button.new()
		buy_btn.custom_minimum_size = Vector2(148, 40)
		if lvl >= max_lvl:
			buy_btn.text = "MAXED"
			buy_btn.disabled = true
			_style_button(buy_btn, Color("#24332a"), Color("#4be37b"), Color("#6cff9c"))
		else:
			buy_btn.text = "UPGRADE\n%s Gold" % cost.format()
			buy_btn.disabled = not can_buy
			_style_button(buy_btn, Color("#3d2b18"), Color("#ffd447"), Color("#fff0a8"))

		buy_btn.pressed.connect(func() -> void:
			if SaveManager.upgrade_meta_attribute(attr_id):
				SfxSynth.play_upgrade_fanfare()
		)
		hbox.add_child(buy_btn)
		attributes_list.add_child(row_panel)


func _populate_research_list() -> void:
	for child in research_list.get_children():
		child.queue_free()

	var order: Array[String] = [
		"unlock_synergies",
		"unlock_tile_mutations",
		"unlock_starting_relic",
		"unlock_extra_draft_reroll",
		"unlock_auto_cleanse",
		"unlock_inferno_nova",
		"unlock_combo_overdrive",
		"unlock_necromancer_legion",
		"unlock_ascension_boost"
	]

	for node_id in order:
		var def: Dictionary = GameData.RESEARCH_NODES[node_id]
		var unlocked: bool = SaveManager.has_research(node_id)
		var prereq: String = str(def.get("prereq", ""))
		var prereq_met: bool = prereq.is_empty() or SaveManager.has_research(prereq)
		var can_buy: bool = SaveManager.can_unlock_research(node_id)
		var cost_rp: BigNumber = BigNumber.from_float(float(def["cost_rp"]))

		var border_col: Color = Color("#4be37b") if unlocked else (Color("#3ce6ff") if prereq_met else Color("#342b4f"))
		var row_panel := PanelContainer.new()
		row_panel.add_theme_stylebox_override("panel", _make_box(Color("#151124"), border_col, 2, 8))

		var hbox := HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 10)
		row_panel.add_child(hbox)

		var text_v := VBoxContainer.new()
		text_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text_v.add_theme_constant_override("separation", 2)
		hbox.add_child(text_v)

		var title_lbl := Label.new()
		title_lbl.text = str(def["name"])
		title_lbl.add_theme_color_override("font_color", Color("#6cff9c") if unlocked else Color("#63e0ff"))
		title_lbl.add_theme_font_size_override("font_size", 14)
		text_v.add_child(title_lbl)

		var desc_text: String = str(def["desc"])
		if not prereq.is_empty() and not prereq_met:
			desc_text += "  [Requires: %s]" % str(GameData.RESEARCH_NODES[prereq]["name"])
		var desc_lbl := Label.new()
		desc_lbl.text = desc_text
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_lbl.add_theme_color_override("font_color", Color("#c6bddb"))
		desc_lbl.add_theme_font_size_override("font_size", 12)
		text_v.add_child(desc_lbl)

		var buy_btn := Button.new()
		buy_btn.custom_minimum_size = Vector2(148, 40)
		if unlocked:
			buy_btn.text = "UNLOCKED"
			buy_btn.disabled = true
			_style_button(buy_btn, Color("#1c3626"), Color("#4be37b"), Color("#8aff9e"))
		elif not prereq_met:
			buy_btn.text = "LOCKED"
			buy_btn.disabled = true
			_style_button(buy_btn, Color("#151124"), Color("#342b4f"))
		else:
			buy_btn.text = "RESEARCH\n%s RP" % cost_rp.format()
			buy_btn.disabled = not can_buy
			_style_button(buy_btn, Color("#172d4a"), Color("#3ce6ff"), Color("#c4f9ff"))

		buy_btn.pressed.connect(func() -> void:
			if SaveManager.unlock_research_node(node_id):
				SfxSynth.play_upgrade_fanfare()
		)
		hbox.add_child(buy_btn)
		research_list.add_child(row_panel)


func _populate_prestige_tab() -> void:
	var status: Dictionary = SaveManager.get_prestige_status()
	var pending: BigNumber = status["pending_shards"]
	var can_rebirth: bool = bool(status["eligible"])
	var reason: String = str(status["reason"])

	if reason == "below_wave_5":
		prestige_stats_label.text = "Unspent Void Shards: %s  (+10%% passive DMG & Economy per Shard)\nHighest Wave Reached: %d  •  Rebirths: %d  (Reach Wave 5 to unlock Abyssal Rebirth)" % [
			SaveManager.void_shards.format(),
			SaveManager.highest_wave_reached,
			SaveManager.prestige_count
		]
		pending_shards_label.text = "Pending Rebirth Yield:  +0 Void Shards  (Requires Wave 5+)"
		perform_rebirth_btn.disabled = true
		perform_rebirth_btn.text = "REACH WAVE 5 TO REBIRTH"
	elif reason == "need_more_progression":
		prestige_stats_label.text = "Unspent Void Shards: %s  (+10%% passive DMG & Economy per Shard)\nHighest Wave Reached: %d  •  Rebirths: %d  (Wave 5+ unlocked — advance further for new Shards)" % [
			SaveManager.void_shards.format(),
			SaveManager.highest_wave_reached,
			SaveManager.prestige_count
		]
		pending_shards_label.text = "Pending Rebirth Yield:  +0 Void Shards  (Need more Wave, Gold, Ascension, or Research progression)"
		perform_rebirth_btn.disabled = true
		perform_rebirth_btn.text = "NEED MORE PROGRESSION FOR SHARDS"
	else:
		prestige_stats_label.text = "Unspent Void Shards: %s  (+10%% passive DMG & Economy per Shard)\nHighest Wave Reached: %d  •  Rebirths: %d  (Ready to claim +%s Void Shards!)" % [
			SaveManager.void_shards.format(),
			SaveManager.highest_wave_reached,
			SaveManager.prestige_count,
			pending.format()
		]
		pending_shards_label.text = "Pending Rebirth Yield:  +%s Void Shards" % pending.format()
		perform_rebirth_btn.disabled = not can_rebirth
		perform_rebirth_btn.text = "PERFORM ABYSSAL REBIRTH (+%s Shards)" % pending.format()

	for child in blessings_list.get_children():
		child.queue_free()

	var order: Array[String] = ["void_might", "void_bastion", "void_avarice", "void_alchemy", "void_echo"]
	for b_id in order:
		var def: Dictionary = GameData.PRESTIGE_BLESSINGS[b_id]
		var lvl: int = SaveManager.get_prestige_blessing_level(b_id)
		var max_lvl: int = int(def["max_level"])
		var cost: BigNumber = GameData.get_prestige_blessing_cost(b_id, lvl)
		var can_buy: bool = SaveManager.can_upgrade_prestige_blessing(b_id)

		var row_panel := PanelContainer.new()
		row_panel.add_theme_stylebox_override("panel", _make_box(Color("#151124"), Color("#6d3899"), 2, 8))

		var hbox := HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 10)
		row_panel.add_child(hbox)

		var text_v := VBoxContainer.new()
		text_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text_v.add_theme_constant_override("separation", 2)
		hbox.add_child(text_v)

		var title_lbl := Label.new()
		title_lbl.text = "%s   [Rank %d / %d]" % [str(def["name"]), lvl, max_lvl]
		title_lbl.add_theme_color_override("font_color", Color("#ff87ff"))
		title_lbl.add_theme_font_size_override("font_size", 14)
		text_v.add_child(title_lbl)

		var desc_lbl := Label.new()
		desc_lbl.text = str(def["desc"])
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_lbl.add_theme_color_override("font_color", Color("#c6bddb"))
		desc_lbl.add_theme_font_size_override("font_size", 12)
		text_v.add_child(desc_lbl)

		var buy_btn := Button.new()
		buy_btn.custom_minimum_size = Vector2(148, 40)
		if lvl >= max_lvl:
			buy_btn.text = "MAXED"
			buy_btn.disabled = true
			_style_button(buy_btn, Color("#24332a"), Color("#4be37b"))
		else:
			buy_btn.text = "BLESS\n%s Shards" % cost.format()
			buy_btn.disabled = not can_buy
			_style_button(buy_btn, Color("#401a54"), Color("#ff59c7"), Color("#ffe6fb"))

		buy_btn.pressed.connect(func() -> void:
			if SaveManager.upgrade_prestige_blessing(b_id):
				SfxSynth.play_upgrade_fanfare()
		)
		hbox.add_child(buy_btn)
		blessings_list.add_child(row_panel)


func _on_character_action(char_id: String) -> void:
	var was_unlocked: bool = SaveManager.is_character_unlocked(char_id)
	if SaveManager.unlock_character(char_id):
		if was_unlocked:
			SfxSynth.play_hold()
		else:
			SfxSynth.play_upgrade_fanfare()


func _change_ascension(delta_val: int) -> void:
	var next_val: int = clampi(SaveManager.selected_ascension + delta_val, 0, SaveManager.highest_ascension_unlocked)
	if next_val != SaveManager.selected_ascension:
		SaveManager.selected_ascension = next_val
		SaveManager.save_game()
		SfxSynth.play_move()


func _on_mute_pressed() -> void:
	SfxSynth.toggle_mute()
	_refresh_header()


func _on_perform_rebirth_pressed() -> void:
	if not SaveManager.can_prestige():
		_populate_prestige_tab()
		return
	var pending: BigNumber = SaveManager.calculate_pending_void_shards()
	prestige_confirm_desc.text = "Abyssal Rebirth will grant +%s Void Shards!\n\nResets: Current Gold, Research Points, and Meta Attribute ranks.\nKeeps Forever: Void Shards, Prestige Blessings, Unlocked Heroes, Ascension tiers, and Research unlocks." % pending.format()
	prestige_confirm_btn.disabled = false
	prestige_confirm_overlay.visible = true


func _on_confirm_prestige_pressed() -> void:
	if not prestige_confirm_overlay.visible or prestige_confirm_btn.disabled:
		return
	prestige_confirm_btn.disabled = true
	prestige_confirm_overlay.visible = false
	var gained: BigNumber = SaveManager.perform_prestige_rebirth()
	if gained.gte(BigNumber.one()):
		SfxSynth.play_prestige_fanfare()
	_refresh_all()


func _on_prestige_completed(_shards_gained: BigNumber) -> void:
	_refresh_all()


func _on_start_descent_pressed() -> void:
	SfxSynth.play_clutch()
	get_tree().change_scene_to_file("res://scenes/game_run.tscn")


func _on_open_asset_modal() -> void:
	asset_modal_overlay.visible = true
	_set_asset_filter(_asset_filter_mode)


func _set_asset_filter(mode: String) -> void:
	_asset_filter_mode = mode
	_style_button(asset_filter_all_btn, Color("#312554") if mode == "all" else Color("#19132b"), Color("#ffd447") if mode == "all" else Color("#4b3b75"))
	_style_button(asset_filter_disk_btn, Color("#1e3d2b") if mode == "disk" else Color("#19132b"), Color("#4be37b") if mode == "disk" else Color("#4b3b75"))
	_style_button(asset_filter_proc_btn, Color("#242a4a") if mode == "proc" else Color("#19132b"), Color("#3ce6ff") if mode == "proc" else Color("#4b3b75"))
	_populate_asset_report()


func _populate_asset_report() -> void:
	for child in asset_report_list.get_children():
		child.queue_free()

	var report: Array[Dictionary] = AssetRegistry.get_asset_status_report()
	var disk_count: int = 0
	for entry in report:
		if bool(entry["is_disk_loaded"]):
			disk_count += 1

	asset_summary_label.text = "Loaded %d / %d PNGs from res://assets/generated/ — remaining %d sprites use crisp procedural pixel-art fallbacks. See ART_PROMPTS.md for generation prompts." % [
		disk_count,
		report.size(),
		report.size() - disk_count
	]

	for entry in report:
		var is_disk: bool = bool(entry["is_disk_loaded"])
		if _asset_filter_mode == "disk" and not is_disk:
			continue
		if _asset_filter_mode == "proc" and is_disk:
			continue

		var row := PanelContainer.new()
		row.add_theme_stylebox_override("panel", _make_box(Color("#130f21"), Color("#4be37b") if is_disk else Color("#362b57"), 1, 6))

		var hbox := HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 10)
		row.add_child(hbox)

		var preview := TextureRect.new()
		preview.custom_minimum_size = Vector2(28, 28)
		preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		preview.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		preview.texture = entry["texture"]
		hbox.add_child(preview)

		var path_lbl := Label.new()
		path_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		path_lbl.text = "%s  (%s)" % [str(entry["disk_path"]), str(entry["category"]).to_upper()]
		path_lbl.add_theme_color_override("font_color", Color("#ddd5ee"))
		path_lbl.add_theme_font_size_override("font_size", 12)
		hbox.add_child(path_lbl)

		var badge := Label.new()
		badge.text = "DISK PNG" if is_disk else "PROCEDURAL FALLBACK"
		badge.add_theme_color_override("font_color", Color("#6cff9c") if is_disk else Color("#63e0ff"))
		badge.add_theme_font_size_override("font_size", 12)
		hbox.add_child(badge)

		asset_report_list.add_child(row)
