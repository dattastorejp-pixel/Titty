extends Node

## AssetRegistry Autoload
## Loads Cute Dark-Fantasy Pixel Art PNGs from res://assets/generated/... if available,
## and generates crisp, expressive procedural high-resolution pixel-art ImageTextures (128x128 & 256x256)
## as immediate fallbacks so the game runs cleanly out-of-the-box with zero missing asset errors.

const GENERATED_ROOT: String = "res://assets/generated"
const OUTLINE_HEX: String = "#141020"

var _cache: Dictionary = {}
var _render_target_size: int = 128

# Uploaded Ignis sprite atlas: 6 columns x 4 rows, 208x208 pixels per cell.
# Keep the source resolution independent from the 72x72 battle-arena display rect.
const IGNIS_SPRITESHEET_PATH: String = "res://1797310182483.png"
const IGNIS_FRAME_SIZE: int = 208
const IGNIS_ANIMATIONS: Dictionary = {
	"idle": {"row": 0, "frames": 4},
	"attack": {"row": 1, "frames": 6},
	"hurt": {"row": 2, "frames": 3},
	"death": {"row": 3, "frames": 6}
}
var _ignis_spritesheet: Texture2D = null

# Currated Cute Dark-Fantasy Pixel Art Palettes
const PALETTES: Dictionary = {
	"ignis": {
		".": "", "o": "#141020", "k": "#2a162d", "r": "#8e1d36", "R": "#d93b3b",
		"f": "#ff7a29", "y": "#ffd447", "s": "#f8d5ba", "e": "#ffe770", "w": "#fff7d6"
	},
	"vex": {
		".": "", "o": "#141020", "d": "#1f1838", "p": "#4b2c78", "P": "#8952d6",
		"c": "#3ce6ff", "C": "#b5f8ff", "s": "#e8d2e6", "w": "#ffffff"
	},
	"mirella": {
		".": "", "o": "#141020", "d": "#1e162e", "m": "#4a2e66", "g": "#2f9e66",
		"G": "#6cff9c", "b": "#e7e0d8", "s": "#d7cfd8", "w": "#f8fff5"
	},
	"oakhaven": {
		".": "", "o": "#141020", "a": "#36415c", "A": "#657aa6", "b": "#9c6b30",
		"g": "#f2b84b", "c": "#63e0ff", "C": "#d4fbff", "s": "#f3c9a8", "w": "#ffffff"
	},
	"slime": {
		".": "", "o": "#141020", "d": "#1f5c3e", "g": "#3bbf63", "G": "#8aff78",
		"h": "#d6ffba", "y": "#ffe45e", "b": "#d8dfd6"
	},
	"goblin": {
		".": "", "o": "#141020", "g": "#4a8f49", "G": "#7ccf5b", "l": "#5e3d2b",
		"L": "#966341", "y": "#ffd84d", "c": "#4ad9ff", "r": "#d94545"
	},
	"mimic": {
		".": "", "o": "#141020", "w": "#5c3322", "W": "#945435", "g": "#d49a2a",
		"G": "#ffe066", "t": "#f2eadf", "p": "#a83279", "r": "#ff3859"
	},
	"ice_witch": {
		".": "", "o": "#141020", "b": "#202e5e", "B": "#3b5ca8", "c": "#5ce6ff",
		"C": "#d9fcff", "s": "#d8e9f8", "p": "#7b4fb8"
	},
	"necromancer": {
		".": "", "o": "#141020", "p": "#2b193d", "P": "#5c3185", "b": "#e2d9cc",
		"g": "#38c973", "G": "#96ffb8", "w": "#ffffff"
	},
	"gravity_golem": {
		".": "", "o": "#141020", "s": "#2f2c42", "S": "#5a557a", "l": "#8c86ab",
		"m": "#b83bff", "M": "#ff87ff", "w": "#ffe6ff"
	},
	"dragon": {
		".": "", "o": "#141020", "d": "#301d2e", "r": "#992638", "R": "#e0483e",
		"f": "#ff9130", "y": "#ffe159", "h": "#fff4b8"
	},
	"elite_warden": {
		".": "", "o": "#141020", "a": "#2c293d", "A": "#575275", "r": "#b5284c",
		"R": "#ff4a6e", "p": "#a85cff", "g": "#e6b84c"
	},
	"elite_pyromancer": {
		".": "", "o": "#141020", "r": "#781d30", "R": "#d93b3b", "f": "#ff8329",
		"y": "#ffe45e", "g": "#c49435", "w": "#fff5cc"
	},
	"elite_chrono_mage": {
		".": "", "o": "#141020", "b": "#2c2352", "B": "#52438f", "g": "#d9a738",
		"G": "#ffe375", "c": "#47e3ff", "C": "#c9fbff"
	},
	"miniboss_lich_lord": {
		".": "", "o": "#141020", "p": "#25143b", "P": "#612c94", "b": "#ebe2d3",
		"g": "#39d97c", "G": "#adffc9", "y": "#ffd447"
	},
	"miniboss_iron_colossus": {
		".": "", "o": "#141020", "i": "#2d3245", "I": "#5d6785", "h": "#95a3c4",
		"f": "#ff6a29", "y": "#ffd447", "r": "#c93232"
	},
	"boss_abyssal_wyrm": {
		".": "", "o": "#141020", "d": "#21142e", "p": "#5d267a", "r": "#c7244d",
		"R": "#ff4a68", "g": "#f2be49", "y": "#fff08a", "c": "#b878ff"
	},
	"boss_void_architect": {
		".": "", "o": "#141020", "v": "#18112b", "p": "#4c2882", "P": "#9d5cff",
		"c": "#3de8ff", "m": "#ff4fc4", "w": "#ffffff"
	},
	"weapon_i": {".": "", "o": "#141020", "d": "#1a4d6e", "c": "#2ec8ff", "C": "#a6f4ff", "w": "#ffffff"},
	"weapon_o": {".": "", "o": "#141020", "d": "#363847", "g": "#d99b29", "y": "#ffe054", "r": "#ff5436", "w": "#ffffff"},
	"weapon_t": {".": "", "o": "#141020", "d": "#3e1f69", "p": "#9b4dff", "P": "#d99cff", "c": "#6ef0ff", "w": "#ffffff"},
	"weapon_l": {".": "", "o": "#141020", "d": "#782028", "r": "#e84a27", "f": "#ff952b", "y": "#ffeb66", "w": "#ffffff"},
	"weapon_j": {".": "", "o": "#141020", "d": "#1f3e78", "b": "#3b8bff", "c": "#6ee8ff", "w": "#e8fcff"},
	"weapon_s": {".": "", "o": "#141020", "d": "#1b4d33", "g": "#38c768", "G": "#96ff6b", "p": "#a259ff", "w": "#e5ffd4"},
	"weapon_z": {".": "", "o": "#141020", "d": "#5c3b14", "y": "#ffd426", "Y": "#fff480", "c": "#70f0ff", "w": "#ffffff"},
	"elem_fire": {".": "", "o": "#141020", "r": "#c42929", "f": "#ff7726", "y": "#ffe14d", "w": "#fff7c7"},
	"elem_ice": {".": "", "o": "#141020", "b": "#2c68b8", "c": "#63e0ff", "w": "#ebfcff"},
	"elem_lightning": {".": "", "o": "#141020", "b": "#2d78c4", "y": "#ffd92e", "Y": "#fff48a", "w": "#ffffff"},
	"elem_nature": {".": "", "o": "#141020", "d": "#1f5932", "g": "#3cc964", "G": "#9eff75", "w": "#e8ffdb"},
	"syn_plasma_explosion": {".": "", "o": "#141020", "m": "#d92b96", "M": "#ff6be2", "f": "#ff8329", "y": "#ffe859", "w": "#ffffff"},
	"syn_frozen_forest": {".": "", "o": "#141020", "g": "#2b8f5e", "G": "#70f5a3", "c": "#52deff", "w": "#e6fcff"},
	"syn_wildfire": {".": "", "o": "#141020", "r": "#cf2936", "f": "#ff7b29", "g": "#52e373", "y": "#ffec66"},
	"syn_shatter": {".": "", "o": "#141020", "b": "#2e65bd", "c": "#6eeeff", "y": "#ffe138", "w": "#ffffff"},
	"projectiles": {
		".": "", "o": "#141020", "r": "#d93b3b", "f": "#ff8329", "y": "#ffd447",
		"b": "#2c68b8", "c": "#3ce6ff", "g": "#38c768", "G": "#96ff6b",
		"p": "#8952d6", "P": "#b85cff", "w": "#ffffff"
	},
	"relics": {
		".": "", "o": "#141020", "d": "#302840", "s": "#8d99b8", "S": "#d4deed",
		"g": "#d19326", "G": "#ffe159", "r": "#e0364d", "f": "#ff812b",
		"c": "#42e3ff", "p": "#9b54ff", "m": "#ff59c7", "e": "#4be37b", "w": "#ffffff"
	},
	"tiles": {
		".": "", "o": "#141020", "d": "#252038", "g": "#e6ae35", "y": "#fff078",
		"e": "#3fd677", "E": "#a6ffb8", "p": "#683094", "P": "#ba6eff",
		"r": "#d42b47", "R": "#ff7083", "f": "#ff7726", "c": "#47e3ff", "w": "#ffffff"
	},
	"ui": {
		".": "", "o": "#141020", "g": "#d49524", "G": "#ffe154", "c": "#42dfff",
		"C": "#c4f9ff", "p": "#9c47ff", "m": "#ff54d1", "r": "#d62943", "R": "#ff697a",
		"s": "#647299", "S": "#b8c7eb", "b": "#e8e1d5", "w": "#ffffff"
	}
}


func _ready() -> void:
	preload_core_assets()


func preload_core_assets() -> void:
	for char_id in ["ignis", "vex", "mirella", "oakhaven"]:
		get_character_texture(char_id)
	for piece_id in ["i", "o", "t", "l", "j", "s", "z"]:
		get_weapon_texture(piece_id)
	for elem_id in ["fire", "ice", "lightning", "nature"]:
		get_element_texture(elem_id)
		get_projectile_texture(elem_id)
		get_impact_texture(elem_id)
	for syn_id in ["plasma_explosion", "frozen_forest", "wildfire", "shatter"]:
		get_synergy_texture(syn_id)


func get_character_texture(char_id: String) -> Texture2D:
	return get_texture("characters", char_id)


func get_character_animation_frame(char_id: String, animation: String = "idle", frame_index: int = 0) -> Texture2D:
	# Other characters retain their existing single-texture path unchanged.
	if char_id != "ignis":
		return get_character_texture(char_id)

	if _ignis_spritesheet == null and ResourceLoader.exists(IGNIS_SPRITESHEET_PATH):
		_ignis_spritesheet = load(IGNIS_SPRITESHEET_PATH) as Texture2D
	if _ignis_spritesheet == null:
		return get_character_texture(char_id)

	var animation_data: Dictionary = IGNIS_ANIMATIONS.get(animation, IGNIS_ANIMATIONS["idle"])
	var frame_count: int = int(animation_data["frames"])
	var row: int = int(animation_data["row"])
	var column: int = posmod(frame_index, frame_count)
	var cache_key: String = "characters/ignis/%s/%d" % [animation, column]
	if _cache.has(cache_key):
		return _cache[cache_key]

	var atlas_frame := AtlasTexture.new()
	atlas_frame.atlas = _ignis_spritesheet
	atlas_frame.region = Rect2(
		float(column * IGNIS_FRAME_SIZE),
		float(row * IGNIS_FRAME_SIZE),
		float(IGNIS_FRAME_SIZE),
		float(IGNIS_FRAME_SIZE)
	)
	atlas_frame.filter_clip = true
	_cache[cache_key] = atlas_frame
	return atlas_frame


func get_enemy_texture(enemy_id: String) -> Texture2D:
	return get_texture("enemies", enemy_id)


func get_weapon_texture(piece_id: String) -> Texture2D:
	var key: String = piece_id.to_lower()
	if not key.begins_with("weapon_"):
		key = "weapon_" + key
	return get_texture("weapons", key)


func get_element_texture(elem_id: String) -> Texture2D:
	var key: String = elem_id.to_lower()
	if not key.begins_with("elem_"):
		key = "elem_" + key
	return get_texture("elements", key)


func get_synergy_texture(syn_id: String) -> Texture2D:
	var key: String = syn_id.to_lower()
	if not key.begins_with("syn_"):
		key = "syn_" + key
	return get_texture("synergies", key)


func get_projectile_texture(elem_id: String) -> Texture2D:
	var key: String = elem_id.to_lower()
	if not key.begins_with("proj_"):
		key = "proj_" + key
	return get_texture("projectiles", key)


func get_impact_texture(elem_id: String) -> Texture2D:
	var key: String = elem_id.to_lower()
	if not key.begins_with("impact_"):
		key = "impact_" + key
	return get_texture("projectiles", key)


func get_relic_texture(relic_id: String) -> Texture2D:
	var key: String = relic_id.to_lower()
	if not key.begins_with("relic_"):
		key = "relic_" + key
	return get_texture("relics", key)


func get_tile_modifier_texture(mod_id: String) -> Texture2D:
	var key: String = mod_id.to_lower()
	if not key.begins_with("tile_"):
		key = "tile_" + key
	return get_texture("tiles", key)


func get_ui_texture(icon_id: String) -> Texture2D:
	var key: String = icon_id.to_lower()
	if not key.begins_with("icon_"):
		key = "icon_" + key
	return get_texture("ui", key)


func get_texture(category: String, id: String) -> Texture2D:
	var cache_key: String = "%s/%s" % [category, id]
	if _cache.has(cache_key):
		return _cache[cache_key]

	var disk_path: String = "%s/%s/%s.png" % [GENERATED_ROOT, category, id]
	if ResourceLoader.exists(disk_path):
		var loaded: Resource = load(disk_path)
		if loaded is Texture2D:
			_cache[cache_key] = loaded
			return loaded

	# Render procedural art at its native target resolution. Do not upscale a 16x16
	# matrix after the fact: matrix cells are rasterized directly into 128/256px canvases.
	var target_res: int = 128
	if category == "enemies" and (id.begins_with("elite_") or id.begins_with("miniboss_") or id.begins_with("boss_")):
		target_res = 256
	_render_target_size = target_res
	var img: Image = _build_procedural_pixel_art(category, id)
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_cache[cache_key] = tex
	return tex


func clear_cache() -> void:
	_cache.clear()


func get_asset_status_report() -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	var manifest: Dictionary = {
		"characters": ["ignis", "vex", "mirella", "oakhaven"],
		"enemies": [
			"slime", "goblin", "mimic", "ice_witch", "necromancer", "gravity_golem", "dragon",
			"elite_warden", "elite_pyromancer", "elite_chrono_mage",
			"miniboss_lich_lord", "miniboss_iron_colossus",
			"boss_abyssal_wyrm", "boss_void_architect"
		],
		"weapons": ["weapon_i", "weapon_o", "weapon_t", "weapon_l", "weapon_j", "weapon_s", "weapon_z"],
		"elements": ["elem_fire", "elem_ice", "elem_lightning", "elem_nature"],
		"synergies": ["syn_plasma_explosion", "syn_frozen_forest", "syn_wildfire", "syn_shatter"],
		"projectiles": [
			"proj_fire", "proj_ice", "proj_lightning", "proj_nature", "proj_arcane",
			"impact_fire", "impact_ice", "impact_lightning", "impact_nature", "impact_arcane"
		],
		"relics": [
			"relic_pyromaniacs_monocle", "relic_cinder_crown", "relic_brimstone_ledger", "relic_ember_heart",
			"relic_metronome_sigil", "relic_cascade_joker", "relic_phantom_tetrad", "relic_tempo_prism",
			"relic_soul_phylactery", "relic_ossuary_bell", "relic_lichs_pact", "relic_graveyard_shift",
			"relic_gilded_blueprint", "relic_prism_catalyst", "relic_abyssal_anchor",
			"relic_storm_conduit", "relic_frostheart_locket", "relic_void_multiplier"
		],
		"tiles": [
			"tile_blessed_starlight", "tile_blessed_vitality",
			"tile_cursed_gloom", "tile_cursed_hex",
			"tile_mut_volatile", "tile_mut_conductive", "tile_mut_overgrown"
		],
		"ui": [
			"icon_gold", "icon_research", "icon_prestige",
			"icon_heart", "icon_shield", "icon_crown", "icon_skull"
		]
	}
	for category in manifest.keys():
		var ids: Array = manifest[category]
		for item_id in ids:
			var disk_path: String = "%s/%s/%s.png" % [GENERATED_ROOT, category, item_id]
			var on_disk: bool = ResourceLoader.exists(disk_path)
			entries.append({
				"category": category,
				"id": item_id,
				"disk_path": disk_path,
				"is_disk_loaded": on_disk,
				"texture": get_texture(category, item_id)
			})
	return entries


func _render_matrix(rows: Array[String], palette_key: String, pad_to: int = 0) -> Image:
	var h: int = rows.size()
	var w: int = rows[0].length() if h > 0 else 16
	var target_size: int = max(pad_to, max(_render_target_size, max(w, h)))
	var offset_x: int = int((target_size - w) / 2)
	var offset_y: int = int((target_size - h) / 2)
	var cell_w: float = float(target_size) / float(maxi(1, w))
	var cell_h: float = float(target_size) / float(maxi(1, h))

	var img: Image = Image.create_empty(target_size, target_size, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var pal: Dictionary = PALETTES.get(palette_key, PALETTES["relics"])
	var outline: Color = Color(OUTLINE_HEX)

	for y in range(h):
		var row: String = rows[y]
		for x in range(min(w, row.length())):
			var ch: String = row[x]
			if ch == "." or ch == " ":
				continue
			var hex: String = str(pal.get(ch, OUTLINE_HEX))
			if hex.is_empty():
				continue
			var base_col: Color = Color(hex)
			var left: int = offset_x + int(floor(float(x) * cell_w))
			var top: int = offset_y + int(floor(float(y) * cell_h))
			var right: int = offset_x + int(floor(float(x + 1) * cell_w))
			var bottom: int = offset_y + int(floor(float(y + 1) * cell_h))
			var cw: int = maxi(1, right - left)
			var chh: int = maxi(1, bottom - top)
			var rect := Rect2i(left, top, cw, chh)

			if base_col.is_equal_approx(outline):
				# Keep interior dark details solid, but rasterize silhouette outlines as
				# crisp one-pixel strokes instead of eight/sixteen-pixel blocks.
				var neighbors: Array[Vector2i] = [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
				var touches_empty: bool = false
				for offset in neighbors:
					var neighbor_ch: String = _matrix_char(rows, x + offset.x, y + offset.y)
					if neighbor_ch == "." or neighbor_ch == " ":
						touches_empty = true
						break
				if not touches_empty:
					img.fill_rect(rect, outline)
				else:
					if _matrix_char(rows, x, y - 1) != "o":
						img.fill_rect(Rect2i(left, top, cw, 1), outline)
					if _matrix_char(rows, x + 1, y) != "o":
						img.fill_rect(Rect2i(right - 1, top, 1, chh), outline)
					if _matrix_char(rows, x, y + 1) != "o":
						img.fill_rect(Rect2i(left, bottom - 1, cw, 1), outline)
					if _matrix_char(rows, x - 1, y) != "o":
						img.fill_rect(Rect2i(left, top, 1, chh), outline)
				continue

			img.fill_rect(rect, base_col)
			# Add tiny bevels, specular flecks and restrained dither inside each
			# original cluster. These details are authored at native pixel scale.
			if cw >= 6 and chh >= 6:
				img.fill_rect(Rect2i(left + 1, top + 1, maxi(1, int(cw / 3)), 1), base_col.lightened(0.16))
				img.set_pixel(right - 2, bottom - 2, base_col.darkened(0.14))
				if (x * 13 + y * 7) % 9 == 0:
					img.set_pixel(left + int(cw / 2), top + int(chh / 2), base_col.lightened(0.08))
	return img


func _matrix_char(rows: Array[String], x: int, y: int) -> String:
	if y < 0 or y >= rows.size():
		return "."
	if x < 0 or x >= rows[y].length():
		return "."
	return rows[y][x]


func _build_procedural_pixel_art(category: String, id: String) -> Image:
	match category:
		"characters":
			return _build_character_image(id)
		"enemies":
			return _build_enemy_image(id)
		"weapons":
			return _build_weapon_image(id)
		"elements":
			return _build_element_image(id)
		"synergies":
			return _build_synergy_image(id)
		"projectiles":
			return _build_projectile_image(id)
		"relics":
			return _build_relic_image(id)
		"tiles":
			return _build_tile_image(id)
		"ui":
			return _build_ui_image(id)
	return _build_fallback_emblem(id)


func _build_character_image(id: String) -> Image:
	var rows: Array[String] = []
	match id:
		"ignis":
			rows = [
				"......oooo......",
				".....orRRro.....",
				"....orRRRRro....",
				"...orRkkkkRro...",
				"...orRksskRro...",
				"..oorRsesRrooy..",
				"..orRsssssRoofy.",
				"...oorkkkro..oy.",
				"..ooorRRRRoo.ok.",
				".orRRfyfRRRoyok.",
				".orRffyffRRo.ok.",
				"..oorRRRRoo..ok.",
				"...orkkkko...ok.",
				"...ork..ko...oo.",
				"...ooo..ooo.....",
				"................"
			]
		"vex":
			rows = [
				".....oooooo.....",
				"....opPPPPpo....",
				"...opPddddPpo...",
				"...opPdssPppo...",
				"..oopPcsscPpoo..",
				"..opPddddddPpo..",
				"...opPccccPpo...",
				"..ooopPPPPpooo..",
				".ocCopPddPpoCco.",
				".ocCopPPPPpoCco.",
				"..ooopPddPpooo..",
				"....opPddPpo....",
				"....opP..Ppo....",
				"....ooo..ooo....",
				"................",
				"................"
			]
		"mirella":
			rows = [
				"....oobbbboo....",
				".....obbbbo.....",
				"....ommmmmmo....",
				"...omddddddmo...",
				"...omdsGGsdmo...",
				"...omdssssdmo...",
				"..oomdmmmmddoo..",
				".ommmddddddmmmo.",
				".omdmdGGGGdmdmo.",
				".omdmdGGGGdmdmo.",
				"..oomddddddmooo.",
				"....omddddmo....",
				"....omd..dmo....",
				"....ooo..ooo....",
				"................",
				"................"
			]
		_: # oakhaven
			rows = [
				"....oooooooo....",
				"...oAAAAAAAAo...",
				"...oAaaaaaaAo...",
				"..ooAssssssaAo..",
				"..oAassccssaaAo.",
				"..oAaggggggaaAo.",
				".ooaAAAAAAAAaao.",
				"ocCoaAAggAAaobgo",
				"ocCoaAAAAAAaobbo",
				"ocCoaAAaaAAao.oo",
				".oo.oaaaaaaao...",
				"....oaaooaao....",
				"....oaaooaao....",
				"....oooo.oooo...",
				"................",
				"................"
			]
	return _render_matrix(rows, id if PALETTES.has(id) else "oakhaven")


func _build_enemy_image(id: String) -> Image:
	var rows: Array[String] = []
	match id:
		"slime":
			rows = [
				"................",
				".....oooooo.....",
				"...oogGGGGgoo...",
				"..ogGGhhhhGggo..",
				"..ogGggggggGgo..",
				".ogGgyoggyogGgo.",
				".ogGgyoggyogGgo.",
				".ogGggggggggGgo.",
				".odggbbggbbggdo.",
				".odggbbggbbggdo.",
				".oddddddddddddo.",
				"..oooooooooooo..",
				"................",
				"................",
				"................",
				"................"
			]
		"goblin":
			rows = [
				"................",
				".oo..........oo.",
				"oGGo.oooooo.oGGo",
				".oGGoGGGGGGooGo.",
				"..oGGGggggGGGo..",
				"..oGoyogGoyogo..",
				"..oGGggggggGGo..",
				"...oolLLLLloo...",
				"..olLLlclLLllo..",
				"..olLLcCcLLllo..",
				"...olLLLLLLlo...",
				"....oGGo.oGGo...",
				"....ooo...ooo...",
				"................",
				"................",
				"................"
			]
		"mimic":
			rows = [
				"................",
				"..oooooooooooo..",
				".ogGWWWWWWWWGgo.",
				".oWwwwwwwwwwwWo.",
				".ogGGggggggGGgo.",
				".ororororororor.",
				".ototototototot.",
				".ooppppppppppoo.",
				".ototototototot.",
				".ogWWWWWWWWWWgo.",
				".oWwwgGGGGgwwWo.",
				".ogWWWWWWWWWWgo.",
				"..oooooooooooo..",
				"................",
				"................",
				"................"
			]
		"ice_witch":
			rows = [
				".......oo.......",
				"......oBBo......",
				".....oBBBBoo....",
				"...ooBBBBBBoo...",
				"..oCCCCCCCCCCo..",
				"...oBssssssBo...",
				"...oBscooCsBo...",
				"....oBssssBo....",
				"...ooBBBBBBoo...",
				"..oBpBBBBBBpBo..",
				"..ocCoBBBBBo....",
				"...oo.oBBBo.....",
				"......oBBBo.....",
				"......ooooo.....",
				"................",
				"................"
			]
		"necromancer":
			rows = [
				".....oooooo.....",
				"....oPPPPPPo....",
				"...oPddddddPo...",
				"...oPdbbbbdPo...",
				"...oPdbGbbdPo...",
				"..ooPddddddPoo..",
				".oPPpPPPPPPpPPo.",
				".oPpoppppppoPPo.",
				"..oGoPPPPPPo.oo.",
				"..oGooPddPoo....",
				"...o..oPPo......",
				"......oPPo......",
				"......oooo......",
				"................",
				"................",
				"................"
			]
		"gravity_golem":
			rows = [
				"....oooooooo....",
				"...ollllllllo...",
				"..olSSSSSSSSlo..",
				".oolSssssssSloo.",
				".oSoSsSMMSsSoSo.",
				".oSoSsMwwMsSoSo.",
				".oSoSsSMMSsSoSo.",
				".oo.oSSSSSSo.oo.",
				"....oSssssSo....",
				".oo.oSssssSo.oo.",
				"oSSooSsoosSooSSo",
				"oSSooSsoosSooSSo",
				".oo..ooo.ooo.oo.",
				"................",
				"................",
				"................"
			]
		"dragon":
			rows = [
				"..oo........oo..",
				"..oro.oooo.oro..",
				".odRroRRRRorRdo.",
				"..odRRRRRRRdo...",
				"...oRoyRyoRo....",
				"..ooRRRRRRRoo...",
				".oRddRyyyyRddRo.",
				".odddRfyyfRdddo.",
				"..oo.oRffRo.oo..",
				"....ooRRRRoo....",
				"....orRo.orRo...",
				"....ooo...ooo...",
				"................",
				"................",
				"................",
				"................"
			]
		"elite_warden":
			rows = [
				"..oo........oo..",
				"..oaoooooooao...",
				"..oAAAAAAAAAAo..",
				"..oAaaRaaRaaAo..",
				"..oAaaaaaaaaAo..",
				".ooArrrrrrrrAoo.",
				"opporAAAAAAAao..",
				".ooorAAgggAAao..",
				".oaooAAAAAAAao..",
				".oao.oAAAAAo....",
				".oao.oaaooaao...",
				".ooo.oooo.oooo..",
				"................",
				"................",
				"................",
				"................"
			]
		"elite_pyromancer":
			rows = [
				"....og.gg.go....",
				"....oGGGGGGoo...",
				"...orRRRRRRro...",
				"..orRryyyyrRro..",
				"..orRRRRRRRRro..",
				".oyoorRRRRrooyo.",
				".ofyorRffRroyfo.",
				"..oo.orRRro.oo..",
				".....orRRro.....",
				"....oorRRroo....",
				"....ofr..rfo....",
				".....oo..oo.....",
				"................",
				"................",
				"................",
				"................"
			]
		"elite_chrono_mage":
			rows = [
				"....oooooooo....",
				"...ogGGGGGGgo...",
				"..oBoCCCCCCoBo..",
				"..oBoCooooCoBo..",
				"..oBoGccccGoBo..",
				"...oBBBBBBBBo...",
				"..ooBggggggBoo..",
				".oBBBbbbbbbBBBo.",
				".oBboBCCCCBoBbo.",
				"..oooBGGGGbooo..",
				".....oBBBBo.....",
				".....oo..oo.....",
				"................",
				"................",
				"................",
				"................"
			]
		"miniboss_lich_lord":
			rows = [
				"...oy.oyyo.yo...",
				"...oyyyyyyyyo...",
				"....obbbbbbo....",
				"...obboGGobbo...",
				"...obbbbbbbbo...",
				"..ooPPPPPPPPoo..",
				".oPPpddddddpPPo.",
				".oGopPbbbbPpOGo.",
				".oooPppppppPooo.",
				"...oPddddddPo...",
				"...oPPppppPPo...",
				"...ooo....ooo...",
				"................",
				"................",
				"................",
				"................"
			]
		"miniboss_iron_colossus":
			rows = [
				"...oooooooooo...",
				"..ohhhhhhhhhho..",
				"..oIIIIIIIIIIo..",
				".ooIirrrrrriIoo.",
				".oIiIIffffIIiIo.",
				".oIiIfyyyyfIiIo.",
				".oIiIIffffIIiIo.",
				".oIiIIIIIIIIiIo.",
				".oo.oIIIIIIo.oo.",
				"....oIIooIIo....",
				"....oIIooIIo....",
				"....ooo..ooo....",
				"................",
				"................",
				"................",
				"................"
			]
		"boss_abyssal_wyrm":
			rows = [
				"oo..og.gg.go..oo",
				"odoorRRRRRRroodo",
				"odpoRRRRRRRRopdo",
				".odpoRcRRcRopdo.",
				"..ooorRRRRrooo..",
				".oRddRggggRddRo.",
				"oRdddRgyygRdddro",
				"oRddoRRRRRRoRddo",
				".oo..oRyyRo..oo.",
				"....oRppppRo....",
				"...oRRo..oRRo...",
				"...ooo....ooo...",
				"................",
				"................",
				"................",
				"................"
			]
		_: # boss_void_architect
			rows = [
				"..oc.oo..oo.mc..",
				".ocooPPPPPPoomo.",
				"..oPvvvvvvvvPo..",
				".oPvcwvvvvcvwPo.",
				"..oPvvvvvvvvPo..",
				".omooPPPPPPooco.",
				"omoPppppppppPococ",
				".ooPvvvvvvvvPoo.",
				"..oPppwwwwppPo..",
				"...oPvvvvvvPo...",
				"..oPPo....oPPo..",
				"..ooo......ooo..",
				"................",
				"................",
				"................",
				"................"
			]
	return _render_matrix(rows, id if PALETTES.has(id) else "slime")


func _build_weapon_image(id: String) -> Image:
	var rows: Array[String] = []
	match id:
		"weapon_i":
			rows = [
				".......oo.......",
				"......oCCo......",
				"......oCCo......",
				".....oCwwCo.....",
				".....ocCCco.....",
				".....ocCCco.....",
				".....ocCCco.....",
				".....ocCCco.....",
				".....oCwwCo.....",
				"......oCCo......",
				"......occo......",
				"......oddo......",
				"......oddo......",
				"......oooo......",
				"................",
				"................"
			]
		"weapon_o":
			rows = [
				".........oo.....",
				"........orwo....",
				".......oyro.....",
				"......oggo......",
				"...oooooooooo...",
				"..ogGGGGGGGGgo..",
				"..ogGddddddGgo..",
				"..ogGdwwwwdGgo..",
				"..ogGdwwwwdGgo..",
				"..ogGddddddGgo..",
				"..ogGGGGGGGGgo..",
				"...oooooooooo...",
				"................",
				"................",
				"................",
				"................"
			]
		"weapon_t":
			rows = [
				"......oooo......",
				".....ocwwco.....",
				"..oooooooooooo..",
				".oPPPPPPPPPPPPo.",
				".opppPwwwwPpppo.",
				"..oooopPPpoooo..",
				".....opPPpo.....",
				"    oPppppPo    ",
				"...ocooPPooco...",
				"...oo..PP..oo...",
				"......oPPo......",
				"......oooo......",
				"................",
				"................",
				"................",
				"................"
			]
		"weapon_l":
			rows = [
				"....oooo........",
				"...oyyyyo.......",
				"...offffo.......",
				"...offffo.......",
				"...orrffo.......",
				"...orrffo.......",
				"...orrrro.......",
				"...orrrrooooo...",
				"...orrrrffffyo..",
				"...oddddrrrffwo.",
				"....oooooooooo..",
				"................",
				"................",
				"................",
				"................",
				"................"
			]
		"weapon_j":
			rows = [
				"........oooo....",
				".......owwwwo...",
				".......occcco...",
				".......occcco...",
				".......obbcco...",
				".......obbcco...",
				".......obbbbo...",
				"...ooooobbbbo...",
				"..owccccbbbbo...",
				".owwccccddddo...",
				"..oooooooooo....",
				"................",
				"................",
				"................",
				"................",
				"................"
			]
		"weapon_s":
			rows = [
				"......oooooo....",
				".....oGGGGGGoo..",
				"....oGggggggGgo.",
				"    oGggpgggGg  ",
				"     oooGgggoo  ",
				"   oooooGggo    ",
				"  oGGGGGGggo    ",
				" .oGggpgggGgo   ",
				" .oGggggggGgo   ",
				"  ..ooGGGGGGoo  ",
				"    oooooo      ",
				"................",
				"................",
				"................",
				"................",
				"................"
			]
		_: # weapon_z
			rows = [
				"..oooooooo......",
				".oYYYYYYYYo.....",
				".oyyyyyYYyo.....",
				"    oooyYYo     ",
				"     oyYYyo     ",
				"    oyYYyooo    ",
				"   oyYYyyyyyo   ",
				"   oYYYYYYYYo   ",
				"    oooooyYYo   ",
				"        ocYYo   ",
				"        owwo    ",
				"         oo     ",
				"................",
				"................",
				"................",
				"................"
			]
	return _render_matrix(rows, id if PALETTES.has(id) else "weapon_i")


func _build_element_image(id: String) -> Image:
	var rows: Array[String] = []
	match id:
		"elem_fire":
			rows = [
				".......oo.......",
				"......offo......",
				".....offyo......",
				"    ofrfyyo     ",
				"   orrrfyyfo    ",
				"  orrrffywffo   ",
				"  orrrfywwffo   ",
				"  orrrfyyffro   ",
				"   orrrffffro   ",
				"    orrrrrro    ",
				"     oooooo     ",
				"................",
				"................",
				"................",
				"................",
				"................"
			]
		"elem_ice":
			rows = [
				".......oo.......",
				"   oo.occo.oo   ",
				"   ocowwwcoco   ",
				"    oocccooc    ",
				"  ooccwwwwccoo  ",
				" .occcwbbbbwcc  ",
				"  ooccwwwwccoo  ",
				"    oocccooc    ",
				"   ocowwwcoco   ",
				"   oo.occo.oo   ",
				"       oo       ",
				"................",
				"................",
				"................",
				"................",
				"................"
			]
		"elem_lightning":
			rows = [
				"      oooooo    ",
				"     oYYYYYYo   ",
				"    oyYYwYYo    ",
				"   oyYYwYYo     ",
				"  oYYYYYYYYYo   ",
				"  obbbbyYYbo    ",
				"      oyYYo     ",
				"     oyYYo      ",
				"    oyYYo       ",
				"   owwYo        ",
				"   ooo          ",
				"................",
				"................",
				"................",
				"................",
				"................"
			]
		_: # elem_nature
			rows = [
				"       ooooo    ",
				"     ooGGGGGo   ",
				"    oGGwwwwGGo  ",
				"   oGGggGggGGo  ",
				"  oGGggGgGgGGo  ",
				"  odggGgggGddo  ",
				"  odggggggddo   ",
				"   odddddddo    ",
				"    oddooo      ",
				"   oddo         ",
				"   ooo          ",
				"................",
				"................",
				"................",
				"................",
				"................"
			]
	return _render_matrix(rows, id if PALETTES.has(id) else "elem_fire")


func _build_synergy_image(id: String) -> Image:
	var rows: Array[String] = []
	match id:
		"syn_plasma_explosion":
			rows = [
				"  oo        oo  ",
				" oMMoo.oo.ooyy  ",
				"  oMMmoffomyyo  ",
				"  ooMmfwwfmyoo  ",
				" oyyfwwwwwwfyy  ",
				" offmwwwwwwmff  ",
				"  ooMmfwwfmMoo  ",
				"  oyyomffomMMo  ",
				" oyyoo.oo.ooMM  ",
				"  oo        oo  ",
				"................",
				"................",
				"................",
				"................",
				"................",
				"................"
			]
		"syn_frozen_forest":
			rows = [
				"       oo       ",
				"      oGGo      ",
				"     oGccGo     ",
				"    oGcwwcGo    ",
				"   oGGccccGGo   ",
				"  oGccwwwwccGo  ",
				"   ooGccccGoo   ",
				"  oGGgwwwwgGGo  ",
				" .oGggccccccgg  ",
				"  oooooGGooo    ",
				"      oggo      ",
				"      oooo      ",
				"................",
				"................",
				"................",
				"................"
			]
		"syn_wildfire":
			rows = [
				"     oo  oo     ",
				"    offoogg     ",
				"   ofrfoogGo    ",
				"  orfyyofgGgo   ",
				"  orfyyggGGgo   ",
				" orrfyyggGgggo  ",
				"  orrffgggggo   ",
				"   orrrffggo    ",
				"    orrrrro     ",
				"     ooooo      ",
				"................",
				"................",
				"................",
				"................",
				"................",
				"................"
			]
		_: # syn_shatter
			rows = [
				"      oooo      ",
				"    oowwwwoo    ",
				"   occcyyccco   ",
				"  ocbcywwycbco  ",
				"  obcoyyyoocbo  ",
				"  ocboyyyoobco  ",
				"   occowwocco   ",
				"    oocyycoo    ",
				"     ocyyco     ",
				"      oooo      ",
				"................",
				"................",
				"................",
				"................",
				"................",
				"................"
			]
	return _render_matrix(rows, id if PALETTES.has(id) else "syn_plasma_explosion")


func _build_projectile_image(id: String) -> Image:
	var rows: Array[String] = []
	match id:
		"proj_fire", "impact_fire":
			rows = [
				"     oooo     ",
				"   orffffro   ",
				"  orffwwffro  ",
				" orrfwffwffro ",
				" orrfywwyffro ",
				"  orffwwffro  ",
				"   orffffro   ",
				"     oooo     ",
				"................",
				"................",
				"................",
				"................",
				"................",
				"................",
				"................",
				"................"
			]
		"proj_ice", "impact_ice":
			rows = [
				"     oooo     ",
				"   obccombo   ",
				"  obcwccwbbo  ",
				" obccwccwccbo ",
				" obcwccccwbbo ",
				"  obcwccwbbo  ",
				"   obccombo   ",
				"     oooo     ",
				"................",
				"................",
				"................",
				"................",
				"................",
				"................",
				"................",
				"................"
			]
		"proj_lightning", "impact_lightning":
			rows = [
				"     oooo     ",
				"   oYYYYYYo   ",
				"  oYYwwYYwbo  ",
				" oYYwYYYYwbyo ",
				" oYYwwYYYYwyo ",
				"  oYYwYYwbyo  ",
				"   oYYYYYYo   ",
				"     oooo     ",
				"................",
				"................",
				"................",
				"................",
				"................",
				"................",
				"................",
				"................"
			]
		"proj_nature", "impact_nature":
			rows = [
				"     oooo     ",
				"   oGGGGGo    ",
				"  oGGwwGGGo   ",
				" oGGgGgGgGGgo ",
				" oGGgGGgGgGgo ",
				"  oGGwwGGGo   ",
				"   oGGGGGo    ",
				"     oooo     ",
				"................",
				"................",
				"................",
				"................",
				"................",
				"................",
				"................",
				"................"
			]
		_: # proj_arcane / impact_arcane
			rows = [
				"     oooo     ",
				"   oPPPPPo    ",
				"  oPPwwPPPo   ",
				" oPPpPpPpPPpo ",
				" oPPpPPpPpPpo ",
				"  oPPwwPPPo   ",
				"   oPPPPPo    ",
				"     oooo     ",
				"................",
				"................",
				"................",
				"................",
				"................",
				"................",
				"................",
				"................"
			]
	return _render_matrix(rows, "projectiles")


func _build_relic_image(id: String) -> Image:
	var rows: Array[String] = []
	if "monocle" in id or "prism" in id:
		rows = [
			"    oooooooo    ",
			"   ogGGGGGGgo   ",
			"  ogGrrrrrrGgo  ",
			"  ogGrwrrrwGgo  ",
			"  ogGrrrrrrGgo  ",
			"   ogGGGGGGgo   ",
			"    oooogooo    ",
			"       og       ",
			"       og       ",
			"      oggo      ",
			"      oooo      ",
			"................",
			"................",
			"................",
			"................",
			"................"
		]
	elif "crown" in id:
		rows = [
			"  oo...oo...oo  ",
			" offo.offo.offo ",
			" oGfo.oGfo.oGfo ",
			" oGGooGGGGooGGo ",
			" oGssGssssGssGo ",
			" oGrrrrrrrrrrGo ",
			" oGGGGGGGGGGGGo ",
			"  oooooooooooo  ",
			"................",
			"................",
			"................",
			"................",
			"................",
			"................",
			"................",
			"................"
		]
	elif "ledger" in id or "blueprint" in id or "pact" in id:
		rows = [
			"   oooooooooo   ",
			"  ogGrrrrrrGgo  ",
			"  ogGrwGGwrGgo  ",
			"  ogGrrrrrrGgo  ",
			"  ogGrGrrGrGgo  ",
			"  ogGrrrrrrGgo  ",
			"  ogGrrrrrrGgo  ",
			"  odGGGGGGGGdo  ",
			"   oooooooooo   ",
			"................",
			"................",
			"................",
			"................",
			"................",
			"................",
			"................"
		]
	elif "heart" in id or "locket" in id:
		rows = [
			"  oooo  oooo    ",
			" orrrroorrrro   ",
			" orwrrffrrfpo   ",
			" orrffffffrro   ",
			"  orrffffrro    ",
			"   orrffrro     ",
			"    orrrro      ",
			"     orro       ",
			"      oo        ",
			"................",
			"................",
			"................",
			"................",
			"................",
			"................",
			"................"
		]
	elif "phylactery" in id or "bell" in id:
		rows = [
			"      oooo      ",
			"     ogGGgo     ",
			"    oSSSSSSo    ",
			"   oSdeeeedSo   ",
			"   oSdewwedSo   ",
			"   oSdeeeedSo   ",
			"   oSddddddSo   ",
			"    ogGGGGgo    ",
			"     oooooo     ",
			"................",
			"................",
			"................",
			"................",
			"................",
			"................",
			"................"
		]
	elif "joker" in id or "multiplier" in id:
		rows = [
			"  oo  oooo  oo  ",
			" occooGGGGoommo ",
			" occocccccmmo   ",
			"  oocwcmmwmo    ",
			"   occcccccmo   ",
			"   occmmmmmmmo  ",
			"    oocccmmmo   ",
			"     ooooooo    ",
			"................",
			"................",
			"................",
			"................",
			"................",
			"................",
			"................",
			"................"
		]
	else:
		var h: int = abs(id.hash()) % 4
		var accent: String = ["c", "f", "e", "p"][h]
		rows = [
			"     oooooo     ",
			"   oogGGGGgoo   ",
			"  ogGddddddGgo  ",
			"  ogd" + accent + accent + accent + accent + "dGgo  ",
			"  ogd" + accent + "ww" + accent + "dGgo  ",
			"  ogd" + accent + accent + accent + accent + "dGgo  ",
			"  ogGddddddGgo  ",
			"   oogGGGGgoo   ",
			"     oooooo     ",
			"................",
			"................",
			"................",
			"................",
			"................",
			"................",
			"................"
		]
	return _render_matrix(rows, "relics")


func _build_tile_image(id: String) -> Image:
	var rows: Array[String] = []
	match id:
		"tile_blessed_starlight":
			rows = [
				"oooooooooooooooo",
				"oddddddddddddddo",
				"oddddgyyyygddddo",
				"oddddywwwwyddddo",
				"odggyywwwwyyggdo",
				"odgywwwwwwwwygdo",
				"odggyywwwwyyggdo",
				"oddddywwwwyddddo",
				"oddddgyyyygddddo",
				"oddddddddddddddo",
				"oooooooooooooooo",
				"................",
				"................",
				"................",
				"................",
				"................"
			]
		"tile_blessed_vitality":
			rows = [
				"oooooooooooooooo",
				"oddddddddddddddo",
				"oddeeeeddeeeeddo",
				"odeEEEEeeEEEEedo",
				"odeEwwEEEEEEEedo",
				"oddeEEEEEEEEeddo",
				"odddeEEEEEEedddo",
				"oddddeEEEEeddddo",
				"odddddeEEedddddo",
				"oddddddddddddddo",
				"oooooooooooooooo",
				"................",
				"................",
				"................",
				"................",
				"................"
			]
		"tile_cursed_gloom":
			rows = [
				"oooooooooooooooo",
				"oddddddddddddddo",
				"odddppppppppdddo",
				"oddpPPPPPPPPpddo",
				"oddpPoopPoopdddo",
				"oddpPPPPPPPPpddo",
				"odddppPppPppdddo",
				"odddppppppppdddo",
				"oddddddddddddddo",
				"oooooooooooooooo",
				"................",
				"................",
				"................",
				"................",
				"................",
				"................"
			]
		"tile_cursed_hex":
			rows = [
				"oooooooooooooooo",
				"oddddddddddddddo",
				"oddrrrrrrrrrrddo",
				"odrRRRooooRRRddo",
				"odrRRoRRRRoRRddo",
				"odrRRRooorRRRddo",
				"oddrrrrrrrrrrddo",
				"oddddddddddddddo",
				"oooooooooooooooo",
				"................",
				"................",
				"................",
				"................",
				"................",
				"................",
				"................"
			]
		"tile_mut_volatile":
			rows = [
				"oooooooooooooooo",
				"oddddddddddddddo",
				"odddffffffffdddo",
				"oddfyyyyyyyyfddo",
				"oddfywwwwwwyfddo",
				"oddfyyyyyyyyfddo",
				"odddffffffffdddo",
				"oddddddddddddddo",
				"oooooooooooooooo",
				"................",
				"................",
				"................",
				"................",
				"................",
				"................",
				"................"
			]
		"tile_mut_conductive":
			rows = [
				"oooooooooooooooo",
				"oddddddddddddddo",
				"odddccccccccdddo",
				"oddcwyyyyyywcddo",
				"oddcwywwwwywcddo",
				"oddcwyyyyyywcddo",
				"odddccccccccdddo",
				"oddddddddddddddo",
				"oooooooooooooooo",
				"................",
				"................",
				"................",
				"................",
				"................",
				"................",
				"................"
			]
		_: # tile_mut_overgrown
			rows = [
				"oooooooooooooooo",
				"oddddddddddddddo",
				"oddeeeeeeeeeeddo",
				"odeEEeeEEeeEEedo",
				"odeeEEEEEEEEeedo",
				"odeEEeEEEEeEEedo",
				"oddeeeeeeeeeeddo",
				"oddddddddddddddo",
				"oooooooooooooooo",
				"................",
				"................",
				"................",
				"................",
				"................",
				"................",
				"................"
			]
	return _render_matrix(rows, "tiles")


func _build_ui_image(id: String) -> Image:
	var rows: Array[String] = []
	match id:
		"icon_gold":
			rows = [
				"    oooooooo    ",
				"  oogGGGGGGgoo  ",
				" ogGGGwwwwGGGgo ",
				" ogGGgGGGGgGGgo ",
				" ogGGgGGGGgGGgo ",
				" ogGGgGGGGgGGgo ",
				" ogGGgGGGGgGGgo ",
				"  oogGGGGGGgoo  ",
				"    oooooooo    ",
				"................",
				"................",
				"................",
				"................",
				"................",
				"................",
				"................"
			]
		"icon_research":
			rows = [
				"     oooooo     ",
				"     oSSSSo     ",
				"      oCCo      ",
				"     ocCCco     ",
				"   oocCCCCcoo   ",
				"  ocCwwwwwwCco  ",
				"  ocCCCCCCCCco  ",
				"  oCCCCCCCCCCo  ",
				"   oooooooooo   ",
				"................",
				"................",
				"................",
				"................",
				"................",
				"................",
				"................"
			]
		"icon_prestige":
			rows = [
				"       oo       ",
				"      ommo      ",
				"     omwwmo     ",
				"    ompwwpmo    ",
				"   omppmmppmo   ",
				"   omppppppmo   ",
				"    omppppmo    ",
				"     omppmo     ",
				"      ommo      ",
				"       oo       ",
				"................",
				"................",
				"................",
				"................",
				"................",
				"................"
			]
		"icon_heart":
			rows = [
				"  oooo  oooo    ",
				" orRRroorRRro   ",
				" orwRRRRRRRro   ",
				" orRRRRRRRRro   ",
				"  ororRRRRro    ",
				"   orRRRRro     ",
				"    orRRro      ",
				"     orro       ",
				"      oo        ",
				"................",
				"................",
				"................",
				"................",
				"................",
				"................",
				"................"
			]
		"icon_shield":
			rows = [
				"  oooooooooooo  ",
				" oSSSSSSSSSSSSo ",
				" oSccccGGccccSo ",
				" oSccccGGccccSo ",
				" oSssssssssssSo ",
				"  oSssssssssSo  ",
				"   oSssssssSo   ",
				"    oSssssSo    ",
				"     oSssSo     ",
				"      oooo      ",
				"................",
				"................",
				"................",
				"................",
				"................",
				"................"
			]
		"icon_crown":
			rows = [
				" oo    oo    oo ",
				"oGGo..oGGo..oGGo",
				"oGGooogGGgooogGo",
				"oGGGGGGGGGGGGGGo",
				"oGGrrGGGGGGrrGGo",
				"oGGGGGGGGGGGGGGo",
				" oooooooooooooo ",
				"................",
				"................",
				"................",
				"................",
				"................",
				"................",
				"................",
				"................",
				"................"
			]
		_: # icon_skull
			rows = [
				"    oooooooo    ",
				"   obbbbbbbbo   ",
				"  obbbbbbbbbbo  ",
				"  obbpoobbpbbbo ",
				"  obbpoobbpbbbo ",
				"  obbbboobbbbo  ",
				"   obbbbbbbbo   ",
				"    obobobbo    ",
				"    oooooooo    ",
				"................",
				"................",
				"................",
				"................",
				"................",
				"................",
				"................"
			]
	return _render_matrix(rows, "ui")


func _build_fallback_emblem(id: String) -> Image:
	return _build_relic_image(id)


func _scale_nearest(src: Image, target_w: int, target_h: int) -> Image:
	if src.get_width() == target_w and src.get_height() == target_h:
		return src
	var copy: Image = src.duplicate()
	copy.resize(target_w, target_h, Image.INTERPOLATE_NEAREST)
	return copy
