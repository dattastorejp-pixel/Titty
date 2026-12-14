# TETRIS: ENDLESS DESCENT — Cute Dark-Fantasy Pixel Art Prompt Guide

## Global Style Lock (Prepend or Append to Every Prompt)
> **Style Anchor**: `16-bit cute dark-fantasy pixel art sprite, chibi proportions, dark obsidian #141020 crisp 1px outer outline, rich abyssal indigo shadows, vibrant glowing magical accents, clean flat pixel clusters, no anti-aliasing, no blur, centered on solid transparent or #0E0B18 dark background, 1:1 square aspect ratio.`

- **Import Settings**: Nearest-neighbor (`TEXTURE_FILTER_NEAREST`), Mipmaps OFF, Lossless compression.
- **Target Native Sprite Sizes**:
  - Characters & Bosses: `32x32` px (authored or downsampled crisp pixel-locked)
  - Enemies & Mini-Bosses: `24x24` px
  - Weapons, Elements, Synergies, Relics, Tile Modifiers, UI Icons: `16x16` px

---

## 1. Playable Characters (`res://assets/generated/characters/`, 32x32, 1:1)

| ID | Filename | Prompt |
|---|---|---|
| `ignis` | `characters/ignis.png` | Cute chibi pixel art pyromancer mage girl in a dark crimson hood with glowing golden ember eyes, holding a floating flame rune staff, charred obsidian cloak with orange flame trim, dark-fantasy pixel art, 32x32 sprite |
| `vex` | `characters/vex.png` | Cute chibi pixel art arcane rogue chrono-weaver in a deep violet hood with glowing cyan visor eyes, twin floating neon-cyan tetromino daggers, swirling scarf, dark-fantasy pixel art, 32x32 sprite |
| `mirella` | `characters/mirella.png` | Cute chibi pixel art necromancer scribe in tattered midnight-purple robes with a tiny bone crown, pale glowing emerald eyes, holding a chained skull grimoire with green soul wisps, 32x32 sprite |
| `oakhaven` | `characters/oakhaven.png` | Cute chibi pixel art dwarf ward-smith knight in dark iron runic plate armor, glowing ice-blue rune shield and warm brass hammer, stout adorable silhouette, 32x32 sprite |

---

## 2. Enemies, Elites, Mini-Bosses & Bosses (`res://assets/generated/enemies/`, 24x24 & 32x32, 1:1)

### 7 Core Enemies with Board Interference
| ID | Filename | Prompt |
|---|---|---|
| `slime` | `enemies/slime.png` | Cute dark-fantasy chibi abyssal toxic slime cube monster, translucent neon-lime jelly body with tiny skull bubbles trapped inside, round glowing yellow eyes, 24x24 pixel sprite |
| `goblin` | `enemies/goblin.png` | Cute chibi dungeon goblin thief with big pointed ears, tattered dark leather hood, mischievous grin, clutching a stolen glowing tetromino block in a sack, 24x24 pixel sprite |
| `mimic` | `enemies/mimic.png` | Cute dark-fantasy treasure chest mimic monster with gold trim, dark oak wood, snapping teeth, purple tongue, and glowing red eyes peeking beneath the lid, 24x24 pixel sprite |
| `ice_witch` | `enemies/ice_witch.png` | Cute chibi frost witch floating in midnight-blue robes with a crooked icicle witch hat, pale cyan skin, holding a crystal snowflake wand, 24x24 pixel sprite |
| `necromancer` | `enemies/necromancer.png` | Cute chibi dark cultist necromancer with a tiny horned skull mask, dark amethyst cloak, raising a green necrotic lantern staff, 24x24 pixel sprite |
| `gravity_golem` | `enemies/gravity_golem.png` | Cute chunky chibi stone-and-obsidian golem with glowing magenta gravity core runes in its chest and floating rocky fists, 24x24 pixel sprite |
| `dragon` | `enemies/dragon.png` | Cute chibi abyssal ember wyrmling dragon with charcoal scales, stubby bat wings, glowing magma belly, breathing tiny orange fire sparks, 24x24 pixel sprite |

### Elites, Mini-Bosses & Multi-Phase Bosses
| ID | Filename | Prompt |
|---|---|---|
| `elite_warden` | `enemies/elite_warden.png` | Cute armored abyssal warden knight with crimson cape, horned dark steel helm, glowing purple halberd, menacing cute eyes, 32x32 pixel sprite |
| `elite_pyromancer` | `enemies/elite_pyromancer.png` | Cute floating demon imp pyromancer wearing a spiked brass crown, surrounded by orbiting fireballs, 32x32 pixel sprite |
| `elite_chrono_mage` | `enemies/elite_chrono_mage.png` | Cute dark-fantasy clockwork owl mage with brass monocle and glowing cyan hourglass halo, 32x32 pixel sprite |
| `miniboss_lich_lord` | `enemies/miniboss_lich_lord.png` | Cute imposing skeletal lich lord wearing a jagged obsidian crown, floating purple tattered cloak, glowing soul-green eye sockets, Dual skull orbs, 32x32 pixel sprite |
| `miniboss_iron_colossus` | `enemies/miniboss_iron_colossus.png` | Cute massive dark-iron dungeon colossus with glowing furnace grate chest and heavy chain gauntlets, 32x32 pixel sprite |
| `boss_abyssal_wyrm` | `enemies/boss_abyssal_wyrm.png` | Cute menacing multi-horned abyssal elder dragon boss with obsidian armor plates, glowing violet-and-crimson wing membranes, molten crown, 32x32 pixel sprite |
| `boss_void_architect` | `enemies/boss_void_architect.png` | Cute cosmic dark-fantasy void entity boss wearing a fractured geometric halo of glowing tetromino shards and four shadowy arms, 32x32 pixel sprite |

---

## 3. Tetromino Weapon Icons (`res://assets/generated/weapons/`, 16x16, 1:1)

| ID | Filename | Prompt |
|---|---|---|
| `weapon_i` | `weapons/weapon_i.png` | Pixel art 16x16 icon of a glowing cyan astral laser beam emitter shaped like a straight I-tetromino crystal wand, dark outline |
| `weapon_o` | `weapons/weapon_o.png` | Pixel art 16x16 icon of a chunky square gold-and-iron abyssal bomb with a sparkling lit fuse shaped like an O-tetromino, dark outline |
| `weapon_t` | `weapons/weapon_t.png` | Pixel art 16x16 icon of a violet arcane magic missile trio orbiting a T-shaped amethyst rune crest, dark outline |
| `weapon_l` | `weapons/weapon_l.png` | Pixel art 16x16 icon of a blazing orange fire slash scimitar blade curving in an L-shape with ember sparks, dark outline |
| `weapon_j` | `weapons/weapon_j.png` | Pixel art 16x16 icon of a crystalline frost glacier crescent blade curving in a J-shape with icy sparkles, dark outline |
| `weapon_s` | `weapons/weapon_s.png` | Pixel art 16x16 icon of a bubbling neon-green poison spore flask shaped like an S-curve with toxic cloud wisps, dark outline |
| `weapon_z` | `weapons/weapon_z.png` | Pixel art 16x16 icon of a crackling electric-yellow lightning strike bolt forming a jagged Z-shape, dark outline |

---

## 4. Element & Synergy Icons (`res://assets/generated/elements/` & `synergies/`, 16x16, 1:1)

| ID | Filename | Prompt |
|---|---|---|
| `elem_fire` | `elements/elem_fire.png` | Pixel art 16x16 icon of a cute stylized roaring ember flame droplet, orange-red-gold gradient, dark obsidian outline |
| `elem_ice` | `elements/elem_ice.png` | Pixel art 16x16 icon of a crisp six-pointed frost snowflake crystal, ice-cyan and white highlights, dark outline |
| `elem_lightning` | `elements/elem_lightning.png` | Pixel art 16x16 icon of a sharp glowing electric yellow lightning bolt with blue spark aura, dark outline |
| `elem_nature` | `elements/elem_nature.png` | Pixel art 16x16 icon of a vibrant toxic-emerald thorny leaf with glowing spore droplets, dark outline |
| `syn_plasma_explosion` | `synergies/syn_plasma_explosion.png` | Pixel art 16x16 icon of a superheated magenta-and-orange plasma fireball crossed with electric arcs, dark outline |
| `syn_frozen_forest` | `synergies/syn_frozen_forest.png` | Pixel art 16x16 icon of a crystalline frosted pine branch wrapped in glowing emerald ice vines, dark outline |
| `syn_wildfire` | `synergies/syn_wildfire.png` | Pixel art 16x16 icon of blazing crimson-and-jade cursed forest flames engulfing a thorny bramble, dark outline |
| `syn_shatter` | `synergies/syn_shatter.png` | Pixel art 16x16 icon of a cracked diamond ice shard exploding with jagged yellow lightning bolts, dark outline |

---

## 5. Relics / Jokers (`res://assets/generated/relics/`, 16x16, 1:1)

| ID | Filename | Prompt |
|---|---|---|
| `relic_pyromaniacs_monocle` | `relics/relic_pyromaniacs_monocle.png` | Pixel art 16x16 brass monocle with a glowing ruby fire lens, dark-fantasy joker relic icon |
| `relic_cinder_crown` | `relics/relic_cinder_crown.png` | Pixel art 16x16 blackened iron crown topped with three tiny eternal orange flames, dark outline |
| `relic_brimstone_ledger` | `relics/relic_brimstone_ledger.png` | Pixel art 16x16 red leather spellbook bound in iron clasps with a burning sigil on the cover |
| `relic_ember_heart` | `relics/relic_ember_heart.png` | Pixel art 16x16 cracked obsidian heart pulsing with molten lava veins |
| `relic_metronome_sigil` | `relics/relic_metronome_sigil.png` | Pixel art 16x16 arcane cyan-and-gold pendulum metronome rune charm |
| `relic_cascade_joker` | `relics/relic_cascade_joker.png` | Pixel art 16x16 dark-fantasy playing card jester mask split in neon cyan and magenta |
| `relic_phantom_tetrad` | `relics/relic_phantom_tetrad.png` | Pixel art 16x16 translucent ghostly four-square T-tetromino amulet glowing pale blue |
| `relic_tempo_prism` | `relics/relic_tempo_prism.png` | Pixel art 16x16 floating triangular glass prism refracting rainbow pixel beams |
| `relic_soul_phylactery` | `relics/relic_soul_phylactery.png` | Pixel art 16x16 ornate silver lantern jar holding a cute glowing green ghost wisp |
| `relic_ossuary_bell` | `relics/relic_ossuary_bell.png` | Pixel art 16x16 carved ivory bone handbell with tiny purple necrotic runes |
| `relic_lichs_pact` | `relics/relic_lichs_pact.png` | Pixel art 16x16 rolled dark parchment scroll sealed with a glowing green skull wax stamp |
| `relic_graveyard_shift` | `relics/relic_graveyard_shift.png` | Pixel art 16x16 miniature mossy tombstone with a glowing cyan moon crescent above it |
| `relic_gilded_blueprint` | `relics/relic_gilded_blueprint.png` | Pixel art 16x16 golden architect scroll displaying a miniature tetromino grid |
| `relic_prism_catalyst` | `relics/relic_prism_catalyst.png` | Pixel art 16x16 four-colored elemental orb (fire, ice, lightning, nature) in a gold claw |
| `relic_abyssal_anchor` | `relics/relic_abyssal_anchor.png` | Pixel art 16x16 heavy dark steel anchor wrapped in glowing purple void chains |
| `relic_storm_conduit` | `relics/relic_storm_conduit.png` | Pixel art 16x16 copper tesla coil rod sparking with bright yellow-cyan lightning |
| `relic_frostheart_locket` | `relics/relic_frostheart_locket.png` | Pixel art 16x16 silver heart locket encrusted with frozen blue sapphire shards |
| `relic_void_multiplier` | `relics/relic_void_multiplier.png` | Pixel art 16x16 swirling black-hole dice cube with glowing white "X" pips |

---

## 6. Tile Modifiers & UI Currencies (`res://assets/generated/tiles/` & `ui/`, 16x16, 1:1)

| ID | Filename | Prompt |
|---|---|---|
| `tile_blessed_starlight` | `tiles/tile_blessed_starlight.png` | Pixel art 16x16 radiant golden four-point star sigil tile emblem on dark blue crystal |
| `tile_blessed_vitality` | `tiles/tile_blessed_vitality.png` | Pixel art 16x16 glowing emerald-pink blessed heart leaf emblem inside a rune block |
| `tile_cursed_gloom` | `tiles/tile_cursed_gloom.png` | Pixel art 16x16 shadowy purple skull miasma curse emblem with cracked dark chains |
| `tile_cursed_hex` | `tiles/tile_cursed_hex.png` | Pixel art 16x16 crimson jagged hex eye rune glaring from inside a dark block |
| `tile_mut_volatile` | `tiles/tile_mut_volatile.png` | Pixel art 16x16 pulsing orange-red unstable magma crack bomb symbol on a tile |
| `tile_mut_conductive` | `tiles/tile_mut_conductive.png` | Pixel art 16x16 glowing electric cyan-yellow circuit coil rune on a dark block |
| `tile_mut_overgrown` | `tiles/tile_mut_overgrown.png` | Pixel art 16x16 lush neon-green mossy spore vines wrapping around a stone block |
| `icon_gold` | `ui/icon_gold.png` | Pixel art 16x16 shiny stamped gold dungeon coin with a tiny crown mark |
| `icon_research` | `ui/icon_research.png` | Pixel art 16x16 glowing cyan arcane alchemy flask filled with sparkling research starlight |
| `icon_prestige` | `ui/icon_prestige.png` | Pixel art 16x16 radiant magenta-violet Void Shard crystal pulsing with cosmic energy |
| `icon_heart` | `ui/icon_heart.png` | Pixel art 16x16 glossy crimson pixel heart with crisp white specular highlight |
| `icon_shield` | `ui/icon_shield.png` | Pixel art 16x16 sturdy steel-and-ice-blue kite shield with golden boss |
| `icon_crown` | `ui/icon_crown.png` | Pixel art 16x16 royal obsidian-and-gold ascension crown with ruby gem |
| `icon_skull` | `ui/icon_skull.png` | Pixel art 16x16 cute dark-fantasy ivory skull with glowing violet eye sockets |
