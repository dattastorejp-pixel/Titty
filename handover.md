# HANDOVER DOCUMENTATION: TETRIS: ENDLESS DESCENT

This document provides a comprehensive state report and roadmap for any AI assistant (such as GPT) resuming development on **TETRIS: ENDLESS DESCENT** in Godot 4.3+.

---

## 1. Project Overview & Technical Constraints

- **Engine:** Godot 4.3 (GDScript)
- **Target Platform:** Android ARM64 (`export_presets.cfg` configured with `arm64-v8a=true`, `use_gradle_build=false`)
- **Renderer:** GL Compatibility (Mobile & Desktop)
- **Core Rules:** 
  - Do NOT alter core gameplay mechanics, piece locking, scoring formulas, or the strict `5 / 4 / 4 / 3` post-piece enemy action thresholds.
  - Do NOT break existing combat logic, damage calculation, elemental synergies, or weapon evolution.
  - Preserve all original asset backups in `res://assets/generated_backup/`.

---

## 2. Exact Current State & Completed Changes (What AI Studio Has Done So Far)

### Completed Architecture & UI Upgrades
1. **Battle-Under-Well Layout (`scenes/game_run.tscn`, `scripts/ui/game_ui.gd`):**
   - The dungeon battle arena spans the central play area *behind and beneath* a semi-transparent dark Tetris well (`60%` alpha backdrop).
   - Hero and active summons/totems fight on the left side; enemies/bosses fight on the right side.
   - Attack projectiles, beams, hit flashes, and floating damage/crit/interrupt numbers streak across and behind the grid.
2. **Unified Top-Center Encounter Strip:**
   - Displays 5/4/4/3 piece counter progress bar, enemy intent, HP bars, and T-Spin/Tetris interrupt status.
3. **Ergonomic 2x Mobile Touch Controls:**
   - On-screen touch buttons (`HOLD`, `◀`, `▼`, `▶`, `DROP`, `↺`, `↻`, `BURST`) are scaled to roughly `2x` dimensions with wide 3px borders and translucent dark-fantasy contrast.
   - Touch controls reside inside `BattleArenaStage` with `z_index = 5`, drawing cleanly above the battle screen without clipping or overlapping the Tetris well.
   - Modal overlays (`DrawerModalOverlay`, `DraftModalOverlay`, `ShrineModalOverlay`, `PauseModalOverlay`, `RunEndOverlay`) are set to `z_index = 50` so they always render above touch controls.
4. **Asset Registry & High-Density Pipeline (`scripts/autoload/asset_registry.gd`):**
   - Implemented `AssetRegistry` supporting `128x128` source resolution for characters, standard enemies, weapons, elements, synergies, relics, tiles, UI icons, and projectiles (`proj_*`, `impact_*`).
   - Implemented `256x256` source resolution for elites, mini-bosses, and multi-phase bosses.
   - Enforced `TEXTURE_FILTER_NEAREST` (`texture_filter = 1`) globally.
   - Cached generated textures in memory for smooth Android ARM64 frame times.
5. **Abyssal Rebirth Exploit Fix:**
   - Implemented a persistent progression checkpoint (`SaveManager.prestige_checkpoint`) tracking `highest_wave`, `lifetime_gold`, `highest_ascension`, and claimed rewards. Prevents unlimited repeated Void Shard claims while preserving lifetime records and supporting legacy save migration.
6. **Automated Regression Test Suite:**
   - **All 14 regression tests (`tests/test_runner.tscn`) pass successfully** (`Passed: 14 | Failed: 0`).

---

## 3. Known Issues & What Still Needs Fixing (Immediate Next Tasks)

### 1. High-Density Pixel Art Redraw Pass
- **Current State:** The current asset generator upscales/stretches legacy 16x16 / 24x24 / 32x32 pixel matrices into `128x128` and `256x256` target textures using nearest-neighbor scaling. While functional and performant, this results in chunky blocky pixels rather than true native high-density pixel art detail.
- **Task for GPT:** Author or generate true native high-density chibi dark-fantasy pixel art following `ART_PROMPTS.md` (crisp `#141020` outlines, rich 3-tone shading, multi-frame animation states, and elemental projectile/impact art).

### 2. UI / Touch Control Polish (Optional / Final Check)
- Touch buttons and modal layering are stable and verified across `1280x720` and wide mobile viewports (`1560x720`). Verify on physical Android devices if needed.

---

## 4. Art Direction & Asset Mapping Reference (`ART_PROMPTS.md`)

- **Style Anchor:** 16-bit cute dark-fantasy pixel art, chibi proportions, dark obsidian `#141020` crisp outer outline, rich abyssal indigo shadows, vibrant glowing magical accents.
- **Resolutions:**
  - `128x128`: Characters (`ignis`, `vex`, `mirella`, `oakhaven`), standard enemies, weapons, elements, synergies, projectiles (`proj_fire`, `proj_ice`, `proj_lightning`, `proj_nature`, `proj_arcane`), impacts, relics, tiles, UI icons.
  - `256x256`: Bosses, elites (`elite_warden`, `elite_pyromancer`, `elite_chrono_mage`), mini-bosses (`miniboss_lich_lord`, `miniboss_iron_colossus`), and multi-phase bosses (`boss_abyssal_wyrm`, `boss_void_architect`).
- **Render Settings:** Nearest-neighbor (`TEXTURE_FILTER_NEAREST`), Mipmaps OFF, Lossless compression. Source texture dimensions are authored assets; on-screen display scales are handled by UI layout rectangles.

---

## 5. Ordered Roadmap & Verification Checklist for GPT

### Step 1: True High-Density Sprite & Animation Redraw
- Replace procedural low-resolution base matrices in `AssetRegistry` with true high-density authored pixel art or detailed multi-frame sprite atlases (`idle`, `movement`, `attack`, `hit`, `death`) for characters, enemies, and bosses.
- Update `ART_PROMPTS.md` if any new asset paths or IDs are introduced.

### Step 2: Performance & Smoothness Optimization for Android ARM64
- Profile frame times under GL Compatibility on mobile.
- Optimize canvas redraws (`queue_redraw()` on `TetrisBoard` and `BattleBackdrop`) so redraws occur strictly on state changes rather than continuously per-frame.

### Verification Commands & Checklist
Run the following headless checks in the repository root:
```bash
# 1. Import project resources
godot --headless --path . --import

# 2. Run the 14-test regression suite
godot --headless --path . tests/test_runner.tscn
```
- **Checklist:**
  - [ ] All 14 tests pass (`Passed: 14 | Failed: 0`).
  - [ ] Android export configuration (`export_presets.cfg`, `.github/workflows/build-android.yml`) remains intact.
  - [ ] No regression in touch controls, combat pacing, or save compatibility.
