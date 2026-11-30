# IMPORTANT — End-to-End Project Guide (`RPG_Godot`)

> [!CAUTION]
> **MANDATORY MAINTENANCE REMARK (FOR ALL DEVELOPERS & AI AGENTS):**
> **Whenever any new feature is added, an existing feature is modified, or any feature/file is removed, you MUST update `IMPORTANT.md` (and `README.md` where applicable) in the same task so this document always reflects the exact, current end-to-end state of the project.**

---

## 1. Project Snapshot & Engine Configuration

- **Project Name**: `RPG_First_Project` (`project.godot`)
- **Engine**: Godot **4.7** (`Mobile` rendering method, `Jolt Physics` configured for 3D, crisp pixel-art canvas texture filter `default_texture_filter=0`)
- **Main Scene**: `res://scenes/town/town.tscn`
- **Display & Scaling**: `1280x720` viewport, `window/stretch/mode="canvas_items"`, `window/stretch/aspect="expand"`
- **Global GUI Theme**: `res://ui/wood_theme.tres` (uses `res://ui/fonts/PixelifySans.ttf`)
- **Autoloads**:
  - `EventBus` -> `res://autoloads/event_bus.gd`

### Input Map (`project.godot`)
| Action | Key |
| :--- | :--- |
| `move_up` | `W` |
| `move_down` | `S` |
| `move_left` | `A` |
| `move_right` | `D` |
| `attack` | `Space` |

### 2D Physics Layers (`project.godot`)
| Layer Bit | Name | Purpose |
| :--- | :--- | :--- |
| Layer 1 (value `1`) | `World` | TileSet collisions (water, cliffs, structures) |
| Layer 2 (value `2`) | `Player` | Player body |
| Layer 3 (value `4`) | `Enemy` | Targeted by `Player/Weapon/EnemyAttackArea` (`collision_mask = 4`) |

---

## 2. End-to-End Architecture & Data Flow

```text
town.tscn (town.gd)
├── Ground / Details / Water / Bridges / CliffsAndWalls   (TileMapLayers, 128x84 @ 16px)
├── WorldYSort (Node2D, y_sort_enabled)
│   ├── StructuresBase (TileMapLayer)
│   ├── Player (scenes/player/player.tscn)
│   │   ├── HealthComponent (scenes/health_component/)
│   │   ├── InventoryComponent (scenes/inventory/inventory_component.gd)
│   │   ├── Weapon/EnemyAttackArea (Area2D, mask=4, monitoring toggled by Attack state)
│   │   └── FSM (Scripts/fsm.gd) -> Idle / Walk / Attack
│   ├── Animated props (TownFlag*, BridgeFlag*)
│   └── 14 Monster/Boss AnimatedSprite2D placeholders (Ruins*, Desert*, Swamp*, DemonCyclopBoss)
├── Overhead (TileMapLayer, canopy/roofs above actors)
└── HUD (CanvasLayer -> scenes/ui/hud.tscn, hud.gd)
    ├── PlayerStatusPanel (HP, MP, EXP bars, Level)
    ├── PanelShelf (WindowPanel instances: Equipment, Inventory, Stats, Skills)
    ├── SkillHotbarPanel (4-slot bottom-left UI bar, keys 1-4 placeholder)
    ├── ActionPanel (Equipment, Inventory, Stats, Skills toggle buttons + HoverBubble)
    └── ItemTooltip (shared floating tooltip for Equipment, Inventory, Skills, Hotbar)
```

### EventBus Signals (`autoloads/event_bus.gd`)
All cross-system UI synchronization flows through `EventBus`:
- `on_player_created` — Emitted by `Player.setup()` after stats, health, mana, and starter inventory initialize.
- `on_player_health_updated(curr: float, max: float)` — Emitted on setup, damage, healing, and attribute/gear max-HP gains.
- `on_player_mana_updated(curr: float, max: float)` — Emitted on setup, `use_mana()`, `restore_mana()`, and max-MP gains.
- `on_player_new_level(curr: float, new_level: float)` — Emitted by `Player.add_exp(value)`.
- `on_player_stats_updated` — Emitted on setup, `level_up()`, `allocate_attribute()`, and `refresh_equipment_stats()`.
- `on_inventory_updated` — Emitted by `InventoryComponent` on bag add/remove/swap/consume/equip/unequip.
- `on_equipment_updated` — Emitted by `InventoryComponent` on setup/equip/unequip.

---

## 3. Core Systems Breakdown

### A. Player, FSM & Stats (`scenes/player/player.gd`, `Scripts/fsm.gd`)
- **Group**: `Player._ready()` adds itself to `"player"`, which UI panels query via `get_tree().get_first_node_in_group("player")`.
- **FSM (`Scripts/fsm.gd`, `Scripts/state.gd`)**:
  - `Idle` (`player_idle_state.gd`): Transitions to `Attack` on `attack` pressed, or `Walk` when movement keys are held.
  - `Walk` (`player_walk_state.gd`): Moves via `Input.get_vector` * `move_speed` + `move_and_slide()`, updates `last_direction` (`up`/`down`/`left`/`right`).
  - `Attack` (`player_attack_state.gd`): Plays directional attack anim, positions/rotates `$Weapon`, enables `EnemyAttackArea.monitoring = true` until `animation_finished`, then returns to `Idle`.
- **Attributes & Derived Stat Formulas (`Player._recalculate_stats`)**:
  - Base defaults: `strength=5`, `dexterity=5`, `intelligence=5`, `max_health=10.0`, `max_mana=10.0`, `move_speed=60.0`, `damage=5.0`, `crit_chance=0.0`, `crit_damage=0.0`.
  - Level-up (`level_up()`): Grants `+4` `curr_points` and multiplies `next_level_exp` by `exp_multiplier` (`2.0`; `base_exp = 100.0`).
  - Attribute scaling (above captured base):
    - `max_health = base + str_bonus * 2.0 + gear.health`
    - `damage = base + str_bonus * 1.5 + gear.damage`
    - `move_speed = base + dex_bonus * 5.0 + gear.speed`
    - `crit_chance = base + dex_bonus * 2.5 + gear.crit_chance`
    - `max_mana = base + int_bonus * 2.0 + gear.mana`
    - `crit_damage = base + int_bonus * 10.0 + gear.crit_damage`

### B. Health Component (`scenes/health_component/health_component.gd`)
- Reusable `HealthComponent` node with `setup(value)`, `take_damage(value)`, `on_health_changed(curr_health)`, and `on_dead`.
- On `Player`, `on_health_changed` forwards to `EventBus.on_player_health_updated`. (`on_dead` is not yet connected.)

### C. Inventory, Equipment & Item Catalog (`scenes/inventory/inventory_component.gd`, `resources/items/`)
- **`ItemData` (`resources/items/item_data.gd`)**:
  - `Category`: `CONSUMABLE` (0), `EQUIPMENT` (1), `MATERIAL` (2).
  - `EquipSlot`: `NONE` (0), `HELMET` (1), `SWORD` (2), `CHEST` (3), `LEGS` (4), `RING` (5).
  - Supports stacking, healing (`heal_hp`, `restore_mp`), stat bonuses (`bonus_health`, `bonus_mana`, `bonus_damage`, `bonus_speed`, `bonus_crit_chance`, `bonus_crit_damage`), rarity colors, and tooltip generation (`to_tooltip_dict`).
- **`InventoryComponent`**:
  - **25-slot bag** (`SLOT_COUNT = 25`), `gold: int = 150`, and `equipped: Dictionary` keyed by `ItemData.EquipSlot`.
  - **Starter Equipped Gear**: `iron_helm`, `oakvale_sword`, `knights_cuirass`, `scouts_greaves`, `sapphire_ring`.
  - **Starter Bag**: `life_potion` x3, `mana_potion` x3, `onigiri` x2, `katana_blade` x1, `iron_bar` x5, `ruby_gem` x2, `fire_scroll` x1.
  - **Operations**: `add_item`, `remove_at`, `swap_or_merge_slots`, `use_or_equip_slot` (right-click or double-click in UI), `unequip_slot`, `get_total_equipment_bonuses`.
- **12 Catalog `.tres` Files** (`resources/items/catalog/`):
  `fire_scroll.tres`, `iron_bar.tres`, `iron_helm.tres`, `katana_blade.tres`, `knights_cuirass.tres`, `life_potion.tres`, `mana_potion.tres`, `oakvale_sword.tres`, `onigiri.tres`, `ruby_gem.tres`, `sapphire_ring.tres`, `scouts_greaves.tres`.

### D. Multi-Biome World (`scenes/town/town.tscn`, `scenes/town/town.gd`, `tiles/world_tileset.tres`)
- **Dimensions**: `128 x 84` tiles (`2048 x 1344` px at `16x16` tile size). Camera limits in `town.gd` match `128 * 16` by `84 * 16`.
- **TileSet (`tiles/world_tileset.tres`)**: 13 atlas sources (`Floor`, `Water`, `Nature`, `House`, `Element`, `FloorDetail`, `Field`, `Relief`, `Desert`, `VillageAbandoned`, `Dungeon`, `Towers`, `ReliefDetail`), Physics layer 0 on `World` (bit 1), plus custom data layers `walkable` and `terrain_type`.
- **4 Connected Zones**:
  1. **Oakvale Town & River Crossing** (NW/Center-West, spawn at `(35, 29)`): Town Hall, Shop, Tavern, Bakery, Dojo, Cottages, Barn, Watchtower, Bridges, Docks, SE Shrine Island.
  2. **Darkwood Abandoned Ruins** (Center-East, East Gate at `(67, 25)`): Overgrown ruins, bandit chest tile `(76, 37)`, and 4 enemy placeholders (`RuinsSlime1`, `RuinsSlime2`, `RuinsCyclope1`, `RuinsMushroom1`).
  3. **Sunscorched Desert Badlands** (NE): Desert Bazaar, Bandit Keep, Big Treasure Chest tile `(113, 13)`, and 4 enemy placeholders (`DesertSnake1`, `DesertLizard1`, `DesertCyclope1`, `DesertDragon1`).
  4. **Shadowfen Swamp & Demon Citadel** (South): Purple corruption bridges, Dark Cave Mouth, Tower Gauntlet with orb pedestals, Boss Arena (`80..114, 58..76`), and 6 enemy/boss placeholders (`SwampSkull1`, `SwampSpider1`, `GauntletSpirit1`, `CitadelGuardWest`, `CitadelGuardEast`, `DemonCyclopBoss`).

### E. UI / HUD (`scenes/ui/`)
- **`hud.gd` / `hud.tscn`**:
  - Top-left: `PlayerStatusPanel` (`player_status_panel.gd`) — live HP, MP, EXP bars & `Lv. X` label.
  - Center shelf (`PanelShelf`): Toggleable `WindowPanel` (`window_panel.gd`) containers for:
    - `EquipmentPanel` (`equipment_panel_content.gd`, `equipment_slot.gd`): 5-slot paper-doll gear inspection & right-click unequip.
    - `InventoryPanel` (`inventory_grid.gd`, `inventory_slot.gd`): 5x5 bag grid with drag-and-drop swap/merge, right-click/double-click use/equip, live gold & capacity labels.
    - `StatsPanel` (`stats_panel_content.gd`): Live Level, Stat Points, `+` buttons for STR/DEX/INT, and derived HP/MP/DMG/SPD/CRIT/CDMG readouts.
    - `SkillsPanel` (`skills_panel_content.gd`, `skill_slot.gd`): 3x3 grid of 9 defined skills (currently **all locked placeholders**).
  - Bottom-left: `SkillHotbarPanel` (`skill_hotbar.gd`, `skill_hotbar_slot.gd`) — 4 hotbar slots for `Quick Slash`, `Fireball`, `Water Canon`, `Renewal` (currently **UI preview only**, no casting wired).
  - Bottom-right: `ActionPanel` icon bar with animated `HoverBubble` and shared `ItemTooltip`.

---

## 4. Generator-First Build Tools (`tools/`)

> [!IMPORTANT]
> Do not rely solely on manual edits to generated `.tscn`/`.tres` files without updating their generator scripts, or future rebuilds will overwrite your changes:
- **`tools/build_world.gd`** (`@tool extends SceneTree`): Procedurally generates `res://tiles/world_tileset.tres` and `res://scenes/town/town.tscn`.
  - Run: `godot --headless --path . --script res://tools/build_world.gd`
- **`tools/build_ui.gd`** (`@tool extends SceneTree`): Generates `res://ui/wood_theme.tres` and all UI scenes (`window_panel.tscn`, `inventory_slot.tscn`, `inventory_grid.tscn`, `equipment_slot.tscn`, `equipment_panel_content.tscn`, `stats_panel_content.tscn`, `skill_slot.tscn`, `skills_panel_content.tscn`, `skill_hotbar_slot.tscn`, `hud.tscn`).
  - Run: `godot --headless --path . --script res://tools/build_ui.gd`

---

## 5. Automated Headless Test Suite (`tests/`)

All tests extend `SceneTree` and run headless against the project:
- `godot --headless --path . --script res://tests/test_town_map.gd` — Verifies `world_tileset.tres` (16x16, physics layer 0, 13 sources), camera bounds, walkable roads across all 4 zones, bridges over water/swamp, and enemy/boss/HUD node presence.
- `godot --headless --path . --script res://tests/test_ui_layout.gd` — Verifies responsive HUD layout across 4 resolutions, `mouse_filter` settings, icon buttons, and `HoverBubble`.
- `godot --headless --path . --script res://tests/test_stats_panel.gd` — Verifies live `Player <-> EventBus <-> StatsPanel` sync, `add_exp` level-up (`+4` points), and STR/DEX/INT allocation.
- `godot --headless --path . --script res://tests/test_inventory.gd` — Verifies all 12 catalog `ItemData` resources, tooltips, stack merging, slot swap, potion HP/MP restoration on HUD bars, and gear equip/unequip stat updates.

---

## 6. Available Unused Assets & Known Current Gaps

### Rich Asset Pack Already Included
- `Sprites/Actor/Characters/` (`OldMan`, `Master`, `Knight`, `Princess`, `Villager`, etc., each with `Faceset.png`, `SpriteSheet.png`, `SeparateAnim/`)
- `Sprites/Actor/Monsters/` & `Sprites/Actor/Boss/` (`DemonCyclop`, `DragonBlue`, `GiantSlime`, etc.)
- `Sprites/FX/` (`SlashFx/`, `Projectile/`, `Magic/`, `Particle/`, `Smoke/`)
- `Sprites/Ui/Dialog/` (`DialogBoxFaceset.png`, `ChoiceBox.png`, `YesButton.png`, `NoButton.png`, etc.) and `Sprites/Ui/Emote/`
- `Audio/Musics/` (37+ `.ogg` tracks) and `Audio/Sounds/` + `Audio/Jingles/` (`LevelUp*.wav`, `Success*.wav`, `Secret*.wav`, `GameOver*.wav`, combat/magic SFX)

### Known Current Gaps (Not Yet Implemented)
1. **Combat Wiring**: `Player/Weapon/EnemyAttackArea` has no `body_entered`/`area_entered` damage handler, and `Player.health_component.on_dead` is not connected.
2. **Enemy AI**: The 14 monster/boss nodes in `town.tscn` are currently visual `AnimatedSprite2D` placeholders only (no `CharacterBody2D`, Layer 3 collision, HP, AI, attacks, or drops).
3. **Skill Casting**: `SkillsPanelContent` and `SkillHotbar` are UI placeholders; `1`–`4` inputs, cooldowns, unlock progression, and spell FX are not yet implemented.
4. **World Interactivity, Story & Audio**: No NPCs, dialogue box, merchant shop, interactable chests, quest tracker, save/load, or `AudioManager` autoload yet.
