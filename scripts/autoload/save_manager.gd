extends Node

## SaveManager Autoload
## Handles persistent progression in user://endless_descent_save.json,
## BigNumber currency storage, Meta Attribute upgrades, Research unlocks,
## Character & Ascension progression, and Abyssal Rebirth (Prestige).

signal save_updated
signal prestige_completed(shards_gained: BigNumber)

const SAVE_PATH: String = "user://endless_descent_save.json"
const SAVE_SCHEMA_VERSION: int = 1

# Currencies (stored via BigNumber)
var gold: BigNumber = BigNumber.zero()
var research_points: BigNumber = BigNumber.zero()
var void_shards: BigNumber = BigNumber.zero()
var lifetime_gold: BigNumber = BigNumber.zero()
var lifetime_damage: BigNumber = BigNumber.zero()

# Meta progression
var meta_attributes: Dictionary = {
	"attack": 0,
	"vitality": 0,
	"fortune": 0,
	"engineering": 0,
	"mastery": 0
}
var unlocked_research: Array[String] = []
var prestige_blessings: Dictionary = {
	"void_might": 0,
	"void_bastion": 0,
	"void_avarice": 0,
	"void_alchemy": 0,
	"void_echo": 0
}

# Unlocks & records
var unlocked_characters: Array[String] = ["ignis"]
var selected_character: String = "ignis"
var highest_ascension_unlocked: int = 0
var selected_ascension: int = 0
var highest_wave_reached: int = 0
var highest_score: BigNumber = BigNumber.zero()
var total_runs: int = 0
var total_kills: int = 0
var prestige_count: int = 0

# Progression checkpoint from last successful Abyssal Rebirth
var prestige_checkpoint: Dictionary = {
	"highest_wave": 0,
	"lifetime_gold": BigNumber.zero(),
	"highest_ascension": 0,
	"had_ascension_boost": false,
	"claimed_shards": BigNumber.zero()
}
var _prestige_in_progress: bool = false

# Player preferences
var settings: Dictionary = {
	"master_volume": 0.85,
	"sfx_volume": 0.90,
	"music_volume": 0.70,
	"screen_shake": true,
	"auto_touch_controls": true,
	"show_ghost_piece": true
}


func _ready() -> void:
	load_game()


func reset_to_defaults() -> void:
	gold = BigNumber.from_float(100.0) # Small starter purse
	research_points = BigNumber.zero()
	void_shards = BigNumber.zero()
	lifetime_gold = BigNumber.zero()
	lifetime_damage = BigNumber.zero()
	meta_attributes = {
		"attack": 0,
		"vitality": 0,
		"fortune": 0,
		"engineering": 0,
		"mastery": 0
	}
	unlocked_research.clear()
	prestige_blessings = {
		"void_might": 0,
		"void_bastion": 0,
		"void_avarice": 0,
		"void_alchemy": 0,
		"void_echo": 0
	}
	unlocked_characters = ["ignis"]
	selected_character = "ignis"
	highest_ascension_unlocked = 0
	selected_ascension = 0
	highest_wave_reached = 0
	highest_score = BigNumber.zero()
	total_runs = 0
	total_kills = 0
	prestige_count = 0
	prestige_checkpoint = {
		"highest_wave": 0,
		"lifetime_gold": BigNumber.zero(),
		"highest_ascension": 0,
		"had_ascension_boost": false,
		"claimed_shards": BigNumber.zero()
	}
	_prestige_in_progress = false


func save_game() -> bool:
	var payload: Dictionary = {
		"schema_version": SAVE_SCHEMA_VERSION,
		"currencies": {
			"gold": gold.to_dict(),
			"research_points": research_points.to_dict(),
			"void_shards": void_shards.to_dict(),
			"lifetime_gold": lifetime_gold.to_dict(),
			"lifetime_damage": lifetime_damage.to_dict()
		},
		"meta_attributes": meta_attributes.duplicate(true),
		"unlocked_research": unlocked_research.duplicate(),
		"prestige_blessings": prestige_blessings.duplicate(true),
		"unlocked_characters": unlocked_characters.duplicate(),
		"selected_character": selected_character,
		"highest_ascension_unlocked": highest_ascension_unlocked,
		"selected_ascension": selected_ascension,
		"highest_wave_reached": highest_wave_reached,
		"highest_score": highest_score.to_dict(),
		"total_runs": total_runs,
		"total_kills": total_kills,
		"prestige_count": prestige_count,
		"prestige_checkpoint": {
			"highest_wave": int(prestige_checkpoint.get("highest_wave", 0)),
			"lifetime_gold": (prestige_checkpoint.get("lifetime_gold", BigNumber.zero()) as BigNumber).to_dict(),
			"highest_ascension": int(prestige_checkpoint.get("highest_ascension", 0)),
			"had_ascension_boost": bool(prestige_checkpoint.get("had_ascension_boost", false)),
			"claimed_shards": (prestige_checkpoint.get("claimed_shards", BigNumber.zero()) as BigNumber).to_dict()
		},
		"settings": settings.duplicate(true)
	}

	var json_str: String = JSON.stringify(payload, "\t")
	var file: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_warning("SaveManager: Failed to open save file for writing at %s" % SAVE_PATH)
		return false
	file.store_string(json_str)
	file.close()
	save_updated.emit()
	return true


func load_game() -> void:
	reset_to_defaults()
	if not FileAccess.file_exists(SAVE_PATH):
		save_game()
		return

	var file: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return
	var raw: String = file.get_as_text()
	file.close()

	var parsed: Variant = JSON.parse_string(raw)
	if not (parsed is Dictionary):
		push_warning("SaveManager: Corrupt save JSON detected; restoring defaults.")
		save_game()
		return

	var data: Dictionary = parsed
	var currencies: Dictionary = data.get("currencies", {})
	if currencies.has("gold"):
		gold = BigNumber.from_dict(currencies["gold"])
	if currencies.has("research_points"):
		research_points = BigNumber.from_dict(currencies["research_points"])
	if currencies.has("void_shards"):
		void_shards = BigNumber.from_dict(currencies["void_shards"])
	if currencies.has("lifetime_gold"):
		lifetime_gold = BigNumber.from_dict(currencies["lifetime_gold"])
	if currencies.has("lifetime_damage"):
		lifetime_damage = BigNumber.from_dict(currencies["lifetime_damage"])

	var saved_attrs: Dictionary = data.get("meta_attributes", {})
	for key in meta_attributes.keys():
		if saved_attrs.has(key):
			meta_attributes[key] = int(saved_attrs[key])

	var saved_research: Array = data.get("unlocked_research", [])
	unlocked_research.clear()
	for node_id in saved_research:
		unlocked_research.append(str(node_id))

	var saved_blessings: Dictionary = data.get("prestige_blessings", {})
	for b_key in prestige_blessings.keys():
		if saved_blessings.has(b_key):
			prestige_blessings[b_key] = int(saved_blessings[b_key])

	var saved_chars: Array = data.get("unlocked_characters", ["ignis"])
	unlocked_characters.clear()
	for c_id in saved_chars:
		unlocked_characters.append(str(c_id))
	if not unlocked_characters.has("ignis"):
		unlocked_characters.append("ignis")

	selected_character = str(data.get("selected_character", "ignis"))
	if not unlocked_characters.has(selected_character):
		selected_character = "ignis"

	highest_ascension_unlocked = clampi(int(data.get("highest_ascension_unlocked", 0)), 0, GameData.MAX_ASCENSION_LEVEL)
	selected_ascension = clampi(int(data.get("selected_ascension", 0)), 0, highest_ascension_unlocked)
	highest_wave_reached = max(0, int(data.get("highest_wave_reached", 0)))
	if data.has("highest_score"):
		highest_score = BigNumber.from_dict(data["highest_score"])
	total_runs = max(0, int(data.get("total_runs", 0)))
	total_kills = max(0, int(data.get("total_kills", 0)))
	prestige_count = max(0, int(data.get("prestige_count", 0)))

	if data.has("prestige_checkpoint") and data["prestige_checkpoint"] is Dictionary:
		var cp: Dictionary = data["prestige_checkpoint"]
		var cp_gold := BigNumber.zero()
		if cp.has("lifetime_gold") and cp["lifetime_gold"] is Dictionary:
			cp_gold = BigNumber.from_dict(cp["lifetime_gold"])
			if cp_gold.is_negative():
				cp_gold = BigNumber.zero()
		var cp_claimed := BigNumber.zero()
		if cp.has("claimed_shards") and cp["claimed_shards"] is Dictionary:
			cp_claimed = BigNumber.from_dict(cp["claimed_shards"])
			if cp_claimed.is_negative():
				cp_claimed = BigNumber.zero()
		prestige_checkpoint = {
			"highest_wave": clampi(int(cp.get("highest_wave", 0)), 0, highest_wave_reached),
			"lifetime_gold": BigNumber.min_val(cp_gold, lifetime_gold),
			"highest_ascension": clampi(int(cp.get("highest_ascension", 0)), 0, highest_ascension_unlocked),
			"had_ascension_boost": bool(cp.get("had_ascension_boost", false)) and has_research("unlock_ascension_boost"),
			"claimed_shards": cp_claimed
		}
	elif prestige_count > 0:
		# Legacy save migration: player already rebirthed before checkpoint tracking existed.
		# Snapshot current permanent progression so prior rebirth progress cannot be re-claimed,
		# while any future progression beyond this state will earn new shards.
		prestige_checkpoint = {
			"highest_wave": highest_wave_reached,
			"lifetime_gold": lifetime_gold.duplicate_bn(),
			"highest_ascension": highest_ascension_unlocked,
			"had_ascension_boost": has_research("unlock_ascension_boost"),
			"claimed_shards": void_shards.duplicate_bn()
		}
	else:
		prestige_checkpoint = {
			"highest_wave": 0,
			"lifetime_gold": BigNumber.zero(),
			"highest_ascension": 0,
			"had_ascension_boost": false,
			"claimed_shards": BigNumber.zero()
		}

	var saved_settings: Dictionary = data.get("settings", {})
	for s_key in settings.keys():
		if saved_settings.has(s_key):
			settings[s_key] = saved_settings[s_key]

	save_updated.emit()


func get_attribute_level(attr_id: String) -> int:
	return int(meta_attributes.get(attr_id, 0))


func can_upgrade_attribute(attr_id: String) -> bool:
	var def: Dictionary = GameData.META_ATTRIBUTES.get(attr_id, {})
	if def.is_empty():
		return false
	var cur: int = get_attribute_level(attr_id)
	if cur >= int(def["max_level"]):
		return false
	var cost: BigNumber = GameData.get_meta_attribute_cost(attr_id, cur)
	return gold.gte(cost)


func upgrade_meta_attribute(attr_id: String) -> bool:
	if not can_upgrade_attribute(attr_id):
		return false
	var cur: int = get_attribute_level(attr_id)
	var cost: BigNumber = GameData.get_meta_attribute_cost(attr_id, cur)
	gold = gold.sub(cost)
	meta_attributes[attr_id] = cur + 1
	save_game()
	return true


func has_research(node_id: String) -> bool:
	return unlocked_research.has(node_id)


func can_unlock_research(node_id: String) -> bool:
	if has_research(node_id):
		return false
	var def: Dictionary = GameData.RESEARCH_NODES.get(node_id, {})
	if def.is_empty():
		return false
	var prereq: String = str(def.get("prereq", ""))
	if not prereq.is_empty() and not has_research(prereq):
		return false
	var cost: BigNumber = BigNumber.from_float(float(def["cost_rp"]))
	return research_points.gte(cost)


func unlock_research_node(node_id: String) -> bool:
	if not can_unlock_research(node_id):
		return false
	var def: Dictionary = GameData.RESEARCH_NODES[node_id]
	research_points = research_points.sub(BigNumber.from_float(float(def["cost_rp"])))
	unlocked_research.append(node_id)
	save_game()
	return true


func is_character_unlocked(char_id: String) -> bool:
	return unlocked_characters.has(char_id)


func unlock_character(char_id: String) -> bool:
	if is_character_unlocked(char_id):
		selected_character = char_id
		save_game()
		return true
	var char_def: Dictionary = GameData.CHARACTERS.get(char_id, {})
	if char_def.is_empty():
		return false
	var cost: BigNumber = BigNumber.from_float(float(char_def["unlock_cost_gold"]))
	if gold.lt(cost):
		return false
	gold = gold.sub(cost)
	unlocked_characters.append(char_id)
	selected_character = char_id
	save_game()
	return true


func get_prestige_blessing_level(blessing_id: String) -> int:
	return int(prestige_blessings.get(blessing_id, 0))


func can_upgrade_prestige_blessing(blessing_id: String) -> bool:
	var def: Dictionary = GameData.PRESTIGE_BLESSINGS.get(blessing_id, {})
	if def.is_empty():
		return false
	var cur: int = get_prestige_blessing_level(blessing_id)
	if cur >= int(def["max_level"]):
		return false
	var cost: BigNumber = GameData.get_prestige_blessing_cost(blessing_id, cur)
	return void_shards.gte(cost)


func upgrade_prestige_blessing(blessing_id: String) -> bool:
	if not can_upgrade_prestige_blessing(blessing_id):
		return false
	var cur: int = get_prestige_blessing_level(blessing_id)
	var cost: BigNumber = GameData.get_prestige_blessing_cost(blessing_id, cur)
	void_shards = void_shards.sub(cost)
	prestige_blessings[blessing_id] = cur + 1
	save_game()
	return true


func _big_log10(bn: BigNumber) -> float:
	if bn.is_zero() or bn.is_negative() or bn.exponent < 1:
		return 1.0
	return maxf(1.0, log(bn.mantissa) / log(10.0) + float(bn.exponent))


func _calculate_base_progression_value(wave: int, gold_bn: BigNumber, has_boost: bool, asc_level: int) -> float:
	if wave < 5:
		return 0.0
	var wave_factor: float = pow(float(wave) / 5.0, 1.45)
	var gold_log: float = _big_log10(gold_bn)
	var raw_val: float = wave_factor * gold_log * 0.5
	if has_boost:
		raw_val *= 2.0
	var asc_bonus: float = 1.0 + float(asc_level) * 0.25
	return raw_val * asc_bonus


func _has_new_progression_since_checkpoint() -> bool:
	var cp_wave: int = int(prestige_checkpoint.get("highest_wave", 0))
	var cp_gold: BigNumber = prestige_checkpoint.get("lifetime_gold", BigNumber.zero())
	var cp_asc: int = int(prestige_checkpoint.get("highest_ascension", 0))
	var cp_boost: bool = bool(prestige_checkpoint.get("had_ascension_boost", false))
	var has_boost: bool = has_research("unlock_ascension_boost")
	return (
		highest_wave_reached > cp_wave
		or lifetime_gold.gt(cp_gold)
		or highest_ascension_unlocked > cp_asc
		or (has_boost and not cp_boost)
	)


func _update_prestige_checkpoint(gained: BigNumber) -> void:
	var prev_claimed: BigNumber = prestige_checkpoint.get("claimed_shards", BigNumber.zero())
	prestige_checkpoint = {
		"highest_wave": highest_wave_reached,
		"lifetime_gold": lifetime_gold.duplicate_bn(),
		"highest_ascension": highest_ascension_unlocked,
		"had_ascension_boost": has_research("unlock_ascension_boost"),
		"claimed_shards": prev_claimed.add(gained)
	}


func calculate_pending_void_shards() -> BigNumber:
	# Requires reaching at least Wave 5 to unlock Abyssal Rebirth
	if highest_wave_reached < 5:
		return BigNumber.zero()

	var attr_sum: int = 0
	for key in meta_attributes.keys():
		attr_sum += int(meta_attributes[key])
	var attr_bonus: float = 1.0 + float(attr_sum) * 0.08

	var has_boost: bool = has_research("unlock_ascension_boost")
	var now_base: float = _calculate_base_progression_value(
		highest_wave_reached,
		lifetime_gold,
		has_boost,
		highest_ascension_unlocked
	)

	var cp_wave: int = int(prestige_checkpoint.get("highest_wave", 0))
	var cp_gold: BigNumber = prestige_checkpoint.get("lifetime_gold", BigNumber.zero())
	var cp_asc: int = int(prestige_checkpoint.get("highest_ascension", 0))
	var cp_boost: bool = bool(prestige_checkpoint.get("had_ascension_boost", false))
	var has_checkpoint: bool = (prestige_count > 0) or (cp_wave > 0) or cp_gold.gt(BigNumber.zero()) or (cp_asc > 0) or cp_boost

	if not has_checkpoint:
		return BigNumber.from_float(now_base * attr_bonus).floor_val()

	if not _has_new_progression_since_checkpoint():
		return BigNumber.zero()

	var cp_base: float = _calculate_base_progression_value(cp_wave, cp_gold, cp_boost, cp_asc)
	var delta_base: float = maxf(0.0, now_base - cp_base)
	if delta_base <= 0.0:
		return BigNumber.zero()

	return BigNumber.from_float(delta_base * attr_bonus).floor_val()


func get_prestige_status() -> Dictionary:
	var pending: BigNumber = calculate_pending_void_shards()
	var eligible: bool = pending.gte(BigNumber.one())
	var reason: String = "eligible"
	if highest_wave_reached < 5:
		reason = "below_wave_5"
	elif not eligible:
		reason = "need_more_progression"
	return {
		"eligible": eligible,
		"pending_shards": pending,
		"reason": reason,
		"highest_wave_reached": highest_wave_reached,
		"prestige_count": prestige_count
	}


func can_prestige() -> bool:
	return calculate_pending_void_shards().gte(BigNumber.one())


func perform_prestige_rebirth() -> BigNumber:
	if _prestige_in_progress:
		return BigNumber.zero()
	_prestige_in_progress = true

	var gained: BigNumber = calculate_pending_void_shards()
	if gained.lt(BigNumber.one()):
		_prestige_in_progress = false
		return BigNumber.zero()

	void_shards = void_shards.add(gained)
	prestige_count += 1
	_update_prestige_checkpoint(gained)

	# Reset transient run currencies & Meta Attributes while keeping Prestige Blessings,
	# Character unlocks, Ascension unlocks, Research unlocks, and lifetime stats.
	gold = BigNumber.from_float(100.0 + float(prestige_count) * 150.0)
	research_points = BigNumber.zero()
	for key in meta_attributes.keys():
		meta_attributes[key] = 0

	save_game()
	_prestige_in_progress = false
	prestige_completed.emit(gained)
	return gained


func get_total_multipliers() -> Dictionary:
	# Combines Meta Attributes + Prestige Blessings + Passive Void Shards bonus
	var atk_lvl: int = get_attribute_level("attack")
	var vit_lvl: int = get_attribute_level("vitality")
	var for_lvl: int = get_attribute_level("fortune")
	var eng_lvl: int = get_attribute_level("engineering")
	var mas_lvl: int = get_attribute_level("mastery")

	var void_might_lvl: int = get_prestige_blessing_level("void_might")
	var void_bastion_lvl: int = get_prestige_blessing_level("void_bastion")
	var void_avarice_lvl: int = get_prestige_blessing_level("void_avarice")
	var void_alchemy_lvl: int = get_prestige_blessing_level("void_alchemy")
	var void_echo_lvl: int = get_prestige_blessing_level("void_echo")

	# Each unspent Void Shard also grants +10% passive All-Damage & Economy
	var unspent_shard_mult: BigNumber = BigNumber.one().add(void_shards.mul_float(0.10))

	var dmg_mult: BigNumber = BigNumber.one() \
		.mul_float(1.0 + float(atk_lvl) * float(GameData.META_ATTRIBUTES["attack"]["bonus_per_level"])) \
		.mul_float(pow(1.0 + float(GameData.PRESTIGE_BLESSINGS["void_might"]["mult_per_level"]), float(void_might_lvl))) \
		.mul(unspent_shard_mult)

	var hp_mult: BigNumber = BigNumber.one() \
		.mul_float(1.0 + float(vit_lvl) * float(GameData.META_ATTRIBUTES["vitality"]["bonus_per_level"])) \
		.mul_float(pow(1.0 + float(GameData.PRESTIGE_BLESSINGS["void_bastion"]["mult_per_level"]), float(void_bastion_lvl)))

	var economy_mult: BigNumber = BigNumber.one() \
		.mul_float(1.0 + float(for_lvl) * float(GameData.META_ATTRIBUTES["fortune"]["bonus_per_level"])) \
		.mul_float(pow(1.0 + float(GameData.PRESTIGE_BLESSINGS["void_avarice"]["mult_per_level"]), float(void_avarice_lvl))) \
		.mul(unspent_shard_mult)

	var attack_speed_mult: float = 1.0 + float(eng_lvl) * float(GameData.META_ATTRIBUTES["engineering"]["bonus_per_level"])
	var aoe_mult: float = 1.0 + float(eng_lvl) * 0.05
	var mastery_mult: float = (1.0 + float(mas_lvl) * float(GameData.META_ATTRIBUTES["mastery"]["bonus_per_level"])) \
		* (1.0 + float(void_alchemy_lvl) * float(GameData.PRESTIGE_BLESSINGS["void_alchemy"]["mult_per_level"]))

	var rerolls: int = 1 + (2 if has_research("unlock_extra_draft_reroll") else 0)
	var extra_minions: int = 2 if has_research("unlock_necromancer_legion") else 0
	var starting_weapon_bonus_levels: int = void_echo_lvl

	return {
		"damage_mult": dmg_mult,
		"hp_mult": hp_mult,
		"gold_mult": economy_mult,
		"research_mult": economy_mult,
		"attack_speed_mult": attack_speed_mult,
		"aoe_mult": aoe_mult,
		"mastery_mult": mastery_mult,
		"starting_rerolls": rerolls,
		"extra_max_minions": extra_minions,
		"starting_weapon_bonus_levels": starting_weapon_bonus_levels
	}


func record_run_result(
	wave_reached: int,
	kills: int,
	gold_earned: BigNumber,
	rp_earned: BigNumber,
	damage_dealt: BigNumber,
	run_score: BigNumber,
	boss_defeated: bool
) -> void:
	total_runs += 1
	total_kills += kills
	gold = gold.add(gold_earned)
	lifetime_gold = lifetime_gold.add(gold_earned)
	research_points = research_points.add(rp_earned)
	lifetime_damage = lifetime_damage.add(damage_dealt)

	if wave_reached > highest_wave_reached:
		highest_wave_reached = wave_reached
	if run_score.gt(highest_score):
		highest_score = run_score.duplicate_bn()

	# Unlock next Ascension tier if player beat the Wave 10 Boss or reached Wave 10+ on current highest
	if (boss_defeated or wave_reached >= 10) and selected_ascension >= highest_ascension_unlocked:
		if highest_ascension_unlocked < GameData.MAX_ASCENSION_LEVEL:
			highest_ascension_unlocked += 1

	save_game()
