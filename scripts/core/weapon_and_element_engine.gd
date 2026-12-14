class_name WeaponAndElementEngine
extends Node

## WeaponAndElementEngine
## Manages the 7 Tetromino Weapons (I, O, T, L, J, S, Z), leveling & ultimate Evolutions,
## Elemental application & Synergies (Plasma Explosion, Frozen Forest, Wildfire, Shatter),
## Vampire Survivors-style auto-ticks, DoT burns/poisons, and Summon Companions / Totems.

signal weapon_fired(piece_id: String, hit_events: Array, vfx_data: Dictionary)
signal weapon_evolved(piece_id: String, evolved_name: String)
signal synergy_triggered(synergy_type: int, target_ids: Array, vfx_data: Dictionary)
signal summon_spawned(summon_data: Dictionary)
signal summon_attacked(summon_data: Dictionary, hit_events: Array)
signal dot_ticked(enemy_id: int, element: int, damage: BigNumber)

const EVOLVED_NAMES: Dictionary = {
	"I": "Orbital Ion Cannon",
	"O": "Supernova Core",
	"T": "Astral Barrage",
	"L": "Solar Guillotine",
	"J": "Absolute Zero Crescent",
	"S": "Plague Bloom",
	"Z": "Thunderhead Conduit"
}

const SUMMON_DEFS: Dictionary = {
	"bone_imp": {
		"id": "bone_imp",
		"name": "Bone Imp",
		"element": GameData.Element.NATURE,
		"base_damage": 14.0,
		"attack_interval": 1.15,
		"lifetime": 18.0,
		"color": Color("#6cff9c")
	},
	"frost_wisp": {
		"id": "frost_wisp",
		"name": "Frost Wisp",
		"element": GameData.Element.ICE,
		"base_damage": 12.0,
		"attack_interval": 1.30,
		"lifetime": 16.0,
		"color": Color("#63e0ff")
	},
	"spark_turret": {
		"id": "spark_turret",
		"name": "Spark Turret",
		"element": GameData.Element.LIGHTNING,
		"base_damage": 16.0,
		"attack_interval": 1.00,
		"lifetime": 20.0,
		"color": Color("#ffe138")
	}
}

# Active equipped weapons: piece_id -> {"level": int, "evolved": bool, "cooldown": float, "element": int, "kills": int}
var equipped_weapons: Dictionary = {}
var unlocked_synergies_enabled: bool = true

# Active companions / totems: Array[Dictionary]
var active_summons: Array[Dictionary] = []
var max_summons: int = 4

var _next_summon_uid: int = 1
var _dot_tick_timer: float = 0.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()


func reset_engine(
	starting_piece: String,
	bonus_levels: int,
	synergies_enabled: bool,
	p_max_summons: int
) -> void:
	equipped_weapons.clear()
	active_summons.clear()
	unlocked_synergies_enabled = synergies_enabled
	max_summons = max(1, p_max_summons)
	_dot_tick_timer = 0.0
	add_or_upgrade_weapon(starting_piece, 1 + max(0, bonus_levels))


func add_or_upgrade_weapon(piece_id: String, levels_to_add: int = 1) -> Dictionary:
	if not GameData.WEAPONS.has(piece_id):
		return {}
	if not equipped_weapons.has(piece_id):
		var base_def: Dictionary = GameData.WEAPONS[piece_id]
		equipped_weapons[piece_id] = {
			"level": 0,
			"evolved": false,
			"cooldown": 0.25,
			"element": int(base_def["element"]),
			"kills": 0
		}

	var state: Dictionary = equipped_weapons[piece_id]
	state["level"] = int(state["level"]) + max(1, levels_to_add)
	if int(state["level"]) >= 5 and not bool(state["evolved"]):
		# Check evolution eligibility (Lv.5+ with innate element or Lv.6 mastery)
		if int(state["element"]) != GameData.Element.NONE or int(state["level"]) >= 6:
			_evolve_weapon_internal(piece_id)
	return get_weapon_runtime_stats(piece_id)


func infuse_weapon_element(piece_id: String, elem: int) -> void:
	if equipped_weapons.has(piece_id):
		equipped_weapons[piece_id]["element"] = elem
		if int(equipped_weapons[piece_id]["level"]) >= 5 and not bool(equipped_weapons[piece_id]["evolved"]):
			_evolve_weapon_internal(piece_id)


func try_evolve_weapon(piece_id: String, relics: Array[String]) -> bool:
	if not equipped_weapons.has(piece_id):
		return false
	var state: Dictionary = equipped_weapons[piece_id]
	if bool(state["evolved"]):
		return false
	if int(state["level"]) < 5:
		return false
	var has_catalyst: bool = relics.has("prism_catalyst") or relics.has("void_multiplier") or relics.has("ember_heart") or relics.has("tempo_prism") or relics.has("lichs_pact")
	if int(state["element"]) != GameData.Element.NONE or has_catalyst or int(state["level"]) >= 5:
		_evolve_weapon_internal(piece_id)
		return true
	return false


func _evolve_weapon_internal(piece_id: String) -> void:
	if not equipped_weapons.has(piece_id):
		return
	equipped_weapons[piece_id]["evolved"] = true
	var evo_name: String = get_weapon_display_name(piece_id)
	SfxSynth.play_upgrade_fanfare()
	weapon_evolved.emit(piece_id, evo_name)


func get_weapon_display_name(piece_id: String) -> String:
	if equipped_weapons.has(piece_id) and bool(equipped_weapons[piece_id]["evolved"]):
		return EVOLVED_NAMES.get(piece_id, GameData.WEAPONS[piece_id]["evolution_name"])
	return GameData.WEAPONS.get(piece_id, {}).get("name", piece_id)


func get_weapon_level(piece_id: String) -> int:
	if not equipped_weapons.has(piece_id):
		return 0
	return int(equipped_weapons[piece_id]["level"])


func get_weapon_elements_map() -> Dictionary:
	var out: Dictionary = {}
	for piece_id in equipped_weapons.keys():
		out[piece_id] = int(equipped_weapons[piece_id]["element"])
	return out


func get_weapon_runtime_stats(piece_id: String) -> Dictionary:
	var lvl: int = max(1, get_weapon_level(piece_id))
	var stats: Dictionary = GameData.get_weapon_stats(piece_id, lvl)
	if equipped_weapons.has(piece_id):
		var st: Dictionary = equipped_weapons[piece_id]
		stats["evolved"] = bool(st["evolved"])
		stats["is_evolved"] = bool(st["evolved"])
		stats["element"] = int(st["element"])
		if bool(st["evolved"]):
			stats["name"] = EVOLVED_NAMES.get(piece_id, stats["name"])
	return stats


# --- Vampire Survivors Auto-Tick, DoTs & Summon Drivers ---

func step_auto_tick(delta: float, enemies: Array[Dictionary], ctx: Dictionary) -> Array[Dictionary]:
	var generated_events: Array[Dictionary] = []
	if enemies.is_empty():
		return generated_events

	var speed_mult: float = float(ctx.get("attack_speed_mult", 1.0))
	var cd_mult: float = float(ctx.get("cooldown_mult", 1.0))

	# 1. Auto-fire equipped Tetromino Weapons
	for piece_id in equipped_weapons.keys():
		var st: Dictionary = equipped_weapons[piece_id]
		st["cooldown"] = float(st["cooldown"]) - delta * speed_mult
		if float(st["cooldown"]) <= 0.0:
			var w_stats: Dictionary = get_weapon_runtime_stats(piece_id)
			st["cooldown"] = maxf(0.24, float(w_stats["cooldown"]) * cd_mult)
			var hits: Array[Dictionary] = fire_weapon(piece_id, enemies, ctx, 1.0)
			generated_events.append_array(hits)

	# 2. Tick Summon Companions / Totems
	var minion_speed: float = float(ctx.get("minion_speed_mult", 1.0)) * speed_mult
	for idx in range(active_summons.size() - 1, -1, -1):
		var sum: Dictionary = active_summons[idx]
		sum["remaining_time"] = float(sum["remaining_time"]) - delta
		if float(sum["remaining_time"]) <= 0.0:
			active_summons.remove_at(idx)
			generated_events.append({"type": "summon_expired", "summon": sum})
			continue

		sum["attack_timer"] = float(sum["attack_timer"]) - delta * minion_speed
		if float(sum["attack_timer"]) <= 0.0:
			sum["attack_timer"] = float(sum["attack_interval"])
			var s_hits: Array[Dictionary] = _trigger_summon_attack(sum, enemies, ctx)
			generated_events.append_array(s_hits)

	# 3. Tick Elemental DoTs (Burn / Poison / Wildfire) every 0.5s
	_dot_tick_timer += delta
	if _dot_tick_timer >= 0.5:
		var tick_dt: float = _dot_tick_timer
		_dot_tick_timer = 0.0
		var dot_hits: Array[Dictionary] = _tick_enemy_dots(tick_dt, enemies, ctx)
		generated_events.append_array(dot_hits)

	# 4. Tick Enemy Status Timers (Chill / Shock / Stun / Armor Shred decay)
	for enemy in enemies:
		if float(enemy.get("chill_timer", 0.0)) > 0.0:
			enemy["chill_timer"] = maxf(0.0, float(enemy["chill_timer"]) - delta)
		if float(enemy.get("shock_timer", 0.0)) > 0.0:
			enemy["shock_timer"] = maxf(0.0, float(enemy["shock_timer"]) - delta)
		if float(enemy.get("stun_timer", 0.0)) > 0.0:
			enemy["stun_timer"] = maxf(0.0, float(enemy["stun_timer"]) - delta)

	return generated_events


func spawn_summon(summon_id: String, ctx: Dictionary) -> Dictionary:
	var def: Dictionary = SUMMON_DEFS.get(summon_id, SUMMON_DEFS["bone_imp"])
	var effective_max: int = max_summons + int(ctx.get("extra_max_minions", 0))
	if active_summons.size() >= effective_max:
		# Refresh oldest matching summon or replace oldest
		active_summons.remove_at(0)

	var mastery: float = float(ctx.get("mastery_mult", 1.0))
	var minion_mult: float = float(ctx.get("minion_power_mult", 1.0))
	var summon_data: Dictionary = {
		"uid": _next_summon_uid,
		"id": def["id"],
		"name": def["name"],
		"element": def["element"],
		"power": float(def["base_damage"]) * mastery * minion_mult,
		"attack_interval": float(def["attack_interval"]),
		"attack_timer": 0.25,
		"remaining_time": float(def["lifetime"]) * (1.0 + (mastery - 1.0) * 0.2),
		"color": def["color"]
	}
	_next_summon_uid += 1
	active_summons.append(summon_data)
	summon_spawned.emit(summon_data)
	return summon_data


# --- Weapon Firing Logic for All 7 Tetromino Weapons ---

func fire_weapon(
	piece_id: String,
	enemies: Array[Dictionary],
	ctx: Dictionary,
	trigger_scale: float = 1.0
) -> Array[Dictionary]:
	if enemies.is_empty():
		return []
	var stats: Dictionary = get_weapon_runtime_stats(piece_id)
	var is_evolved: bool = bool(stats.get("evolved", false))
	var elem: int = int(stats["element"])
	var base_power: float = float(stats["power"]) * trigger_scale
	var proj_count: int = int(stats["projectiles"])
	var aoe_mult: float = float(ctx.get("aoe_mult", 1.0))
	var aoe_radius: float = float(stats["aoe_radius"]) * aoe_mult

	var hit_events: Array[Dictionary] = []
	var target_indices: Array[int] = []

	match piece_id:
		"I":
			# Astral Laser / Orbital Ion Cannon: Piercing line hits ALL enemies in rank (or up to proj_count*2)
			var max_targets: int = enemies.size() if is_evolved else min(enemies.size(), 3 + proj_count)
			for i in range(max_targets):
				target_indices.append(i)
			var beam_mult: float = 1.35 if is_evolved else 1.0
			for idx in target_indices:
				hit_events.append(_build_hit(enemies[idx], base_power * beam_mult, elem, piece_id, is_evolved, ctx))

		"O":
			# Abyssal Bomb / Supernova Core: High AoE blast centered on densest / front enemy
			var center_idx: int = 0
			var splash_count: int = min(enemies.size(), 4 + (3 if is_evolved else 0))
			for i in range(center_idx, splash_count):
				var falloff: float = 1.0 if i == center_idx else (0.85 if is_evolved else 0.65)
				hit_events.append(_build_hit(enemies[i], base_power * falloff, elem, piece_id, is_evolved, ctx))

		"T":
			# Arcane Missile / Astral Barrage: Homing bolts spread across lowest HP / front targets
			var bolts: int = proj_count + (2 if is_evolved else 0)
			for b in range(bolts):
				var idx: int = b % enemies.size()
				var bonus: float = 1.25 if (is_evolved and _is_enemy_debuffed(enemies[idx])) else 1.0
				hit_events.append(_build_hit(enemies[idx], base_power * bonus, elem, piece_id, is_evolved, ctx))

		"L":
			# Pyre Cleaver / Solar Guillotine: Cleaves frontline & applies heavy Burn
			var cleave_targets: int = min(enemies.size(), 3 if not is_evolved else 5)
			for i in range(cleave_targets):
				var hit: Dictionary = _build_hit(enemies[i], base_power * (1.3 if is_evolved else 1.05), elem, piece_id, is_evolved, ctx)
				hit["extra_status_stacks"] = 2 if is_evolved else 1
				hit_events.append(hit)

		"J":
			# Glacier Edge / Absolute Zero Crescent: Frost wave that chills & delays interference
			var wave_targets: int = min(enemies.size(), 3 if not is_evolved else 5)
			for i in range(wave_targets):
				var hit: Dictionary = _build_hit(enemies[i], base_power * (1.2 if is_evolved else 1.0), elem, piece_id, is_evolved, ctx)
				hit["delay_interference"] = 0.6 if is_evolved else 0.25
				hit_events.append(hit)

		"S":
			# Blight Spore / Plague Bloom: Poison clouds hitting multiple foes + nature DoT
			var cloud_targets: int = min(enemies.size(), 2 + proj_count)
			for i in range(cloud_targets):
				var hit: Dictionary = _build_hit(enemies[i], base_power * (1.25 if is_evolved else 0.95), elem, piece_id, is_evolved, ctx)
				hit["extra_status_stacks"] = 2
				hit_events.append(hit)

		"Z":
			# Tempest Arc / Thunderhead Conduit: Chain lightning bounces with Storm Conduit bonus
			var bounces: int = proj_count + (4 if is_evolved else 2) + int(ctx.get("extra_chain_bounces", 0))
			for b in range(bounces):
				var idx: int = (b * 2) % enemies.size() if enemies.size() > 1 else 0
				var hit: Dictionary = _build_hit(enemies[idx], base_power * (0.95 if b == 0 else 0.78), elem, piece_id, is_evolved, ctx)
				hit["crit_bonus"] = 0.40 if is_evolved else 0.15
				hit_events.append(hit)

	# Evaluate Elemental Applications & Synergies for every hit
	var final_events: Array[Dictionary] = []
	for hit in hit_events:
		final_events.append(hit)
		var syn_events: Array[Dictionary] = _apply_element_and_check_synergy(hit, enemies, ctx)
		final_events.append_array(syn_events)

	SfxSynth.play_weapon_fire(piece_id)
	weapon_fired.emit(piece_id, final_events, {
		"piece_id": piece_id,
		"name": stats["name"],
		"evolved": is_evolved,
		"element": elem,
		"aoe_radius": aoe_radius
	})
	return final_events


func _trigger_summon_attack(sum: Dictionary, enemies: Array[Dictionary], ctx: Dictionary) -> Array[Dictionary]:
	if enemies.is_empty():
		return []
	var hits: Array[Dictionary] = []
	var target: Dictionary = enemies[0]
	var elem: int = int(sum["element"])
	var hit: Dictionary = _build_hit(target, float(sum["power"]), elem, "SUMMON", false, ctx)
	hit["is_summon"] = true
	hit["summon_id"] = sum["id"]
	hits.append(hit)
	hits.append_array(_apply_element_and_check_synergy(hit, enemies, ctx))

	# Spark Turret bounces once
	if sum["id"] == "spark_turret" and enemies.size() > 1:
		var bounce: Dictionary = _build_hit(enemies[1], float(sum["power"]) * 0.70, elem, "SUMMON", false, ctx)
		bounce["is_summon"] = true
		hits.append(bounce)

	summon_attacked.emit(sum, hits)
	return hits


func _build_hit(
	enemy: Dictionary,
	raw_power: float,
	elem: int,
	source_id: String,
	is_evolved: bool,
	ctx: Dictionary
) -> Dictionary:
	var dmg_mult: BigNumber = ctx.get("damage_mult", BigNumber.one())
	var elem_mult: float = 1.0
	if elem == GameData.Element.FIRE:
		elem_mult *= float(ctx.get("fire_damage_mult", 1.0))

	# Armor shred multiplier on enemy
	var shred: float = clampf(float(enemy.get("armor_shred", 0.0)), 0.0, 0.75)
	var armor_factor: float = 1.0 + shred

	var base_bn: BigNumber = BigNumber.from_float(raw_power).mul(dmg_mult).mul_float(elem_mult * armor_factor)

	# Critical hit evaluation
	var crit_chance: float = float(ctx.get("crit_chance", 0.08))
	if float(enemy.get("shock_timer", 0.0)) > 0.0:
		crit_chance += 0.20
	if elem == GameData.Element.FIRE and float(enemy.get("burn_dps", 0.0)) > 0.0 and ctx.get("relics", []).has("pyromaniacs_monocle"):
		crit_chance += 0.10

	var is_crit: bool = bool(ctx.get("force_crit", false)) or (_rng.randf() < crit_chance)
	if is_crit:
		base_bn = base_bn.mul_float(float(ctx.get("crit_mult", 1.75)))

	return {
		"type": "damage",
		"enemy_uid": int(enemy["uid"]),
		"damage": base_bn,
		"element": elem,
		"source": source_id,
		"evolved": is_evolved,
		"is_crit": is_crit,
		"extra_status_stacks": 1
	}


func _apply_element_and_check_synergy(
	hit: Dictionary,
	enemies: Array[Dictionary],
	ctx: Dictionary
) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var elem: int = int(hit.get("element", GameData.Element.NONE))
	if elem == GameData.Element.NONE:
		return out

	var enemy: Dictionary = _find_enemy_by_uid(enemies, int(hit["enemy_uid"]))
	if enemy.is_empty():
		return out

	var mastery: float = float(ctx.get("mastery_mult", 1.0))
	var stacks_to_add: int = int(hit.get("extra_status_stacks", 1))
	var active_elems: Dictionary = enemy.get("active_elements", {})
	active_elems[elem] = int(active_elems.get(elem, 0)) + stacks_to_add
	enemy["active_elements"] = active_elems

	# Base elemental status effects
	match elem:
		GameData.Element.FIRE:
			var burn_add: float = hit["damage"].to_float() * 0.22 * mastery
			enemy["burn_dps"] = float(enemy.get("burn_dps", 0.0)) + burn_add
			enemy["burn_timer"] = 4.5
		GameData.Element.ICE:
			enemy["chill_timer"] = maxf(float(enemy.get("chill_timer", 0.0)), 3.2 * mastery)
			var delay_amt: float = float(hit.get("delay_interference", 0.0))
			if delay_amt > 0.0 and int(enemy.get("pieces_delay_bonus", 0)) < 1:
				enemy["chill_slow_active"] = true
		GameData.Element.LIGHTNING:
			enemy["shock_timer"] = maxf(float(enemy.get("shock_timer", 0.0)), 3.5 * mastery)
		GameData.Element.NATURE:
			var poison_add: float = hit["damage"].to_float() * 0.18 * mastery
			enemy["poison_dps"] = float(enemy.get("poison_dps", 0.0)) + poison_add
			enemy["poison_timer"] = 5.5

	if not unlocked_synergies_enabled:
		return out

	# Evaluate Elemental Synergies
	var relics: Array = ctx.get("relics", [])
	var required_stacks: int = 1 if relics.has("prism_catalyst") else 2

	for existing_elem in active_elems.keys():
		if int(existing_elem) == elem:
			continue
		if int(active_elems[existing_elem]) < required_stacks and int(active_elems[elem]) < required_stacks:
			continue
		var syn: Dictionary = GameData.resolve_synergy(elem, int(existing_elem))
		if syn.is_empty():
			continue

		# Consume stacks to trigger Synergy!
		active_elems[elem] = max(0, int(active_elems[elem]) - required_stacks)
		active_elems[existing_elem] = max(0, int(active_elems[existing_elem]) - required_stacks)

		var syn_type: int = int(syn["type"])
		var syn_mult: float = float(syn["damage_mult"]) * mastery * float(ctx.get("synergy_mult", 1.0))
		if relics.has("ember_heart") and (syn_type == GameData.SynergyType.PLASMA_EXPLOSION or syn_type == GameData.SynergyType.WILDFIRE):
			syn_mult *= 2.0
		if relics.has("frostheart_locket") and syn_type == GameData.SynergyType.SHATTER:
			syn_mult *= 1.25

		var affected_uids: Array[int] = []
		match syn_type:
			GameData.SynergyType.PLASMA_EXPLOSION:
				var plasma_dmg: BigNumber = hit["damage"].mul_float(syn_mult)
				for e in enemies:
					e["armor_shred"] = minf(0.75, float(e.get("armor_shred", 0.0)) + float(syn["armor_shred"]))
					affected_uids.append(int(e["uid"]))
					out.append({
						"type": "damage",
						"enemy_uid": int(e["uid"]),
						"damage": plasma_dmg,
						"element": GameData.Element.FIRE,
						"source": "SYNERGY_PLASMA",
						"is_crit": true
					})

			GameData.SynergyType.FROZEN_FOREST:
				var ff_dmg: BigNumber = hit["damage"].mul_float(syn_mult)
				enemy["chill_timer"] = maxf(float(enemy.get("chill_timer", 0.0)), 4.5)
				affected_uids.append(int(enemy["uid"]))
				out.append({
					"type": "damage",
					"enemy_uid": int(enemy["uid"]),
					"damage": ff_dmg,
					"element": GameData.Element.ICE,
					"source": "SYNERGY_FROZEN_FOREST",
					"is_crit": false
				})
				out.append({
					"type": "synergy_support",
					"synergy_type": syn_type,
					"heal_pct": float(syn["heal_pct"]),
					"shield_gain": float(syn["shield_gain"]) * mastery,
					"gravity_slow": float(syn["gravity_slow"])
				})

			GameData.SynergyType.WILDFIRE:
				var wf_dmg: BigNumber = hit["damage"].mul_float(syn_mult)
				var wf_dot: float = wf_dmg.to_float() * float(syn["dot_dps_mult"])
				for e in enemies:
					e["burn_dps"] = float(e.get("burn_dps", 0.0)) + wf_dot
					e["burn_timer"] = 5.0
					affected_uids.append(int(e["uid"]))
					out.append({
						"type": "damage",
						"enemy_uid": int(e["uid"]),
						"damage": wf_dmg.mul_float(0.65),
						"element": GameData.Element.FIRE,
						"source": "SYNERGY_WILDFIRE",
						"is_crit": false
					})
				out.append({
					"type": "synergy_cleanse",
					"synergy_type": syn_type,
					"cleanse_count": 2
				})

			GameData.SynergyType.SHATTER:
				var shatter_dmg: BigNumber = hit["damage"].mul_float(syn_mult)
				enemy["stun_timer"] = float(syn["stun_duration"])
				affected_uids.append(int(enemy["uid"]))
				out.append({
					"type": "damage",
					"enemy_uid": int(enemy["uid"]),
					"damage": shatter_dmg,
					"element": GameData.Element.LIGHTNING,
					"source": "SYNERGY_SHATTER",
					"is_crit": true
				})

		SfxSynth.play_synergy_burst(syn_type)
		synergy_triggered.emit(syn_type, affected_uids, {
			"name": syn["name"],
			"color": syn["color"]
		})
		break

	return out


func _tick_enemy_dots(dt: float, enemies: Array[Dictionary], ctx: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var fire_mult: float = float(ctx.get("fire_damage_mult", 1.0))
	for enemy in enemies:
		var uid: int = int(enemy["uid"])
		if float(enemy.get("burn_timer", 0.0)) > 0.0:
			enemy["burn_timer"] = float(enemy["burn_timer"]) - dt
			var burn_amt: float = float(enemy.get("burn_dps", 0.0)) * dt * fire_mult
			if burn_amt > 0.1:
				var bn := BigNumber.from_float(burn_amt)
				out.append({
					"type": "damage",
					"enemy_uid": uid,
					"damage": bn,
					"element": GameData.Element.FIRE,
					"source": "DOT_BURN",
					"is_crit": false
				})
				dot_ticked.emit(uid, GameData.Element.FIRE, bn)
			if float(enemy["burn_timer"]) <= 0.0:
				enemy["burn_dps"] = 0.0

		if float(enemy.get("poison_timer", 0.0)) > 0.0:
			enemy["poison_timer"] = float(enemy["poison_timer"]) - dt
			var poison_amt: float = float(enemy.get("poison_dps", 0.0)) * dt
			if poison_amt > 0.1:
				var bn_p := BigNumber.from_float(poison_amt)
				out.append({
					"type": "damage",
					"enemy_uid": uid,
					"damage": bn_p,
					"element": GameData.Element.NATURE,
					"source": "DOT_POISON",
					"is_crit": false
				})
				dot_ticked.emit(uid, GameData.Element.NATURE, bn_p)
			if float(enemy["poison_timer"]) <= 0.0:
				enemy["poison_dps"] = 0.0
	return out


func _find_enemy_by_uid(enemies: Array[Dictionary], uid: int) -> Dictionary:
	for e in enemies:
		if int(e["uid"]) == uid:
			return e
	return {}


func _is_enemy_debuffed(enemy: Dictionary) -> bool:
	return float(enemy.get("burn_dps", 0.0)) > 0.0 \
		or float(enemy.get("poison_dps", 0.0)) > 0.0 \
		or float(enemy.get("chill_timer", 0.0)) > 0.0 \
		or float(enemy.get("shock_timer", 0.0)) > 0.0
