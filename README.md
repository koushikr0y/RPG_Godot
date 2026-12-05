# RPG_Godot (`RPG_First_Project`)

> [!IMPORTANT]
> **Documentation Maintenance Remark:**
> **Whenever any new feature is added, updated, or removed, update [IMPORTANT.md](IMPORTANT.md) (and this `README.md` if structure/controls/tests change) in the same change so future contributors and AI agents always have an accurate end-to-end reference.**

A 2D action RPG built with **Godot 4.7** featuring a procedural 128×84 multi-biome world, a Finite State Machine (FSM) player controller, live RPG attributes and equipment bonuses, a 25-slot drag-and-drop inventory, a custom wood-themed HUD, and headless `SceneTree` integration tests.

For the complete end-to-end architecture, signals, formulas, scene tree, builder scripts, and current gaps, read **[IMPORTANT.md](IMPORTANT.md)**.

---

## Implemented Features

- **128×84 Multi-Biome World (`scenes/town/town.tscn`)**:
  - **Oakvale Town & River Crossing** (starter town with Town Hall, Shop, Tavern, Bakery, Dojo, Bridges, Docks, SE Shrine Island)
  - **Darkwood Abandoned Ruins** (east of Oakvale, Tier-1 monster placeholders)
  - **Sunscorched Desert Badlands** (northeast oasis, Bazaar, and Bandit Keep)
  - **Shadowfen Swamp & Demon Citadel** (south corruption swamp, Tower Gauntlet, and Demon Cyclops boss arena)
- **Player Controller & FSM (`scenes/player/`)**:
  - 4-directional movement (`WASD`), melee attack (`Space`), and active Dodge Dash (`Shift`) with `0.22s` i-frames & ghost trail managed by `FSM` (`Idle`, `Walk`, `Attack`, `Dash`)
  - Primary attributes (`STR`, `DEX`, `INT`), derived stats (`HP`, `MP`, `DMG`, `SPD`, `CRIT`, `CDMG`), and Kill-Streak momentum (`1.1x`–`1.5x` XP & Gold)
  - Humble Ranger Lv. 1 start (`Oakvale Steel Blade` only; unlock armor, boots, helm, ring, and katana upgrades via exploration, drops, bounties, and shop)
  - Experience & exponential leveling (`+4` stat points per level)
- **Inventory & Equipment (`scenes/inventory/`, `resources/items/`)**:
  - 25-slot stackable bag with drag-and-drop swapping/merging and hover tooltips
  - 5 paper-doll equipment slots (`Helmet`, `Sword`, `Chest`, `Legs`, `Ring`) that recalculate player stats live
  - 12 data-driven `ItemData` `.tres` items (potions, food, weapons, armor, ring, materials)
- **Title Screen & Pixel-Art Comic Prologue (`scenes/ui/title_screen.tscn`, `scenes/ui/intro_cinematic.tscn`)**:
  - Live 16×16 pixel-art panoramic `TitleDiorama` (`Continue`, `New Journey`, `Prologue`, `Settings` with persisted BGM/SFX sliders, `Quit`) powered by `SceneTransition` fades
  - 4-panel pixel-art comic/visual-novel intro (`I. The Quiet Valley` → `IV. Call to Arms`) with `SubViewport` dioramas, typewriter dialogue, `Faceset.png` portraits, `Auto` mode, `Skip Intro`, and keyboard navigation
- **Wood-Themed HUD (`scenes/ui/`, `ui/wood_theme.tres`)**:
  - Top-left `PlayerStatusPanel` (live HP, MP, EXP bars + Level), top-center `BossHealthBar`, and top-right `QuestTrackerPanel` (active quest & Three Seals progress)
  - Centered tactical **World Map** (`M` or bottom-right `ActionPanel` Map icon button) generated from the live `128x84` tilemap with real-time player, NPC, Seal Shrine, Chest, and Boss pins
  - Bottom-center `DialogueBox` with `Faceset.png` portraits and choice buttons, plus `CampaignOverlay` (Pause/Save `Esc`, Fallen in Battle, and Victory Epilogue)
  - Toggleable `Equipment`, `Inventory`, `Stats`, and `Skills` windows (with live Lv. 1–7 & Seal skill unlocks and click-to-bind)
  - Bottom-left live `SkillHotbar` (`1`–`4` casting, cooldown overlays, lock dimming) and bottom-right action bar with animated hover bubbles
- **Biome Audio (`autoloads/audio_manager.gd`)**:
  - Cross-zone BGM (`Oakvale`, `Darkwood`, `Desert`, `Shadowfen`, `Demon Cyclops Boss`, `Victory`) and combat/level-up/quest SFX & jingles
- **Skills & Spells (`scenes/player/skill_manager.gd`, `resources/skills/skill_data.gd`)**:
  - 9 data-driven skills (`Quick Slash`, `Iron Counter`, `Magic Weapon`, `Fireball`, `Water Canon`, `Rock Spike`, `Renewal`, `Arcane Explosion`, `Battle Mastery`) with projectiles (`scenes/fx/skill_projectile.tscn`) and AoE/heal/buff FX (`scenes/fx/aoe_burst_fx.gd`)
- **Combat, Enemies & Loot (`scenes/enemies/`, `scenes/fx/`, `scenes/world/loot_pickup.tscn`)**:
  - Melee hitbox (`EnemyAttackArea`) with crit rolls, knockback, `SlashFX`, `0.32s` crimson enemy attack telegraphs, Kill-Streak multipliers, and `FloatingText` damage/XP/loot popups
  - 30 live overworld `Enemy` actors across 21 `.tres` presets (incl. `Darkwood Bat`, `Bamboo Stalker`, `Desert Flam`, `Cursed Reptile`, `DesertDragon1`, `DemonCyclopBoss`) with `15–20s` respawns and gear/material drops
  - 3 tiered Biome Slayer Bounties from `Captain Vance` (`Darkwood Culling`, `Sandswept Hunt`, `Purge of Shadowfen`) alongside 6 open-world `TreasureChest`s
  - Collectible `LootPickup` drops (Gold & `ItemData`), `0.55s` player i-frames, and checkpoint respawn on death
- **Living Oakvale, Signposts, Weapons & Interactables (`scenes/world/`, `scenes/ui/shop_panel.gd`)**:
  - Dynamic equipped sword visuals (`Oakvale Steel Blade`, `Wind-Forged Katana`, `Sunfire Greatsword`) + tinted melee `SlashFX`
  - 5 interactive NPCs (`Elder Rowan`, `Master Kaito`, `Merchant Mira`, `Priestess Lyra`, `Captain Vance`), 4 readable wooden `Signpost`s, 6 wandering `TownAnimal`s, and biome `AmbientParticles` (Oakvale leaves, Darkwood spores, Desert sparks, Citadel ash, chimney smoke)
  - Merchant `ShopPanel` (buy consumables/weapons/armor, Tier-2 stock on quest completion, sell loot for Gold)
  - 4 one-time `TreasureChest`s, 3 guardian-gated `SealShrine`s, and `CitadelBarrier` gating Demon Citadel until all 3 Seals are cleansed
- **Enterable Cave Dungeons & Optional Bosses (`scenes/dungeons/`, `tools/build_dungeons.gd`)**:
  - `Sandstone Cavern` (Desert `(92, 10)` cave doorway): guarded by snakes/cyclops, `GiantSlime` boss, and `Desert Mirage Boots` relic chest
  - `Shadowfen Crypt` (Shadowfen `(20, 62)` cave doorway): guarded by skulls/spirits, `CrimsonTengu` boss, and `Tengu Demonblade` relic chest
  - Seamless `ScenePortal` (`[E]`) transitions with full player stats, gear, bag, HP/MP, and return-position carryover via `SceneTransition`
- **Builder Tools & Headless Tests (`tools/`, `tests/`)**:
  - Generator scripts `tools/build_world.gd`, `tools/build_dungeons.gd`, `tools/build_ui.gd`, `tools/build_title_diorama.gd`, and `tools/build_intro_cinematic.gd`
  - 16 headless integration tests covering CrazyGames SDK v3 integration, Mobile Controls & Platform Detection, Progression/Combat/Bounties, Title/Prologue, World Map & living town, Cave Dungeons, map tiles, HUD layout, stats, inventory, combat/boss, skills, quests/saves, NPCs/dialogue, interactables, and full end-to-end campaign progression
- **CrazyGames SDK v3 Web Integration (`addons/crazygames/`, `autoloads/crazygames_manager.gd`)**:
  - Safely initializes `CrazyGamesBridge`, `CrazyGames`, and `CrazyGamesManager` autoloads (non-Web Desktop/Android/Headless builds cleanly bypass `JavaScriptBridge`)
  - Tracks active gameplay (`gameplayStart` / `gameplayStop`) across `TitleScreen`, `IntroCinematic`, `Town`, `Dungeon`, and `CampaignOverlay` pause/death/victory states
  - Triggers `happytime()` on cleansing Seals, defeating bosses, and completing the campaign
  - Automatically mutes master audio and pauses gameplay during ads, supports Portal `muteAudio` settings, offers rewarded `+75g (Ad)` in `ShopPanel` and `"Revive Here +50g (Ad)"` on death, and mirrors `oakvale_save_v1` saves to CrazyGames Cloud Storage (`CrazyGames.Data`) with local fallback
- **Mobile Touch Controls & Platform Auto-Detection (`autoloads/platform_manager.gd`, `scenes/ui/mobile_controls.gd`)**:
  - Automatically detects **Android/iOS APK**, **Mobile Web browsers**, and **Desktop** (plus a `Touch Controls: Auto / On / Off` toggle in Title Settings)
  - Adds a multi-touch 360° **Virtual Joystick**, **Attack / Dash (with cooldown) / Contextual Interact** thumb buttons, a **Mobile Pause (`||`)** button, responsive non-overlapping HUD rearrangement, and tap-friendly Inventory/Equipment/Dialogue/World Map interactions

---

## Project Structure

```text
RPG_Godot/
├── project.godot                # Godot 4.7 config, input map, physics layers, EventBus autoload
├── IMPORTANT.md                 # End-to-end architecture & maintenance guide (READ FIRST)
├── README.md                    # Project overview
├── autoloads/
│   └── event_bus.gd             # Global signal bus (Player, Stats, Inventory, Equipment)
├── Scripts/
│   ├── fsm.gd                   # Finite State Machine base
│   └── state.gd                 # Base State class
├── resources/items/
│   ├── item_data.gd             # ItemData resource class
│   └── catalog/*.tres           # 12 item definitions
├── scenes/
│   ├── town/                    # Main 128x84 world scene & camera setup
│   ├── player/                  # Player scene, stats logic, Idle/Walk/Attack states
│   ├── health_component/        # Reusable HealthComponent
│   ├── inventory/               # InventoryComponent (25 slots, 5 equip slots, gold)
│   └── ui/                      # HUD, status bars, inventory/equip/stats/skills/hotbar UI
├── tiles/
│   └── world_tileset.tres       # Generated 13-source 16x16 TileSet
├── tools/
│   ├── build_world.gd           # Procedural TileSet + town.tscn generator
│   └── build_ui.gd              # wood_theme.tres + HUD/UI scenes generator
├── tests/
│   ├── test_town_map.gd         # World, layers, roads, bridges, and actor checks
│   ├── test_ui_layout.gd        # Responsive HUD layout & hover bubble checks
│   ├── test_stats_panel.gd      # Level-up & attribute allocation sync tests
│   └── test_inventory.gd        # Item catalog, drag/swap, consume, equip/unequip tests
├── ui/                          # Wood GUI theme & PixelifySans font
├── Sprites/                     # Characters, Monsters, Bosses, Weapons, FX, Tilesets, UI art
└── Audio/                       # Music tracks, SFX, and Jingles
```

---

## Getting Started

### Prerequisites
- **Godot Engine 4.7+**

### Running the Game
1. Open the repository folder in Godot 4.7.
2. Press **F5** to launch the Title Screen (`res://scenes/ui/title_screen.tscn`), then select **New Journey** or **Continue Saved Run** to enter `res://scenes/town/town.tscn`.

### Controls
| Action | Key |
| :--- | :--- |
| Move Up / Down / Left / Right | `W` / `S` / `A` / `D` |
| Interact / Advance Dialogue | `E` |
| Attack | `Space` |
| Dodge Dash (i-frames) | `Shift` |
| Cast Hotbar Skills | `1` – `4` (or click slot) |
| Toggle World Map | `M` |
| Toggle Mobile / PC Controls (Testing) | `F2` or `T` |
| Pause / Save / Load Menu | `Escape` |
| Open/Inspect HUD Panels | Click bottom-right buttons (`Equipment`, `Inventory`, `Stats`, `Skills`) |
| Use / Equip / Unequip Item | Right-click or double-click item slot |
| Move / Merge Bag Stack | Drag and drop item slot |

### Mobile Controls (Android / Mobile Web)
- Auto-enabled on **Android / Mobile Web** (or via **Settings -> Touch Controls: Always On**):
  - **Left Thumb**: 360° analog **Virtual Joystick**
  - **Right Thumb**: **ATK**, **DASH** (with cooldown indicator), and contextual **TALK / OPEN / ENTER / SEAL** interact button
  - **Bottom Center / Top Strip**: Repositioned **4-Slot Skill Hotbar**, **Top-Left Panel Strip** (`Equipment`, `Inventory`, `Stats`, `Skills`, `Map`), **Top-Right Pause (`||`)**, and tap-to-inspect **Use / Equip / Unequip** item actions

---

## Rebuilding Generated Assets & Running Tests

```bash
# Regenerate world_tileset.tres, town.tscn, and cave dungeon scenes
godot --headless --path . --script res://tools/build_world.gd
godot --headless --path . --script res://tools/build_dungeons.gd

# Regenerate wood_theme.tres and UI scenes
godot --headless --path . --script res://tools/build_ui.gd

# Regenerate Title Screen diorama and 4-panel Comic Intro
godot --headless --path . --script res://tools/build_title_diorama.gd
godot --headless --path . --script res://tools/build_intro_cinematic.gd

# Export Web build (HTML5 for itch.io)
godot --headless --path . --export-release "Web" build/web/index.html
cd build/web && zip -r ../rpg_godot_web_itch.zip . && cd ../..

# Export signed Android Debug APK
godot --headless --path . --export-debug "Android" build/oakvale_rpg.apk

# Capture 1280x720 itch.io showcase screenshots (requires display)
DISPLAY=:0 godot --audio-driver Dummy --path . --script res://tools/capture_itch_screenshots.gd

# Run headless verification tests
godot --headless --path . --script res://tests/test_title_and_story.gd
godot --headless --path . --script res://tests/test_world_map_and_living_town.gd
godot --headless --path . --script res://tests/test_cave_dungeons.gd
godot --headless --path . --script res://tests/test_end_to_end_campaign.gd
godot --headless --path . --script res://tests/test_town_map.gd
godot --headless --path . --script res://tests/test_ui_layout.gd
godot --headless --path . --script res://tests/test_stats_panel.gd
godot --headless --path . --script res://tests/test_inventory.gd
```

---

## License

MIT License — Feel free to use for learning or as a base for your own projects.
