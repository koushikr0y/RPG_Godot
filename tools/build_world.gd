@tool
extends SceneTree
## Generates the shared RPG TileSet (res://tiles/world_tileset.tres) and
## populates res://scenes/town/town.tscn ("Oakvale Town & River Crossing").
## Run: godot --headless --path . --script res://tools/build_world.gd

const TILESET_PATH := "res://tiles/world_tileset.tres"
const TOWN_SCENE_PATH := "res://scenes/town/town.tscn"
const PLAYER_SCENE_PATH := "res://scenes/player/player.tscn"

const MAP_W := 72
const MAP_H := 52

const SRC_FLOOR := 0
const SRC_WATER := 1
const SRC_NATURE := 2
const SRC_HOUSE := 3
const SRC_ELEMENT := 4
const SRC_DETAIL := 5
const SRC_FIELD := 6
const SRC_RELIEF := 7

const FULL_BOX := [Vector2(-8, -8), Vector2(8, -8), Vector2(8, 8), Vector2(-8, 8)]
const LOWER_BOX := [Vector2(-7, -2), Vector2(7, -2), Vector2(7, 8), Vector2(-7, 8)]
const TRUNK_BOX := [Vector2(-6, -2), Vector2(6, -2), Vector2(6, 8), Vector2(-6, 8)]
const FENCE_H_BOX := [Vector2(-8, 0), Vector2(8, 0), Vector2(8, 8), Vector2(-8, 8)]
const FENCE_V_BOX := [Vector2(-4, -8), Vector2(4, -8), Vector2(4, 8), Vector2(-4, 8)]


func _initialize() -> void:
	var ts := _build_tileset()
	var ts_err := ResourceSaver.save(ts, TILESET_PATH)
	if ts_err != OK:
		push_error("Failed to save TileSet: %s" % error_string(ts_err))
		quit(1)
		return

	# Reload saved resource so the PackedScene stores an ExtResource reference.
	var saved_ts := load(TILESET_PATH) as TileSet
	var town_root := _build_town_scene(saved_ts)
	var packed := PackedScene.new()
	var pack_err := packed.pack(town_root)
	if pack_err != OK:
		push_error("Failed to pack town scene: %s" % error_string(pack_err))
		quit(1)
		return

	var save_err := ResourceSaver.save(packed, TOWN_SCENE_PATH)
	town_root.free()
	if save_err != OK:
		push_error("Failed to save town scene: %s" % error_string(save_err))
		quit(1)
		return

	print("Built %s and %s (%dx%d tiles)" % [TILESET_PATH, TOWN_SCENE_PATH, MAP_W, MAP_H])
	quit(0)


func _build_tileset() -> TileSet:
	var ts := TileSet.new()
	ts.tile_size = Vector2i(16, 16)
	ts.add_physics_layer()
	ts.set_physics_layer_collision_layer(0, 1) # Project Layer 1: "World"
	ts.set_physics_layer_collision_mask(0, 0)

	ts.add_custom_data_layer()
	ts.set_custom_data_layer_name(0, "walkable")
	ts.set_custom_data_layer_type(0, TYPE_BOOL)

	ts.add_custom_data_layer()
	ts.set_custom_data_layer_name(1, "terrain_type")
	ts.set_custom_data_layer_type(1, TYPE_STRING)

	var textures := {
		SRC_FLOOR: "res://Sprites/Backgrounds/Tilesets/TilesetFloor.png",
		SRC_WATER: "res://Sprites/Backgrounds/Tilesets/TilesetWater.png",
		SRC_NATURE: "res://Sprites/Backgrounds/Tilesets/TilesetNature.png",
		SRC_HOUSE: "res://Sprites/Backgrounds/Tilesets/TilesetHouse.png",
		SRC_ELEMENT: "res://Sprites/Backgrounds/Tilesets/TilesetElement.png",
		SRC_DETAIL: "res://Sprites/Backgrounds/Tilesets/TilesetFloorDetail.png",
		SRC_FIELD: "res://Sprites/Backgrounds/Tilesets/TilesetField.png",
		SRC_RELIEF: "res://Sprites/Backgrounds/Tilesets/TilesetRelief.png",
	}

	var sources := {}
	for src_id: int in textures:
		var atlas := TileSetAtlasSource.new()
		atlas.texture = load(textures[src_id])
		atlas.texture_region_size = Vector2i(16, 16)
		ts.add_source(atlas, src_id)
		sources[src_id] = atlas

	# Populate all valid non-empty 16x16 tiles in each sheet so any editor paint also works.
	for src_id: int in sources:
		_create_all_tiles(sources[src_id])

	_configure_floor_metadata(sources[SRC_FLOOR])
	_configure_water_metadata(sources[SRC_WATER])
	_configure_nature_metadata(sources[SRC_NATURE])
	_configure_house_metadata(sources[SRC_HOUSE])
	_configure_element_metadata(sources[SRC_ELEMENT])
	_configure_detail_metadata(sources[SRC_DETAIL])
	_configure_field_metadata(sources[SRC_FIELD])
	_configure_relief_metadata(sources[SRC_RELIEF])

	return ts


func _create_all_tiles(atlas: TileSetAtlasSource) -> void:
	var tex := atlas.texture
	if tex == null:
		return
	var cols := int(tex.get_width()) / 16
	var rows := int(tex.get_height()) / 16
	var img := tex.get_image()
	for r in rows:
		for c in cols:
			if _region_has_pixels(img, c * 16, r * 16):
				atlas.create_tile(Vector2i(c, r))


func _region_has_pixels(img: Image, x0: int, y0: int) -> bool:
	if img == null:
		return true
	for y in range(y0, y0 + 16):
		for x in range(x0, x0 + 16):
			if img.get_pixel(x, y).a > 0.01:
				return true
	return false


func _set_tile_props(
	atlas: TileSetAtlasSource,
	coords: Vector2i,
	walkable: bool,
	terrain_type: String,
	poly: Array = [],
	y_sort: int = 0
) -> void:
	if not atlas.has_tile(coords):
		return
	var data := atlas.get_tile_data(coords, 0)
	data.set_custom_data("walkable", walkable)
	data.set_custom_data("terrain_type", terrain_type)
	data.y_sort_origin = y_sort
	if not poly.is_empty():
		data.add_collision_polygon(0)
		data.set_collision_polygon_points(0, 0, PackedVector2Array(poly))


func _configure_floor_metadata(atlas: TileSetAtlasSource) -> void:
	var cols := int(atlas.texture.get_width()) / 16
	var rows := int(atlas.texture.get_height()) / 16
	for r in rows:
		for c in cols:
			var coords := Vector2i(c, r)
			if atlas.has_tile(coords):
				var ttype := "grass"
				if r >= 7 and r <= 11 and c <= 10 and not (c in [2, 3] and r == 11):
					ttype = "dirt"
				elif r >= 21:
					ttype = "stone"
				_set_tile_props(atlas, coords, true, ttype)


func _configure_water_metadata(atlas: TileSetAtlasSource) -> void:
	var cols := int(atlas.texture.get_width()) / 16
	var rows := int(atlas.texture.get_height()) / 16
	for r in rows:
		for c in cols:
			var coords := Vector2i(c, r)
			if not atlas.has_tile(coords):
				continue
			if r >= 12:
				# Wooden bridges, piers, and planks are walkable.
				_set_tile_props(atlas, coords, true, "bridge")
			elif coords == Vector2i(0, 11) or coords == Vector2i(13, 11):
				_set_tile_props(atlas, coords, true, "grass")
			else:
				# Water tiles block movement on physics layer 0.
				_set_tile_props(atlas, coords, false, "water", FULL_BOX)
				# Alternative tile 1: visual-only water placed directly beneath bridges.
				atlas.create_alternative_tile(coords, 1)
				var alt := atlas.get_tile_data(coords, 1)
				alt.set_custom_data("walkable", true)
				alt.set_custom_data("terrain_type", "water_under_bridge")


func _configure_nature_metadata(atlas: TileSetAtlasSource) -> void:
	# Default ground/walkable for small flowers/clover; override solid trees, rocks, bushes.
	var cols := int(atlas.texture.get_width()) / 16
	var rows := int(atlas.texture.get_height()) / 16
	for r in rows:
		for c in cols:
			_set_tile_props(atlas, Vector2i(c, r), true, "nature", [], 6)

	# Small trees (rows 0..1): row 1 is trunk/base -> solid
	for c in range(0, 20):
		_set_tile_props(atlas, Vector2i(c, 1), false, "tree", TRUNK_BOX, 8)
		_set_tile_props(atlas, Vector2i(c, 0), true, "tree_canopy", [], 0)

	# Tree clusters (rows 2..4): row 4 is base -> solid
	for c in range(0, 24):
		_set_tile_props(atlas, Vector2i(c, 4), false, "tree", FULL_BOX, 8)
		_set_tile_props(atlas, Vector2i(c, 2), true, "tree_canopy", [], 0)
		_set_tile_props(atlas, Vector2i(c, 3), true, "tree_canopy", [], 0)

	# Hero trees (rows 18..20, cols 0..11): center trunk column at row 20 is solid
	for base_c in [0, 3, 6, 9]:
		for dc in range(3):
			for dr in range(2):
				_set_tile_props(atlas, Vector2i(base_c + dc, 18 + dr), true, "tree_canopy", [], 0)
			var is_trunk := (dc == 1)
			_set_tile_props(
				atlas,
				Vector2i(base_c + dc, 20),
				not is_trunk,
				"tree",
				TRUNK_BOX if is_trunk else [],
				8
			)

	# Small thin tree (6..7, 8..9) and stumps (0..4, 8..9)
	for c in range(0, 8):
		_set_tile_props(atlas, Vector2i(c, 9), false, "tree", TRUNK_BOX, 8)
	_set_tile_props(atlas, Vector2i(4, 8), false, "stump", LOWER_BOX, 6)
	_set_tile_props(atlas, Vector2i(5, 8), false, "log", LOWER_BOX, 6)

	# Bamboo (col 11, rows 8..10)
	_set_tile_props(atlas, Vector2i(11, 10), false, "bamboo", TRUNK_BOX, 8)

	# Bushes (row 10, cols 0..9)
	for c in range(0, 10):
		_set_tile_props(atlas, Vector2i(c, 10), false, "bush", LOWER_BOX, 6)

	# Crystals (row 14, cols 0..3)
	for c in range(0, 4):
		_set_tile_props(atlas, Vector2i(c, 14), false, "crystal", LOWER_BOX, 6)

	# Boulders & rocks (cols 15..23, rows 10..17)
	for r in range(10, 18):
		for c in range(15, 24):
			_set_tile_props(atlas, Vector2i(c, r), false, "rock", FULL_BOX if r != 10 and r != 14 else LOWER_BOX, 6)


func _configure_house_metadata(atlas: TileSetAtlasSource) -> void:
	var cols := int(atlas.texture.get_width()) / 16
	var rows := int(atlas.texture.get_height()) / 16
	for r in rows:
		for c in cols:
			_set_tile_props(atlas, Vector2i(c, r), true, "structure", [], 8)

	# Top-row cottages/shop/tavern/dojo/bakery/cabin (rows 0..2, cols 0..28):
	# row 0 = roof overhead (no collision), rows 1..2 = solid walls/door
	for c in range(0, 29):
		_set_tile_props(atlas, Vector2i(c, 1), false, "building", FULL_BOX, 8)
		_set_tile_props(atlas, Vector2i(c, 2), false, "building", FULL_BOX, 8)

	# Town Hall (cols 29..32, rows 0..3): row 0 overhead, rows 1..3 solid
	for c in range(29, 33):
		for r in range(1, 4):
			_set_tile_props(atlas, Vector2i(c, r), false, "building", FULL_BOX, 8)

	# Dojo signs (cols 4..7, row 4) - mounted on ground or walls
	for c in range(4, 8):
		_set_tile_props(atlas, Vector2i(c, 4), false, "sign", LOWER_BOX, 6)

	# Torii gate (cols 0..2, rows 5..6): pillars at (0,6) and (2,6) solid, center (1,6) walkable!
	_set_tile_props(atlas, Vector2i(0, 6), false, "gate_pillar", TRUNK_BOX, 8)
	_set_tile_props(atlas, Vector2i(2, 6), false, "gate_pillar", TRUNK_BOX, 8)
	_set_tile_props(atlas, Vector2i(1, 6), true, "gate_walk", [], 0)

	# Wooden palisade / fences (cols 8..15, rows 4..7)
	for r in range(4, 8):
		for c in range(8, 16):
			_set_tile_props(atlas, Vector2i(c, r), false, "fence", FENCE_H_BOX if r in [5, 7] else FENCE_V_BOX, 6)

	# Tent (cols 0..2, rows 8..9)
	for c in range(0, 3):
		_set_tile_props(atlas, Vector2i(c, 9), false, "building", FULL_BOX, 8)

	# Watchtower (cols 16..18, rows 6..10): rows 8..10 solid
	for c in range(16, 19):
		for r in range(8, 11):
			_set_tile_props(atlas, Vector2i(c, r), false, "building", FULL_BOX, 8)

	# Farmhouse / Barn (cols 25..28, rows 7..11): rows 9..11 solid
	for c in range(25, 29):
		for r in range(9, 12):
			_set_tile_props(atlas, Vector2i(c, r), false, "building", FULL_BOX, 8)

	# Iron fence & gate (cols 9..14, rows 10..12): gate arch at 11..12 row 12 is walkable
	for c in range(9, 15):
		for r in range(10, 13):
			var gate_walk := (r == 12 and (c == 11 or c == 12))
			_set_tile_props(atlas, Vector2i(c, r), gate_walk, "fence", [] if gate_walk else FULL_BOX, 6)

	# Market stalls, weapon racks, crates, barrels (cols 14..21, rows 11..17)
	for r in range(11, 18):
		for c in range(14, 22):
			_set_tile_props(atlas, Vector2i(c, r), false, "market", LOWER_BOX, 6)

	# Statues (cols 0..8, rows 15..17): bottom row solid
	for c in range(0, 9):
		_set_tile_props(atlas, Vector2i(c, 16), false, "statue", LOWER_BOX, 8)
		_set_tile_props(atlas, Vector2i(c, 17), false, "statue", LOWER_BOX, 8)

	# Banners (cols 22..28, rows 20..21): bottom pole solid
	for c in range(22, 29):
		_set_tile_props(atlas, Vector2i(c, 21), false, "banner", TRUNK_BOX, 8)

	# Stone Archway (cols 29..32, rows 20..22): side pillars (29,22) & (32,22) solid, center open!
	_set_tile_props(atlas, Vector2i(29, 21), false, "arch", FULL_BOX, 8)
	_set_tile_props(atlas, Vector2i(32, 21), false, "arch", FULL_BOX, 8)
	_set_tile_props(atlas, Vector2i(29, 22), false, "arch", FULL_BOX, 8)
	_set_tile_props(atlas, Vector2i(32, 22), false, "arch", FULL_BOX, 8)


func _configure_element_metadata(atlas: TileSetAtlasSource) -> void:
	var cols := int(atlas.texture.get_width()) / 16
	var rows := int(atlas.texture.get_height()) / 16
	for r in rows:
		for c in cols:
			var coords := Vector2i(c, r)
			if not atlas.has_tile(coords):
				continue
			# Hay/straw field (cols 12..15, rows 4..6) is walkable
			var is_hay := (c >= 12 and r >= 4 and r <= 6)
			_set_tile_props(
				atlas,
				coords,
				is_hay,
				"hay" if is_hay else "prop",
				[] if is_hay else LOWER_BOX,
				0 if is_hay else 6
			)


func _configure_detail_metadata(atlas: TileSetAtlasSource) -> void:
	var cols := int(atlas.texture.get_width()) / 16
	var rows := int(atlas.texture.get_height()) / 16
	for r in rows:
		for c in cols:
			var coords := Vector2i(c, r)
			if not atlas.has_tile(coords):
				continue
			if coords == Vector2i(0, 0):
				_set_tile_props(atlas, coords, false, "campfire", LOWER_BOX, 6)
			else:
				_set_tile_props(atlas, coords, true, "detail")


func _configure_field_metadata(atlas: TileSetAtlasSource) -> void:
	var cols := int(atlas.texture.get_width()) / 16
	var rows := int(atlas.texture.get_height()) / 16
	for r in rows:
		for c in cols:
			_set_tile_props(atlas, Vector2i(c, r), true, "field")


func _configure_relief_metadata(atlas: TileSetAtlasSource) -> void:
	var cols := int(atlas.texture.get_width()) / 16
	var rows := int(atlas.texture.get_height()) / 16
	for r in rows:
		for c in cols:
			var coords := Vector2i(c, r)
			if not atlas.has_tile(coords):
				continue
			# Plateau interior & stairs (col 7) are walkable; cliff edges/walls block movement
			var walkable := (
				coords == Vector2i(2, 6)
				or coords == Vector2i(2, 1)
				or c == 7
			)
			_set_tile_props(
				atlas,
				coords,
				walkable,
				"cliff_walk" if walkable else "cliff",
				[] if walkable else FULL_BOX
			)


func _build_town_scene(ts: TileSet) -> Node2D:
	var root := Node2D.new()
	root.name = "Town"
	root.set_script(load("res://scenes/town/town.gd"))

	var ground := _make_layer("Ground", ts, 0, false, false)
	var details := _make_layer("GroundDetails", ts, 1, false, false)
	var water := _make_layer("Water", ts, 2, true, false)
	var bridges := _make_layer("Bridges", ts, 3, false, false)
	var cliffs := _make_layer("CliffsAndWalls", ts, 4, true, false)

	var ysort := Node2D.new()
	ysort.name = "WorldYSort"
	ysort.y_sort_enabled = true
	ysort.z_index = 5

	var structs := _make_layer("StructuresBase", ts, 0, true, true)
	var overhead := _make_layer("Overhead", ts, 10, false, false)

	root.add_child(ground); ground.owner = root
	root.add_child(details); details.owner = root
	root.add_child(water); water.owner = root
	root.add_child(bridges); bridges.owner = root
	root.add_child(cliffs); cliffs.owner = root
	root.add_child(ysort); ysort.owner = root
	ysort.add_child(structs); structs.owner = root
	root.add_child(overhead); overhead.owner = root

	# ------------------------------------------------------------------
	# 1. BASE GRASS & DIRT / WATER GRIDS (with seamless 4/8-neighbor edges)
	# ------------------------------------------------------------------
	var dirt_grid := _make_bool_grid(MAP_W, MAP_H, false)
	var water_grid := _make_bool_grid(MAP_W, MAP_H, false)

	# Fill ground with grass variants
	var rng := RandomNumberGenerator.new()
	rng.seed = 42026
	var grass_variants := [
		Vector2i(0, 12), Vector2i(0, 12), Vector2i(0, 12), Vector2i(0, 12),
		Vector2i(1, 12), Vector2i(2, 12), Vector2i(3, 12), Vector2i(2, 11), Vector2i(3, 11)
	]
	for y in MAP_H:
		for x in MAP_W:
			var g: Vector2i = grass_variants[rng.randi_range(0, grass_variants.size() - 1)]
			ground.set_cell(Vector2i(x, y), SRC_FLOOR, g)

	# Paint Town Roads & Plazas on dirt_grid (always >= 2 tiles wide for smooth corners)
	# Central Town Square Plaza
	_fill_rect(dirt_grid, 27, 20, 44, 30, true)
	# Town Hall Forecourt & Wrap-Around North Path to Overlook Stairs
	_fill_rect(dirt_grid, 31, 16, 40, 20, true)
	_fill_rect(dirt_grid, 30, 10, 39, 12, true)
	_fill_rect(dirt_grid, 30, 10, 31, 16, true)
	_fill_rect(dirt_grid, 38, 10, 39, 16, true)
	# Main North-South Road (from northern plateau stairs down to south river bridge & exit)
	_fill_rect(dirt_grid, 34, 10, 36, 49, true)
	# Main West-East Avenue (West Farm -> Plaza -> East Dojo & Shrine)
	_fill_rect(dirt_grid, 10, 24, 57, 26, true)
	# West Residential North Spur (to Cottages & Barn)
	_fill_rect(dirt_grid, 14, 16, 16, 25, true)
	_fill_rect(dirt_grid, 10, 16, 23, 18, true)
	# West Farm South Path
	_fill_rect(dirt_grid, 19, 25, 21, 33, true)
	# NW Campfire Clearing
	_fill_rect(dirt_grid, 11, 8, 17, 13, true)
	_fill_rect(dirt_grid, 14, 13, 16, 16, true)
	# East Dojo Forecourt
	_fill_rect(dirt_grid, 50, 18, 56, 25, true)
	# East Blossom Shrine Path
	_fill_rect(dirt_grid, 55, 25, 57, 36, true)
	# South Riverside Promenade (west dock & watchtower)
	_fill_rect(dirt_grid, 24, 32, 36, 34, true)
	# South-of-river road & boat dock spur
	_fill_rect(dirt_grid, 26, 43, 36, 46, true)
	# Southeast Shrine Island path & sanctuary plaza
	_fill_rect(dirt_grid, 53, 42, 62, 48, true)

	# Paint River & Ponds on water_grid
	# Winding Southern River across the map (rows 36..41)
	_fill_rect(water_grid, 0, 37, 24, 41, true)
	_fill_rect(water_grid, 22, 36, 46, 40, true)
	_fill_rect(water_grid, 43, 37, 71, 41, true)
	# North-East Shrine Pond
	_fill_rect(water_grid, 60, 14, 65, 19, true)
	# West Irrigation Pond
	_fill_rect(water_grid, 7, 30, 11, 33, true)

	# Do not paint dirt under water cells
	for y in MAP_H:
		for x in MAP_W:
			if water_grid[y][x]:
				dirt_grid[y][x] = false

	# Resolve Dirt tiles onto Ground
	_paint_dirt_from_grid(ground, dirt_grid, rng)

	# Resolve Water tiles onto Water layer (with lilypads/fish accents)
	_paint_water_from_grid(water, water_grid, rng)

	# ------------------------------------------------------------------
	# 2. RAISED GARDEN / FARM FIELD PLOTS & STONE PLAZA ACCENTS
	# ------------------------------------------------------------------
	# Lush meadow flowerbeds flanking Town Hall
	_place_field_patch(ground, 27, 13, 29, 15, 6) # left of Town Hall
	_place_field_patch(ground, 40, 13, 42, 15, 6) # right of Town Hall
	# Wheat/Crop fields in West Farm
	_place_field_patch(ground, 7, 20, 11, 23, 0)
	_place_field_patch(ground, 7, 26, 11, 29, 0)
	# Stepping stones & cobblestones on plaza and paths
	for x in range(29, 43, 2):
		for y in range(21, 30, 2):
			if rng.randf() < 0.45 and not (x >= 34 and x <= 37 and y >= 23 and y <= 26):
				details.set_cell(Vector2i(x, y), SRC_DETAIL, Vector2i(9, 0))
	for x in range(34, 37):
		details.set_cell(Vector2i(x, 19), SRC_DETAIL, Vector2i(4, 0))

	# ------------------------------------------------------------------
	# 3. WOODEN BRIDGES & DOCKS OVER WATER
	# ------------------------------------------------------------------
	# Main South Bridge (x = 34..36, y = 35..41)
	_place_bridge_v(water, bridges, 34, 35, 41, 3)
	# East Shrine Bridge (x = 55..56, y = 36..42)
	_place_bridge_v(water, bridges, 55, 36, 42, 2)
	# West Fishing Pier (x = 24..26, y = 34..38) extending south into river
	_place_dock_south(water, bridges, 24, 34, 26, 38)
	# South Bank Boat Dock (x = 26..28, y = 40..43) extending north into river
	_place_dock_north(water, bridges, 26, 40, 28, 43)
	# Boat in river near South Dock
	water.set_cell(Vector2i(29, 40), SRC_WATER, Vector2i(26, 0), 1)
	water.set_cell(Vector2i(30, 40), SRC_WATER, Vector2i(27, 0), 1)

	# ------------------------------------------------------------------
	# 4. NORTHERN CLIFF OVERLOOK PLATEAU (with stairs!)
	# ------------------------------------------------------------------
	_place_cliff_plateau(ground, cliffs, 28, 5, 42, 9, 35)

	# ------------------------------------------------------------------
	# 5. BUILDINGS & TOWN LANDMARKS
	# ------------------------------------------------------------------
	# Town Hall (4x4) at (33, 12..15)
	_place_building(structs, overhead, 33, 12, 29, 0, 4, 4, 1)
	# Blue-Roof Shop (3x3) at (27, 17..19)
	_place_building(structs, overhead, 27, 17, 16, 0, 3, 3, 1)
	# Dark-Green Tavern / Inn (4x3) at (41, 17..19)
	_place_building(structs, overhead, 41, 17, 19, 0, 4, 3, 1)
	# Stone Bakery / Guild (3x3) at (22, 19..21)
	_place_building(structs, overhead, 22, 19, 23, 0, 3, 3, 1)

	# West Residential Cottages & Barn
	_place_building(structs, overhead, 12, 13, 0, 0, 4, 3, 1)   # Orange Cottage 1
	_place_building(structs, overhead, 18, 13, 8, 0, 4, 3, 1)   # Orange Cottage 2
	_place_building(structs, overhead, 13, 27, 26, 0, 3, 3, 1)  # Wood Cabin
	_place_building(structs, overhead, 6, 15, 25, 7, 4, 5, 2)   # Farmhouse / Barn

	# East Dojo & Watchtower
	_place_building(structs, overhead, 51, 14, 12, 0, 4, 3, 1)  # Red Dojo
	# Dojo & Sword signs next to Dojo
	structs.set_cell(Vector2i(50, 17), SRC_HOUSE, Vector2i(4, 4))
	structs.set_cell(Vector2i(51, 17), SRC_HOUSE, Vector2i(5, 4))
	structs.set_cell(Vector2i(55, 17), SRC_HOUSE, Vector2i(6, 4))
	structs.set_cell(Vector2i(56, 17), SRC_HOUSE, Vector2i(7, 4))

	# Torii Gate at entrance to East Dojo / Shrine avenue (x = 47..49, y = 22..23? or vertical approach)
	# Place Torii Gate framing the North-to-Dojo / East Shrine path at (54..56, 27..28)
	_place_building(structs, overhead, 54, 27, 0, 5, 3, 2, 1)

	# Watchtower overlooking river crossing (x = 39..41, y = 30..34)
	_place_building(structs, overhead, 39, 30, 16, 6, 3, 5, 2)

	# Stone Archway on South Road (x = 33..36, y = 44..46)
	_place_building(structs, overhead, 33, 44, 29, 20, 4, 3, 1)

	# ------------------------------------------------------------------
	# 6. MARKET STALLS, WELL, SIGNS, FENCES, PROPS
	# ------------------------------------------------------------------
	# Covered Well in center-left of Town Square
	structs.set_cell(Vector2i(31, 23), SRC_ELEMENT, Vector2i(7, 2))
	# Noticeboard & Bulletin Board
	structs.set_cell(Vector2i(38, 21), SRC_ELEMENT, Vector2i(11, 1))
	structs.set_cell(Vector2i(39, 21), SRC_ELEMENT, Vector2i(12, 1))
	structs.set_cell(Vector2i(40, 21), SRC_ELEMENT, Vector2i(13, 1))
	structs.set_cell(Vector2i(33, 28), SRC_ELEMENT, Vector2i(0, 2)) # Signpost at South Plaza entry

	# Market Stalls (west and east of plaza)
	_place_rect(structs, 28, 27, 16, 16, 3, 2) # Stall 1
	_place_rect(structs, 40, 27, 19, 16, 3, 2) # Stall 2
	structs.set_cell(Vector2i(27, 27), SRC_HOUSE, Vector2i(19, 14)) # Produce basket
	structs.set_cell(Vector2i(27, 28), SRC_HOUSE, Vector2i(16, 15)) # Barrel
	structs.set_cell(Vector2i(43, 27), SRC_HOUSE, Vector2i(21, 13)) # Potions
	structs.set_cell(Vector2i(43, 28), SRC_HOUSE, Vector2i(21, 15)) # Potion jar

	# Loaded Merchant Cart & Crates by Shop
	_place_rect(structs, 24, 23, 2, 3, 2, 2, SRC_ELEMENT)
	structs.set_cell(Vector2i(26, 22), SRC_ELEMENT, Vector2i(0, 0)) # Crate
	structs.set_cell(Vector2i(25, 22), SRC_ELEMENT, Vector2i(4, 0)) # Barrel

	# Weapon Racks by Dojo
	_place_rect(structs, 47, 17, 14, 11, 2, 3)

	# Town Hall Banners
	structs.set_cell(Vector2i(32, 15), SRC_HOUSE, Vector2i(22, 20))
	structs.set_cell(Vector2i(32, 16), SRC_HOUSE, Vector2i(22, 21))
	structs.set_cell(Vector2i(37, 15), SRC_HOUSE, Vector2i(24, 20))
	structs.set_cell(Vector2i(37, 16), SRC_HOUSE, Vector2i(24, 21))

	# Street Lanterns along main plaza & bridge (single-tile shrine lamps)
	for pos: Vector2i in [
		Vector2i(33, 20), Vector2i(37, 20),
		Vector2i(33, 29), Vector2i(37, 29),
		Vector2i(33, 35), Vector2i(37, 35),
		Vector2i(49, 23), Vector2i(58, 23),
	]:
		structs.set_cell(pos, SRC_ELEMENT, Vector2i(6, 3))

	# SE Shrine Island Sanctuary (clear of East Bridge landing at x=55..56, y=42)
	_place_rect(cliffs, 58, 44, 9, 10, 6, 3)
	_place_building(structs, overhead, 60, 41, 1, 15, 2, 3, 1) # Cyclops Shrine Guardian
	structs.set_cell(Vector2i(61, 45), SRC_NATURE, Vector2i(1, 14)) # Blue Crystal
	structs.set_cell(Vector2i(59, 45), SRC_ELEMENT, Vector2i(6, 0)) # Treasure Chest!

	# West Farm Props: Scarecrow, Hay Stack, Clothesline
	structs.set_cell(Vector2i(9, 21), SRC_ELEMENT, Vector2i(15, 0))
	structs.set_cell(Vector2i(10, 19), SRC_ELEMENT, Vector2i(12, 5))
	_place_rect(structs, 16, 28, 14, 2, 2, 2, SRC_ELEMENT) # Clothesline

	# NW Campfire Clearing: Tent, Campfire, Logs, Chest
	_place_building(structs, overhead, 11, 6, 0, 8, 3, 2, 1)
	structs.set_cell(Vector2i(14, 10), SRC_DETAIL, Vector2i(0, 0)) # Campfire
	structs.set_cell(Vector2i(13, 11), SRC_NATURE, Vector2i(5, 8)) # Log seat
	structs.set_cell(Vector2i(15, 11), SRC_NATURE, Vector2i(5, 8)) # Log seat
	structs.set_cell(Vector2i(16, 9), SRC_ELEMENT, Vector2i(6, 0)) # Camp Chest
	# Northern Plateau Overlook Chest & Lanterns
	structs.set_cell(Vector2i(35, 6), SRC_ELEMENT, Vector2i(3, 1)) # Big Treasure Chest!
	structs.set_cell(Vector2i(32, 6), SRC_NATURE, Vector2i(2, 14)) # Purple Crystal
	structs.set_cell(Vector2i(34, 9), SRC_ELEMENT, Vector2i(6, 3))
	structs.set_cell(Vector2i(36, 9), SRC_ELEMENT, Vector2i(6, 3))

	# ------------------------------------------------------------------
	# 7. TREES, PERIMETER FOREST BORDER, BOULDERS & NATURE FLORA
	# ------------------------------------------------------------------
	# Perimeter Forest Border (keeps player inside map naturally!)
	for x in range(0, MAP_W, 4):
		_place_tree_cluster(structs, overhead, x, 0, 0, 2)   # North Pine border
		if x < 32 or x >= 40:
			_place_tree_cluster(structs, overhead, x, 48, 4, 2)  # South Oak border
	# Frame South Road exit cleanly with small trees and hedge boundary at bottom
	_place_small_tree(structs, overhead, 30, 48, 0)
	_place_small_tree(structs, overhead, 38, 48, 0)
	for x in range(32, 38):
		structs.set_cell(Vector2i(x, 51), SRC_NATURE, Vector2i(0, 10))

	for y in range(3, 48, 3):
		_place_tree_cluster(structs, overhead, 0, y, 0, 2)   # West border
		_place_tree_cluster(structs, overhead, 68, y, 16, 2) # East border

	# Hero Trees in Town & Shrines
	_place_hero_tree(structs, overhead, 23, 27, 3) # Green Hero Tree (SW Plaza)
	_place_hero_tree(structs, overhead, 46, 27, 9) # Autumn Hero Tree (East Crossroads)
	_place_hero_tree(structs, overhead, 59, 20, 0) # Blossom Hero Tree (Dojo Pond)
	_place_hero_tree(structs, overhead, 61, 27, 0) # Blossom Hero Tree (East Grove)
	_place_hero_tree(structs, overhead, 5, 33, 3)  # Green Hero Tree (West Pond)
	_place_hero_tree(structs, overhead, 21, 7, 3)  # Green Hero Tree (North Woods)
	_place_hero_tree(structs, overhead, 45, 7, 9)  # Autumn Hero Tree (NE Woods)

	# Small Oak & Pine accent trees
	for pos: Vector2i in [
		Vector2i(10, 12), Vector2i(24, 12), Vector2i(46, 12), Vector2i(63, 12),
		Vector2i(8, 34), Vector2i(45, 33), Vector2i(63, 33), Vector2i(14, 44),
		Vector2i(46, 44), Vector2i(63, 44),
	]:
		_place_small_tree(structs, overhead, pos.x, pos.y, 16 if pos.x > 40 else 0)

	# Bamboo Grove behind Dojo
	for bx in [56, 57, 58, 59, 60]:
		for by in [12, 13]:
			overhead.set_cell(Vector2i(bx, by - 1), SRC_NATURE, Vector2i(11, 8))
			structs.set_cell(Vector2i(bx, by), SRC_NATURE, Vector2i(11, 10))

	# Boulders & Rocks around cliffs and woods
	_place_rect(structs, 24, 6, 15, 10, 2, 2, SRC_NATURE)
	_place_rect(structs, 44, 6, 15, 14, 2, 2, SRC_NATURE)
	_place_rect(structs, 17, 43, 17, 14, 4, 3, SRC_NATURE)
	structs.set_cell(Vector2i(22, 44), SRC_NATURE, Vector2i(17, 17))
	structs.set_cell(Vector2i(43, 43), SRC_NATURE, Vector2i(18, 13))

	# Flowers, Bushes, Grass Tufts across open meadows
	var flora := [
		Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2), Vector2i(3, 2),
		Vector2i(5, 2), Vector2i(6, 2), Vector2i(7, 2)
	]
	var nature_flowers := [
		Vector2i(0, 11), Vector2i(1, 11), Vector2i(2, 11), Vector2i(3, 11), Vector2i(6, 11)
	]
	for y in range(4, 48):
		for x in range(4, 67):
			if dirt_grid[y][x] or water_grid[y][x]:
				continue
			if structs.get_cell_source_id(Vector2i(x, y)) != -1:
				continue
			if cliffs.get_cell_source_id(Vector2i(x, y)) != -1:
				continue
			if details.get_cell_source_id(Vector2i(x, y)) != -1:
				continue
			if ground.get_cell_source_id(Vector2i(x, y)) == SRC_FIELD:
				continue
			var r := rng.randf()
			if r < 0.08:
				details.set_cell(Vector2i(x, y), SRC_DETAIL, flora[rng.randi_range(0, flora.size() - 1)])
			elif r < 0.11:
				details.set_cell(Vector2i(x, y), SRC_NATURE, nature_flowers[rng.randi_range(0, nature_flowers.size() - 1)])

	# ------------------------------------------------------------------
	# 8. ANIMATED ENVIRONMENT PROPS & PLAYER SPAWN
	# ------------------------------------------------------------------
	_add_animated_flag(ysort, root, "TownFlagWest", "res://Sprites/Backgrounds/Animated/Flag/FlagRed16x16.png", Vector2(31.5 * 16, 15.5 * 16))
	_add_animated_flag(ysort, root, "TownFlagEast", "res://Sprites/Backgrounds/Animated/Flag/FlagRed16x16.png", Vector2(38.5 * 16, 15.5 * 16))
	_add_animated_flag(ysort, root, "BridgeFlagWest", "res://Sprites/Backgrounds/Animated/Flag/FlagBlue16x16.png", Vector2(33.5 * 16, 35.5 * 16))
	_add_animated_flag(ysort, root, "BridgeFlagEast", "res://Sprites/Backgrounds/Animated/Flag/FlagBlue16x16.png", Vector2(37.5 * 16, 35.5 * 16))

	_add_animated_strip(details, root, "RiverRipple1", "res://Sprites/Backgrounds/Animated/Water Ripples/SpriteSheet16x16.png", 4, 6.0, Vector2(16 * 16 + 8, 39 * 16 + 8))
	_add_animated_strip(details, root, "RiverRipple2", "res://Sprites/Backgrounds/Animated/Water Ripples/SpriteSheet16x16.png", 4, 6.0, Vector2(41 * 16 + 8, 38 * 16 + 8))
	_add_animated_strip(details, root, "PondRipple1", "res://Sprites/Backgrounds/Animated/Water Ripples/SpriteSheet16x16.png", 4, 5.0, Vector2(62 * 16 + 8, 16 * 16 + 8))

	# Instance Player at Southern Town Square Entrance (clear walkable plaza)
	var player_scene := load(PLAYER_SCENE_PATH) as PackedScene
	if player_scene:
		var player := player_scene.instantiate()
		player.name = "Player"
		player.position = Vector2(35 * 16 + 8, 29 * 16 + 8)
		ysort.add_child(player)
		player.owner = root

	return root


func _make_layer(node_name: String, ts: TileSet, z: int, collision: bool, ysort: bool) -> TileMapLayer:
	var layer := TileMapLayer.new()
	layer.name = node_name
	layer.tile_set = ts
	layer.z_index = z
	layer.collision_enabled = collision
	layer.y_sort_enabled = ysort
	return layer


func _make_bool_grid(w: int, h: int, val: bool) -> Array:
	var grid := []
	for y in h:
		var row := []
		row.resize(w)
		row.fill(val)
		grid.append(row)
	return grid


func _fill_rect(grid: Array, x0: int, y0: int, x1: int, y1: int, val: bool) -> void:
	for y in range(max(0, y0), min(MAP_H, y1 + 1)):
		for x in range(max(0, x0), min(MAP_W, x1 + 1)):
			grid[y][x] = val


func _grid_at(grid: Array, x: int, y: int) -> bool:
	if x < 0 or x >= MAP_W or y < 0 or y >= MAP_H:
		return false
	return grid[y][x]


func _paint_dirt_from_grid(layer: TileMapLayer, grid: Array, rng: RandomNumberGenerator) -> void:
	for y in MAP_H:
		for x in MAP_W:
			if not grid[y][x]:
				continue
			var n := _grid_at(grid, x, y - 1)
			var s := _grid_at(grid, x, y + 1)
			var w := _grid_at(grid, x - 1, y)
			var e := _grid_at(grid, x + 1, y)
			var nw := _grid_at(grid, x - 1, y - 1)
			var ne := _grid_at(grid, x + 1, y - 1)
			var sw := _grid_at(grid, x - 1, y + 1)
			var se := _grid_at(grid, x + 1, y + 1)
			var atlas := _pick_47_tile(n, s, w, e, nw, ne, sw, se, 7)
			if atlas == Vector2i(1, 8) and rng.randf() < 0.06:
				atlas = Vector2i(0, 11) if rng.randf() < 0.5 else Vector2i(1, 11)
			layer.set_cell(Vector2i(x, y), SRC_FLOOR, atlas)


func _paint_water_from_grid(layer: TileMapLayer, grid: Array, rng: RandomNumberGenerator) -> void:
	for y in MAP_H:
		for x in MAP_W:
			if not grid[y][x]:
				continue
			# Treat out-of-bounds horizontally as water so the river extends cleanly off-map!
			var n := _grid_at(grid, x, y - 1)
			var s := _grid_at(grid, x, y + 1)
			var w := true if x == 0 else _grid_at(grid, x - 1, y)
			var e := true if x == MAP_W - 1 else _grid_at(grid, x + 1, y)
			var nw := (true if x == 0 else _grid_at(grid, x - 1, y - 1))
			var ne := (true if x == MAP_W - 1 else _grid_at(grid, x + 1, y - 1))
			var sw := (true if x == 0 else _grid_at(grid, x - 1, y + 1))
			var se := (true if x == MAP_W - 1 else _grid_at(grid, x + 1, y + 1))
			var atlas := _pick_47_tile(n, s, w, e, nw, ne, sw, se, 6)
			if atlas == Vector2i(1, 7):
				var r := rng.randf()
				if r < 0.04:
					atlas = Vector2i(11, 3) # Lilypad
				elif r < 0.07:
					atlas = Vector2i(11, 4) # Fish
				elif r < 0.14:
					atlas = Vector2i(11, 1) if rng.randf() < 0.5 else Vector2i(11, 2)
			layer.set_cell(Vector2i(x, y), SRC_WATER, atlas)


func _pick_47_tile(
	n: bool, s: bool, w: bool, e: bool,
	nw: bool, ne: bool, sw: bool, se: bool,
	base_row: int
) -> Vector2i:
	# Maps cardinal + diagonal neighbors to the Ninja Adventure tileset block
	# (cols 0..10, rows base_row..base_row+4).
	# base_row = 7 for TilesetFloor light grass+dirt; base_row = 6 for TilesetWater.
	if n and s and w and e:
		if not nw and not se and ne and sw:
			return Vector2i(9, base_row + 1)
		if not ne and not sw and nw and se:
			return Vector2i(9, base_row)
		if not nw:
			return Vector2i(6, base_row + 2)
		if not ne:
			return Vector2i(5, base_row + 2)
		if not sw:
			return Vector2i(6, base_row + 1)
		if not se:
			return Vector2i(5, base_row + 1)
		return Vector2i(1, base_row + 1)
	if not n and s and w and e:
		return Vector2i(1, base_row)
	if n and not s and w and e:
		return Vector2i(1, base_row + 2)
	if n and s and not w and e:
		return Vector2i(0, base_row + 1)
	if n and s and w and not e:
		return Vector2i(2, base_row + 1)
	if not n and s and not w and e:
		return Vector2i(0, base_row)
	if not n and s and w and not e:
		return Vector2i(2, base_row)
	if n and not s and not w and e:
		return Vector2i(0, base_row + 2)
	if n and not s and w and not e:
		return Vector2i(2, base_row + 2)
	if n and s and not w and not e:
		return Vector2i(3, base_row + 1)
	if not n and s and not w and not e:
		return Vector2i(3, base_row)
	if n and not s and not w and not e:
		return Vector2i(3, base_row + 2)
	if not n and not s and w and e:
		return Vector2i(1, base_row + 3)
	if not n and not s and not w and e:
		return Vector2i(0, base_row + 3)
	if not n and not s and w and not e:
		return Vector2i(2, base_row + 3)
	return Vector2i(3, base_row + 3)


func _place_field_patch(layer: TileMapLayer, x0: int, y0: int, x1: int, y1: int, row_off: int) -> void:
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var ac := 1
			var ar := row_off + 1
			if x == x0:
				ac = 0
			elif x == x1:
				ac = 2
			if y == y0:
				ar = row_off
			elif y == y1:
				ar = row_off + 2
			layer.set_cell(Vector2i(x, y), SRC_FIELD, Vector2i(ac, ar))


func _place_bridge_v(
	water_layer: TileMapLayer,
	bridge_layer: TileMapLayer,
	x0: int,
	y0: int,
	y1: int,
	width: int
) -> void:
	for y in range(y0, y1 + 1):
		for dx in width:
			var cell := Vector2i(x0 + dx, y)
			# Replace water collision under bridge with non-colliding alt=1 water
			if water_layer.get_cell_source_id(cell) == SRC_WATER:
				var ac := water_layer.get_cell_atlas_coords(cell)
				water_layer.set_cell(cell, SRC_WATER, ac, 1)
			var bcol := 1
			if width == 2:
				bcol = 0 if dx == 0 else 2
			elif dx == 0:
				bcol = 0
			elif dx == width - 1:
				bcol = 2
			bridge_layer.set_cell(cell, SRC_WATER, Vector2i(bcol, 12))


func _place_dock_south(
	water_layer: TileMapLayer,
	bridge_layer: TileMapLayer,
	x0: int,
	y0: int,
	x1: int,
	y1: int
) -> void:
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var cell := Vector2i(x, y)
			if water_layer.get_cell_source_id(cell) == SRC_WATER:
				var ac := water_layer.get_cell_atlas_coords(cell)
				water_layer.set_cell(cell, SRC_WATER, ac, 1)
			var bcol := 1
			if x == x0:
				bcol = 0
			elif x == x1:
				bcol = 2
			var brow := 12
			if y == y1 - 1:
				brow = 14
			elif y == y1:
				brow = 15
			bridge_layer.set_cell(cell, SRC_WATER, Vector2i(bcol, brow))


func _place_dock_north(
	water_layer: TileMapLayer,
	bridge_layer: TileMapLayer,
	x0: int,
	y0: int,
	x1: int,
	y1: int
) -> void:
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var cell := Vector2i(x, y)
			if water_layer.get_cell_source_id(cell) == SRC_WATER:
				var ac := water_layer.get_cell_atlas_coords(cell)
				water_layer.set_cell(cell, SRC_WATER, ac, 1)
			var bcol := 1
			if x == x0:
				bcol = 0
			elif x == x1:
				bcol = 2
			bridge_layer.set_cell(cell, SRC_WATER, Vector2i(bcol, 12 if y == y0 else 13))


func _place_cliff_plateau(
	ground: TileMapLayer,
	cliffs: TileMapLayer,
	x0: int,
	y0: int,
	x1: int,
	y1: int,
	stair_x: int
) -> void:
	# Uses TilesetRelief earth plateau (cols 1..3, rows 5..7) and stairs (col 7, rows 5..7)
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var cell := Vector2i(x, y)
			var is_stair_col := (x == stair_x and y >= y1 - 2)
			if is_stair_col:
				var srow := 5 + (y - (y1 - 2))
				ground.set_cell(cell, SRC_RELIEF, Vector2i(7, srow))
				continue
			var ac := 2
			var ar := 6
			if x == x0:
				ac = 1
			elif x == x1:
				ac = 3
			if y == y0:
				ar = 5
			elif y >= y1 - 1:
				ar = 7 if y == y1 else 6
			if y == y0 or y == y1 or x == x0 or x == x1:
				cliffs.set_cell(cell, SRC_RELIEF, Vector2i(ac, ar))
			else:
				ground.set_cell(cell, SRC_RELIEF, Vector2i(2, 6))


func _place_building(
	structs: TileMapLayer,
	overhead: TileMapLayer,
	mx: int,
	my: int,
	ax: int,
	ay: int,
	w: int,
	h: int,
	overhead_rows: int
) -> void:
	for dy in h:
		for dx in w:
			var target := overhead if dy < overhead_rows else structs
			target.set_cell(Vector2i(mx + dx, my + dy), SRC_HOUSE, Vector2i(ax + dx, ay + dy))


func _place_rect(
	layer: TileMapLayer,
	mx: int,
	my: int,
	ax: int,
	ay: int,
	w: int,
	h: int,
	src_id: int = SRC_HOUSE
) -> void:
	for dy in h:
		for dx in w:
			layer.set_cell(Vector2i(mx + dx, my + dy), src_id, Vector2i(ax + dx, ay + dy))


func _place_tree_cluster(
	structs: TileMapLayer,
	overhead: TileMapLayer,
	mx: int,
	my: int,
	ax: int,
	ay: int
) -> void:
	for dy in 3:
		for dx in 4:
			var target := overhead if dy < 2 else structs
			target.set_cell(Vector2i(mx + dx, my + dy), SRC_NATURE, Vector2i(ax + dx, ay + dy))


func _place_hero_tree(
	structs: TileMapLayer,
	overhead: TileMapLayer,
	mx: int,
	my: int,
	ax: int
) -> void:
	for dy in 3:
		for dx in 3:
			var target := overhead if dy < 2 else structs
			target.set_cell(Vector2i(mx + dx, my + dy), SRC_NATURE, Vector2i(ax + dx, 18 + dy))


func _place_small_tree(
	structs: TileMapLayer,
	overhead: TileMapLayer,
	mx: int,
	my: int,
	ax: int
) -> void:
	for dy in 2:
		for dx in 2:
			var target := overhead if dy == 0 else structs
			target.set_cell(Vector2i(mx + dx, my + dy), SRC_NATURE, Vector2i(ax + dx, dy))


func _add_animated_flag(
	parent: Node2D,
	owner_node: Node,
	node_name: String,
	tex_path: String,
	pos: Vector2
) -> void:
	_add_animated_strip(parent, owner_node, node_name, tex_path, 4, 6.0, pos)


func _add_animated_strip(
	parent: Node2D,
	owner_node: Node,
	node_name: String,
	tex_path: String,
	frame_count: int,
	fps: float,
	pos: Vector2
) -> void:
	var tex := load(tex_path) as Texture2D
	if tex == null:
		return
	var sf := SpriteFrames.new()
	sf.set_animation_speed(&"default", fps)
	sf.set_animation_loop(&"default", true)
	for i in frame_count:
		var at := AtlasTexture.new()
		at.atlas = tex
		at.region = Rect2(i * 16, 0, 16, 16)
		sf.add_frame(&"default", at)
	var anim := AnimatedSprite2D.new()
	anim.name = node_name
	anim.sprite_frames = sf
	anim.animation = &"default"
	anim.autoplay = "default"
	anim.position = pos
	parent.add_child(anim)
	anim.owner = owner_node
