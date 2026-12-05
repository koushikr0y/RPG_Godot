# IMPORTANT — End-to-End Project Guide (`RPG_Godot`)

> [!CAUTION]
> **MANDATORY MAINTENANCE REMARK (FOR ALL DEVELOPERS & AI AGENTS):**
> **Whenever any new feature is added, an existing feature is modified, or any feature/file is removed, you MUST update `IMPORTANT.md` (and `README.md` where applicable) in the same task so this document always reflects the exact, current end-to-end state of the project.**

---

## 1. Project Snapshot & Engine Configuration

- **Project Name**: `RPG_First_Project` (`project.godot`)
- **Engine**: Godot **4.7** (`Mobile` rendering method, `Jolt Physics` configured for 3D, crisp pixel-art canvas texture filter `default_texture_filter=0`)
- **Main Scene**: `res://scenes/ui/title_screen.tscn` (transitions into `res://scenes/town/town.tscn`)
- **Display & Scaling**: `1280x720` viewport, `window/stretch/mode="canvas_items"`, `window/stretch/aspect="expand"`
- **Global GUI Theme**: `res://ui/wood_theme.tres` (uses `res://ui/fonts/PixelifySans.ttf`)
- **Autoloads**:
  - `EventBus` -> `res://autoloads/event_bus.gd`
  - `QuestManager` -> `res://autoloads/quest_manager.gd`
  - `SaveManager` -> `res://autoloads/save_manager.gd`
  - `AudioManager` -> `res://autoloads/audio_manager.gd`
  - `SceneTransition` -> `res://autoloads/scene_transition.gd`
  - `PlatformManager` -> `res://autoloads/platform_manager.gd` (auto-detects Android/iOS APK, Mobile Web, vs Desktop; manages `touch_controls_mode` `auto`/`on`/`off` + virtual analog movement)
  - `CrazyGamesBridge` -> `res://addons/crazygames/Utils/CrazyGamesBridge.gd` (CrazyGames SDK v3 HTML5 `JavaScriptBridge` wrapper)
  - `CrazyGames` -> `res://addons/crazygames/CrazyGames.gd` (CrazyGames SDK v3 modules: `Game`, `User`, `Data`, `Ad`)
  - `CrazyGamesManager` -> `res://autoloads/crazygames_manager.gd` (Web-safe CrazyGames wrapper: deduplicated `gameplayStart`/`gameplayStop`, `happytime()` milestones, ad mute + `SceneTree` pause compliance, Portal `muteAudio` sync, and `oakvale_save_v1` `Data` cloud save mirroring)

### Input Map (`project.godot`)
| Action | Key |
| :--- | :--- |
| `move_up` | `W` |
| `move_down` | `S` |
| `move_left` | `A` |
| `move_right` | `D` |
| `attack` | `Space` |
| `dash` | `Shift` |
| `interact` | `E` |
| `skill_1` .. `skill_4` | `1` .. `4` |
| `pause_menu` | `Escape` |
| `toggle_map` | `M` |
| `toggle_touch_controls` | `F2` / `T` (Editor/PC <-> Mobile toggle) |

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
│   │   ├── SkillManager (scenes/player/skill_manager.gd)
│   │   ├── Weapon/EnemyAttackArea (Area2D, mask=4, dynamic texture/slash tint from EquipSlot.SWORD)
│   │   └── FSM (Scripts/fsm.gd) -> Idle / Walk / Attack / Dash (Shift)
│   ├── Animated props (TownFlag*, BridgeFlag*) & 6 peaceful TownAnimals (scenes/world/town_animal.tscn)
│   ├── 5 Oakvale NPCs (ElderRowan, MasterKaito, MerchantMira, PriestessLyra, CaptainVance) & 4 interactive Signposts (scenes/world/signpost.tscn)
│   ├── 6 TreasureChests, 3 SealShrines (Darkwood, Desert, Shadowfen), and 2 CitadelBarriers
│   └── 30 Live Enemy/Boss Actors (DojoSparringSlime, Ruins*, Desert*, Swamp*, DemonCyclopBoss; CharacterBody2D on Layer 3)
├── AmbientParticles (OakvaleLeaves, DarkwoodSpores, DesertSparks, ShadowfenAsh, BakerySmoke, CampfireSmoke)
├── Overhead (TileMapLayer, canopy/roofs above actors)
└── HUD (CanvasLayer -> scenes/ui/hud.tscn, hud.gd)
    ├── PlayerStatusPanel (HP, MP, EXP bars, Level)
    ├── BossHealthBar (top-center Demon Cyclops encounter bar)
    ├── QuestTrackerPanel (top-right active quest, Three Seals counter, side quests, World Map [M] button)
    ├── PanelShelf (WindowPanel instances: Equipment, Inventory, Stats, Skills)
    ├── DialogueBox (bottom-center faceset portrait, typewriter lines, choice buttons)
    ├── ShopPanel (centered Oakvale Outfitters buy/sell modal)
    ├── CampaignOverlay (centered Pause/Save, Fallen in Battle, Saved-Run Resume, Victory Epilogue)
    ├── WorldMapOverlay (centered M / toggle_map tactical realm map with live player/NPC/Shrine/Chest/Boss markers)
    ├── SkillHotbarPanel (4-slot bottom-left live hotbar, keys 1-4 + click cast + cooldowns)
    ├── ActionPanel (Equipment, Inventory, Stats, Skills toggle buttons + HoverBubble)
    ├── MobilePauseMargin (Mobile Pause || button docked top-right beside QuestTracker)
    ├── MobileControlsRoot (scenes/ui/mobile_controls.gd: Bottom-left multi-touch Joystick + bottom-right Attack/Dash/Interact)
    └── ItemTooltip (shared floating tooltip for Equipment, Inventory, Skills, Hotbar + Mobile Use/Equip/Unequip button)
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
- `on_player_died` / `on_player_respawned` — Player death and checkpoint revival lifecycle.
- `on_skills_updated` / `on_skill_cooldown_started(hotkey: int, duration: float)` — Skill unlock and hotbar cooldown events.
- `on_quest_updated(quest_id: StringName)` — Emitted by `QuestManager` on quest start, progress, completion, or seal cleansing.
- `on_dialogue_requested(speaker_name: String, portrait: Texture2D, lines: Array, choices: Array)` / `on_shop_requested(merchant_id: StringName)` — NPC dialogue and shop UI triggers.
- `on_boss_encounter_started(boss_name: String, curr_hp: float, max_hp: float)` / `on_boss_health_updated(curr_hp: float, max_hp: float)` / `on_boss_defeated(boss_name: String)` — Boss arena HUD events.
- `on_biome_changed(biome_id: StringName)` / `on_enemy_defeated(enemy_id: StringName, is_boss: bool)` / `on_kill_streak_changed(streak: int, multiplier: float)` / `on_interactable_changed(in_range: bool, label: String)` / `on_campaign_completed` — Biome transitions, kill/streak tracking, nearby interactable hints, and campaign victory.

### Quest & Save Autoloads (`autoloads/quest_manager.gd`, `autoloads/save_manager.gd`, `resources/quests/quest_data.gd`)
- **`QuestManager`**: Manages the 11 campaign quests (`main_seals`, `seal_darkwood`, `seal_desert`, `seal_shadowfen`, `boss_citadel`, plus side quests `dojo_trial`, `merchant_supply`, `shrine_blessing`, and Captain Vance's 3 Biome Slayer Bounties `bounty_darkwood`, `bounty_desert`, `bounty_shadowfen`), tracks the 3 cleansed Elemental Seals (`is_citadel_unsealed()` returns `true` at 3/3), opened chests, defeated bosses, kill count, playtime, and `respawn_position` checkpoints.
- **`SaveManager`**: JSON persistence (`user://save.json`, overridable for tests) saving and restoring player position/level/XP/attributes/HP/MP, 25-slot bag & gold & 5 equipped slots (resolved by `ItemData.id` from `res://resources/items/catalog/`), optional `SkillManager` state, and `QuestManager` state.

---

## 3. Core Systems Breakdown

### A. Player, FSM & Stats (`scenes/player/player.gd`, `Scripts/fsm.gd`)
- **Group**: `Player._ready()` adds itself to `"player"`, which UI panels query via `get_tree().get_first_node_in_group("player")`.
- **FSM (`Scripts/fsm.gd`, `Scripts/state.gd`)**:
  - `Idle` (`player_idle_state.gd`): Transitions to `Attack` on `attack` pressed, or `Walk` when movement keys are held.
  - `Walk` (`player_walk_state.gd`): Moves via `Input.get_vector` * `move_speed` + `move_and_slide()`, updates `last_direction` (`up`/`down`/`left`/`right`).
  - `Attack` (`player_attack_state.gd`): Plays directional attack anim, positions/rotates `$Weapon`, enables `EnemyAttackArea.monitoring = true` until `animation_finished` (cancellable into `Dash`), then returns to `Idle`.
  - `Dash` (`player_dash_state.gd`): Triggered by `Shift` (`dash`), bursts forward with fading ghost afterimages, grants `0.22s` invulnerability frames (`0.65s` cooldown), and returns to `Idle`/`Walk`.
- **Attributes & Derived Stat Formulas (`Player._recalculate_stats`)**:
  - Base defaults: `strength=5`, `dexterity=5`, `intelligence=5`, `max_health=10.0`, `max_mana=10.0`, `move_speed=60.0`, `damage=5.0`, `crit_chance=0.0`, `crit_damage=0.0`.
  - Level-up (`level_up()`): Grants `+4` `curr_points`, restores HP/MP, spawns `FloatingText`, and multiplies `next_level_exp` by `exp_multiplier` (`2.0` on Lv. 1→2, `1.45` thereafter for ~30-min campaign pacing).
  - Combat, Kill-Streak & Respawn: `EnemyAttackArea` (`body_entered`/`area_entered` + overlap sweep) computes crit hits (`compute_attack_damage`), spawns `SlashFX`, deals knockback + `FloatingText`, handles `receive_damage()` with `0.55s` i-frames, tracks Kill-Streak momentum (`register_kill()`, `7.0s` decay window, `1.1x`–`1.5x` XP & Gold multiplier displayed in `PlayerStatusPanel`), and `health_component.on_dead` triggers `on_player_died` + `respawn_at_checkpoint()`.
  - Attribute scaling (above captured base):
    - `max_health = base + str_bonus * 2.0 + gear.health`
    - `damage = base + str_bonus * 1.5 + gear.damage + skill_bonus.damage`
    - `move_speed = base + dex_bonus * 5.0 + gear.speed`
    - `crit_chance = base + dex_bonus * 2.5 + gear.crit_chance + skill_bonus.crit_chance`
    - `max_mana = base + int_bonus * 2.0 + gear.mana`
    - `crit_damage = base + int_bonus * 10.0 + gear.crit_damage`

### G. Combat FX, Enemies, Demon Cyclops Boss & Loot (`scenes/enemies/`, `scenes/fx/`, `resources/enemies/`)
- **`EnemyData` (`resources/enemies/enemy_data.gd`) & `tools/build_enemies.gd`**: Generates 21 tiered `.tres` presets in `resources/enemies/catalog/` (`dojo_slime`, Darkwood Tier 1 incl. `darkwood_bat` & `darkwood_bamboo`, Desert Tier 2 incl. `desert_flam` & `desert_dragon`, Shadowfen/Citadel Tier 3 incl. `shadowfen_reptile`, dungeon bosses, and `demon_cyclop_boss`) with progressive equipment drops and `15`–`20s` respawns.
- **`Enemy` (`scenes/enemies/enemy.gd`, `scenes/enemies/enemy.tscn`)**: `CharacterBody2D` on Layer 3 (`Enemy`, bit 4) with `Idle`/`Chase`/`Attack`/`Hurt`/`Dead` AI, `0.32s` vivid crimson attack telegraphs (`Color(2.0, 0.35, 0.35, 1.0)`), `HealthComponent`, mini `TextureProgressBar`, Kill-Streak scaled gold + item `LootPickup` drops (`scenes/world/loot_pickup.tscn`), XP rewards, `QuestManager.record_enemy_kill()`, Dojo Trial completion on `dojo_slime`, and timer-based respawn for non-bosses. `DemonCyclopBoss` enters Phase 2 below `50% HP` and fires 4-way `EnemyProjectile` bursts (`scenes/fx/enemy_projectile.tscn`).
- **`FloatingText`, `SlashFX` & `aoe_burst_fx.gd` (`scenes/fx/`)**: Sharp `0.32x`-scaled world-space damage/crit/XP/loot popups and one-shot animated combat/magic FX.

### H. Live Skill System & Hotbar (`resources/skills/skill_data.gd`, `scenes/player/skill_manager.gd`, `scenes/fx/skill_projectile.tscn`)
- **`SkillData.CATALOG`**: Single source of truth for all 9 skills across Lv. 1–7 (`quick_slash`, `iron_counter`, `magic_weapon`, `fireball`, `water_canon`, `rock_spike`, `renewal`, `arcane_explosion`, `battle_mastery`), including Shrine unlock hooks (`darkwood` -> `fireball`, `desert` -> `water_canon`, `shadowfen` -> `renewal`).
- **`SkillManager` (`scenes/player/skill_manager.gd`)**: Child of `Player` managing unlocks (`EventBus.on_skills_updated`), mana deduction (`use_mana`), cooldowns (`EventBus.on_skill_cooldown_started`), `skill_1`–`skill_4` hotbar casting, passive/buff stat integration (`Battle Mastery`, `Magic Weapon`), and `to_dict()`/`from_dict()` persistence for `SaveManager`.
- **UI Sync**: `SkillsPanelContent` reflects real unlock counts (`1 / 9` at Lv. 1 when `Player` is present; `0 / 9` standalone) and binds unlocked active skills on click; `SkillHotbar` (`SkillHotbarSlot`) displays locked dimming, live cooldown countdown overlays, and mouse-click casting.

### B. Health Component (`scenes/health_component/health_component.gd`)
- Reusable `HealthComponent` node with `setup(value)`, `take_damage(value)`, `on_health_changed(curr_health)`, and `on_dead`.
- On `Player`, `on_health_changed` forwards to `EventBus.on_player_health_updated` and `on_dead` triggers checkpoint respawn via `_on_player_dead()`.

### C. Inventory, Equipment & Item Catalog (`scenes/inventory/inventory_component.gd`, `resources/items/`)
- **`ItemData` (`resources/items/item_data.gd`)**:
  - `Category`: `CONSUMABLE` (0), `EQUIPMENT` (1), `MATERIAL` (2).
  - `EquipSlot`: `NONE` (0), `HELMET` (1), `SWORD` (2), `CHEST` (3), `LEGS` (4), `RING` (5).
  - Supports stacking, healing (`heal_hp`, `restore_mp`), stat bonuses (`bonus_health`, `bonus_mana`, `bonus_damage`, `bonus_speed`, `bonus_crit_chance`, `bonus_crit_damage`), rarity colors, and tooltip generation (`to_tooltip_dict`).
- **`InventoryComponent`**:
  - **25-slot bag** (`SLOT_COUNT = 25`), `gold: int = 30`, and `equipped: Dictionary` keyed by `ItemData.EquipSlot`.
  - **Starter Equipped Gear (Humble Ranger Start)**: `oakvale_sword` only (`Helmet`, `Chest`, `Legs`, and `Ring` start empty for meaningful gear progression).
  - **Starter Bag**: `life_potion` x2, `onigiri` x1.
  - **Operations**: `add_item`, `remove_at`, `swap_or_merge_slots`, `use_or_equip_slot` (right-click or double-click in UI), `unequip_slot`, `get_total_equipment_bonuses`.
- **14 Catalog `.tres` Files** (`resources/items/catalog/`):
  `fire_scroll.tres`, `guardian_plate.tres`, `iron_bar.tres`, `iron_helm.tres`, `katana_blade.tres`, `knights_cuirass.tres`, `life_potion.tres`, `mana_potion.tres`, `oakvale_sword.tres`, `onigiri.tres`, `ruby_gem.tres`, `sapphire_ring.tres`, `scouts_greaves.tres`, `sunfire_blade.tres`.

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
### F. World NPCs, Quest Tracker & Dialogue (`scenes/world/`, `scenes/ui/quest_tracker.gd`, `scenes/ui/dialogue_box.gd`)
- **`Interactable` (`scenes/world/interactable.gd`)**: Base `Area2D` (`collision_mask = 2`) detecting `Player`, displaying a floating `[E]` prompt, and routing `interact` (`E`) input when `not player.input_locked`.
- **`TownNPC` (`scenes/world/npc.gd`, `scenes/world/npc.tscn`)**: Extends `Interactable` with directional idle facing, `EmoteSprite` quest markers (`!`/`?`), and story dialogue/quest hooks for 5 Oakvale NPCs placed by `tools/build_world.gd`:
  - `ElderRowan` (Town Hall `(36, 17)`): Starts/completes `main_seals`, grants starter aid (`50 Gold`, `2x Life Potion`, `30 XP`).
  - `MasterKaito` (Dojo `(53, 18)`): Offers `dojo_trial`.
  - `MerchantMira` (Shop `(28, 21)`): Shop hook + `merchant_supply` (`3x iron_bar` -> `120 Gold`, `2x Mana Vial`).
  - `PriestessLyra` (SE Shrine Island `(60, 45)`): Restores HP/MP to full & offers `shrine_blessing` (`+10` permanent Max HP/MP + `100 XP`).
  - `CaptainVance` (East Gate `(65, 24)`): Offers 3 tiered Biome Slayer Bounties (`bounty_darkwood`, `bounty_desert`, `bounty_shadowfen`: hunt 5 monsters per zone for Gold, XP, `sapphire_ring`, and `katana_blade`).
- **`QuestTracker`, `DialogueBox` & `ShopPanel`**: Top-right `QuestTrackerPanel` syncs live to `QuestManager` / `EventBus.on_quest_updated`; bottom-center `DialogueBox` displays `Faceset.png` portraits, typewriter speech, and choice buttons while locking player movement via `Player.set_input_locked()`; centered `ShopPanel` (`scenes/ui/shop_panel.gd`) handles Merchant Mira buy/sell transactions and Tier-2 stock unlocked by `merchant_supply`.
- **`BossHealthBar` & `CampaignOverlay` (`scenes/ui/boss_health_bar.gd`, `scenes/ui/campaign_overlay.gd`)**:
  - `BossHealthBar`: Top-center Demon Cyclops health tracker wired to `on_boss_encounter_started` / `on_boss_health_updated` / `on_boss_defeated`.
  - `CampaignOverlay`: Handles `Escape` Pause/Save/Load/New Journey menu, Fallen in Battle banner (`on_player_died`), non-headless saved-run Resume prompt, and Boss Victory Epilogue (clear time, quests completed, seals cleansed, monsters defeated).
- **`AudioManager` (`autoloads/audio_manager.gd`) & Biome Detection (`scenes/town/town.gd`)**:
  - `town.gd` emits `EventBus.on_biome_changed` across `oakvale`, `darkwood`, `desert`, and `shadowfen`.
  - `AudioManager` plays title/story/biome BGM (`1 - Adventure Begin.ogg`, `6 - Story.ogg`, `4 - Village.ogg`, `37 - Dark Forest.ogg`, `23 - Road.ogg`, `21 - Dungeon.ogg`), boss combat (`17 - Fight.ogg`), victory (`19 - Ascension.ogg`), SFX/jingles, and persists BGM/SFX volume sliders in `user://settings.cfg`.
- **`TitleScreen` (`scenes/ui/title_screen.tscn`), `TitleDiorama` (`scenes/ui/title_diorama.tscn`, `tools/build_title_diorama.gd`) & `IntroCinematic` (`scenes/ui/intro_cinematic.tscn`, `scenes/ui/intro_cinematic.gd`, `tools/build_intro_cinematic.gd`)**:
  - Authentic 16×16 pixel-art panoramic diorama (`world_tileset.tres` + animated flags, river ripples, hero, Oakvale, Darkwood, Desert, and Demon Citadel with `Camera2D` pan at `3x` nearest-neighbor zoom), firefly particles, `Continue`, `New Journey`, `Prologue`, `Settings` (BGM/SFX sliders persisted in `user://settings.cfg`), and `Quit`; `SceneTransition` (`autoloads/scene_transition.gd`) handles screen fades, `story_replay_only` routing, and `load_save_on_town_enter` handoff.
  - 4-panel pixel-art comic intro (`intro_cinematic.tscn` generated by `build_intro_cinematic.gd`) with `SubViewport` comic panels (Oakvale peace, Citadel shattering & Elder Rowan portrait, 3 corrupted Seal Shrines, Call to Arms), typewriter captions, `Auto` toggle, `Back`/`Continue`/`Skip Intro`, keyboard controls (`Space`/`Enter`/`E`/`Esc`/arrows), and `6 - Story.ogg` soundtrack.
- **Tactical World Map, Dynamic Weapon Visuals & Living Town (`scenes/ui/world_map_overlay.gd`, `scenes/ui/world_map_canvas.gd`, `scenes/world/signpost.gd`, `scenes/world/town_animal.gd`, `scenes/fx/ambient_particles.gd`)**:
  - `WorldMapOverlay` (`M` / `toggle_map` or `ActionPanel/ButtonRow` `WorldMapBtn` icon button): renders a live `128x84` pixel-accurate terrain map from `Town`'s `TileMapLayer`s with pulsing player pin, NPCs, Seal Shrines (corrupted vs cleansed), Chests, Boss marker, hover landmark readout, and `Esc` close handling.
  - `Player._refresh_weapon_visual()` & `get_weapon_slash_tint()`: swaps `Weapon/Icon.texture` live to match `EquipSlot.SWORD` (`oakvale_sword`, `katana_blade`, `sunfire_blade`, `tengu_demonblade`, or fallback `Stick/Sprite.png`) and tints `SlashFX` per blade.
  - Living Oakvale & Biome Polish: 4 interactive `Signpost`s (`TownSquareSign`, `EastGateSign`, `DesertTrailSign`, `ShadowfenSign`), 6 wandering `TownAnimal`s (`OakvaleCat`, `OakvaleDog`, `FarmCow`, `BakeryChicken1`, `BakeryChicken2`, `DojoCat`), and 6 pooled `AmbientParticles` zones (`Leaf`, `Spark`, `Fire` embers, `Smoke`).
- **Enterable Cave Dungeons & Optional Bosses (`scenes/dungeons/`, `scenes/world/portal.gd`, `tools/build_dungeons.gd`)**:
  - `ScenePortal` (`portal.tscn`, `[E]` interactable) triggers `SceneTransition.travel_to_scene()` and carries live player stats, HP/MP, XP, bag, gold, and equipment across scenes via `SaveManager.export_player_snapshot()` / `apply_player_snapshot()`.
  - `Sandstone Cavern` (`res://scenes/dungeons/sandstone_cavern.tscn`, `36x26`, entered at Desert cave `(92, 10)`): Snake & Desert Cyclops guards, optional boss `GiantSlime` (`180 HP`), and `SandstoneRelicChest` awarding `Desert Mirage Boots` + `120 Gold`.
  - `Shadowfen Crypt` (`res://scenes/dungeons/shadowfen_crypt.tscn`, `40x28`, entered at Shadowfen cave `(20, 62)`): Skull & Spirit guards, optional boss `CrimsonTengu` (`240 HP`), and `CryptRelicChest` awarding `Tengu Demonblade` + `160 Gold`.
  - Dying inside a dungeon respawns at Oakvale checkpoint via `SceneTransition`, while Exit Portals return the player to the cave doorway outside (`SceneTransition.return_to_town_pos`).
- **`TreasureChest`, `SealShrine` & `CitadelBarrier` (`scenes/world/`)**:
  - `TreasureChest` (`treasure_chest.tscn`): One-time Gold/Item chests in Darkwood, Desert Keep, and Demon Citadel (`QuestManager.is_chest_opened`).
  - `SealShrine` (`seal_shrine.tscn`): 3 Elemental Shrines (`DarkwoodSealShrine`, `DesertSealShrine`, `ShadowfenSealShrine`) gated by zone guardians (`RuinsCyclope1`, `DesertDragon1`, `GauntletSpirit1`), granting XP/Gold, unlocking spells (`Fireball`, `Water Canon`, `Renewal`), and updating checkpoints.
  - `CitadelBarrier` (`citadel_barrier.tscn`): Blocks both Demon Citadel entrances until `QuestManager.is_citadel_unsealed()` reaches `3 / 3`.

---

## 4. Generator-First Build Tools (`tools/`)

> [!IMPORTANT]
> Do not rely solely on manual edits to generated `.tscn`/`.tres` files without updating their generator scripts, or future rebuilds will overwrite your changes:
- **`tools/build_world.gd`** (`@tool extends SceneTree`): Procedurally generates `res://tiles/world_tileset.tres` and `res://scenes/town/town.tscn`.
  - Run: `godot --headless --path . --script res://tools/build_world.gd`
- **`tools/build_dungeons.gd`** (`@tool extends SceneTree`): Generates `res://scenes/dungeons/sandstone_cavern.tscn` and `res://scenes/dungeons/shadowfen_crypt.tscn`.
  - Run: `godot --headless --path . --script res://tools/build_dungeons.gd`
- **`tools/build_ui.gd`** (`@tool extends SceneTree`): Generates `res://ui/wood_theme.tres` and all UI scenes (`window_panel.tscn`, `inventory_slot.tscn`, `inventory_grid.tscn`, `equipment_slot.tscn`, `equipment_panel_content.tscn`, `stats_panel_content.tscn`, `skill_slot.tscn`, `skills_panel_content.tscn`, `skill_hotbar_slot.tscn`, `hud.tscn`).
  - Run: `godot --headless --path . --script res://tools/build_ui.gd`
- **`tools/capture_itch_screenshots.gd`** (`extends SceneTree`): Renders and saves 8 `1280×720` store showcase screenshots (`screenshots/itch_01_*.png` .. `itch_08_*.png`).
  - Run with display: `DISPLAY=:0 godot --audio-driver Dummy --path . --script res://tools/capture_itch_screenshots.gd`
- **`export_presets.cfg`, Web Export & Android Preset (`[preset.0]` / `[preset.1]`)**:
  - **Web (`[preset.0]`)**: Single-threaded HTML5 preset (`variant/thread_support=false`, `renderer/rendering_method.web="gl_compatibility"`, `html/focus_canvas_on_start=true`) excluding `tests/*, tools/*, screenshots/*, build/*, marketing/*` and 164 unused audio tracks.
  - **Android (`[preset.1]`)**: Landscape immersive preset (`com.oakvale.threeseals`, `export_path="build/oakvale_rpg.apk"`) paired with `PlatformManager` runtime detection (`Android` / `iOS` / `Mobile Web` auto-enables multi-touch controls and responsive HUD layout).

---

## 5. Automated Headless Test Suite (`tests/`)

All tests extend `SceneTree` and run headless against the project:
- `godot --headless --path . --script res://tests/test_town_map.gd` — Verifies `world_tileset.tres` (16x16, physics layer 0, 13 sources), camera bounds, walkable roads across all 4 zones, bridges over water/swamp, and enemy/boss/HUD node presence.
- `godot --headless --path . --script res://tests/test_ui_layout.gd` — Verifies responsive HUD layout across 4 resolutions, `mouse_filter` settings, icon buttons, and `HoverBubble`.
- `godot --headless --path . --script res://tests/test_stats_panel.gd` — Verifies live `Player <-> EventBus <-> StatsPanel` sync, `add_exp` level-up (`+4` points), and STR/DEX/INT allocation.
- `godot --headless --path . --script res://tests/test_inventory.gd` — Verifies all 12 catalog `ItemData` resources, tooltips, stack merging, slot swap, potion HP/MP restoration on HUD bars, and gear equip/unequip stat updates.
- `godot --headless --path . --script res://tests/test_quest_and_save.gd` — Verifies InputMap campaign bindings, `EventBus` signals, `QuestManager` Three Seals progression, and `SaveManager` JSON round-trip.
- `godot --headless --path . --script res://tests/test_npcs_and_dialogue.gd` — Verifies all 5 Oakvale NPCs, `QuestTrackerPanel`, `DialogueBox` portrait/choice flow, player input lock, and Elder/Priestess quest rewards.
- `godot --headless --path . --script res://tests/test_combat_and_boss.gd` — Verifies melee hit detection, Dojo Trial completion, `LootPickup` drops, `DemonCyclopBoss` Phase 2/victory, and Player death/checkpoint respawn.
- `godot --headless --path . --script res://tests/test_skills.gd` — Verifies Lv. 1–7 + Seal skill unlocks, `1`–`4` casting, mana/cooldown enforcement, `Quick Slash`, `Fireball` projectile, `Renewal` healing, and `Battle Mastery` passive bonuses.
- `godot --headless --path . --script res://tests/test_world_interactables.gd` — Verifies one-time `TreasureChest` loot, guardian-gated `SealShrine` cleansing, `CitadelBarrier` unsealing at 3/3, and `ShopPanel` buy/sell + Tier-2 unlock.
- `godot --headless --path . --script res://tests/test_end_to_end_campaign.gd` — Verifies biome transitions, `AudioManager` BGM catalog, `BossHealthBar` sync, and `CampaignOverlay` death/pause/victory flows.
- `godot --headless --path . --script res://tests/test_title_and_story.gd` — Verifies `TitleScreen` buttons/settings, `IntroCinematic` 4-panel navigation/auto/replay flow, `SceneTransition` autoload, `toggle_map` binding, and `AudioManager` volume persistence.
- `godot --headless --path . --script res://tests/test_world_map_and_living_town.gd` — Verifies dynamic `EquipSlot.SWORD` sprite & slash tint swaps, `WorldMapOverlay` (`M` / icon button / `Esc` close), interactive `Signpost`s, `TownAnimal`s, and `AmbientParticles`.
- `godot --headless --path . --script res://tests/test_cave_dungeons.gd` — Verifies cave `ScenePortal`s in `town.tscn`, `sandstone_cavern.tscn` (`GiantSlime` + `Desert Mirage Boots`), `shadowfen_crypt.tscn` (`CrimsonTengu` + `Tengu Demonblade`), `SceneTransition` snapshot carryover, and cave exit positioning.
- `godot --headless --path . --script res://tests/test_progression_and_combat.gd` — Verifies Humble Ranger starter state, early progression chests, doubled overworld enemy density + 4 new monster types, Captain Vance Slayer Bounties & QuestTracker sync, `Shift` Dodge Dash i-frames/cooldown, and Kill-Streak XP/Gold scaling + decay.
- `godot --headless --path . --script res://tests/test_mobile_controls_and_ui.gd` — Verifies `PlatformManager` auto-detection (Android/iOS, Mobile Web, Desktop Web, `auto`/`on`/`off` overrides), multi-touch virtual joystick + simultaneous Dash/Attack/Interact, zero-overlap responsive mobile HUD across resolutions, and touch ergonomics across Inventory/Equipment, DialogueBox, IntroCinematic, and WorldMap.
- `godot --headless --path . --script res://tests/test_crazygames_sdk.gd` — Verifies CrazyGames SDK v3 autoload initialization & non-Web safety guards, `gameplayStart`/`gameplayStop` scene/pause deduplication, `happytime()` milestone triggers, ad mute/pause/restore compliance across `"finished"` and `"error"` outcomes, rewarded Shop (`+75g (Ad)`) and Death Revive (`+50g (Ad)`) flows, and `SaveManager` cloud fallback (`oakvale_save_v1`).

---

## 6. Available Unused Assets & Known Current Gaps

### Rich Asset Pack Already Included
- `Sprites/Actor/Characters/` (`OldMan`, `Master`, `Knight`, `Princess`, `Villager`, etc., each with `Faceset.png`, `SpriteSheet.png`, `SeparateAnim/`)
- `Sprites/Actor/Monsters/` & `Sprites/Actor/Boss/` (`DemonCyclop`, `DragonBlue`, `GiantSlime`, etc.)
- `Sprites/FX/` (`SlashFx/`, `Projectile/`, `Magic/`, `Particle/`, `Smoke/`)
- `Sprites/Ui/Dialog/` (`DialogBoxFaceset.png`, `ChoiceBox.png`, `YesButton.png`, `NoButton.png`, etc.) and `Sprites/Ui/Emote/`
- `Audio/Musics/` (37+ `.ogg` tracks) and `Audio/Sounds/` + `Audio/Jingles/` (`LevelUp*.wav`, `Success*.wav`, `Secret*.wav`, `GameOver*.wav`, combat/magic SFX)

## 6. Campaign Status ("The Three Seals of Oakvale")

All 6 planned milestones for the ~30-minute story RPG campaign are implemented and verified end-to-end:
- **Main Story Arc**: `ElderRowan` (`main_seals`) -> cleanse 3 guardian-gated `SealShrine`s (`darkwood`, `desert`, `shadowfen`) -> shatter `CitadelBarrier`s -> defeat `DemonCyclopBoss` -> Victory Epilogue (`CampaignOverlay`).
- **Side Content**: `Dojo` Trial (`MasterKaito` + `DojoSparringSlime`), Caravan Supply (`MerchantMira` + Tier-2 Shop stock), River Shrine (`PriestessLyra` blessing), and 4 `TreasureChest`s.
- **Systems**: Melee & Lv. 1–7 / Seal skills (`1`–`4`), `LootPickup`s, checkpoint respawn, JSON save/resume (`SaveManager`), biome BGM & SFX (`AudioManager`), and 10 headless `SceneTree` integration tests.
