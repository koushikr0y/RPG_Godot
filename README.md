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
  - 4-directional movement (`WASD`) and melee attack (`Space`) managed by `FSM` (`Idle`, `Walk`, `Attack`)
  - Primary attributes (`STR`, `DEX`, `INT`) and derived stats (`HP`, `MP`, `DMG`, `SPD`, `CRIT`, `CDMG`)
  - Experience & exponential leveling (`+4` stat points per level)
- **Inventory & Equipment (`scenes/inventory/`, `resources/items/`)**:
  - 25-slot stackable bag with drag-and-drop swapping/merging and hover tooltips
  - 5 paper-doll equipment slots (`Helmet`, `Sword`, `Chest`, `Legs`, `Ring`) that recalculate player stats live
  - 12 data-driven `ItemData` `.tres` items (potions, food, weapons, armor, ring, materials)
- **Wood-Themed HUD (`scenes/ui/`, `ui/wood_theme.tres`)**:
  - Top-left `PlayerStatusPanel` (live HP, MP, EXP bars + Level)
  - Toggleable `Equipment`, `Inventory`, `Stats`, and `Skills` windows
  - Bottom-left `SkillHotbar` (UI preview) and bottom-right action bar with animated hover bubbles
- **Builder Tools & Headless Tests (`tools/`, `tests/`)**:
  - Generator scripts `tools/build_world.gd` and `tools/build_ui.gd`
  - Headless integration tests for the map, HUD layout, stats panel, and inventory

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
2. Press **F5** to launch the main scene (`res://scenes/town/town.tscn`).

### Controls
| Action | Key |
| :--- | :--- |
| Move Up / Down / Left / Right | `W` / `S` / `A` / `D` |
| Attack | `Space` |
| Open/Inspect HUD Panels | Click bottom-right buttons (`Equipment`, `Inventory`, `Stats`, `Skills`) |
| Use / Equip / Unequip Item | Right-click or double-click item slot |
| Move / Merge Bag Stack | Drag and drop item slot |

---

## Rebuilding Generated Assets & Running Tests

```bash
# Regenerate world_tileset.tres and town.tscn
godot --headless --path . --script res://tools/build_world.gd

# Regenerate wood_theme.tres and UI scenes
godot --headless --path . --script res://tools/build_ui.gd

# Run headless verification tests
godot --headless --path . --script res://tests/test_town_map.gd
godot --headless --path . --script res://tests/test_ui_layout.gd
godot --headless --path . --script res://tests/test_stats_panel.gd
godot --headless --path . --script res://tests/test_inventory.gd
```

---

## License

MIT License — Feel free to use for learning or as a base for your own projects.
