extends Node

## GameData Autoload
## Central database & scaling engine for TETRIS: ENDLESS DESCENT.
## Contains SRS Tetrominoes, 4 Characters, 7 Evolving Tetromino Weapons,
## 4 Elements + 4 Synergies, 7 Core Enemies + Elites/Mini-Bosses/Multi-Phase Bosses,
## Blessed/Cursed/Mutated Tiles, 18 Relics/Jokers, Ascension (0-12),
## Permanent Meta Attributes, Research Tree, and Prestige Rebirth Blessings.

enum Element { NONE, FIRE, ICE, LIGHTNING, NATURE }

enum SynergyType { NONE, PLASMA_EXPLOSION, FROZEN_FOREST, WILDFIRE, SHATTER }

enum EnemyTier { NORMAL, ELITE, MINI_BOSS, BOSS }

enum InterferenceType {
	NONE,
	GARBAGE_ROW,
	STEAL_SWAP_NEXT,
	MORPH_NEXT_PIECE,
	FREEZE_CONTROLS,
	REVIVE_SUMMON,
	ALTER_GRAVITY,
	CURSE_CELLS
}

enum TileModifierType {
	NONE,
	BLESSED_STARLIGHT,
	BLESSED_VITALITY,
	CURSED_GLOOM,
	CURSED_HEX,
	MUT_VOLATILE,
	MUT_CONDUCTIVE,
	MUT_OVERGROWN
}

enum BuildArchetype { GENERAL, INFERNO, COMBO, NECROMANCER }

const PIECE_IDS: Array[String] = ["I", "O", "T", "L", "J", "S", "Z"]

const PIECE_COLORS: Dictionary = {
	"I": Color("#3ce6ff"),
	"O": Color("#ffd447"),
	"T": Color("#b85cff"),
	"L": Color("#ff8329"),
	"J": Color("#4a8cff"),
	"S": Color("#4be37b"),
	"Z": Color("#ff4769")
}

# Standard SRS piece shapes across 4 clockwise rotations (0, 1, 2, 3)
const TETROMINO_SHAPES: Dictionary = {
	"I": [
		[Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1), Vector2i(3, 1)],
		[Vector2i(2, 0), Vector2i(2, 1), Vector2i(2, 2), Vector2i(2, 3)],
		[Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2), Vector2i(3, 2)],
		[Vector2i(1, 0), Vector2i(1, 1), Vector2i(1, 2), Vector2i(1, 3)]
	],
	"O": [
		[Vector2i(1, 0), Vector2i(2, 0), Vector2i(1, 1), Vector2i(2, 1)],
		[Vector2i(1, 0), Vector2i(2, 0), Vector2i(1, 1), Vector2i(2, 1)],
		[Vector2i(1, 0), Vector2i(2, 0), Vector2i(1, 1), Vector2i(2, 1)],
		[Vector2i(1, 0), Vector2i(2, 0), Vector2i(1, 1), Vector2i(2, 1)]
	],
	"T": [
		[Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1)],
		[Vector2i(1, 0), Vector2i(1, 1), Vector2i(2, 1), Vector2i(1, 2)],
		[Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1), Vector2i(1, 2)],
		[Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(1, 2)]
	],
	"L": [
		[Vector2i(2, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1)],
		[Vector2i(1, 0), Vector2i(1, 1), Vector2i(1, 2), Vector2i(2, 2)],
		[Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1), Vector2i(0, 2)],
		[Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(1, 2)]
	],
	"J": [
		[Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1)],
		[Vector2i(1, 0), Vector2i(2, 0), Vector2i(1, 1), Vector2i(1, 2)],
		[Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1), Vector2i(2, 2)],
		[Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 2), Vector2i(1, 2)]
	],
	"S": [
		[Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1), Vector2i(1, 1)],
		[Vector2i(1, 0), Vector2i(1, 1), Vector2i(2, 1), Vector2i(2, 2)],
		[Vector2i(1, 1), Vector2i(2, 1), Vector2i(0, 2), Vector2i(1, 2)],
		[Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(1, 2)]
	],
	"Z": [
		[Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(2, 1)],
		[Vector2i(2, 0), Vector2i(1, 1), Vector2i(2, 1), Vector2i(1, 2)],
		[Vector2i(0, 1), Vector2i(1, 1), Vector2i(1, 2), Vector2i(2, 2)],
		[Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(0, 2)]
	]
}

# SRS Wall Kick Offsets (Y inverted for top-down grid: negative Y moves up)
const SRS_KICKS_JLSTZ: Dictionary = {
	"0>1": [Vector2i(0, 0), Vector2i(-1, 0), Vector2i(-1, -1), Vector2i(0, 2), Vector2i(-1, 2)],
	"1>0": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, -2), Vector2i(1, -2)],
	"1>2": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, -2), Vector2i(1, -2)],
	"2>1": [Vector2i(0, 0), Vector2i(-1, 0), Vector2i(-1, -1), Vector2i(0, 2), Vector2i(-1, 2)],
	"2>3": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, -1), Vector2i(0, 2), Vector2i(1, 2)],
	"3>2": [Vector2i(0, 0), Vector2i(-1, 0), Vector2i(-1, 1), Vector2i(0, -2), Vector2i(-1, -2)],
	"3>0": [Vector2i(0, 0), Vector2i(-1, 0), Vector2i(-1, 1), Vector2i(0, -2), Vector2i(-1, -2)],
	"0>3": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, -1), Vector2i(0, 2), Vector2i(1, 2)]
}

const SRS_KICKS_I: Dictionary = {
	"0>1": [Vector2i(0, 0), Vector2i(-2, 0), Vector2i(1, 0), Vector2i(-2, 1), Vector2i(1, -2)],
	"1>0": [Vector2i(0, 0), Vector2i(2, 0), Vector2i(-1, 0), Vector2i(2, -1), Vector2i(-1, 2)],
	"1>2": [Vector2i(0, 0), Vector2i(-1, 0), Vector2i(2, 0), Vector2i(-1, -2), Vector2i(2, 1)],
	"2>1": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(-2, 0), Vector2i(1, 2), Vector2i(-2, -1)],
	"2>3": [Vector2i(0, 0), Vector2i(2, 0), Vector2i(-1, 0), Vector2i(2, -1), Vector2i(-1, 2)],
	"3>2": [Vector2i(0, 0), Vector2i(-2, 0), Vector2i(1, 0), Vector2i(-2, 1), Vector2i(1, -2)],
	"3>0": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(-2, 0), Vector2i(1, 2), Vector2i(-2, -1)],
	"0>3": [Vector2i(0, 0), Vector2i(-1, 0), Vector2i(2, 0), Vector2i(-1, -2), Vector2i(2, 1)]
}

const CHARACTERS: Dictionary = {
	"ignis": {
		"id": "ignis",
		"name": "Ignis Pyreweaver",
		"title": "Inferno Archmage",
		"archetype": BuildArchetype.INFERNO,
		"starting_weapon": "L",
		"starting_element": Element.FIRE,
		"unlock_cost_gold": 0,
		"base_hp": 120.0,
		"base_attack_mult": 1.15,
		"fire_damage_mult": 1.30,
		"combo_mult_bonus": 0.0,
		"minion_power_mult": 1.0,
		"blessed_tile_chance_bonus": 0.0,
		"passive_name": "Ember Cascade",
		"passive_desc": "+30% Fire damage. Clearing 2+ lines erupts an Ember Nova that spreads Burn to 3 enemies.",
		"accent_color": Color("#ff7a29")
	},
	"vex": {
		"id": "vex",
		"name": "Vex Combo-Weaver",
		"title": "Chrono-Tetrad Duelist",
		"archetype": BuildArchetype.COMBO,
		"starting_weapon": "I",
		"starting_element": Element.LIGHTNING,
		"unlock_cost_gold": 600,
		"base_hp": 105.0,
		"base_attack_mult": 1.05,
		"fire_damage_mult": 1.0,
		"combo_mult_bonus": 0.18,
		"minion_power_mult": 1.0,
		"blessed_tile_chance_bonus": 0.05,
		"passive_name": "Chain Resonance",
		"passive_desc": "+18% additive Combo multiplier per consecutive clear. T-Spins & Tetrises refresh Burst cooldown.",
		"accent_color": Color("#3ce6ff")
	},
	"mirella": {
		"id": "mirella",
		"name": "Mirella Necro-Scribe",
		"title": "Mistress of the Ossuary",
		"archetype": BuildArchetype.NECROMANCER,
		"starting_weapon": "S",
		"starting_element": Element.NATURE,
		"unlock_cost_gold": 1400,
		"base_hp": 110.0,
		"base_attack_mult": 1.0,
		"fire_damage_mult": 1.0,
		"combo_mult_bonus": 0.05,
		"minion_power_mult": 1.45,
		"blessed_tile_chance_bonus": 0.0,
		"passive_name": "Grimoire Harvest",
		"passive_desc": "Summons a Spectral Skull on every T-Spin or 2-line clear (+45% Minion Power). Kills restore 2% HP.",
		"accent_color": Color("#6cff9c")
	},
	"oakhaven": {
		"id": "oakhaven",
		"name": "Oakhaven Ward-Smith",
		"title": "Runic Bastion Forger",
		"archetype": BuildArchetype.GENERAL,
		"starting_weapon": "J",
		"starting_element": Element.ICE,
		"unlock_cost_gold": 2500,
		"base_hp": 165.0,
		"base_attack_mult": 1.0,
		"fire_damage_mult": 1.0,
		"combo_mult_bonus": 0.05,
		"minion_power_mult": 1.0,
		"blessed_tile_chance_bonus": 0.50,
		"passive_name": "Runic Bastion",
		"passive_desc": "Starts with +45 Max HP. Line clears grant Armor Shielding. +50% Blessed Tile appearance rate.",
		"accent_color": Color("#f2b84b")
	}
}

const WEAPONS: Dictionary = {
	"I": {
		"piece_id": "I",
		"name": "Astral Laser",
		"evolution_name": "Supernova Railbeam",
		"element": Element.LIGHTNING,
		"archetype": BuildArchetype.COMBO,
		"base_power": 28.0,
		"power_per_level": 14.0,
		"base_cooldown": 1.35,
		"cooldown_reduction_per_level": 0.08,
		"base_projectiles": 1,
		"aoe_radius": 24.0,
		"trigger_rule": "Fires piercing beam on I-piece lock & auto-fires on cooldown; x2 beams on Tetris!",
		"evolution_desc": "Lv.5+ Evolution: Fires 3 hyper-wide prismatic railbeams that pierce all targets and apply Conductive Shock."
	},
	"O": {
		"piece_id": "O",
		"name": "Abyssal Bomb",
		"evolution_name": "Cataclysm Core",
		"element": Element.FIRE,
		"archetype": BuildArchetype.INFERNO,
		"base_power": 36.0,
		"power_per_level": 18.0,
		"base_cooldown": 1.85,
		"cooldown_reduction_per_level": 0.09,
		"base_projectiles": 1,
		"aoe_radius": 78.0,
		"trigger_rule": "Drops heavy AoE bomb on O-piece lock & periodic detonation.",
		"evolution_desc": "Lv.5+ Evolution: Mega-core detonation leaves a burning magma crater and splits into 4 mini-cluster bombs."
	},
	"T": {
		"piece_id": "T",
		"name": "Arcane Missile",
		"evolution_name": "Astral Barrage",
		"element": Element.NONE,
		"archetype": BuildArchetype.NECROMANCER,
		"base_power": 18.0,
		"power_per_level": 10.0,
		"base_cooldown": 1.05,
		"cooldown_reduction_per_level": 0.06,
		"base_projectiles": 3,
		"aoe_radius": 20.0,
		"trigger_rule": "Launches homing bolts; T-Spin triggers an instant Triple Volley & Spectral Soul!",
		"evolution_desc": "Lv.5+ Evolution: Fires 7 homing seeker missiles that critically strike cursed/debuffed foes."
	},
	"L": {
		"piece_id": "L",
		"name": "Pyre Cleaver",
		"evolution_name": "Solar Guillotine",
		"element": Element.FIRE,
		"archetype": BuildArchetype.INFERNO,
		"base_power": 32.0,
		"power_per_level": 16.0,
		"base_cooldown": 1.45,
		"cooldown_reduction_per_level": 0.07,
		"base_projectiles": 1,
		"aoe_radius": 64.0,
		"trigger_rule": "Sweeps a blazing Fire Slash arc across nearest enemies, applying Burn.",
		"evolution_desc": "Lv.5+ Evolution: Twin orbiting solar scythes cleave in 360 degrees and detonate existing Burn stacks."
	},
	"J": {
		"piece_id": "J",
		"name": "Glacier Edge",
		"evolution_name": "Absolute Zero Crescent",
		"element": Element.ICE,
		"archetype": BuildArchetype.GENERAL,
		"base_power": 27.0,
		"power_per_level": 13.5,
		"base_cooldown": 1.40,
		"cooldown_reduction_per_level": 0.07,
		"base_projectiles": 1,
		"aoe_radius": 68.0,
		"trigger_rule": "Slices a frost crescent that Chills targets and delays Enemy Interference timers.",
		"evolution_desc": "Lv.5+ Evolution: Launches dual frozen crescents that flash-freeze enemies solid for 1.8s."
	},
	"S": {
		"piece_id": "S",
		"name": "Blight Spore",
		"evolution_name": "Plague Miasma",
		"element": Element.NATURE,
		"archetype": BuildArchetype.NECROMANCER,
		"base_power": 16.0,
		"power_per_level": 9.0,
		"base_cooldown": 1.60,
		"cooldown_reduction_per_level": 0.08,
		"base_projectiles": 2,
		"aoe_radius": 84.0,
		"trigger_rule": "Spawns lingering Poison Clouds that stack Nature toxin and empower Minions.",
		"evolution_desc": "Lv.5+ Evolution: Enormous toxic miasma clouds spawn necrotic sporelings on enemy deaths."
	},
	"Z": {
		"piece_id": "Z",
		"name": "Tempest Arc",
		"evolution_name": "Thunderhead Conduit",
		"element": Element.LIGHTNING,
		"archetype": BuildArchetype.COMBO,
		"base_power": 24.0,
		"power_per_level": 12.5,
		"base_cooldown": 1.25,
		"cooldown_reduction_per_level": 0.07,
		"base_projectiles": 2,
		"aoe_radius": 48.0,
		"trigger_rule": "Strikes with chain Lightning that bounces across up to 4 foes; boosted by Conductive cells.",
		"evolution_desc": "Lv.5+ Evolution: Calls down continuous chain-lightning storms bouncing up to 8 times with +40% crit."
	}
}

const ELEMENTS: Dictionary = {
	Element.FIRE: {
		"id": "fire",
		"name": "Fire",
		"color": Color("#ff7726"),
		"status_name": "Burn",
		"desc": "Deals high Fire damage over time; stacks endlessly on Inferno builds."
	},
	Element.ICE: {
		"id": "ice",
		"name": "Ice",
		"color": Color("#63e0ff"),
		"status_name": "Chill",
		"desc": "Slows enemy movement & interference cooldowns by 35%."
	},
	Element.LIGHTNING: {
		"id": "lightning",
		"name": "Lightning",
		"color": Color("#ffe138"),
		"status_name": "Shock",
		"desc": "Increases incoming critical hit chance by +20% and arcs between targets."
	},
	Element.NATURE: {
		"id": "nature",
		"name": "Nature",
		"color": Color("#4be37b"),
		"status_name": "Poison",
		"desc": "Applies stacking necrotic Nature toxin that weakens enemy attack damage."
	}
}

const SYNERGIES: Dictionary = {
	SynergyType.PLASMA_EXPLOSION: {
		"id": "plasma_explosion",
		"type": SynergyType.PLASMA_EXPLOSION,
		"name": "Plasma Explosion",
		"elements": [Element.FIRE, Element.LIGHTNING],
		"color": Color("#ff59c7"),
		"damage_mult": 2.6,
		"armor_shred": 0.35,
		"aoe_radius": 115.0,
		"desc": "Fire + Lightning: Triggers a superheated Plasma blast dealing 260% AoE damage and shredding 35% enemy armor."
	},
	SynergyType.FROZEN_FOREST: {
		"id": "frozen_forest",
		"type": SynergyType.FROZEN_FOREST,
		"name": "Frozen Forest",
		"elements": [Element.ICE, Element.NATURE],
		"color": Color("#52f0c4"),
		"damage_mult": 1.45,
		"gravity_slow": 0.40,
		"heal_pct": 0.04,
		"shield_gain": 12.0,
		"desc": "Ice + Nature: Roots enemies, slows fall gravity & enemy timers by 40%, heals 4% HP and grants Runic Shield."
	},
	SynergyType.WILDFIRE: {
		"id": "wildfire",
		"type": SynergyType.WILDFIRE,
		"name": "Wildfire",
		"elements": [Element.FIRE, Element.NATURE],
		"color": Color("#ff9d2e"),
		"damage_mult": 1.80,
		"dot_dps_mult": 0.85,
		"spread_radius": 130.0,
		"desc": "Fire + Nature: Ignites contagious Wildfire stacks across nearby enemies and scorches Cursed board cells."
	},
	SynergyType.SHATTER: {
		"id": "shatter",
		"type": SynergyType.SHATTER,
		"name": "Shatter",
		"elements": [Element.ICE, Element.LIGHTNING],
		"color": Color("#8cf4ff"),
		"damage_mult": 2.50,
		"stun_duration": 1.5,
		"desc": "Ice + Lightning: Detonates chilled enemies for 250% guaranteed Crit Burst and stuns their interference timer for 1.5s."
	}
}

const ENEMIES: Dictionary = {
	"slime": {
		"id": "slime",
		"name": "Abyssal Slime",
		"tier": EnemyTier.NORMAL,
		"base_hp": 45.0,
		"base_damage": 6.0,
		"move_speed": 48.0,
		"interference": InterferenceType.GARBAGE_ROW,
		"interference_cooldown": 9.5,
		"interference_desc": "Adds 1 slime garbage row at the bottom of the Tetris board.",
		"gold_reward": 12.0,
		"xp_reward": 14.0,
		"research_reward": 1.0,
		"min_wave": 1
	},
	"goblin": {
		"id": "goblin",
		"name": "Block-Thief Goblin",
		"tier": EnemyTier.NORMAL,
		"base_hp": 58.0,
		"base_damage": 8.0,
		"move_speed": 64.0,
		"interference": InterferenceType.STEAL_SWAP_NEXT,
		"interference_cooldown": 8.0,
		"interference_desc": "Steals and swaps your Next Queue piece with a tricky S/Z piece.",
		"gold_reward": 16.0,
		"xp_reward": 18.0,
		"research_reward": 1.0,
		"min_wave": 1
	},
	"mimic": {
		"id": "mimic",
		"name": "Dread Mimic",
		"tier": EnemyTier.NORMAL,
		"base_hp": 92.0,
		"base_damage": 11.0,
		"move_speed": 42.0,
		"interference": InterferenceType.MORPH_NEXT_PIECE,
		"interference_cooldown": 8.5,
		"interference_desc": "Morphs your upcoming Tetromino shape into an unexpected piece mid-flight.",
		"gold_reward": 26.0,
		"xp_reward": 25.0,
		"research_reward": 2.0,
		"min_wave": 2
	},
	"ice_witch": {
		"id": "ice_witch",
		"name": "Glacier Witch",
		"tier": EnemyTier.NORMAL,
		"base_hp": 84.0,
		"base_damage": 10.0,
		"move_speed": 46.0,
		"interference": InterferenceType.FREEZE_CONTROLS,
		"interference_cooldown": 10.0,
		"interference_desc": "Frost-locks horizontal movement or rotation briefly (1.4s).",
		"gold_reward": 24.0,
		"xp_reward": 24.0,
		"research_reward": 2.0,
		"min_wave": 3
	},
	"necromancer": {
		"id": "necromancer",
		"name": "Crypt Necromancer",
		"tier": EnemyTier.NORMAL,
		"base_hp": 110.0,
		"base_damage": 12.0,
		"move_speed": 36.0,
		"interference": InterferenceType.REVIVE_SUMMON,
		"interference_cooldown": 9.0,
		"interference_desc": "Heals nearby monsters for 20% HP and raises fallen Slimes/Goblins.",
		"gold_reward": 30.0,
		"xp_reward": 30.0,
		"research_reward": 3.0,
		"min_wave": 4
	},
	"gravity_golem": {
		"id": "gravity_golem",
		"name": "Gravity Golem",
		"tier": EnemyTier.NORMAL,
		"base_hp": 165.0,
		"base_damage": 15.0,
		"move_speed": 28.0,
		"interference": InterferenceType.ALTER_GRAVITY,
		"interference_cooldown": 10.5,
		"interference_desc": "Doubles piece fall gravity speed for 3.5 seconds.",
		"gold_reward": 38.0,
		"xp_reward": 36.0,
		"research_reward": 3.0,
		"min_wave": 5
	},
	"dragon": {
		"id": "dragon",
		"name": "Cinder Wyrmling",
		"tier": EnemyTier.NORMAL,
		"base_hp": 195.0,
		"base_damage": 18.0,
		"move_speed": 52.0,
		"interference": InterferenceType.CURSE_CELLS,
		"interference_cooldown": 9.0,
		"interference_desc": "Breathes abyssal fire that marks 2-3 board cells with Gloom/Hex curses.",
		"gold_reward": 48.0,
		"xp_reward": 45.0,
		"research_reward": 4.0,
		"min_wave": 6
	},
	"elite_warden": {
		"id": "elite_warden",
		"name": "Abyssal Warden (Elite)",
		"tier": EnemyTier.ELITE,
		"base_hp": 520.0,
		"base_damage": 24.0,
		"move_speed": 38.0,
		"interference": InterferenceType.GARBAGE_ROW,
		"interference_cooldown": 7.5,
		"interference_desc": "Slams fortified garbage rows onto the board.",
		"gold_reward": 120.0,
		"xp_reward": 110.0,
		"research_reward": 12.0,
		"min_wave": 3
	},
	"elite_pyromancer": {
		"id": "elite_pyromancer",
		"name": "Imp Pyromancer (Elite)",
		"tier": EnemyTier.ELITE,
		"base_hp": 460.0,
		"base_damage": 26.0,
		"move_speed": 50.0,
		"interference": InterferenceType.CURSE_CELLS,
		"interference_cooldown": 7.0,
		"interference_desc": "Scorches multiple cells into Cursed Hex tiles.",
		"gold_reward": 125.0,
		"xp_reward": 115.0,
		"research_reward": 12.0,
		"min_wave": 4
	},
	"elite_chrono_mage": {
		"id": "elite_chrono_mage",
		"name": "Chrono Owl (Elite)",
		"tier": EnemyTier.ELITE,
		"base_hp": 480.0,
		"base_damage": 22.0,
		"move_speed": 46.0,
		"interference": InterferenceType.ALTER_GRAVITY,
		"interference_cooldown": 7.0,
		"interference_desc": "Warps board time, surging piece fall gravity & morphing Next Piece.",
		"gold_reward": 130.0,
		"xp_reward": 120.0,
		"research_reward": 14.0,
		"min_wave": 5
	},
	"miniboss_lich_lord": {
		"id": "miniboss_lich_lord",
		"name": "Malakor the Lich Lord",
		"tier": EnemyTier.MINI_BOSS,
		"base_hp": 1850.0,
		"base_damage": 35.0,
		"move_speed": 32.0,
		"interference": InterferenceType.REVIVE_SUMMON,
		"interference_cooldown": 6.5,
		"interference_desc": "Summons bone minions, curses tiles, and freezes controls briefly.",
		"gold_reward": 420.0,
		"xp_reward": 350.0,
		"research_reward": 35.0,
		"min_wave": 5,
		"phases": [
			{"hp_threshold": 1.0, "name": "Phase I: Necrotic Choir", "interference": InterferenceType.REVIVE_SUMMON, "speed_mult": 1.0},
			{"hp_threshold": 0.5, "name": "Phase II: Hexed Phylactery", "interference": InterferenceType.CURSE_CELLS, "speed_mult": 1.25}
		]
	},
	"miniboss_iron_colossus": {
		"id": "miniboss_iron_colossus",
		"name": "Forge Colossus",
		"tier": EnemyTier.MINI_BOSS,
		"base_hp": 2200.0,
		"base_damage": 40.0,
		"move_speed": 26.0,
		"interference": InterferenceType.GARBAGE_ROW,
		"interference_cooldown": 6.5,
		"interference_desc": "Drops heavy iron garbage rows and intensifies gravity.",
		"gold_reward": 460.0,
		"xp_reward": 380.0,
		"research_reward": 38.0,
		"min_wave": 5,
		"phases": [
			{"hp_threshold": 1.0, "name": "Phase I: Furnace Guard", "interference": InterferenceType.GARBAGE_ROW, "speed_mult": 1.0},
			{"hp_threshold": 0.5, "name": "Phase II: Gravity Meltdown", "interference": InterferenceType.ALTER_GRAVITY, "speed_mult": 1.35}
		]
	},
	"boss_abyssal_wyrm": {
		"id": "boss_abyssal_wyrm",
		"name": "Ignithar, Abyssal Wyrm",
		"tier": EnemyTier.BOSS,
		"base_hp": 6500.0,
		"base_damage": 55.0,
		"move_speed": 34.0,
		"interference": InterferenceType.CURSE_CELLS,
		"interference_cooldown": 6.0,
		"interference_desc": "Multi-phase dragon boss: alternates Cursed Flame, Garbage Slam, and Frost Roar.",
		"gold_reward": 1400.0,
		"xp_reward": 1000.0,
		"research_reward": 110.0,
		"min_wave": 10,
		"phases": [
			{"hp_threshold": 1.0, "name": "Phase I: Wyrm Awakening", "interference": InterferenceType.CURSE_CELLS, "speed_mult": 1.0},
			{"hp_threshold": 0.66, "name": "Phase II: Molten Collapse", "interference": InterferenceType.GARBAGE_ROW, "speed_mult": 1.2},
			{"hp_threshold": 0.33, "name": "Phase III: Abyssal Cataclysm", "interference": InterferenceType.ALTER_GRAVITY, "speed_mult": 1.45}
		]
	},
	"boss_void_architect": {
		"id": "boss_void_architect",
		"name": "Xylaroth, Void Architect",
		"tier": EnemyTier.BOSS,
		"base_hp": 12000.0,
		"base_damage": 70.0,
		"move_speed": 36.0,
		"interference": InterferenceType.MORPH_NEXT_PIECE,
		"interference_cooldown": 5.5,
		"interference_desc": "Master of the Tetrad Grid: morphs pieces, freezes rotation, and summons Void minions.",
		"gold_reward": 2600.0,
		"xp_reward": 1800.0,
		"research_reward": 200.0,
		"min_wave": 20,
		"phases": [
			{"hp_threshold": 1.0, "name": "Phase I: Tetrad Distortion", "interference": InterferenceType.MORPH_NEXT_PIECE, "speed_mult": 1.0},
			{"hp_threshold": 0.65, "name": "Phase II: Temporal Lock", "interference": InterferenceType.FREEZE_CONTROLS, "speed_mult": 1.25},
			{"hp_threshold": 0.30, "name": "Phase III: Singularity", "interference": InterferenceType.REVIVE_SUMMON, "speed_mult": 1.55}
		]
	}
}

const TILE_MODIFIERS: Dictionary = {
	TileModifierType.BLESSED_STARLIGHT: {
		"id": "blessed_starlight",
		"type": TileModifierType.BLESSED_STARLIGHT,
		"category": "blessed",
		"name": "Starlight Blessing",
		"color": Color("#ffe159"),
		"score_mult": 1.50,
		"xp_bonus": 15.0,
		"desc": "Clearing grants 1.5x line damage, +15 XP, and cleanses adjacent Cursed tiles."
	},
	TileModifierType.BLESSED_VITALITY: {
		"id": "blessed_vitality",
		"type": TileModifierType.BLESSED_VITALITY,
		"category": "blessed",
		"name": "Vitality Blessing",
		"color": Color("#6cff9c"),
		"heal_amount": 8.0,
		"shield_amount": 10.0,
		"desc": "Clearing restores 8 HP and grants +10 Runic Shield."
	},
	TileModifierType.CURSED_GLOOM: {
		"id": "cursed_gloom",
		"type": TileModifierType.CURSED_GLOOM,
		"category": "cursed",
		"name": "Gloom Curse",
		"color": Color("#9b54ff"),
		"damage_penalty": 0.20,
		"desc": "Reduces clear damage by 20% until cleared. Cleansed by Blessed or Wildfire triggers."
	},
	TileModifierType.CURSED_HEX: {
		"id": "cursed_hex",
		"type": TileModifierType.CURSED_HEX,
		"category": "cursed",
		"name": "Hex Curse",
		"color": Color("#ff3859"),
		"hex_damage": 4.0,
		"desc": "Deals 4 chip damage when locked adjacent unless cleared or cleansed."
	},
	TileModifierType.MUT_VOLATILE: {
		"id": "mut_volatile",
		"type": TileModifierType.MUT_VOLATILE,
		"category": "mutation",
		"name": "Volatile Core",
		"color": Color("#ff7726"),
		"blast_damage_mult": 1.75,
		"desc": "Mutation: Explodes in a 3x3 grid radius when cleared, dealing 175% Fire AoE damage."
	},
	TileModifierType.MUT_CONDUCTIVE: {
		"id": "mut_conductive",
		"type": TileModifierType.MUT_CONDUCTIVE,
		"category": "mutation",
		"name": "Conductive Coil",
		"color": Color("#47e3ff"),
		"combo_bonus": 1,
		"desc": "Mutation: Chains Lightning to 3 enemies and adds +1 extra Combo stack on clear."
	},
	TileModifierType.MUT_OVERGROWN: {
		"id": "mut_overgrown",
		"type": TileModifierType.MUT_OVERGROWN,
		"category": "mutation",
		"name": "Overgrown Spore",
		"color": Color("#3fd677"),
		"gold_bonus": 18.0,
		"desc": "Mutation: Spreads Nature stacks to attackers and drops +18 bonus Gold on clear."
	}
}

const RELICS: Dictionary = {
	# INFERNO ARCHETYPE
	"pyromaniacs_monocle": {
		"id": "pyromaniacs_monocle",
		"name": "Pyromaniac's Monocle",
		"archetype": BuildArchetype.INFERNO,
		"rarity": "Uncommon",
		"stat": "x1.35 Fire DMG",
		"desc": "All Fire weapons and Burn ticks deal x1.35 multiplicative damage. +10% Crit on burning foes.",
		"x_mult": 1.35,
		"element_filter": Element.FIRE
	},
	"cinder_crown": {
		"id": "cinder_crown",
		"name": "Cinder Crown",
		"archetype": BuildArchetype.INFERNO,
		"rarity": "Rare",
		"stat": "Burn Explodes",
		"desc": "Burning enemies explode on death for 80% of remaining Burn damage in an AoE.",
		"x_mult": 1.25,
		"element_filter": Element.FIRE
	},
	"brimstone_ledger": {
		"id": "brimstone_ledger",
		"name": "Brimstone Ledger",
		"archetype": BuildArchetype.INFERNO,
		"rarity": "Common",
		"stat": "+15% DMG / Fire Weapon",
		"desc": "Balatro Joker: Gains +15% multiplicative Attack for every Fire-aligned weapon or O/L level.",
		"x_mult_per_stack": 0.15
	},
	"ember_heart": {
		"id": "ember_heart",
		"name": "Ember Heart",
		"archetype": BuildArchetype.INFERNO,
		"rarity": "Legendary",
		"stat": "x2.0 Wildfire & Plasma",
		"desc": "Fire Synergies (Wildfire & Plasma Explosion) deal x2.0 damage and trigger 25% faster.",
		"x_mult": 2.0
	},
	# COMBO ARCHETYPE
	"metronome_sigil": {
		"id": "metronome_sigil",
		"name": "Metronome Sigil",
		"archetype": BuildArchetype.COMBO,
		"rarity": "Common",
		"stat": "+0.20x / Combo",
		"desc": "Each consecutive line clear adds +0.20x total Attack multiplier during the chain.",
		"x_mult_per_combo": 0.20
	},
	"cascade_joker": {
		"id": "cascade_joker",
		"name": "Cascade Joker",
		"archetype": BuildArchetype.COMBO,
		"rarity": "Rare",
		"stat": "x1.5 Multi-Line",
		"desc": "Double, Triple, and Tetris clears fire weapons twice and gain x1.5 multiplicative power.",
		"x_mult": 1.50
	},
	"phantom_tetrad": {
		"id": "phantom_tetrad",
		"name": "Phantom Tetrad",
		"archetype": BuildArchetype.COMBO,
		"rarity": "Uncommon",
		"stat": "Hold = Burst",
		"desc": "Swapping a Hold piece fires an immediate phantom volley from that weapon at 75% power.",
		"x_mult": 1.15
	},
	"tempo_prism": {
		"id": "tempo_prism",
		"name": "Tempo Prism",
		"archetype": BuildArchetype.COMBO,
		"rarity": "Legendary",
		"stat": "-25% Cooldowns",
		"desc": "Reduces all weapon cooldowns by 25% and increases Hard Drop damage by +60%.",
		"cooldown_mult": 0.75
	},
	# NECROMANCER ARCHETYPE
	"soul_phylactery": {
		"id": "soul_phylactery",
		"name": "Soul Phylactery",
		"archetype": BuildArchetype.NECROMANCER,
		"rarity": "Uncommon",
		"stat": "+2 Max Minions",
		"desc": "Increases maximum Spectral Minions by +2 and heals 3 HP whenever a Minion expires.",
		"max_minions_bonus": 2
	},
	"ossuary_bell": {
		"id": "ossuary_bell",
		"name": "Ossuary Bell",
		"archetype": BuildArchetype.NECROMANCER,
		"rarity": "Common",
		"stat": "+40% Minion DMG",
		"desc": "Spectral Skulls and Sporelings deal +40% damage and inherit 50% of your Nature/Poison stacks.",
		"minion_mult": 1.40
	},
	"lichs_pact": {
		"id": "lichs_pact",
		"name": "Lich's Pact",
		"archetype": BuildArchetype.NECROMANCER,
		"rarity": "Legendary",
		"stat": "x1.12 / Kill (Wave)",
		"desc": "Balatro Joker: Gains +12% multiplicative Attack per minion/player kill in the current wave.",
		"x_mult_per_kill": 0.12
	},
	"graveyard_shift": {
		"id": "graveyard_shift",
		"name": "Graveyard Shift",
		"archetype": BuildArchetype.NECROMANCER,
		"rarity": "Rare",
		"stat": "Curses -> Minions",
		"desc": "Clearing any Cursed tile immediately summons 2 Spectral Skulls and restores 5% Shield.",
		"x_mult": 1.20
	},
	# GENERAL / ECONOMY / ELEMENTAL
	"gilded_blueprint": {
		"id": "gilded_blueprint",
		"name": "Gilded Blueprint",
		"archetype": BuildArchetype.GENERAL,
		"rarity": "Common",
		"stat": "+45% Gold & RP",
		"desc": "Increases Gold and Research Point drops by +45%. Gain +10 Gold per line clear.",
		"gold_mult": 1.45,
		"research_mult": 1.45
	},
	"prism_catalyst": {
		"id": "prism_catalyst",
		"name": "Prism Catalyst",
		"archetype": BuildArchetype.GENERAL,
		"rarity": "Rare",
		"stat": "x1.45 Synergy DMG",
		"desc": "Elemental Synergies trigger with 1 fewer stack required and deal x1.45 damage.",
		"synergy_mult": 1.45
	},
	"abyssal_anchor": {
		"id": "abyssal_anchor",
		"name": "Abyssal Anchor",
		"archetype": BuildArchetype.GENERAL,
		"rarity": "Uncommon",
		"stat": "+40% Resistance",
		"desc": "Reduces Garbage Row and Gravity interference duration/severity by 40%. +30 Max HP.",
		"hp_bonus": 30.0
	},
	"storm_conduit": {
		"id": "storm_conduit",
		"name": "Storm Conduit",
		"archetype": BuildArchetype.GENERAL,
		"rarity": "Uncommon",
		"stat": "+2 Chain Bounces",
		"desc": "Lightning strikes and Conductive tiles bounce +2 additional times and deal x1.25 DMG.",
		"x_mult": 1.25,
		"element_filter": Element.LIGHTNING
	},
	"frostheart_locket": {
		"id": "frostheart_locket",
		"name": "Frostheart Locket",
		"archetype": BuildArchetype.GENERAL,
		"rarity": "Common",
		"stat": "+15 Shield / Wave",
		"desc": "Gain +15 Runic Shield at wave start. Chilled enemies take +25% damage from Shatter.",
		"shield_bonus": 15.0
	},
	"void_multiplier": {
		"id": "void_multiplier",
		"name": "Void Multiplier",
		"archetype": BuildArchetype.GENERAL,
		"rarity": "Legendary",
		"stat": "x1.75 All Damage",
		"desc": "Pure Balatro Foil Joker: Flat x1.75 multiplicative damage across every weapon, minion, and synergy.",
		"x_mult": 1.75
	}
}

const META_ATTRIBUTES: Dictionary = {
	"attack": {
		"id": "attack",
		"name": "Attack",
		"max_level": 100,
		"base_cost_gold": 50.0,
		"cost_growth": 1.28,
		"bonus_per_level": 0.12,
		"desc": "+12% multiplicative base Attack damage per rank."
	},
	"vitality": {
		"id": "vitality",
		"name": "Vitality",
		"max_level": 100,
		"base_cost_gold": 45.0,
		"cost_growth": 1.26,
		"bonus_per_level": 0.15,
		"desc": "+15% Max HP and +1 HP/s regeneration scaling per rank."
	},
	"fortune": {
		"id": "fortune",
		"name": "Fortune",
		"max_level": 75,
		"base_cost_gold": 65.0,
		"cost_growth": 1.32,
		"bonus_per_level": 0.14,
		"desc": "+14% Gold & Research gain + higher Rare/Legendary Relic odds."
	},
	"engineering": {
		"id": "engineering",
		"name": "Engineering",
		"max_level": 50,
		"base_cost_gold": 80.0,
		"cost_growth": 1.35,
		"bonus_per_level": 0.04,
		"desc": "+4% Weapon Attack Speed & +5% AoE radius per rank."
	},
	"mastery": {
		"id": "mastery",
		"name": "Mastery",
		"max_level": 60,
		"base_cost_gold": 90.0,
		"cost_growth": 1.34,
		"bonus_per_level": 0.10,
		"desc": "+10% Elemental Status, Synergy, and Minion potency per rank."
	}
}

const RESEARCH_NODES: Dictionary = {
	"unlock_synergies": {
		"id": "unlock_synergies",
		"name": "Elemental Alchemy",
		"cost_rp": 15.0,
		"prereq": "",
		"desc": "Unlocks full Elemental Synergies (Plasma Explosion, Frozen Forest, Wildfire, Shatter)."
	},
	"unlock_tile_mutations": {
		"id": "unlock_tile_mutations",
		"name": "Grid Mutations",
		"cost_rp": 25.0,
		"prereq": "",
		"desc": "Spawns Blessed (Starlight/Vitality) and Mutated (Volatile/Conductive/Overgrown) board cells."
	},
	"unlock_starting_relic": {
		"id": "unlock_starting_relic",
		"name": "Heirloom Vault",
		"cost_rp": 45.0,
		"prereq": "unlock_synergies",
		"desc": "Begin every descent with a free 1-of-3 Relic draft on Wave 1."
	},
	"unlock_extra_draft_reroll": {
		"id": "unlock_extra_draft_reroll",
		"name": "Fatespinner Dice",
		"cost_rp": 60.0,
		"prereq": "unlock_tile_mutations",
		"desc": "Grants +2 free Draft Rerolls per run."
	},
	"unlock_auto_cleanse": {
		"id": "unlock_auto_cleanse",
		"name": "Sanctified Line",
		"cost_rp": 90.0,
		"prereq": "unlock_tile_mutations",
		"desc": "Tetrises (4-line clears) automatically cleanse all Cursed cells on the board."
	},
	"unlock_inferno_nova": {
		"id": "unlock_inferno_nova",
		"name": "Inferno Resonance",
		"cost_rp": 130.0,
		"prereq": "unlock_starting_relic",
		"desc": "Fire damage & Burn ticks gain an extra x1.35 permanent multiplier."
	},
	"unlock_combo_overdrive": {
		"id": "unlock_combo_overdrive",
		"name": "Combo Overdrive",
		"cost_rp": 130.0,
		"prereq": "unlock_extra_draft_reroll",
		"desc": "Combo streaks decay 50% slower and add +8% Crit chance per streak step."
	},
	"unlock_necromancer_legion": {
		"id": "unlock_necromancer_legion",
		"name": "Ossuary Legion",
		"cost_rp": 140.0,
		"prereq": "unlock_auto_cleanse",
		"desc": "+2 permanent Max Spectral Minions and +35% Minion Attack Speed."
	},
	"unlock_ascension_boost": {
		"id": "unlock_ascension_boost",
		"name": "Abyssal Mastery",
		"cost_rp": 250.0,
		"prereq": "unlock_inferno_nova",
		"desc": "Doubles Prestige Void Shard yield and adds +25% bonus RP per Ascension tier."
	}
}

const PRESTIGE_BLESSINGS: Dictionary = {
	"void_might": {
		"id": "void_might",
		"name": "Void Might",
		"max_level": 50,
		"base_cost_shards": 1.0,
		"cost_growth": 1.65,
		"mult_per_level": 0.50,
		"desc": "+50% exponential Damage multiplier per rank (multiplicative with all Meta stats)."
	},
	"void_bastion": {
		"id": "void_bastion",
		"name": "Void Bastion",
		"max_level": 40,
		"base_cost_shards": 1.0,
		"cost_growth": 1.60,
		"mult_per_level": 0.40,
		"desc": "+40% Max HP & Starting Runic Shield per rank."
	},
	"void_avarice": {
		"id": "void_avarice",
		"name": "Void Avarice",
		"max_level": 40,
		"base_cost_shards": 2.0,
		"cost_growth": 1.70,
		"mult_per_level": 0.60,
		"desc": "+60% Gold & Research Point multiplier per rank."
	},
	"void_alchemy": {
		"id": "void_alchemy",
		"name": "Void Alchemy",
		"max_level": 25,
		"base_cost_shards": 3.0,
		"cost_growth": 1.85,
		"mult_per_level": 0.25,
		"desc": "+25% Elemental Synergy & Relic effect potency per rank."
	},
	"void_echo": {
		"id": "void_echo",
		"name": "Void Echo",
		"max_level": 10,
		"base_cost_shards": 5.0,
		"cost_growth": 2.20,
		"mult_per_level": 1.0,
		"desc": "Start runs with +1 additional Weapon Upgrade level per rank."
	}
}

const MAX_ASCENSION_LEVEL: int = 12


func get_piece_cells(piece_id: String, rotation_idx: int) -> Array:
	var rotations: Array = TETROMINO_SHAPES.get(piece_id, TETROMINO_SHAPES["T"])
	var idx: int = posmod(rotation_idx, 4)
	return rotations[idx]


func get_srs_kicks(piece_id: String, from_rot: int, to_rot: int) -> Array:
	if piece_id == "O":
		return [Vector2i.ZERO]
	var key: String = "%d>%d" % [posmod(from_rot, 4), posmod(to_rot, 4)]
	if piece_id == "I":
		return SRS_KICKS_I.get(key, [Vector2i.ZERO])
	return SRS_KICKS_JLSTZ.get(key, [Vector2i.ZERO])


func get_character_data(char_id: String) -> Dictionary:
	return CHARACTERS.get(char_id, CHARACTERS["ignis"])


func get_weapon_stats(piece_id: String, level: int) -> Dictionary:
	var base: Dictionary = WEAPONS.get(piece_id, WEAPONS["T"])
	var clamped_lvl: int = max(1, level)
	var is_evolved: bool = clamped_lvl >= 5
	var evo_bonus: float = 1.65 if is_evolved else 1.0
	var power: float = (float(base["base_power"]) + float(clamped_lvl - 1) * float(base["power_per_level"])) * evo_bonus
	var cd: float = max(0.32, float(base["base_cooldown"]) - float(clamped_lvl - 1) * float(base["cooldown_reduction_per_level"]))
	var projectiles: int = int(base["base_projectiles"]) + int(floor(float(clamped_lvl - 1) / 2.0)) + (2 if is_evolved else 0)
	var aoe: float = float(base["aoe_radius"]) * (1.0 + float(clamped_lvl - 1) * 0.08) * (1.25 if is_evolved else 1.0)
	return {
		"piece_id": piece_id,
		"name": base["evolution_name"] if is_evolved else base["name"],
		"base_name": base["name"],
		"level": clamped_lvl,
		"is_evolved": is_evolved,
		"element": base["element"],
		"archetype": base["archetype"],
		"power": power,
		"cooldown": cd,
		"projectiles": projectiles,
		"aoe_radius": aoe,
		"trigger_rule": base["trigger_rule"],
		"evolution_desc": base["evolution_desc"]
	}


func resolve_synergy(elem_a: int, elem_b: int) -> Dictionary:
	if elem_a == Element.NONE or elem_b == Element.NONE or elem_a == elem_b:
		return {}
	for syn_type in SYNERGIES.keys():
		var syn: Dictionary = SYNERGIES[syn_type]
		var pair: Array = syn["elements"]
		if (pair[0] == elem_a and pair[1] == elem_b) or (pair[1] == elem_a and pair[0] == elem_b):
			return syn
	return {}


func get_synergy_by_id(syn_id: String) -> Dictionary:
	for syn_type in SYNERGIES.keys():
		if SYNERGIES[syn_type]["id"] == syn_id:
			return SYNERGIES[syn_type]
	return {}


func get_ascension_modifiers(level: int) -> Dictionary:
	var asc: int = clampi(level, 0, MAX_ASCENSION_LEVEL)
	var enemy_hp_mult: float = pow(1.24, float(asc))
	var enemy_dmg_mult: float = 1.0 + float(asc) * 0.14
	var gravity_mult: float = 1.0 + float(asc) * 0.09
	var curse_chance: float = min(0.45, float(asc) * 0.032)
	var elite_rate_bonus: float = float(asc) * 0.03
	var interference_cd_mult: float = max(0.50, 1.0 - float(asc) * 0.035)
	var gold_mult: float = 1.0 + float(asc) * 0.25
	var research_mult: float = 1.0 + float(asc) * 0.30

	var title: String = "Depth 0: Abyssal Gate"
	var summary: String = "Standard rules. Learn Tetromino weapons and elemental combos."
	if asc > 0:
		title = "Ascension %d" % asc
		summary = "Enemy HP x%.2f | Enemy DMG x%.2f | Gravity +%.0f%% | Rewards +%.0f%% Gold & +%.0f%% RP" % [
			enemy_hp_mult,
			enemy_dmg_mult,
			(gravity_mult - 1.0) * 100.0,
			(gold_mult - 1.0) * 100.0,
			(research_mult - 1.0) * 100.0
		]
	return {
		"level": asc,
		"title": title,
		"summary": summary,
		"enemy_hp_mult": enemy_hp_mult,
		"enemy_dmg_mult": enemy_dmg_mult,
		"gravity_mult": gravity_mult,
		"curse_chance": curse_chance,
		"elite_rate_bonus": elite_rate_bonus,
		"interference_cd_mult": interference_cd_mult,
		"gold_mult": gold_mult,
		"research_mult": research_mult
	}


func get_enemy_stats_for_wave(enemy_id: String, wave: int, ascension_level: int = 0) -> Dictionary:
	var template: Dictionary = ENEMIES.get(enemy_id, ENEMIES["slime"])
	var asc_mods: Dictionary = get_ascension_modifiers(ascension_level)
	var w: int = max(1, wave)

	# Smooth early waves escalating exponentially in endless depths
	var wave_hp_scale: BigNumber = BigNumber.from_float(pow(1.19, float(w - 1)))
	if w > 15:
		wave_hp_scale = wave_hp_scale.mul(BigNumber.from_float(pow(1.08, float(w - 15))))

	var scaled_hp: BigNumber = BigNumber.from_float(float(template["base_hp"])) \
		.mul(wave_hp_scale) \
		.mul_float(float(asc_mods["enemy_hp_mult"]))

	var scaled_dmg: float = float(template["base_damage"]) * (1.0 + float(w - 1) * 0.14) * float(asc_mods["enemy_dmg_mult"])
	var scaled_gold: BigNumber = BigNumber.from_float(float(template["gold_reward"])) \
		.mul_float(1.0 + float(w - 1) * 0.22) \
		.mul_float(float(asc_mods["gold_mult"]))
	var scaled_rp: BigNumber = BigNumber.from_float(float(template["research_reward"])) \
		.mul_float(1.0 + float(w - 1) * 0.18) \
		.mul_float(float(asc_mods["research_mult"]))
	var scaled_xp: float = float(template["xp_reward"]) * (1.0 + float(w - 1) * 0.15)
	var cd: float = max(2.8, float(template["interference_cooldown"]) * float(asc_mods["interference_cd_mult"]))

	return {
		"id": template["id"],
		"name": template["name"],
		"tier": template["tier"],
		"hp": scaled_hp,
		"damage": scaled_dmg,
		"move_speed": float(template["move_speed"]) * (1.0 + min(0.8, float(w - 1) * 0.02)),
		"interference": template["interference"],
		"interference_cooldown": cd,
		"interference_desc": template["interference_desc"],
		"gold_reward": scaled_gold,
		"research_reward": scaled_rp,
		"xp_reward": scaled_xp,
		"phases": template.get("phases", [])
	}


func get_meta_attribute_cost(attr_id: String, current_level: int) -> BigNumber:
	var def: Dictionary = META_ATTRIBUTES.get(attr_id, {})
	if def.is_empty():
		return BigNumber.zero()
	var base_cost: float = float(def["base_cost_gold"])
	var growth: float = float(def["cost_growth"])
	return BigNumber.from_float(base_cost).mul(BigNumber.from_float(growth).pow_int(current_level)).floor_val()


func get_prestige_blessing_cost(blessing_id: String, current_level: int) -> BigNumber:
	var def: Dictionary = PRESTIGE_BLESSINGS.get(blessing_id, {})
	if def.is_empty():
		return BigNumber.zero()
	var base_cost: float = float(def["base_cost_shards"])
	var growth: float = float(def["cost_growth"])
	return BigNumber.from_float(base_cost).mul(BigNumber.from_float(growth).pow_int(current_level)).floor_val()


func get_relic_pool(exclude_ids: Array[String] = []) -> Array[Dictionary]:
	var pool: Array[Dictionary] = []
	for key in RELICS.keys():
		if not exclude_ids.has(key):
			pool.append(RELICS[key])
	return pool
