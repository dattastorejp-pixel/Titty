# TETRIS: ENDLESS DESCENT — Cute Dark-Fantasy High-Resolution Pixel Art Prompt Guide

## Global Style Lock (Prepend or Append to Every Prompt)
> **Style Anchor**: `16-bit cute dark-fantasy high-resolution pixel art sprite, chibi proportions, dark obsidian #141020 crisp 1px outer outline, rich abyssal indigo shadows, vibrant glowing magical accents, clean flat pixel clusters, no anti-aliasing, no blur, centered on solid transparent or #0E0B18 dark background, 1:1 square aspect ratio.`

- **Import Settings**: Nearest-neighbor (`TEXTURE_FILTER_NEAREST`), Mipmaps OFF, Lossless compression.

## Native Pixel Detail & Animation Production Rules

- Artwork must be authored/rasterized directly at the listed native canvas size. Never satisfy a 128x128 or 256x256 requirement by enlarging a 16x16 preview.
- Keep the silhouette readable at 1x scale. Use crisp 1–2 px outline strokes, clustered highlights, restrained material dithering, and deliberate shadow planes; avoid blur, anti-aliasing, gradients that smear pixel clusters, and random noise.
- Character animation targets: 4-frame idle loop (breathing, blink, cloth/accessory motion), 3-frame anticipation, 4-frame attack, and 3-frame hit reaction. Keep feet/ground anchor fixed across frames.
- Standard enemy animation targets: 4-frame idle loop, 4-frame attack, and 3-frame hit reaction. Elites and bosses should use 6-frame idle loops and 5–7-frame signature attacks with readable anticipation and recovery.
- Projectile loops should use 4–6 frames; impact/explosion effects should use 6–8 one-shot frames. Keep each frame's canvas and pivot identical so animation does not jitter.
- For sprite sheets, use one animation per row, equal-sized cells matching the asset's native resolution, transparent backgrounds, and explicit frame order in the filename/metadata. Do not mix idle, attack, and hit frames in one unordered strip.
- **Target Native Source Sprite Resolutions**:
  - Characters, Standard Enemies, Weapons, Elements, Synergies, Projectiles, Impacts, Relics, Tile Modifiers, UI Icons: `128x128` px (authored high-density pixel art)
  - Bosses, Elite Enemies, Mini-Bosses, Large Summons: `256x256` px

---

## 1. Playable Characters (`res://assets/generated/characters/`, 128x128, 1:1)

| ID | Filename | Prompt |
|---|---|---|
| `ignis` | `characters/ignis.png` | Cute high-resolution chibi pixel art pyromancer mage girl in a dark crimson hood with glowing golden ember eyes, holding a floating flame rune staff, charred obsidian cloak with orange flame trim, dark-fantasy pixel art, 128x128 sprite |
| `vex` | `characters/vex.png` | Cute high-resolution chibi pixel art arcane rogue chrono-weaver in a deep violet hood with glowing cyan visor eyes, twin floating neon-cyan tetromino daggers, swirling scarf, dark-fantasy pixel art, 128x128 sprite |
| `mirella` | `characters/mirella.png` | Cute high-resolution chibi pixel art necromancer scribe in tattered midnight-purple robes with a tiny bone crown, pale glowing emerald eyes, holding a chained skull grimoire with green soul wisps, 128x128 sprite |
| `oakhaven` | `characters/oakhaven.png` | Cute high-resolution chibi pixel art dwarf ward-smith knight in dark iron runic plate armor, glowing ice-blue rune shield and warm brass hammer, stout adorable silhouette, 128x128 sprite |

---

## 2. Enemies, Elites, Mini-Bosses & Bosses (`res://assets/generated/enemies/`, 128x128 & 256x256, 1:1)

### 7 Core Enemies with Board Interference (128x128)
| ID | Filename | Prompt |
|---|---|---|
| `slime` | `enemies/slime.png` | Cute dark-fantasy high-resolution chibi abyssal toxic slime cube monster, translucent neon-lime jelly body with tiny skull bubbles trapped inside, round glowing yellow eyes, 128x128 pixel sprite |
| `goblin` | `enemies/goblin.png` | Cute high-resolution chibi dungeon goblin thief with big pointed ears, tattered dark leather hood, mischievous grin, clutching a stolen glowing tetromino block in a sack, 128x128 pixel sprite |
| `mimic` | `enemies/mimic.png` | Cute dark-fantasy high-resolution treasure chest mimic monster with gold trim, dark oak wood, snapping teeth, purple tongue, and glowing red eyes peeking beneath the lid, 128x128 pixel sprite |
| `ice_witch` | `enemies/ice_witch.png` | Cute high-resolution chibi frost witch floating in midnight-blue robes with a crooked icicle witch hat, pale cyan skin, holding a crystal snowflake wand, 128x128 pixel sprite |
| `necromancer` | `enemies/necromancer.png` | Cute high-resolution chibi dark cultist necromancer with a tiny horned skull mask, dark amethyst cloak, raising a green necrotic lantern staff, 128x128 pixel sprite |
| `gravity_golem` | `enemies/gravity_golem.png` | Cute chunky high-resolution chibi stone-and-obsidian golem with glowing magenta gravity core runes in its chest and floating rocky fists, 128x128 pixel sprite |
| `dragon` | `enemies/dragon.png` | Cute high-resolution chibi abyssal ember wyrmling dragon with charcoal scales, stubby bat wings, glowing magma belly, breathing tiny orange fire sparks, 128x128 pixel sprite |

### Elites, Mini-Bosses & Multi-Phase Bosses (256x256)
| ID | Filename | Prompt |
|---|---|---|
| `elite_warden` | `enemies/elite_warden.png` | Cute armored abyssal warden knight with crimson cape, horned dark steel helm, glowing purple halberd, menacing cute eyes, 256x256 pixel sprite |
| `elite_pyromancer` | `enemies/elite_pyromancer.png` | Cute floating demon imp pyromancer wearing a spiked brass crown, surrounded by orbiting fireballs, 256x256 pixel sprite |
| `elite_chrono_mage` | `enemies/elite_chrono_mage.png` | Cute dark-fantasy clockwork owl mage with brass monocle and glowing cyan hourglass halo, 256x256 pixel sprite |
| `miniboss_lich_lord` | `enemies/miniboss_lich_lord.png` | Cute imposing skeletal lich lord wearing a jagged obsidian crown, floating purple tattered cloak, glowing soul-green eye sockets, Dual skull orbs, 256x256 pixel sprite |
| `miniboss_iron_colossus` | `enemies/miniboss_iron_colossus.png` | Cute massive dark-iron dungeon colossus with glowing furnace grate chest and heavy chain gauntlets, 256x256 pixel sprite |
| `boss_abyssal_wyrm` | `enemies/boss_abyssal_wyrm.png` | Cute menacing multi-horned abyssal elder dragon boss with obsidian armor plates, glowing violet-and-crimson wing membranes, molten crown, 256x256 pixel sprite |
| `boss_void_architect` | `enemies/boss_void_architect.png` | Cute cosmic dark-fantasy void entity boss wearing a fractured geometric halo of glowing tetromino shards and four shadowy arms, 256x256 pixel sprite |

---

## 3. Tetromino Weapon Icons & Element Projectiles (`res://assets/generated/weapons/` & `projectiles/`, 128x128, 1:1)

| ID | Filename | Prompt |
|---|---|---|
| `weapon_i` | `weapons/weapon_i.png` | High-resolution pixel art icon of a glowing cyan astral laser beam emitter shaped like a straight I-tetromino crystal wand, dark outline |
| `weapon_o` | `weapons/weapon_o.png` | High-resolution pixel art icon of a chunky square gold-and-iron abyssal bomb with a sparkling lit fuse shaped like an O-tetromino, dark outline |
| `weapon_t` | `weapons/weapon_t.png` | High-resolution pixel art icon of a violet arcane magic missile trio orbiting a T-shaped amethyst rune crest, dark outline |
| `weapon_l` | `weapons/weapon_l.png` | High-resolution pixel art icon of a blazing orange fire slash scimitar blade curving in an L-shape with ember sparks, dark outline |
| `weapon_j` | `weapons/weapon_j.png` | High-resolution pixel art icon of a crystalline frost glacier crescent blade curving in a J-shape with icy sparkles, dark outline |
| `weapon_s` | `weapons/weapon_s.png` | High-resolution pixel art icon of a bubbling neon-green poison spore flask shaped like an S-curve with toxic cloud wisps, dark outline |
| `weapon_z` | `weapons/weapon_z.png` | High-resolution pixel art icon of a crackling electric-yellow lightning strike bolt forming a jagged Z-shape, dark outline |
| `proj_fire` | `projectiles/proj_fire.png` | High-resolution pixel art animated multi-frame fire orb projectile with blazing ember trail |
| `proj_ice` | `projectiles/proj_ice.png` | High-resolution pixel art animated frost crystal shard projectile with icy sparkling trail |
| `proj_lightning` | `projectiles/proj_lightning.png` | High-resolution pixel art animated crackling electric lightning bolt projectile |
| `proj_nature` | `projectiles/proj_nature.png` | High-resolution pixel art animated toxic spore orb projectile with emerald leaves |
| `proj_arcane` | `projectiles/proj_arcane.png` | High-resolution pixel art animated purple arcane magic missile bolt projectile |

---

## 4. Element & Synergy Icons (`res://assets/generated/elements/` & `synergies/`, 128x128, 1:1)

| ID | Filename | Prompt |
|---|---|---|
| `elem_fire` | `elements/elem_fire.png` | High-resolution pixel art icon of a cute stylized roaring ember flame droplet, orange-red-gold gradient, dark obsidian outline |
| `elem_ice` | `elements/elem_ice.png` | High-resolution pixel art icon of a crisp six-pointed frost snowflake crystal, ice-cyan and white highlights, dark outline |
| `elem_lightning` | `elements/elem_lightning.png` | High-resolution pixel art icon of a sharp glowing electric yellow lightning bolt with blue spark aura, dark outline |
| `elem_nature` | `elements/elem_nature.png` | High-resolution pixel art icon of a vibrant toxic-emerald thorny leaf with glowing spore droplets, dark outline |
| `syn_plasma_explosion` | `synergies/syn_plasma_explosion.png` | High-resolution pixel art icon of a superheated magenta-and-orange plasma fireball crossed with electric arcs, dark outline |
| `syn_frozen_forest` | `synergies/syn_frozen_forest.png` | High-resolution pixel art icon of a crystalline frosted pine branch wrapped in glowing emerald ice vines, dark outline |
| `syn_wildfire` | `synergies/syn_wildfire.png` | High-resolution pixel art icon of blazing crimson-and-jade cursed forest flames engulfing a thorny bramble, dark outline |
| `syn_shatter` | `synergies/syn_shatter.png` | High-resolution pixel art icon of a cracked diamond ice shard exploding with jagged yellow lightning bolts, dark outline |

---

## 5. Relics / Jokers (`res://assets/generated/relics/`, 128x128, 1:1)

| ID | Filename | Prompt |
|---|---|---|
| `relic_pyromaniacs_monocle` | `relics/relic_pyromaniacs_monocle.png` | High-resolution pixel art brass monocle with a glowing ruby fire lens, dark-fantasy joker relic icon |
| `relic_cinder_crown` | `relics/relic_cinder_crown.png` | High-resolution pixel art blackened iron crown topped with three tiny eternal orange flames, dark outline |
| `relic_brimstone_ledger` | `relics/relic_brimstone_ledger.png` | High-resolution pixel art red leather spellbook bound in iron clasps with a burning sigil on the cover |
| `relic_ember_heart` | `relics/relic_ember_heart.png` | High-resolution pixel art cracked obsidian heart pulsing with molten lava veins |
| `relic_metronome_sigil` | `relics/relic_metronome_sigil.png` | High-resolution pixel art arcane cyan-and-gold pendulum metronome rune charm |
| `relic_cascade_joker` | `relics/relic_cascade_joker.png` | High-resolution pixel art dark-fantasy playing card jester mask split in neon cyan and magenta |
| `relic_phantom_tetrad` | `relics/relic_phantom_tetrad.png` | High-resolution pixel art translucent ghostly four-square T-tetromino amulet glowing pale blue |
| `relic_tempo_prism` | `relics/relic_tempo_prism.png` | High-resolution pixel art floating triangular glass prism refracting rainbow pixel beams |
| `relic_soul_phylactery` | `relics/relic_soul_phylactery.png` | High-resolution pixel art ornate silver lantern jar holding a cute glowing green ghost wisp |
| `relic_ossuary_bell` | `relics/relic_ossuary_bell.png` | High-resolution pixel art carved ivory bone handbell with tiny purple necrotic runes |
| `relic_lichs_pact` | `relics/relic_lichs_pact.png` | High-resolution pixel art rolled dark parchment scroll sealed with a glowing green skull wax stamp |
| `relic_graveyard_shift` | `relics/relic_graveyard_shift.png` | High-resolution pixel art miniature mossy tombstone with a glowing cyan moon crescent above it |
| `relic_gilded_blueprint` | `relics/relic_gilded_blueprint.png` | High-resolution pixel art golden architect scroll displaying a miniature tetromino grid |
| `relic_prism_catalyst` | `relics/relic_prism_catalyst.png` | High-resolution pixel art four-colored elemental orb (fire, ice, lightning, nature) in a gold claw |
| `relic_abyssal_anchor` | `relics/relic_abyssal_anchor.png` | High-resolution pixel art heavy dark steel anchor wrapped in glowing purple void chains |
| `relic_storm_conduit` | `relics/relic_storm_conduit.png` | High-resolution pixel art copper tesla coil rod sparking with bright yellow-cyan lightning |
| `relic_frostheart_locket` | `relics/relic_frostheart_locket.png` | High-resolution pixel art silver heart locket encrusted with frozen blue sapphire shards |
| `relic_void_multiplier` | `relics/relic_void_multiplier.png` | High-resolution pixel art swirling black-hole dice cube with glowing white "X" pips |

---

## 6. Tile Modifiers & UI Currencies (`res://assets/generated/tiles/` & `ui/`, 128x128, 1:1)

| ID | Filename | Prompt |
|---|---|---|
| `tile_blessed_starlight` | `tiles/tile_blessed_starlight.png` | High-resolution pixel art radiant golden four-point star sigil tile emblem on dark blue crystal |
| `tile_blessed_vitality` | `tiles/tile_blessed_vitality.png` | High-resolution pixel art glowing emerald-pink blessed heart leaf emblem inside a rune block |
| `tile_cursed_gloom` | `tiles/tile_cursed_gloom.png` | High-resolution pixel art shadowy purple skull miasma curse emblem with cracked dark chains |
| `tile_cursed_hex` | `tiles/tile_cursed_hex.png` | High-resolution pixel art crimson jagged hex eye rune glaring from inside a dark block |
| `tile_mut_volatile` | `tiles/tile_mut_volatile.png` | High-resolution pixel art pulsing orange-red unstable magma crack bomb symbol on a tile |
| `tile_mut_conductive` | `tiles/tile_mut_conductive.png` | High-resolution pixel art glowing electric cyan-yellow circuit coil rune on a dark block |
| `tile_mut_overgrown` | `tiles/tile_mut_overgrown.png` | High-resolution pixel art lush neon-green mossy spore vines wrapping around a stone block |
| `icon_gold` | `ui/icon_gold.png` | High-resolution pixel art shiny stamped gold dungeon coin with a tiny crown mark |
| `icon_research` | `ui/icon_research.png` | High-resolution pixel art glowing cyan arcane alchemy flask filled with sparkling research starlight |
| `icon_prestige` | `ui/icon_prestige.png` | High-resolution pixel art radiant magenta-violet Void Shard crystal pulsing with cosmic energy |
| `icon_heart` | `ui/icon_heart.png` | High-resolution pixel art glossy crimson pixel heart with crisp white specular highlight |
| `icon_shield` | `ui/icon_shield.png` | High-resolution pixel art sturdy steel-and-ice-blue kite shield with golden boss |
| `icon_crown` | `ui/icon_crown.png` | High-resolution pixel art royal obsidian-and-gold ascension crown with ruby gem |
| `icon_skull` | `ui/icon_skull.png` | High-resolution pixel art cute dark-fantasy ivory skull with glowing violet eye sockets |
