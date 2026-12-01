@tool
extends SceneTree
## Generates the two optional enterable cave dungeon scenes:
##   - res://scenes/dungeons/sandstone_cavern.tscn (Boss: GiantSlime)
##   - res://scenes/dungeons/shadowfen_crypt.tscn  (Boss: CrimsonTengu)
##
## Run headless:
##   godot --headless --path . --script res://tools/build_dungeons.gd

const TILESET_PATH := "res://tiles/world_tileset.tres"
const DUNGEON_SCRIPT_PATH := "res://scenes/dungeons/dungeon.gd"
const PLAYER_SCENE_PATH := "res://scenes/player/player.tscn"
const HUD_SCENE_PATH := "res://scenes/ui/hud.tscn"
const ENEMY_SCENE_PATH := "res://scenes/enemies/enemy.tscn"
const CHEST_SCENE_PATH := "res://scenes/world/treasure_chest.tscn"
const PORTAL_SCENE_PATH := "res://scenes/world/portal.tscn"

const SRC_FLOOR := 0
const SRC_DETAIL := 5
const SRC_RELIEF := 7
const SRC_DESERT := 8
const SRC_ABANDONED := 9
const SRC_DUNGEON := 10


func _init() -> void:
	var tileset := load(TILESET_PATH) as TileSet
	if tileset == null:
		push_error("Failed to load tileset: " + TILESET_PATH)
		quit(1)
		return

	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://scenes/dungeons"))

	var specs := [
		{
			"scene_path": "res://scenes/dungeons/sandstone_cavern.tscn",
			"root_name": "SandstoneCavern",
			"dungeon_name": "Sandstone Cavern",
			"biome_id": &"desert",
			"width": 36,
			"height": 26,
			"floor_tiles": [Vector2i(0, 5), Vector2i(0, 5), Vector2i(1, 5), Vector2i(2, 5), Vector2i(3, 5)],
			"relief_row_base": 5,
			"seed": 31001,
			"return_pos": Vector2(92 * 16 + 8, 11 * 16 + 10),
			"exit_label": "Exit to Sunstone Desert",
			"guards": [
				{"name": "CavernSnake1", "data": "res://resources/enemies/catalog/snake.tres", "pos": Vector2(12 * 16 + 8, 16 * 16 + 8)},
				{"name": "CavernSnake2", "data": "res://resources/enemies/catalog/snake.tres", "pos": Vector2(23 * 16 + 8, 16 * 16 + 8)},
				{"name": "CavernCyclope1", "data": "res://resources/enemies/catalog/cyclope_desert.tres", "pos": Vector2(18 * 16 + 8, 12 * 16 + 8)},
			],
			"boss": {"name": "GiantSlime", "data": "res://resources/enemies/catalog/giant_slime.tres", "pos": Vector2(18 * 16 + 8, 7 * 16 + 8)},
			"chest": {
				"name": "SandstoneRelicChest",
				"id": "sandstone_relic_chest",
				"gold": 120,
				"items": ["res://resources/items/catalog/desert_mirage_boots.tres", "res://resources/items/catalog/life_potion.tres"],
				"qtys": [1, 2],
				"pos": Vector2(18 * 16 + 8, 4 * 16 + 8),
			},
			"use_desert_pillars": true,
		},
		{
			"scene_path": "res://scenes/dungeons/shadowfen_crypt.tscn",
			"root_name": "ShadowfenCrypt",
			"dungeon_name": "Shadowfen Crypt",
			"biome_id": &"shadowfen",
			"width": 40,
			"height": 28,
			"floor_tiles": [Vector2i(11, 19), Vector2i(11, 19), Vector2i(12, 19), Vector2i(13, 19), Vector2i(14, 19)],
			"relief_row_base": 0,
			"seed": 32002,
			"return_pos": Vector2(20 * 16 + 8, 63 * 16 + 10),
			"exit_label": "Exit to Shadowfen Marsh",
			"guards": [
				{"name": "CryptSkull1", "data": "res://resources/enemies/catalog/skull.tres", "pos": Vector2(13 * 16 + 8, 18 * 16 + 8)},
				{"name": "CryptSkull2", "data": "res://resources/enemies/catalog/skull_blue.tres", "pos": Vector2(26 * 16 + 8, 18 * 16 + 8)},
				{"name": "CryptSpirit1", "data": "res://resources/enemies/catalog/spirit.tres", "pos": Vector2(20 * 16 + 8, 13 * 16 + 8)},
			],
			"boss": {"name": "CrimsonTengu", "data": "res://resources/enemies/catalog/crimson_tengu.tres", "pos": Vector2(20 * 16 + 8, 7 * 16 + 8)},
			"chest": {
				"name": "CryptRelicChest",
				"id": "crypt_relic_chest",
				"gold": 160,
				"items": ["res://resources/items/catalog/tengu_demonblade.tres", "res://resources/items/catalog/mana_potion.tres"],
				"qtys": [1, 2],
				"pos": Vector2(20 * 16 + 8, 4 * 16 + 8),
			},
			"use_desert_pillars": false,
		},
	]

	for spec in specs:
		var root := _build_dungeon_scene(tileset, spec)
		var packed := PackedScene.new()
		var err := packed.pack(root)
		if err != OK:
			push_error("Failed to pack dungeon: " + str(spec["scene_path"]) + " err=" + str(err))
			quit(1)
			return
		var save_err := ResourceSaver.save(packed, String(spec["scene_path"]))
		if save_err != OK:
			push_error("Failed to save dungeon: " + str(spec["scene_path"]) + " err=" + str(save_err))
			quit(1)
			return
		root.free()
		print("Built dungeon scene: ", spec["scene_path"])

	quit(0)


func _build_dungeon_scene(ts: TileSet, spec: Dictionary) -> Node2D:
	var w := int(spec["width"])
	var h := int(spec["height"])
	var row_base := int(spec["relief_row_base"])
	var rng := RandomNumberGenerator.new()
	rng.seed = int(spec["seed"])

	var root := Node2D.new()
	root.name = String(spec["root_name"])
	root.set_script(load(DUNGEON_SCRIPT_PATH))
	root.set("dungeon_name", String(spec["dungeon_name"]))
	root.set("biome_id", spec["biome_id"])
	root.set("map_width_tiles", w)
	root.set("map_height_tiles", h)

	var ground := _make_layer("Ground", ts, 0, false, false)
	var details := _make_layer("Details", ts, 1, false, false)
	var walls := _make_layer("Walls", ts, 2, true, false)
	var ysort := Node2D.new()
	ysort.name = "WorldYSort"
	ysort.y_sort_enabled = true
	ysort.z_index = 5

	root.add_child(ground); ground.owner = root
	root.add_child(details); details.owner = root
	root.add_child(walls); walls.owner = root
	root.add_child(ysort); ysort.owner = root

	# 1. Floor tiles across entire bounds
	var floor_tiles: Array = spec["floor_tiles"]
	for y in range(h):
		for x in range(w):
			var tile: Vector2i = floor_tiles[rng.randi_range(0, floor_tiles.size() - 1)]
			ground.set_cell(Vector2i(x, y), SRC_FLOOR, tile)

	# 2. Outer 2-tile rock perimeter + recessed alcove walls
	var wall_top := Vector2i(2, row_base)
	var wall_mid := Vector2i(1, row_base + 1)
	var wall_right := Vector2i(3, row_base + 1)
	var wall_bot := Vector2i(2, row_base + 2)
	for y in range(h):
		for x in range(w):
			var is_border := (x <= 1 or x >= w - 2 or y <= 1 or y >= h - 2)
			if is_border:
				var wall_tile := wall_bot if y <= 1 else (wall_top if y >= h - 2 else (wall_mid if x <= 1 else wall_right))
				walls.set_cell(Vector2i(x, y), SRC_RELIEF, wall_tile)

	# 3. Symmetrical interior chamber pillars (clear center corridor & boss arena)
	var mid_x := int(w / 2)
	var choke_y := int(h * 0.42)
	for side_dx: int in [-7, 7]:
		var px: int = mid_x + side_dx
		for py: int in [8, 14, h - 8]:
			if bool(spec["use_desert_pillars"]):
				walls.set_cell(Vector2i(px, py), SRC_DESERT, Vector2i(18, 5))
				walls.set_cell(Vector2i(px, py + 1), SRC_DESERT, Vector2i(18, 6))
			else:
				walls.set_cell(Vector2i(px, py), SRC_DUNGEON, Vector2i(3, 2))
				walls.set_cell(Vector2i(px, py + 1), SRC_DUNGEON, Vector2i(3, 3))
	# Short stone wing walls flanking the choke into the boss sanctum
	for dx in range(-9, -4):
		walls.set_cell(Vector2i(mid_x + dx, choke_y), SRC_RELIEF, wall_bot)
	for dx in range(5, 10):
		walls.set_cell(Vector2i(mid_x + dx, choke_y), SRC_RELIEF, wall_bot)

	# 4. Walkable dungeon floor plates/decals along the central axis
	for py in range(4, h - 4):
		if py % 3 == 0:
			details.set_cell(Vector2i(mid_x - 1, py), SRC_DUNGEON, Vector2i(0, 0))
			details.set_cell(Vector2i(mid_x + 1, py), SRC_DUNGEON, Vector2i(1, 0))
	if bool(spec["use_desert_pillars"]):
		for bone_pos: Vector2i in [Vector2i(10, 12), Vector2i(w - 11, 12), Vector2i(11, h - 7), Vector2i(w - 12, h - 7)]:
			details.set_cell(bone_pos, SRC_DESERT, Vector2i(17, 11))
	else:
		for moss_pos: Vector2i in [Vector2i(10, 12), Vector2i(w - 11, 12), Vector2i(11, h - 7), Vector2i(w - 12, h - 7)]:
			details.set_cell(moss_pos, SRC_DETAIL, Vector2i(1, 1))

	# 5. Player spawn near south hall (facing north into the dungeon)
	var player_scene := load(PLAYER_SCENE_PATH) as PackedScene
	var player := player_scene.instantiate() as CharacterBody2D
	player.name = "Player"
	player.position = Vector2(float(mid_x) * 16.0 + 8.0, float(h - 5) * 16.0 + 8.0)
	ysort.add_child(player)
	player.owner = root

	# 6. Exit Portal at southern archway returning to Oakvale cave exterior
	var portal_scene := load(PORTAL_SCENE_PATH) as PackedScene
	var exit_portal := portal_scene.instantiate() as Area2D
	exit_portal.name = "ExitPortal"
	exit_portal.position = Vector2(float(mid_x) * 16.0 + 8.0, float(h - 3) * 16.0 + 4.0)
	exit_portal.set("target_scene_path", "res://scenes/town/town.tscn")
	exit_portal.set("portal_label", String(spec["exit_label"]))
	exit_portal.set("return_pos_in_town", spec["return_pos"])
	ysort.add_child(exit_portal)
	exit_portal.owner = root

	# 7. Guards & Boss
	var enemy_scene := load(ENEMY_SCENE_PATH) as PackedScene
	for guard: Dictionary in spec["guards"]:
		var e := enemy_scene.instantiate() as CharacterBody2D
		e.name = String(guard["name"])
		e.position = guard["pos"]
		e.set("enemy_data", load(String(guard["data"])))
		ysort.add_child(e)
		e.owner = root

	var boss_spec: Dictionary = spec["boss"]
	var boss := enemy_scene.instantiate() as CharacterBody2D
	boss.name = String(boss_spec["name"])
	boss.position = boss_spec["pos"]
	boss.set("enemy_data", load(String(boss_spec["data"])))
	ysort.add_child(boss)
	boss.owner = root

	# 8. Relic Treasure Chest at north sanctum altar
	var chest_spec: Dictionary = spec["chest"]
	var chest_scene := load(CHEST_SCENE_PATH) as PackedScene
	var chest := chest_scene.instantiate() as Area2D
	chest.name = String(chest_spec["name"])
	chest.position = chest_spec["pos"]
	chest.set("chest_id", String(chest_spec["id"]))
	chest.set("is_big", true)
	chest.set("gold_reward", int(chest_spec["gold"]))
	var items_arr: Array[ItemData] = []
	for p: String in chest_spec["items"]:
		var item_res := load(p) as ItemData
		if item_res != null:
			items_arr.append(item_res)
	var qty_arr: Array[int] = []
	for q: int in chest_spec["qtys"]:
		qty_arr.append(q)
	chest.set("item_rewards", items_arr)
	chest.set("item_quantities", qty_arr)
	ysort.add_child(chest)
	chest.owner = root

	# 9. Full HUD instance
	var hud_scene := load(HUD_SCENE_PATH) as PackedScene
	var hud := hud_scene.instantiate()
	hud.name = "HUD"
	root.add_child(hud)
	hud.owner = root

	return root


func _make_layer(layer_name: String, ts: TileSet, z: int, collision: bool, ysort: bool) -> TileMapLayer:
	var layer := TileMapLayer.new()
	layer.name = layer_name
	layer.tile_set = ts
	layer.z_index = z
	layer.collision_enabled = collision
	layer.y_sort_enabled = ysort
	layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return layer
