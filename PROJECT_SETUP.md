# TETRIS: ENDLESS DESCENT — Project Setup & Export Guide (Godot 4.3+)

## 1. Visual & Architectural Overview
**TETRIS: ENDLESS DESCENT** is a native Godot 4.3+ (GDScript) 2D hybrid combining:
- **Responsive SRS Tetris Board** with Hold, 7-Bag randomizer, T-Spin detection, Ghost piece, DAS/ARR tuning, and Mobile touch/swipe gestures.
- **Vampire Survivors + Elemental Combat** driven by locking Tetrominoes and clearing lines—firing Lasers, Bombs, Arcane Missiles, Fire/Ice Slashes, Poison Clouds, and Lightning Strikes.
- **Balatro-Style Multiplicative Relics & Synergies** (Inferno, Combo, Necromancer, and General archetypes) with `1 of 3` post-wave drafts and BigNumber incremental scaling (`K` through `Dc` and `e+XX`).
- **Cute Dark-Fantasy Pixel Art** rendered at `1280x720` with `canvas_items` stretch mode and `TEXTURE_FILTER_NEAREST` across all CanvasItems.

---

## 2. Complete `res://` Directory Tree

```text
res://
├── project.godot
├── icon.svg
├── export_presets.cfg                  # Generated via Project > Export in Godot 4.3+
├── PROJECT_SETUP.md
├── ART_PROMPTS.md
├── assets/
│   ├── fonts/
│   │   └── pixel_font.tres             # Optional custom pixel bitmap/TTF font resource
│   ├── audio/
│   │   ├── sfx/                        # Procedural or WAV/OGG SFX (Part 3)
│   │   └── music/                      # Abyssal chiptune/dark-fantasy loop (Part 3)
│   └── generated/                      # Optional PNG overrides; AssetRegistry provides crisp pixel fallbacks
│       ├── characters/
│       │   ├── ignis.png
│       │   ├── vex.png
│       │   ├── mirella.png
│       │   └── oakhaven.png
│       ├── enemies/
│       │   ├── slime.png
│       │   ├── goblin.png
│       │   ├── mimic.png
│       │   ├── ice_witch.png
│       │   ├── necromancer.png
│       │   ├── gravity_golem.png
│       │   ├── dragon.png
│       │   ├── elite_warden.png
│       │   ├── elite_pyromancer.png
│       │   ├── elite_chrono_mage.png
│       │   ├── miniboss_lich_lord.png
│       │   ├── miniboss_iron_colossus.png
│       │   ├── boss_abyssal_wyrm.png
│       │   └── boss_void_architect.png
│       ├── weapons/
│       │   ├── weapon_i.png
│       │   ├── weapon_o.png
│       │   ├── weapon_t.png
│       │   ├── weapon_l.png
│       │   ├── weapon_j.png
│       │   ├── weapon_s.png
│       │   └── weapon_z.png
│       ├── elements/
│       │   ├── elem_fire.png
│       │   ├── elem_ice.png
│       │   ├── elem_lightning.png
│       │   └── elem_nature.png
│       ├── synergies/
│       │   ├── syn_plasma_explosion.png
│       │   ├── syn_frozen_forest.png
│       │   ├── syn_wildfire.png
│       │   └── syn_shatter.png
│       ├── relics/
│       │   ├── relic_pyromaniacs_monocle.png
│       │   ├── relic_cinder_crown.png
│       │   ├── relic_brimstone_ledger.png
│       │   ├── relic_ember_heart.png
│       │   ├── relic_metronome_sigil.png
│       │   ├── relic_cascade_joker.png
│       │   ├── relic_phantom_tetrad.png
│       │   ├── relic_tempo_prism.png
│       │   ├── relic_soul_phylactery.png
│       │   ├── relic_ossuary_bell.png
│       │   ├── relic_lichs_pact.png
│       │   ├── relic_graveyard_shift.png
│       │   ├── relic_gilded_blueprint.png
│       │   ├── relic_prism_catalyst.png
│       │   ├── relic_abyssal_anchor.png
│       │   ├── relic_storm_conduit.png
│       │   ├── relic_frostheart_locket.png
│       │   └── relic_void_multiplier.png
│       ├── tiles/
│       │   ├── tile_blessed_starlight.png
│       │   ├── tile_blessed_vitality.png
│       │   ├── tile_cursed_gloom.png
│       │   ├── tile_cursed_hex.png
│       │   ├── tile_mut_volatile.png
│       │   ├── tile_mut_conductive.png
│       │   └── tile_mut_overgrown.png
│       └── ui/
│           ├── icon_gold.png
│           ├── icon_research.png
│           ├── icon_prestige.png
│           ├── icon_heart.png
│           ├── icon_shield.png
│           ├── icon_crown.png
│           └── icon_skull.png
├── scripts/
│   ├── autoload/
│   │   ├── game_data.gd                # Part 1: Weapons, Elements, Synergies, Enemies, Relics, Ascension, Meta/Prestige defs
│   │   ├── save_manager.gd             # Part 1: JSON persistence (user://endless_descent_save.json), Meta & Prestige math
│   │   ├── asset_registry.gd           # Part 1: PNG loader + runtime Cute Dark-Fantasy Pixel Art procedural textures
│   │   └── audio_manager.gd            # Part 3: Procedural chiptune/fantasy SFX & music synth
│   ├── utils/
│   │   └── big_number.gd               # Part 1: Mantissa+Exponent math & K..Dc / e+XX formatting
│   ├── board/
│   │   ├── tetris_board.gd             # Part 2: 10x20 SRS grid, 7-bag, Hold, T-Spin, Blessed/Cursed/Mutated cells
│   │   └── touch_controls.gd           # Part 2: Mobile gesture & virtual button controller
│   ├── combat/
│   │   ├── combat_manager.gd           # Part 2: Tetromino weapons, element mixing, 4 synergies, projectiles & VFX
│   │   ├── enemy_manager.gd            # Part 2: Wave spawner, 7 interference types, Elites, Mini-Bosses & Boss phases
│   │   └── run_state.gd                # Part 2: Active run stats, relic hooks, combo chains, minions & XP/leveling
│   └── ui/
│       ├── main_menu.gd                # Part 3: Title, Character Select, Ascension selector, Prestige & Meta Shop access
│       ├── game_hud.gd                 # Part 3: Board + Arena split layout, Weapon/Synergy/Relic bar, Floating BigNumbers
│       ├── draft_modal.gd              # Part 3: 1-of-3 Post-wave Weapon/Relic/Synergy draft + Reroll
│       └── meta_shop.gd                # Part 3: Attributes, Research Tree, and Abyssal Rebirth (Prestige) screen
└── scenes/
    ├── main/
    │   ├── main_menu.tscn              # Part 3
    │   ├── game_scene.tscn             # Part 3
    │   └── meta_shop.tscn              # Part 3
    ├── combat/
    │   ├── enemy_unit.tscn             # Part 2
    │   └── projectile_vfx.tscn         # Part 2
    └── ui/
        ├── draft_modal.tscn            # Part 3
        └── touch_overlay.tscn          # Part 3
```

---

## 3. Complete `project.godot` Reference

The root `project.godot` file in this repository is preconfigured with:
- **Viewport**: `1280 x 720`
- **Stretch Mode**: `canvas_items`, **Aspect**: `expand` (supports 16:9 Desktop, ultrawide, and tall/wide mobile displays without clipping HUD panels)
- **Renderer**: `gl_compatibility` for both desktop and mobile (maximum compatibility + crisp 2D pixel rendering)
- **Nearest-Neighbor Filtering**:
  - `textures/canvas_textures/default_texture_filter=0` (`TEXTURE_FILTER_NEAREST`)
  - `2d/snap/snap_2d_transforms_to_pixel=true`
  - `2d/snap/snap_2d_vertices_to_pixel=true`
- **Autoloads (Part 1)**:
  - `GameData="*res://scripts/autoload/game_data.gd"`
  - `SaveManager="*res://scripts/autoload/save_manager.gd"`
  - `AssetRegistry="*res://scripts/autoload/asset_registry.gd"`
  - *(In Part 3, `AudioManager="*res://scripts/autoload/audio_manager.gd"` will be added.)*
- **Input Map Actions (Keyboard + Gamepad)**:
  - `move_left`: `A`, `Left Arrow`, D-Pad Left, Left Stick `-X`
  - `move_right`: `D`, `Right Arrow`, D-Pad Right, Left Stick `+X`
  - `soft_drop`: `S`, `Down Arrow`, D-Pad Down, Left Stick `+Y`
  - `hard_drop`: `Space`, `Up Arrow`, D-Pad Up
  - `rotate_cw`: `W`, `X`, Gamepad `B / Circle`
  - `rotate_ccw`: `Z`, `Q`, Gamepad `A / Cross`
  - `hold_piece`: `C`, `Shift`, Gamepad `LB / RB`
  - `trigger_burst`: `E`, `F`, Gamepad `X / Square`
  - `pause_game`: `Escape`, `P`, Gamepad `Start`

---

## 4. Step-by-Step Build & Export Instructions

### Running Locally in Godot 4.3+
1. Download **Godot Engine 4.3+** (Standard edition, GDScript).
2. Open Godot Project Manager -> **Import** -> select `project.godot` in the project root.
3. Click **Run Project (`F5`)**.
   - Even before adding external PNGs under `res://assets/generated/`, `AssetRegistry` automatically generates crisp pixel-art `ImageTexture`s in memory at boot so there are **zero missing-asset errors**.
4. To use custom generated PNG artwork, place `1:1` PNGs matching the exact paths in `ART_PROMPTS.md` inside `res://assets/generated/...`. Godot imports them automatically and `AssetRegistry` prefers disk PNGs over runtime fallbacks.
   - **Important Import Setting for Custom PNGs**: Select PNGs in the FileSystem dock -> **Import** tab -> disable **Mipmaps**, set **Compress Mode** to `Lossless`, click **Reimport**.

### Exporting for Desktop (Windows / macOS / Linux)
1. In Godot: **Editor -> Manage Export Templates -> Download and Install** for your exact Godot 4.3+ version.
2. Open **Project -> Export...** and click **Add...**:
   - **Windows Desktop**: Set `export_path` to `builds/win/TetrisEndlessDescent.exe`. Enable **Embed PCK** if distributing as a single `.exe`.
   - **macOS**: Set `export_path` to `builds/mac/TetrisEndlessDescent.dmg` (or `.app`). Configure `Bundle Identifier` (e.g., `com.studio.tetrisendlessdescent`).
   - **Linux**: Set `export_path` to `builds/linux/TetrisEndlessDescent.x86_64`.
3. Click **Export Project...** (uncheck *Export With Debug* for release builds).

### Exporting for Mobile (Android / iOS)
1. **Android**:
   - Install **Android Studio / Android SDK** (API 34+) and **OpenJDK 17**.
   - In Godot: **Editor -> Editor Settings -> Export -> Android**, set `Android SDK Path` and generate a debug/release keystore via `keytool`.
   - In **Project -> Export -> Add... -> Android**:
     - Set **Package Unique Name**: `com.studio.tetrisendlessdescent`
     - Enable architectures: `arm64-v8a` (required for Google Play) and `armeabi-v7a` if needed.
     - Under **Screen**, set Orientation to `Landscape` (or `Sensor Landscape`) to match the `1280x720` layout, or keep touch overlay responsive.
     - Export `.apk` for direct testing or `.aab` for Google Play Store.
2. **iOS** (requires macOS + Xcode 15+):
   - In **Project -> Export -> Add... -> iOS**:
     - Set **Bundle Identifier** and **App Store Team ID**.
     - Export the Xcode project to `builds/ios/`, open `.xcodeproj` in Xcode, configure signing, and archive for TestFlight / App Store.
