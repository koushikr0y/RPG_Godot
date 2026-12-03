@tool
extends SceneTree
## Generates the shared multi-biome RPG TileSet (res://tiles/world_tileset.tres)
## and populates res://scenes/town/town.tscn (128x84 tiles):
## - Starter Town: Oakvale & River Crossing (Light Green Grass)
## - Enemy Zone: Darkwood Abandoned Ruins (Dark Green) & Sunscorched Desert Badlands (Sand)
## - Special Enemy Zone: Shadowfen Swamp & Demon Citadel Boss Arena (Cursed Ash & Stone)
## Run: godot --headless --path . --script res://tools/build_world.gd

const TILESET_PATH := "res://tiles/world_tileset.tres"
const TOWN_SCENE_PATH := "res://scenes/town/town.tscn"
const PLAYER_SCENE_PATH := "res://scenes/player/player.tscn"
const HUD_SCENE_PATH := "res://scenes/ui/hud.tscn"

const MAP_W := 128
const MAP_H := 84

const SRC_FLOOR := 0
const SRC_WATER := 1
const SRC_NATURE := 2
const SRC_HOUSE := 3
const SRC_ELEMENT := 4
const SRC_DETAIL := 5
const SRC_FIELD := 6
const SRC_RELIEF := 7
const SRC_DESERT := 8
const SRC_ABANDONED := 9
const SRC_DUNGEON := 10
const SRC_TOWERS := 11
const SRC_RELIEF_DETAIL := 12

# Biome identifiers for ground & path/water merging
const BIO_LIGHT := 0  # Light green grass (Oakvale)
const BIO_DARK := 1   # Dark lush forest grass (Darkwood Ruins)
const BIO_SAND := 2   # Warm desert sand (Sunscorched Badlands)
const BIO_ASH := 3    # Cursed ash earth (Shadowfen & Citadel)

# Alternative tile transform IDs created on TilesetFloor transition triplets
const ALT_NONE := 0
const ALT_FLIP_H := 1
const ALT_FLIP_V := 2
const ALT_FLIP_HV := 3
const ALT_TRANSPOSE := 4
const ALT_TRANSPOSE_FLIP_V := 5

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

	var saved_ts := load(TILESET_PATH) as TileSet
	var town_root := _build_town_scene(saved_ts)
	var packed := PackedScene.new()
	var pack_err := packed.pack(town_root)
	if pack_err != OK:
		push_error("Failed to pack town scene: %s" % error_string(pack_err))
		town_root.free()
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
	ts.set_physics_layer_collision_layer(0, 1) # Layer 1: "World"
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
		SRC_DESERT: "res://Sprites/Backgrounds/Tilesets/TilesetDesert.png",
		SRC_ABANDONED: "res://Sprites/Backgrounds/Tilesets/TilesetVillageAbandoned.png",
		SRC_DUNGEON: "res://Sprites/Backgrounds/Tilesets/TilesetDungeon.png",
		SRC_TOWERS: "res://Sprites/Backgrounds/Tilesets/TilesetTowers.png",
		SRC_RELIEF_DETAIL: "res://Sprites/Backgrounds/Tilesets/TilesetReliefDetail.png",
	}

	var sources := {}
	for src_id: int in textures:
		var atlas := TileSetAtlasSource.new()
		atlas.texture = load(textures[src_id])
		atlas.texture_region_size = Vector2i(16, 16)
		ts.add_source(atlas, src_id)
		sources[src_id] = atlas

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
	_configure_desert_metadata(sources[SRC_DESERT])
	_configure_abandoned_metadata(sources[SRC_ABANDONED])
	_configure_dungeon_metadata(sources[SRC_DUNGEON])
	_configure_towers_metadata(sources[SRC_TOWERS])
	_configure_relief_detail_metadata(sources[SRC_RELIEF_DETAIL])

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


func _add_transform_alts(atlas: TileSetAtlasSource, coords: Vector2i, ttype: String) -> void:
	if not atlas.has_tile(coords):
		return
	var configs := {
		ALT_FLIP_H: [true, false, false],
		ALT_FLIP_V: [false, true, false],
		ALT_FLIP_HV: [true, true, false],
		ALT_TRANSPOSE: [false, false, true],
		ALT_TRANSPOSE_FLIP_V: [false, true, true],
	}
	for alt_id: int in configs:
		atlas.create_alternative_tile(coords, alt_id)
		var d := atlas.get_tile_data(coords, alt_id)
		var cfg: Array = configs[alt_id]
		d.flip_h = cfg[0]
		d.flip_v = cfg[1]
		d.transpose = cfg[2]
		d.set_custom_data("walkable", true)
		d.set_custom_data("terrain_type", ttype)


func _configure_floor_metadata(atlas: TileSetAtlasSource) -> void:
	var cols := int(atlas.texture.get_width()) / 16
	var rows := int(atlas.texture.get_height()) / 16
	for r in rows:
		for c in cols:
			var coords := Vector2i(c, r)
			if not atlas.has_tile(coords):
				continue
			var ttype := "grass"
			if c <= 10 and r <= 4:
				ttype = "sand"
			elif c <= 10 and r >= 7 and r <= 11:
				ttype = "dirt"
			elif c >= 11 and r >= 7 and r <= 11:
				ttype = "dark_dirt"
			elif c >= 11 and r >= 14 and r <= 18:
				ttype = "cursed_mud"
			elif c >= 11 and r == 19:
				ttype = "ash"
			elif r >= 21:
				ttype = "stone_arena"
			_set_tile_props(atlas, coords, true, ttype)

	# Add flip/transpose alternatives to all TilesetFloor biome transition triplets
	var transition_tiles := [
		Vector2i(0, 6), Vector2i(1, 6), Vector2i(2, 6),
		Vector2i(3, 6), Vector2i(4, 6), Vector2i(5, 6),
		Vector2i(0, 13), Vector2i(1, 13), Vector2i(2, 13),
		Vector2i(3, 13), Vector2i(4, 13), Vector2i(5, 13),
		Vector2i(11, 13), Vector2i(12, 13), Vector2i(13, 13),
		Vector2i(14, 13), Vector2i(15, 13), Vector2i(16, 13),
		Vector2i(11, 20), Vector2i(12, 20), Vector2i(13, 20),
		Vector2i(14, 20), Vector2i(15, 20), Vector2i(16, 20),
	]
	for coords: Vector2i in transition_tiles:
		_add_transform_alts(atlas, coords, "biome_blend")


func _configure_water_metadata(atlas: TileSetAtlasSource) -> void:
	var cols := int(atlas.texture.get_width()) / 16
	var rows := int(atlas.texture.get_height()) / 16
	for r in rows:
		for c in cols:
			var coords := Vector2i(c, r)
			if not atlas.has_tile(coords):
				continue
			if r >= 12:
				_set_tile_props(atlas, coords, true, "bridge")
			elif coords in [Vector2i(0, 5), Vector2i(0, 11), Vector2i(13, 5), Vector2i(13, 11)]:
				_set_tile_props(atlas, coords, true, "ground")
			else:
				_set_tile_props(atlas, coords, false, "water", FULL_BOX)
				atlas.create_alternative_tile(coords, 1)
				var alt := atlas.get_tile_data(coords, 1)
				alt.set_custom_data("walkable", true)
				alt.set_custom_data("terrain_type", "water_under_bridge")


func _configure_nature_metadata(atlas: TileSetAtlasSource) -> void:
	var cols := int(atlas.texture.get_width()) / 16
	var rows := int(atlas.texture.get_height()) / 16
	for r in rows:
		for c in cols:
			_set_tile_props(atlas, Vector2i(c, r), true, "nature", [], 6)

	for c in range(0, 20):
		_set_tile_props(atlas, Vector2i(c, 1), false, "tree", TRUNK_BOX, 8)
		_set_tile_props(atlas, Vector2i(c, 0), true, "tree_canopy", [], 0)

	# Clusters (rows 2..4 AND dead/snow/rock clusters rows 5..7)
	for base_r in [2, 5]:
		for c in range(0, 24):
			_set_tile_props(atlas, Vector2i(c, base_r + 2), false, "tree", FULL_BOX, 8)
			_set_tile_props(atlas, Vector2i(c, base_r), true, "tree_canopy", [], 0)
			_set_tile_props(atlas, Vector2i(c, base_r + 1), true, "tree_canopy", [], 0)

	for base_c in [0, 3, 6, 9]:
		for dc in range(3):
			for dr in range(2):
				_set_tile_props(atlas, Vector2i(base_c + dc, 18 + dr), true, "tree_canopy", [], 0)
			var is_trunk := (dc == 1)
			_set_tile_props(atlas, Vector2i(base_c + dc, 20), not is_trunk, "tree", TRUNK_BOX if is_trunk else [], 8)

	for c in range(0, 8):
		_set_tile_props(atlas, Vector2i(c, 9), false, "tree", TRUNK_BOX, 8)
	_set_tile_props(atlas, Vector2i(4, 8), false, "stump", LOWER_BOX, 6)
	_set_tile_props(atlas, Vector2i(5, 8), false, "log", LOWER_BOX, 6)
	_set_tile_props(atlas, Vector2i(11, 10), false, "bamboo", TRUNK_BOX, 8)

	for c in range(0, 10):
		_set_tile_props(atlas, Vector2i(c, 10), false, "bush", LOWER_BOX, 6)
	for c in range(0, 4):
		_set_tile_props(atlas, Vector2i(c, 14), false, "crystal", LOWER_BOX, 6)
	for r in range(10, 18):
		for c in range(15, 24):
			_set_tile_props(atlas, Vector2i(c, r), false, "rock", FULL_BOX if r != 10 and r != 14 else LOWER_BOX, 6)


func _configure_house_metadata(atlas: TileSetAtlasSource) -> void:
	var cols := int(atlas.texture.get_width()) / 16
	var rows := int(atlas.texture.get_height()) / 16
	for r in rows:
		for c in cols:
			_set_tile_props(atlas, Vector2i(c, r), true, "structure", [], 8)

	for c in range(0, 29):
		_set_tile_props(atlas, Vector2i(c, 1), false, "building", FULL_BOX, 8)
		_set_tile_props(atlas, Vector2i(c, 2), false, "building", FULL_BOX, 8)
	for c in range(29, 33):
		for r in range(1, 4):
			_set_tile_props(atlas, Vector2i(c, r), false, "building", FULL_BOX, 8)
	for c in range(4, 8):
		_set_tile_props(atlas, Vector2i(c, 4), false, "sign", LOWER_BOX, 6)

	_set_tile_props(atlas, Vector2i(0, 6), false, "gate_pillar", TRUNK_BOX, 8)
	_set_tile_props(atlas, Vector2i(2, 6), false, "gate_pillar", TRUNK_BOX, 8)
	_set_tile_props(atlas, Vector2i(1, 6), true, "gate_walk", [], 0)

	for r in range(4, 8):
		for c in range(8, 16):
			_set_tile_props(atlas, Vector2i(c, r), false, "fence", FENCE_H_BOX if r in [5, 7] else FENCE_V_BOX, 6)
	for c in range(0, 3):
		_set_tile_props(atlas, Vector2i(c, 9), false, "building", FULL_BOX, 8)
	for c in range(16, 19):
		for r in range(8, 11):
			_set_tile_props(atlas, Vector2i(c, r), false, "building", FULL_BOX, 8)
	for c in range(25, 29):
		for r in range(9, 12):
			_set_tile_props(atlas, Vector2i(c, r), false, "building", FULL_BOX, 8)
	for c in range(9, 15):
		for r in range(10, 13):
			var gate_walk := (r == 12 and (c == 11 or c == 12))
			_set_tile_props(atlas, Vector2i(c, r), gate_walk, "fence", [] if gate_walk else FULL_BOX, 6)
	for r in range(11, 18):
		for c in range(14, 22):
			_set_tile_props(atlas, Vector2i(c, r), false, "market", LOWER_BOX, 6)
	# Beige and grey statues
	for base_r in [15, 19]:
		for c in range(0, 9):
			_set_tile_props(atlas, Vector2i(c, base_r + 1), false, "statue", LOWER_BOX, 8)
			_set_tile_props(atlas, Vector2i(c, base_r + 2), false, "statue", LOWER_BOX, 8)
	for c in range(22, 29):
		_set_tile_props(atlas, Vector2i(c, 21), false, "banner", TRUNK_BOX, 8)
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
			var is_hay := (c >= 12 and r >= 4 and r <= 6)
			_set_tile_props(atlas, coords, is_hay, "hay" if is_hay else "prop", [] if is_hay else LOWER_BOX, 0 if is_hay else 6)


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
			var walkable := (coords == Vector2i(2, 6) or coords == Vector2i(2, 1) or c == 7)
			_set_tile_props(atlas, coords, walkable, "cliff_walk" if walkable else "cliff", [] if walkable else FULL_BOX)


func _configure_desert_metadata(atlas: TileSetAtlasSource) -> void:
	var cols := int(atlas.texture.get_width()) / 16
	var rows := int(atlas.texture.get_height()) / 16
	for r in rows:
		for c in cols:
			_set_tile_props(atlas, Vector2i(c, r), true, "desert", [], 8)
	# Domed house (0..2, 0..2), minaret (3..5, 0..4), barracks (6..9, 0..2), L-fort (10..15, 0..3), courtyard (16..19, 0..3)
	for c in range(0, 3):
		for r in range(1, 3): _set_tile_props(atlas, Vector2i(c, r), false, "desert_building", FULL_BOX, 8)
	for c in range(3, 6):
		for r in range(2, 5): _set_tile_props(atlas, Vector2i(c, r), false, "desert_building", FULL_BOX, 8)
	for c in range(6, 10):
		for r in range(1, 3): _set_tile_props(atlas, Vector2i(c, r), false, "desert_building", FULL_BOX, 8)
	for c in range(10, 20):
		for r in range(1, 4): _set_tile_props(atlas, Vector2i(c, r), false, "desert_building", FULL_BOX, 8)
	# Well (0..1, 3..4) & Mansions (6..9, 3..6)
	for c in range(0, 2):
		_set_tile_props(atlas, Vector2i(c, 4), false, "desert_prop", LOWER_BOX, 6)
	for c in range(6, 10):
		for r in range(4, 7): _set_tile_props(atlas, Vector2i(c, r), false, "desert_building", FULL_BOX, 8)
	# Palm clusters (10..13, 4..9) & Single palms (10..13, 10..11)
	for c in range(10, 14):
		_set_tile_props(atlas, Vector2i(c, 6), false, "palm", TRUNK_BOX, 8)
		_set_tile_props(atlas, Vector2i(c, 9), false, "palm", TRUNK_BOX, 8)
		_set_tile_props(atlas, Vector2i(c, 11), false, "palm", TRUNK_BOX, 8)
	# Keep gatehouse (14..16, 4..11) - center walkway at (15, 9..11) is walkable!
	for c in range(14, 17):
		for r in range(6, 12):
			var gate_walk := (c == 15 and r >= 9)
			_set_tile_props(atlas, Vector2i(c, r), gate_walk, "desert_keep", [] if gate_walk else FULL_BOX, 8)
	# Sandstone wall (17..19, 4..6)
	for c in range(17, 20):
		for r in range(5, 7): _set_tile_props(atlas, Vector2i(c, r), false, "desert_wall", FULL_BOX, 8)
	# Tents & fountain/statues & bushes
	for c in range(0, 8):
		for r in range(7, 12):
			if r in [8, 11]:
				_set_tile_props(atlas, Vector2i(c, r), false, "desert_prop", LOWER_BOX, 6)
	for c in range(8, 10):
		for r in range(9, 12):
			_set_tile_props(atlas, Vector2i(c, r), false, "desert_bush", LOWER_BOX, 6)


func _configure_abandoned_metadata(atlas: TileSetAtlasSource) -> void:
	var cols := int(atlas.texture.get_width()) / 16
	var rows := int(atlas.texture.get_height()) / 16
	for r in rows:
		for c in cols:
			_set_tile_props(atlas, Vector2i(c, r), true, "ruin", [], 8)
	# Top-row ruins (0..16, 0..4)
	for c in range(0, 14):
		for r in range(1, 3): _set_tile_props(atlas, Vector2i(c, r), false, "ruin_building", FULL_BOX, 8)
	for c in range(14, 17):
		for r in range(2, 5): _set_tile_props(atlas, Vector2i(c, r), false, "ruin_tower", FULL_BOX, 8)
	# Statues, pillars, broken cabin, mossy frog, barn
	for c in range(0, 4):
		_set_tile_props(atlas, Vector2i(c, 5), false, "ruin_pillar", LOWER_BOX, 8)
	for c in range(9, 11):
		_set_tile_props(atlas, Vector2i(c, 5), false, "ruin_statue", LOWER_BOX, 8)
	for c in range(16, 20):
		for r in range(7, 10): _set_tile_props(atlas, Vector2i(c, r), false, "ruin_building", FULL_BOX, 8)
	# Mossy trees (0..5, 6..11) & palisade (9..11, 9..10)
	for c in range(0, 4):
		_set_tile_props(atlas, Vector2i(c, 8), false, "mossy_tree", FULL_BOX, 8)
		_set_tile_props(atlas, Vector2i(c, 11), false, "mossy_tree", FULL_BOX, 8)
	for c in range(4, 6):
		_set_tile_props(atlas, Vector2i(c, 7), false, "mossy_tree", TRUNK_BOX, 8)
		_set_tile_props(atlas, Vector2i(c, 10), false, "mossy_tree", TRUNK_BOX, 8)
	for c in range(9, 12):
		_set_tile_props(atlas, Vector2i(c, 10), false, "ruin_fence", LOWER_BOX, 6)


func _configure_dungeon_metadata(atlas: TileSetAtlasSource) -> void:
	var cols := int(atlas.texture.get_width()) / 16
	var rows := int(atlas.texture.get_height()) / 16
	for r in rows:
		for c in cols:
			var coords := Vector2i(c, r)
			if not atlas.has_tile(coords):
				continue
			# Floor switches & spikes/plates are walkable; orbs/pedestals/totems are solid
			var walkable := (r <= 1 or c <= 1)
			_set_tile_props(atlas, coords, walkable, "dungeon_prop", [] if walkable else LOWER_BOX, 6)


func _configure_towers_metadata(atlas: TileSetAtlasSource) -> void:
	for r in 6:
		for c in 24:
			var coords := Vector2i(c, r)
			if not atlas.has_tile(coords):
				continue
			var is_base := (r % 2 == 1)
			_set_tile_props(atlas, coords, not is_base, "tower", FULL_BOX if is_base else [], 8 if is_base else 0)


func _configure_relief_detail_metadata(atlas: TileSetAtlasSource) -> void:
	var cols := int(atlas.texture.get_width()) / 16
	var rows := int(atlas.texture.get_height()) / 16
	for r in rows:
		for c in cols:
			var coords := Vector2i(c, r)
			if not atlas.has_tile(coords):
				continue
			# Cave mouths (0..5, 8..10): base corners solid, cave door center (1,10) & (4,10) walkable!
			var is_door := (coords == Vector2i(1, 10) or coords == Vector2i(4, 10))
			var is_solid := (r >= 8 and not is_door)
			_set_tile_props(atlas, coords, not is_solid, "cave", FULL_BOX if is_solid else [], 8)


# ==============================================================================
# SCENE CONSTRUCTION
# ==============================================================================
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

	var rng := RandomNumberGenerator.new()
	rng.seed = 42026

	# ------------------------------------------------------------------
	# 1. BIOME MAP & SEAMLESS GROUND MERGING (TilesetFloor.png)
	# ------------------------------------------------------------------
	var biome_grid := _build_biome_grid()
	var dirt_grid := _make_bool_grid(MAP_W, MAP_H, false)
	var water_grid := _make_bool_grid(MAP_W, MAP_H, false)

	# Paint base biome textures + transition blends on Ground
	_paint_biomes_and_merges(ground, details, biome_grid, rng)

	# Paint Roads & Plazas across all 3 regions
	_carve_roads_and_plazas(dirt_grid)

	# Paint Water (Blue River, Ponds, Desert Oasis, Cursed Purple Swamp)
	_carve_water(water_grid)

	for y in MAP_H:
		for x in MAP_W:
			if water_grid[y][x]:
				dirt_grid[y][x] = false

	# Paint paths/clearings using each cell's local biome's dirt/sand/mud set in TilesetFloor
	_paint_paths_by_biome(ground, biome_grid, dirt_grid, rng)

	# Paint water using each cell's local biome's water set in TilesetWater
	_paint_water_by_biome(water, biome_grid, water_grid, rng)

	# ------------------------------------------------------------------
	# 2. ZONE 1: OAKVALE STARTER TOWN (x: 0..66, y: 0..49)
	# ------------------------------------------------------------------
	_build_oakvale_town(ground, details, water, bridges, cliffs, structs, overhead, ysort, root, rng)

	# ------------------------------------------------------------------
	# 3. ZONE 2: ENEMY ZONE - DARKWOOD RUINS & SUNSCORCHED DESERT
	# ------------------------------------------------------------------
	_build_darkwood_enemy_zone(ground, details, cliffs, structs, overhead, ysort, root, rng)
	_build_desert_enemy_zone(ground, details, water, cliffs, structs, overhead, ysort, root, rng)

	# ------------------------------------------------------------------
	# 4. ZONE 3: SPECIAL ENEMY ZONE - SHADOWFEN & DEMON CITADEL
	# ------------------------------------------------------------------
	_build_special_enemy_zone(ground, details, water, bridges, cliffs, structs, overhead, ysort, root, rng)

	# ------------------------------------------------------------------
	# 5. PERIMETER BORDER & SCATTERED FLORA / DETAILS
	# ------------------------------------------------------------------
	_build_world_borders_and_flora(ground, details, cliffs, structs, overhead, biome_grid, dirt_grid, water_grid, rng)

	# ------------------------------------------------------------------
	# 5b. INTERACTIVE SIGNPOSTS, PEACEFUL ANIMALS & AMBIENT PARTICLES
	# ------------------------------------------------------------------
	_place_living_world_details(structs, ysort, root)

	# ------------------------------------------------------------------
	# 6. PLAYER SPAWN IN OAKVALE TOWN SQUARE & HUD OVERLAY
	# ------------------------------------------------------------------
	var player_scene := load(PLAYER_SCENE_PATH) as PackedScene
	if player_scene:
		var player := player_scene.instantiate()
		player.name = "Player"
		player.position = Vector2(35 * 16 + 8, 29 * 16 + 8)
		ysort.add_child(player)
		player.owner = root

	var hud_scene := load(HUD_SCENE_PATH) as PackedScene
	if hud_scene:
		var hud := hud_scene.instantiate()
		hud.name = "HUD"
		root.add_child(hud)
		hud.owner = root

	return root


func _build_biome_grid() -> Array:
	var g := []
	for y in MAP_H:
		var row := []
		for x in MAP_W:
			# Organic wavy boundary curves so biomes merge naturally
			var wave_dark_x := 67.0 + sin(float(y) * 0.18) * 2.5
			var wave_sand_x := 85.0 + sin(float(y) * 0.15 + 1.2) * 3.0
			var wave_ash_y := 50.0 + sin(float(x) * 0.12) * 2.2
			if x >= 88 and y <= 54:
				# Desert extends slightly further south on the far east road
				wave_ash_y = 53.0 + sin(float(x) * 0.15) * 2.0

			if float(y) >= wave_ash_y:
				row.append(BIO_ASH)
			elif float(x) >= wave_sand_x:
				row.append(BIO_SAND)
			elif float(x) >= wave_dark_x:
				row.append(BIO_DARK)
			else:
				row.append(BIO_LIGHT)
		g.append(row)
	return g


func _paint_biomes_and_merges(ground: TileMapLayer, details: TileMapLayer, biome_grid: Array, rng: RandomNumberGenerator) -> void:
	var base_tiles := {
		BIO_LIGHT: [Vector2i(0, 12), Vector2i(0, 12), Vector2i(0, 12), Vector2i(1, 12), Vector2i(2, 12), Vector2i(3, 12), Vector2i(2, 11)],
		BIO_DARK: [Vector2i(11, 12), Vector2i(11, 12), Vector2i(11, 12), Vector2i(12, 12), Vector2i(13, 12), Vector2i(14, 12)],
		BIO_SAND: [Vector2i(0, 5), Vector2i(0, 5), Vector2i(0, 5), Vector2i(1, 5), Vector2i(2, 5), Vector2i(3, 5)],
		BIO_ASH: [Vector2i(11, 19), Vector2i(11, 19), Vector2i(11, 19), Vector2i(12, 19), Vector2i(13, 19), Vector2i(14, 19)],
	}

	for y in MAP_H:
		for x in MAP_W:
			var b: int = biome_grid[y][x]
			var variants: Array = base_tiles[b]
			ground.set_cell(Vector2i(x, y), SRC_FLOOR, variants[rng.randi_range(0, variants.size() - 1)])

	# Apply TilesetFloor.png biome transition edge & corner tiles along every biome seam!
	for y in range(1, MAP_H - 1):
		for x in range(1, MAP_W - 1):
			var b: int = biome_grid[y][x]
			var nb_w: int = biome_grid[y][x - 1]
			var nb_e: int = biome_grid[y][x + 1]
			var nb_n: int = biome_grid[y - 1][x]
			var nb_s: int = biome_grid[y + 1][x]

			# Light Green (BIO_LIGHT) -> Dark Green (BIO_DARK)
			if b == BIO_LIGHT and (nb_e == BIO_DARK or nb_s == BIO_DARK or nb_w == BIO_DARK or nb_n == BIO_DARK):
				if nb_e == BIO_DARK and nb_s == BIO_DARK:
					ground.set_cell(Vector2i(x, y), SRC_FLOOR, Vector2i(5, 13), ALT_FLIP_H)
				elif nb_e == BIO_DARK:
					ground.set_cell(Vector2i(x, y), SRC_FLOOR, Vector2i(3, 13), ALT_NONE)
				elif nb_w == BIO_DARK:
					ground.set_cell(Vector2i(x, y), SRC_FLOOR, Vector2i(3, 13), ALT_FLIP_H)
				elif nb_s == BIO_DARK:
					ground.set_cell(Vector2i(x, y), SRC_FLOOR, Vector2i(3, 13), ALT_TRANSPOSE)
				elif nb_n == BIO_DARK:
					ground.set_cell(Vector2i(x, y), SRC_FLOOR, Vector2i(3, 13), ALT_TRANSPOSE_FLIP_V)

			# Dark Green (BIO_DARK) -> Sand (BIO_SAND)
			elif b == BIO_DARK and (nb_e == BIO_SAND or nb_s == BIO_SAND or nb_w == BIO_SAND or nb_n == BIO_SAND):
				if nb_e == BIO_SAND and nb_s == BIO_SAND:
					ground.set_cell(Vector2i(x, y), SRC_FLOOR, Vector2i(13, 13), ALT_FLIP_H)
				elif nb_e == BIO_SAND:
					ground.set_cell(Vector2i(x, y), SRC_FLOOR, Vector2i(11, 13), ALT_NONE)
				elif nb_w == BIO_SAND:
					ground.set_cell(Vector2i(x, y), SRC_FLOOR, Vector2i(11, 13), ALT_FLIP_H)
				elif nb_s == BIO_SAND:
					ground.set_cell(Vector2i(x, y), SRC_FLOOR, Vector2i(11, 13), ALT_TRANSPOSE)
				elif nb_n == BIO_SAND:
					ground.set_cell(Vector2i(x, y), SRC_FLOOR, Vector2i(11, 13), ALT_TRANSPOSE_FLIP_V)

			# Cursed Ash (BIO_ASH) -> Light Green (BIO_LIGHT) or Dark Green (BIO_DARK)
			elif b == BIO_ASH and (nb_n in [BIO_LIGHT, BIO_DARK] or nb_w in [BIO_LIGHT, BIO_DARK] or nb_e in [BIO_LIGHT, BIO_DARK]):
				var use_dark := (nb_n == BIO_DARK or nb_w == BIO_DARK or nb_e == BIO_DARK)
				var col_base := 14 if use_dark else 11
				if nb_n in [BIO_LIGHT, BIO_DARK]:
					ground.set_cell(Vector2i(x, y), SRC_FLOOR, Vector2i(col_base, 20), ALT_TRANSPOSE_FLIP_V)
				elif nb_w in [BIO_LIGHT, BIO_DARK]:
					ground.set_cell(Vector2i(x, y), SRC_FLOOR, Vector2i(col_base, 20), ALT_FLIP_H)
				elif nb_e in [BIO_LIGHT, BIO_DARK]:
					ground.set_cell(Vector2i(x, y), SRC_FLOOR, Vector2i(col_base, 20), ALT_NONE)

			# Sand (BIO_SAND) -> Cursed Ash (BIO_ASH): rocky sandstone-to-ash blend
			elif b == BIO_SAND and nb_s == BIO_ASH:
				ground.set_cell(Vector2i(x, y), SRC_FLOOR, Vector2i(11, 13), ALT_TRANSPOSE)
				details.set_cell(Vector2i(x, y), SRC_DETAIL, Vector2i(1, 0) if rng.randf() < 0.6 else Vector2i(4, 0))
			elif b == BIO_ASH and nb_n == BIO_SAND:
				details.set_cell(Vector2i(x, y), SRC_DETAIL, Vector2i(0, 1) if rng.randf() < 0.6 else Vector2i(4, 0))


func _carve_roads_and_plazas(dirt_grid: Array) -> void:
	# --- Oakvale Town roads ---
	_fill_rect(dirt_grid, 27, 20, 44, 30, true) # Central Town Square
	_fill_rect(dirt_grid, 31, 16, 40, 20, true) # Town Hall Forecourt
	_fill_rect(dirt_grid, 30, 10, 39, 12, true)
	_fill_rect(dirt_grid, 30, 10, 31, 16, true)
	_fill_rect(dirt_grid, 38, 10, 39, 16, true)
	_fill_rect(dirt_grid, 34, 10, 36, 56, true) # Main N-S Road extending into Special Enemy Zone
	_fill_rect(dirt_grid, 10, 24, 92, 26, true) # Main W-E Avenue extending into Darkwood & Desert!
	_fill_rect(dirt_grid, 14, 16, 16, 25, true)
	_fill_rect(dirt_grid, 10, 16, 23, 18, true)
	_fill_rect(dirt_grid, 19, 25, 21, 33, true)
	_fill_rect(dirt_grid, 11, 8, 17, 13, true)
	_fill_rect(dirt_grid, 14, 13, 16, 16, true)
	_fill_rect(dirt_grid, 50, 18, 56, 25, true)
	_fill_rect(dirt_grid, 55, 25, 57, 36, true)
	_fill_rect(dirt_grid, 24, 32, 36, 34, true)
	_fill_rect(dirt_grid, 26, 43, 36, 46, true)
	_fill_rect(dirt_grid, 53, 42, 62, 48, true)

	# --- Zone 2A: Darkwood Abandoned Ruins ---
	_fill_rect(dirt_grid, 72, 16, 82, 29, true) # Ruined Village Courtyard
	_fill_rect(dirt_grid, 76, 10, 78, 38, true) # North-South Darkwood Patrol Trail
	_fill_rect(dirt_grid, 72, 36, 82, 40, true) # South Darkwood Camp

	# --- Zone 2B: Sunscorched Desert Badlands ---
	_fill_rect(dirt_grid, 90, 20, 105, 28, true) # Desert Bazaar Plaza
	_fill_rect(dirt_grid, 105, 23, 118, 27, true) # Approach to Bandit Keep Gate
	_fill_rect(dirt_grid, 108, 12, 119, 24, true) # Inside/around Bandit Keep
	_fill_rect(dirt_grid, 95, 26, 97, 37, true) # Trail to Desert Oasis
	_fill_rect(dirt_grid, 101, 27, 103, 59, true) # South-East Road into Special Enemy Zone!

	# --- Zone 3: Special Enemy Zone (Shadowfen & Demon Citadel) ---
	_fill_rect(dirt_grid, 18, 55, 44, 60, true) # Cavern Approach & West Swamp Crossing
	_fill_rect(dirt_grid, 18, 60, 24, 72, true) # Dungeon Cavern Plaza
	_fill_rect(dirt_grid, 34, 56, 36, 70, true) # South-West Swamp Road
	_fill_rect(dirt_grid, 35, 68, 82, 71, true) # Tower Gauntlet Highway
	_fill_rect(dirt_grid, 55, 48, 57, 70, true) # Connector from SE Shrine Island!
	_fill_rect(dirt_grid, 80, 58, 114, 76, true) # Demon Citadel Boss Arena Courtyard!


func _carve_water(water_grid: Array) -> void:
	# Oakvale River (contained cleanly within Town + Darkwood border, curving south at East)
	_fill_rect(water_grid, 0, 37, 24, 41, true)
	_fill_rect(water_grid, 22, 36, 46, 40, true)
	_fill_rect(water_grid, 43, 37, 70, 41, true)
	# Ponds in Oakvale
	_fill_rect(water_grid, 60, 14, 65, 19, true)
	_fill_rect(water_grid, 7, 30, 11, 33, true)
	# Desert Oasis Pool (Zone 2B)
	_fill_rect(water_grid, 90, 31, 98, 36, true)
	# Shadowfen Purple Corruption Swamp (Zone 3)
	_fill_rect(water_grid, 28, 62, 46, 66, true)
	_fill_rect(water_grid, 44, 63, 62, 66, true)
	_fill_rect(water_grid, 64, 56, 74, 61, true)


func _paint_paths_by_biome(ground: TileMapLayer, biome_grid: Array, dirt_grid: Array, rng: RandomNumberGenerator) -> void:
	var biome_offsets := {
		BIO_LIGHT: Vector2i(0, 7),
		BIO_DARK: Vector2i(11, 7),
		BIO_SAND: Vector2i(0, 0),
		BIO_ASH: Vector2i(11, 14),
	}
	for y in MAP_H:
		for x in MAP_W:
			if not dirt_grid[y][x]:
				continue
			var b: int = biome_grid[y][x]
			var off: Vector2i = biome_offsets[b]
			var n := _grid_at(dirt_grid, x, y - 1)
			var s := _grid_at(dirt_grid, x, y + 1)
			var w := _grid_at(dirt_grid, x - 1, y)
			var e := _grid_at(dirt_grid, x + 1, y)
			var nw := _grid_at(dirt_grid, x - 1, y - 1)
			var ne := _grid_at(dirt_grid, x + 1, y - 1)
			var sw := _grid_at(dirt_grid, x - 1, y + 1)
			var se := _grid_at(dirt_grid, x + 1, y + 1)
			var atlas := _pick_47_tile(n, s, w, e, nw, ne, sw, se, off.y, off.x)
			if atlas == Vector2i(off.x + 1, off.y + 1) and rng.randf() < 0.06:
				atlas = Vector2i(off.x, off.y + 4) if rng.randf() < 0.5 else Vector2i(off.x + 1, off.y + 4)
			ground.set_cell(Vector2i(x, y), SRC_FLOOR, atlas)


func _paint_water_by_biome(water: TileMapLayer, biome_grid: Array, water_grid: Array, rng: RandomNumberGenerator) -> void:
	for y in MAP_H:
		for x in MAP_W:
			if not water_grid[y][x]:
				continue
			var b: int = biome_grid[y][x]
			var off := Vector2i(0, 6)
			if b == BIO_SAND:
				off = Vector2i(0, 0)
			elif b == BIO_ASH:
				off = Vector2i(13, 6)
			var n := _grid_at(water_grid, x, y - 1)
			var s := _grid_at(water_grid, x, y + 1)
			var w := true if x == 0 else _grid_at(water_grid, x - 1, y)
			var e := _grid_at(water_grid, x + 1, y)
			var nw := (true if x == 0 else _grid_at(water_grid, x - 1, y - 1))
			var ne := _grid_at(water_grid, x + 1, y - 1)
			var sw := (true if x == 0 else _grid_at(water_grid, x - 1, y + 1))
			var se := _grid_at(water_grid, x + 1, y + 1)
			var atlas := _pick_47_tile(n, s, w, e, nw, ne, sw, se, off.y, off.x)
			if b == BIO_LIGHT and atlas == Vector2i(1, 7):
				var r := rng.randf()
				if r < 0.04:
					atlas = Vector2i(11, 3)
				elif r < 0.07:
					atlas = Vector2i(11, 4)
				elif r < 0.14:
					atlas = Vector2i(11, 1) if rng.randf() < 0.5 else Vector2i(11, 2)
			water.set_cell(Vector2i(x, y), SRC_WATER, atlas)


func _build_oakvale_town(
	ground: TileMapLayer, details: TileMapLayer, water: TileMapLayer,
	bridges: TileMapLayer, cliffs: TileMapLayer, structs: TileMapLayer,
	overhead: TileMapLayer, ysort: Node2D, root: Node2D, rng: RandomNumberGenerator
) -> void:
	_place_field_patch(ground, 27, 13, 29, 15, 6)
	_place_field_patch(ground, 40, 13, 42, 15, 6)
	_place_field_patch(ground, 7, 20, 11, 23, 0)
	_place_field_patch(ground, 7, 26, 11, 29, 0)

	for x in range(29, 43, 2):
		for y in range(21, 30, 2):
			if rng.randf() < 0.45 and not (x >= 34 and x <= 37 and y >= 23 and y <= 26):
				details.set_cell(Vector2i(x, y), SRC_DETAIL, Vector2i(9, 0))
	for x in range(34, 37):
		details.set_cell(Vector2i(x, 19), SRC_DETAIL, Vector2i(4, 0))

	# Bridges & Docks
	_place_bridge_v(water, bridges, 34, 35, 41, 3)
	_place_bridge_v(water, bridges, 55, 36, 42, 2)
	_place_dock_south(water, bridges, 24, 34, 26, 38)
	_place_dock_north(water, bridges, 26, 40, 28, 43)
	water.set_cell(Vector2i(29, 40), SRC_WATER, Vector2i(26, 0), 1)
	water.set_cell(Vector2i(30, 40), SRC_WATER, Vector2i(27, 0), 1)

	# Northern Cliff Plateau
	_place_cliff_plateau(ground, cliffs, 28, 5, 42, 9, 35, 5)

	# Buildings
	_place_building(structs, overhead, 33, 12, 29, 0, 4, 4, 1)  # Town Hall
	_place_building(structs, overhead, 27, 17, 16, 0, 3, 3, 1)  # Shop
	_place_building(structs, overhead, 41, 17, 19, 0, 4, 3, 1)  # Tavern
	_place_building(structs, overhead, 22, 19, 23, 0, 3, 3, 1)  # Bakery
	_place_building(structs, overhead, 12, 13, 0, 0, 4, 3, 1)   # Cottage 1
	_place_building(structs, overhead, 18, 13, 8, 0, 4, 3, 1)   # Cottage 2
	_place_building(structs, overhead, 13, 27, 26, 0, 3, 3, 1)  # Cabin
	_place_building(structs, overhead, 6, 15, 25, 7, 4, 5, 2)   # Barn
	_place_building(structs, overhead, 51, 14, 12, 0, 4, 3, 1)  # Dojo
	structs.set_cell(Vector2i(50, 17), SRC_HOUSE, Vector2i(4, 4))
	structs.set_cell(Vector2i(51, 17), SRC_HOUSE, Vector2i(5, 4))
	structs.set_cell(Vector2i(55, 17), SRC_HOUSE, Vector2i(6, 4))
	structs.set_cell(Vector2i(56, 17), SRC_HOUSE, Vector2i(7, 4))
	_place_building(structs, overhead, 54, 27, 0, 5, 3, 2, 1)   # Torii Gate
	_place_building(structs, overhead, 39, 30, 16, 6, 3, 5, 2)  # Watchtower
	_place_building(structs, overhead, 33, 44, 29, 20, 4, 3, 1) # Stone Archway

	# Props & Stalls
	structs.set_cell(Vector2i(31, 23), SRC_ELEMENT, Vector2i(7, 2))
	structs.set_cell(Vector2i(38, 21), SRC_ELEMENT, Vector2i(11, 1))
	structs.set_cell(Vector2i(39, 21), SRC_ELEMENT, Vector2i(12, 1))
	structs.set_cell(Vector2i(40, 21), SRC_ELEMENT, Vector2i(13, 1))
	structs.set_cell(Vector2i(33, 28), SRC_ELEMENT, Vector2i(0, 2))

	_place_rect(structs, 28, 27, 16, 16, 3, 2)
	_place_rect(structs, 40, 27, 19, 16, 3, 2)
	structs.set_cell(Vector2i(27, 27), SRC_HOUSE, Vector2i(19, 14))
	structs.set_cell(Vector2i(27, 28), SRC_HOUSE, Vector2i(16, 15))
	structs.set_cell(Vector2i(43, 27), SRC_HOUSE, Vector2i(21, 13))
	structs.set_cell(Vector2i(43, 28), SRC_HOUSE, Vector2i(21, 15))
	_place_rect(structs, 24, 23, 2, 3, 2, 2, SRC_ELEMENT)
	structs.set_cell(Vector2i(26, 22), SRC_ELEMENT, Vector2i(0, 0))
	structs.set_cell(Vector2i(25, 22), SRC_ELEMENT, Vector2i(4, 0))
	_place_rect(structs, 47, 17, 14, 11, 2, 3)

	structs.set_cell(Vector2i(32, 15), SRC_HOUSE, Vector2i(22, 20))
	structs.set_cell(Vector2i(32, 16), SRC_HOUSE, Vector2i(22, 21))
	structs.set_cell(Vector2i(37, 15), SRC_HOUSE, Vector2i(24, 20))
	structs.set_cell(Vector2i(37, 16), SRC_HOUSE, Vector2i(24, 21))

	for pos: Vector2i in [
		Vector2i(33, 20), Vector2i(37, 20), Vector2i(33, 29), Vector2i(37, 29),
		Vector2i(33, 35), Vector2i(37, 35), Vector2i(49, 23), Vector2i(58, 23),
		Vector2i(34, 9), Vector2i(36, 9), Vector2i(65, 23), Vector2i(65, 27),
	]:
		structs.set_cell(pos, SRC_ELEMENT, Vector2i(6, 3))

	# SE Shrine Island
	_place_rect(cliffs, 58, 44, 9, 10, 6, 3)
	_place_building(structs, overhead, 60, 41, 1, 15, 2, 3, 1)
	structs.set_cell(Vector2i(61, 45), SRC_NATURE, Vector2i(1, 14))
	structs.set_cell(Vector2i(59, 45), SRC_ELEMENT, Vector2i(6, 0))

	# West Farm & Campfire Clearing
	structs.set_cell(Vector2i(9, 21), SRC_ELEMENT, Vector2i(15, 0))
	structs.set_cell(Vector2i(10, 19), SRC_ELEMENT, Vector2i(12, 5))
	_place_rect(structs, 16, 28, 14, 2, 2, 2, SRC_ELEMENT)
	_place_building(structs, overhead, 11, 6, 0, 8, 3, 2, 1)
	structs.set_cell(Vector2i(14, 10), SRC_DETAIL, Vector2i(0, 0))
	structs.set_cell(Vector2i(13, 11), SRC_NATURE, Vector2i(5, 8))
	structs.set_cell(Vector2i(15, 11), SRC_NATURE, Vector2i(5, 8))
	structs.set_cell(Vector2i(16, 9), SRC_ELEMENT, Vector2i(6, 0))
	structs.set_cell(Vector2i(35, 6), SRC_ELEMENT, Vector2i(3, 1))
	structs.set_cell(Vector2i(32, 6), SRC_NATURE, Vector2i(2, 14))

	# Oakvale Hero Trees, Bamboo & Boulders
	_place_hero_tree(structs, overhead, 23, 27, 3)
	_place_hero_tree(structs, overhead, 46, 27, 9)
	_place_hero_tree(structs, overhead, 59, 20, 0)
	_place_hero_tree(structs, overhead, 61, 27, 0)
	_place_hero_tree(structs, overhead, 5, 33, 3)
	_place_hero_tree(structs, overhead, 21, 7, 3)
	_place_hero_tree(structs, overhead, 45, 7, 9)

	for pos: Vector2i in [
		Vector2i(10, 12), Vector2i(24, 12), Vector2i(46, 12), Vector2i(63, 12),
		Vector2i(8, 34), Vector2i(45, 33), Vector2i(63, 33), Vector2i(14, 44),
		Vector2i(46, 44), Vector2i(63, 44),
	]:
		_place_small_tree(structs, overhead, pos.x, pos.y, 16 if pos.x > 40 else 0)

	for bx in range(56, 61):
		for by in [12, 13]:
			overhead.set_cell(Vector2i(bx, by - 1), SRC_NATURE, Vector2i(11, 8))
			structs.set_cell(Vector2i(bx, by), SRC_NATURE, Vector2i(11, 10))

	_place_rect(structs, 24, 6, 15, 10, 2, 2, SRC_NATURE)
	_place_rect(structs, 44, 6, 15, 14, 2, 2, SRC_NATURE)
	_place_rect(structs, 17, 43, 17, 14, 4, 3, SRC_NATURE)

	# Animated Town Flags & Ripples
	_add_animated_strip(ysort, root, "TownFlagWest", "res://Sprites/Backgrounds/Animated/Flag/FlagRed16x16.png", 4, 6.0, Vector2(31.5 * 16, 15.5 * 16))
	_add_animated_strip(ysort, root, "TownFlagEast", "res://Sprites/Backgrounds/Animated/Flag/FlagRed16x16.png", 4, 6.0, Vector2(38.5 * 16, 15.5 * 16))
	_add_animated_strip(ysort, root, "BridgeFlagWest", "res://Sprites/Backgrounds/Animated/Flag/FlagBlue16x16.png", 4, 6.0, Vector2(33.5 * 16, 35.5 * 16))
	_add_animated_strip(ysort, root, "BridgeFlagEast", "res://Sprites/Backgrounds/Animated/Flag/FlagBlue16x16.png", 4, 6.0, Vector2(37.5 * 16, 35.5 * 16))
	_add_animated_strip(details, root, "RiverRipple1", "res://Sprites/Backgrounds/Animated/Water Ripples/SpriteSheet16x16.png", 4, 6.0, Vector2(16 * 16 + 8, 39 * 16 + 8))
	_add_animated_strip(details, root, "RiverRipple2", "res://Sprites/Backgrounds/Animated/Water Ripples/SpriteSheet16x16.png", 4, 6.0, Vector2(41 * 16 + 8, 38 * 16 + 8))
	_add_animated_strip(details, root, "PondRipple1", "res://Sprites/Backgrounds/Animated/Water Ripples/SpriteSheet16x16.png", 4, 5.0, Vector2(62 * 16 + 8, 16 * 16 + 8))

	_place_oakvale_npcs(ysort, root)
	_add_enemy_actor(ysort, root, "DojoSparringSlime", "res://resources/enemies/catalog/dojo_slime.tres", Vector2(55 * 16 + 8, 19 * 16 + 8))
	_add_treasure_chest(ysort, root, "OakvaleOutskirtsChest", "oakvale_outskirts_chest", false, 40, ["res://resources/items/catalog/scouts_greaves.tres", "res://resources/items/catalog/life_potion.tres"], [1, 1], Vector2(58 * 16 + 8, 29 * 16 + 8))


func _build_darkwood_enemy_zone(
	ground: TileMapLayer, details: TileMapLayer, cliffs: TileMapLayer,
	structs: TileMapLayer, overhead: TileMapLayer, ysort: Node2D,
	root: Node2D, _rng: RandomNumberGenerator
) -> void:
	# Stepping stones & cobbles softening every biome-crossing road threshold
	for y in range(24, 27):
		for x in [66, 67, 68, 84, 85, 86]:
			details.set_cell(Vector2i(x, y), SRC_DETAIL, Vector2i(4, 0) if (x + y) % 2 == 0 else Vector2i(9, 0))
	for x in range(34, 37):
		for y in [49, 50, 51]:
			details.set_cell(Vector2i(x, y), SRC_DETAIL, Vector2i(4, 0) if (x + y) % 2 == 0 else Vector2i(9, 0))
	for x in range(55, 58):
		for y in [49, 50, 51]:
			details.set_cell(Vector2i(x, y), SRC_DETAIL, Vector2i(4, 0) if (x + y) % 2 == 0 else Vector2i(9, 0))
	for x in range(101, 104):
		for y in [52, 53, 54]:
			details.set_cell(Vector2i(x, y), SRC_DETAIL, Vector2i(4, 0) if (x + y) % 2 == 0 else Vector2i(9, 0))

	# Warning signpost at East Town Gate
	structs.set_cell(Vector2i(67, 23), SRC_ELEMENT, Vector2i(0, 2))

	# Overgrown Ruins (TilesetVillageAbandoned)
	_place_building_src(structs, overhead, SRC_ABANDONED, 71, 13, 0, 0, 4, 3, 1)  # Ruined Stone House
	_place_building_src(structs, overhead, SRC_ABANDONED, 78, 13, 4, 0, 4, 3, 1)  # Burnt House
	_place_building_src(structs, overhead, SRC_ABANDONED, 72, 31, 11, 0, 3, 3, 1) # Overgrown Cabin
	_place_building_src(structs, overhead, SRC_ABANDONED, 79, 29, 14, 0, 3, 5, 2) # Ruined Watchtower
	_place_building_src(structs, overhead, SRC_ABANDONED, 71, 6, 16, 5, 4, 5, 2)  # Mossy Barn

	# Broken pillars, mossy frog statue, mossy palisade & loot chest
	_place_rect(structs, 75, 19, 9, 4, 2, 2, SRC_ABANDONED) # Mossy Frog Statue
	_place_rect(structs, 79, 19, 2, 3, 1, 3, SRC_ABANDONED) # Broken Pillar
	_place_rect(structs, 73, 39, 9, 9, 3, 2, SRC_ABANDONED) # Mossy Palisade
	_add_treasure_chest(ysort, root, "DarkwoodCabinChest", "darkwood_cabin_chest", false, 55, ["res://resources/items/catalog/knights_cuirass.tres", "res://resources/items/catalog/onigiri.tres"], [1, 1], Vector2(72 * 16 + 8, 35 * 16 + 8))
	_add_treasure_chest(ysort, root, "DarkwoodRuinChest", "darkwood_ruin_chest", false, 60, ["res://resources/items/catalog/life_potion.tres", "res://resources/items/catalog/iron_bar.tres"], [2, 2], Vector2(76 * 16 + 8, 37 * 16 + 8))
	_add_seal_shrine(ysort, root, "DarkwoodSealShrine", &"darkwood", "Darkwood Seal Shrine", PackedStringArray(["RuinsCyclope1"]), 150.0, 80, "Fireball", Vector2(77 * 16 + 8, 23 * 16 + 8))
	structs.set_cell(Vector2i(74, 37), SRC_DETAIL, Vector2i(0, 0))  # Campfire

	# Mossy Trees & Dead Trees framing Darkwood Ruins
	_place_tree_cluster_src(structs, overhead, SRC_ABANDONED, 69, 4, 0, 6)
	_place_tree_cluster_src(structs, overhead, SRC_ABANDONED, 79, 4, 0, 9)
	_place_tree_cluster_src(structs, overhead, SRC_ABANDONED, 68, 42, 0, 6)
	_place_small_tree_src(structs, overhead, SRC_ABANDONED, 70, 29, 4, 6)
	_place_small_tree_src(structs, overhead, SRC_ABANDONED, 82, 20, 4, 9)
	_place_small_tree_src(structs, overhead, SRC_ABANDONED, 81, 41, 4, 6)

	# Enemy Patrols in Darkwood Ruins (Slimes, Bats, Bamboo, Cyclops, Mushrooms)
	_add_enemy_actor(ysort, root, "RuinsSlime1", "res://Sprites/Actor/Monsters/Slime/Slime.png", Vector2(74 * 16, 22 * 16))
	_add_enemy_actor(ysort, root, "RuinsSlime2", "res://Sprites/Actor/Monsters/Slime2/Slime2.png", Vector2(78 * 16, 27 * 16))
	_add_enemy_actor(ysort, root, "RuinsSlime3", "res://Sprites/Actor/Monsters/Slime/Slime.png", Vector2(81 * 16, 36 * 16))
	_add_enemy_actor(ysort, root, "RuinsBat1", "res://resources/enemies/catalog/darkwood_bat.tres", Vector2(72 * 16, 17 * 16))
	_add_enemy_actor(ysort, root, "RuinsBat2", "res://resources/enemies/catalog/darkwood_bat.tres", Vector2(80 * 16, 24 * 16))
	_add_enemy_actor(ysort, root, "RuinsBamboo1", "res://resources/enemies/catalog/darkwood_bamboo.tres", Vector2(71 * 16, 25 * 16))
	_add_enemy_actor(ysort, root, "RuinsBamboo2", "res://resources/enemies/catalog/darkwood_bamboo.tres", Vector2(76 * 16, 14 * 16))
	_add_enemy_actor(ysort, root, "RuinsCyclope1", "res://Sprites/Actor/Monsters/Cyclope/SpriteSheet.png", Vector2(77 * 16, 35 * 16))
	_add_enemy_actor(ysort, root, "RuinsMushroom1", "res://Sprites/Actor/Monsters/Mushroom/mushroom.png", Vector2(74 * 16, 11 * 16))


func _build_desert_enemy_zone(
	ground: TileMapLayer, details: TileMapLayer, water: TileMapLayer,
	cliffs: TileMapLayer, structs: TileMapLayer, overhead: TileMapLayer,
	ysort: Node2D, root: Node2D, _rng: RandomNumberGenerator
) -> void:
	# Desert Sandstone Cliff Ridge & Cave (North Desert, x: 90..104, y: 5..9)
	_place_cliff_plateau(ground, cliffs, 90, 5, 104, 9, 97, 5)
	_place_building_src(structs, overhead, SRC_RELIEF_DETAIL, 91, 8, 3, 8, 3, 3, 1) # Sandstone Cave Mouth
	_add_scene_portal(ysort, root, "SandstoneCavePortal", "res://scenes/dungeons/sandstone_cavern.tscn", "Enter Sandstone Cavern", Vector2(92 * 16 + 8, 11 * 16 + 10), Vector2(92 * 16 + 8, 10 * 16 + 8))

	# Desert Bazaar & Outpost (TilesetDesert)
	_place_building_src(structs, overhead, SRC_DESERT, 90, 17, 0, 0, 3, 3, 1) # Domed House
	_place_building_src(structs, overhead, SRC_DESERT, 95, 16, 6, 0, 4, 3, 1) # Desert Barracks
	_place_building_src(structs, overhead, SRC_DESERT, 100, 15, 3, 0, 3, 5, 2) # Minaret Watchtower
	_place_rect(structs, 93, 21, 0, 3, 2, 2, SRC_DESERT) # Desert Well
	_place_rect(structs, 91, 27, 2, 10, 2, 2, SRC_DESERT) # Red/Blue Desert Tent
	_place_rect(structs, 98, 21, 4, 10, 2, 2, SRC_DESERT) # Gold Desert Tent
	structs.set_cell(Vector2i(97, 22), SRC_DESERT, Vector2i(6, 11))
	structs.set_cell(Vector2i(100, 22), SRC_DESERT, Vector2i(7, 11))

	# Sandstone Bandit Keep & Courtyard (East Desert, x: 106..123, y: 8..27)
	_place_building_src(structs, overhead, SRC_DESERT, 109, 8, 10, 0, 6, 4, 1)  # L-Fortress
	_place_building_src(structs, overhead, SRC_DESERT, 117, 8, 16, 0, 4, 4, 1)  # Courtyard Keep
	_place_building_src(structs, overhead, SRC_DESERT, 112, 17, 14, 4, 3, 8, 2) # Gatehouse Tower!
	# Left & Right Sandstone Fortress Walls aligned flush with Gatehouse base (y = 22..24)
	_place_rect(structs, 106, 22, 17, 4, 3, 3, SRC_DESERT)
	_place_rect(structs, 109, 22, 17, 4, 3, 3, SRC_DESERT)
	_place_rect(structs, 115, 22, 17, 4, 3, 3, SRC_DESERT)
	_place_rect(structs, 118, 22, 17, 4, 3, 3, SRC_DESERT)
	# Lion Statues & Treasures inside Bandit Keep
	_place_rect(structs, 108, 14, 0, 9, 2, 3, SRC_DESERT)
	_place_rect(structs, 119, 14, 0, 9, 2, 3, SRC_DESERT)
	_add_treasure_chest(ysort, root, "DesertKeepChest", "desert_keep_chest", true, 110, ["res://resources/items/catalog/sunfire_blade.tres", "res://resources/items/catalog/ruby_gem.tres"], [1, 2], Vector2(113 * 16 + 8, 13 * 16 + 8))
	_add_seal_shrine(ysort, root, "DesertSealShrine", &"desert", "Sun Seal Shrine", PackedStringArray(["DesertDragon1"]), 250.0, 140, "Water Canon", Vector2(115 * 16 + 8, 13 * 16 + 8))

	# Palm Trees around Desert Oasis & Keep
	_place_tree_cluster_src(structs, overhead, SRC_DESERT, 86, 30, 10, 4)
	_place_tree_cluster_src(structs, overhead, SRC_DESERT, 99, 31, 10, 7)
	_place_tree_cluster_src(structs, overhead, SRC_DESERT, 108, 34, 10, 4)
	_place_small_tree_src(structs, overhead, SRC_DESERT, 89, 37, 10, 10)
	_place_small_tree_src(structs, overhead, SRC_DESERT, 99, 37, 12, 10)
	_place_small_tree_src(structs, overhead, SRC_DESERT, 105, 17, 10, 10)
	_place_small_tree_src(structs, overhead, SRC_DESERT, 120, 29, 12, 10)

	# Skulls, Bones & Desert Shrubs
	for pos: Vector2i in [
		Vector2i(107, 26), Vector2i(117, 27), Vector2i(88, 21), Vector2i(105, 38), Vector2i(114, 34)
	]:
		details.set_cell(pos, SRC_DESERT, Vector2i(16 + (pos.x % 4), 11))
	for pos: Vector2i in [
		Vector2i(87, 15), Vector2i(103, 12), Vector2i(115, 31), Vector2i(94, 42), Vector2i(110, 42)
	]:
		structs.set_cell(pos, SRC_DESERT, Vector2i(8 + (pos.x % 2), 9))

	# Desert Enemy Patrols (Snakes, Flams, Lizards, Cyclops, Desert Dragon)
	_add_enemy_actor(ysort, root, "DesertSnake1", "res://Sprites/Actor/Monsters/Snake/Snake.png", Vector2(93 * 16, 25 * 16))
	_add_enemy_actor(ysort, root, "DesertSnake2", "res://Sprites/Actor/Monsters/Snake/Snake.png", Vector2(96 * 16, 40 * 16))
	_add_enemy_actor(ysort, root, "DesertFlam1", "res://resources/enemies/catalog/desert_flam.tres", Vector2(90 * 16, 24 * 16))
	_add_enemy_actor(ysort, root, "DesertFlam2", "res://resources/enemies/catalog/desert_flam.tres", Vector2(101 * 16, 25 * 16))
	_add_enemy_actor(ysort, root, "DesertLizard1", "res://Sprites/Actor/Monsters/Lizard/Lizard.png", Vector2(107 * 16, 29 * 16))
	_add_enemy_actor(ysort, root, "DesertLizard2", "res://Sprites/Actor/Monsters/Lizard/Lizard.png", Vector2(103 * 16, 14 * 16))
	_add_enemy_actor(ysort, root, "DesertCyclope1", "res://Sprites/Actor/Monsters/Cyclope2/SpriteSheet.png", Vector2(113 * 16, 26 * 16))
	_add_enemy_actor(ysort, root, "DesertCyclope2", "res://Sprites/Actor/Monsters/Cyclope2/SpriteSheet.png", Vector2(116 * 16, 33 * 16))
	_add_enemy_actor(ysort, root, "DesertDragon1", "res://Sprites/Actor/Monsters/DragonYellow/SpriteSheet.png", Vector2(113 * 16, 15 * 16))


func _build_special_enemy_zone(
	ground: TileMapLayer, details: TileMapLayer, water: TileMapLayer,
	bridges: TileMapLayer, cliffs: TileMapLayer, structs: TileMapLayer,
	overhead: TileMapLayer, ysort: Node2D, root: Node2D, rng: RandomNumberGenerator
) -> void:
	# Warning Sign at South Swamp Approach
	structs.set_cell(Vector2i(37, 52), SRC_ELEMENT, Vector2i(0, 2))

	# Bridges over Shadowfen Purple Corruption Swamp
	_place_bridge_v(water, bridges, 34, 61, 67, 3)
	_place_bridge_v(water, bridges, 55, 62, 67, 2)

	# Western Grey Stone Cliff Ridge & Dark Dungeon Cavern Entrance (x: 10..26, y: 54..59)
	# Use dark cursed mud/stone for the plateau top instead of snow!
	_place_cliff_plateau(ground, cliffs, 10, 54, 26, 59, 19, 0, Vector2i(12, 15))
	_place_building_src(structs, overhead, SRC_RELIEF_DETAIL, 19, 60, 0, 8, 3, 3, 1) # Dark Dungeon Cave Mouth!
	_add_scene_portal(ysort, root, "ShadowfenCavePortal", "res://scenes/dungeons/shadowfen_crypt.tscn", "Enter Shadowfen Crypt", Vector2(20 * 16 + 8, 63 * 16 + 10), Vector2(20 * 16 + 8, 62 * 16 + 8))
	structs.set_cell(Vector2i(16, 62), SRC_NATURE, Vector2i(2, 14)) # Purple Crystal
	structs.set_cell(Vector2i(23, 62), SRC_NATURE, Vector2i(2, 14))

	# Dead Twisted Trees & Grey Boulders across Shadowfen
	for pos: Vector2i in [
		Vector2i(6, 61), Vector2i(10, 68), Vector2i(25, 69), Vector2i(46, 55),
		Vector2i(48, 73), Vector2i(66, 73), Vector2i(75, 56),
	]:
		_place_tree_cluster_src(structs, overhead, SRC_NATURE, pos.x, pos.y, 0, 5)
	_place_rect(structs, 13, 70, 17, 14, 4, 3, SRC_NATURE) # Grey Cliff Boulder
	_place_rect(structs, 61, 52, 15, 14, 2, 2, SRC_NATURE)

	# Skulls & Bones scattered in Cursed Shadowfen
	for x in range(14, 78, 5):
		for y in range(55, 76, 4):
			if water.get_cell_source_id(Vector2i(x, y)) == -1 and structs.get_cell_source_id(Vector2i(x, y)) == -1 and rng.randf() < 0.45:
				details.set_cell(Vector2i(x, y), SRC_DETAIL, Vector2i(13, 0) if rng.randf() < 0.5 else Vector2i(14, 0))

	# Tower Gauntlet (TilesetTowers + Elemental Orb Pedestals from TilesetDungeon)
	_place_tower(structs, overhead, 49, 66, 18, 4) # Cursed Green Crystal Spire
	_place_tower(structs, overhead, 61, 66, 20, 4) # Cursed Green Crystal Spire
	_place_tower(structs, overhead, 71, 65, 18, 2) # Fire Spike Tower
	_place_tower(structs, overhead, 71, 72, 20, 2) # Fire Spike Tower
	structs.set_cell(Vector2i(53, 67), SRC_DUNGEON, Vector2i(4, 2)) # Blue Orb Pedestal
	structs.set_cell(Vector2i(58, 67), SRC_DUNGEON, Vector2i(6, 2)) # Fire Orb Pedestal
	structs.set_cell(Vector2i(66, 67), SRC_DUNGEON, Vector2i(3, 2)) # Stone Totem
	structs.set_cell(Vector2i(66, 72), SRC_DUNGEON, Vector2i(3, 2))

	# --- THE DEMON CITADEL / BOSS ARENA (x: 80..114, y: 58..76) ---
	# Pave Arena floor with Terracotta & Ice Rune Stone Tiles (TilesetFloor rows 21..25)
	for y in range(60, 75):
		for x in range(83, 112):
			var is_inner := (x >= 90 and x <= 105 and y >= 63 and y <= 71)
			var col_off := 0 if is_inner else 11
			var ac := Vector2i(col_off + 1, 22)
			if x == 83 or x == 90: ac.x = col_off
			elif x == 111 or x == 105: ac.x = col_off + 2
			if y == 60 or y == 63: ac.y = 21
			elif y == 74 or y == 71: ac.y = 23
			ground.set_cell(Vector2i(x, y), SRC_FLOOR, ac)

	# Grey Stone Cliffs enclosing Boss Arena (with West Gate & North Gate openings!)
	for x in range(81, 114):
		if x < 100 or x > 104:
			cliffs.set_cell(Vector2i(x, 58), SRC_RELIEF, Vector2i(2, 0))
			cliffs.set_cell(Vector2i(x, 59), SRC_RELIEF, Vector2i(2, 2))
		cliffs.set_cell(Vector2i(x, 75), SRC_RELIEF, Vector2i(2, 0))
		cliffs.set_cell(Vector2i(x, 76), SRC_RELIEF, Vector2i(2, 2))
	for y in range(59, 76):
		if y < 67 or y > 71:
			cliffs.set_cell(Vector2i(81, y), SRC_RELIEF, Vector2i(1, 1))
		cliffs.set_cell(Vector2i(113, y), SRC_RELIEF, Vector2i(3, 1))

	# Iron Gates & Grey Stairs flush with Arena Entrances
	_place_rect(cliffs, 99, 58, 9, 10, 6, 3) # North Citadel Gate (from Desert!)
	_place_rect(ground, 81, 68, 10, 19, 3, 3) # West Grey Stairs into Arena (on Ground, walkable!)

	# Citadel Statues, Crystal Spires, Dungeon Orbs & Boss Reward Chests
	_place_building(structs, overhead, 91, 61, 1, 19, 2, 3, 1)  # Grey Cyclops Statue Left
	_place_building(structs, overhead, 102, 61, 1, 19, 2, 3, 1) # Grey Cyclops Statue Right
	_place_tower(structs, overhead, 86, 61, 22, 4)
	_place_tower(structs, overhead, 108, 61, 22, 4)
	_place_tower(structs, overhead, 86, 72, 18, 2)
	_place_tower(structs, overhead, 108, 72, 18, 2)

	structs.set_cell(Vector2i(94, 65), SRC_DUNGEON, Vector2i(6, 2)) # Fire Orb
	structs.set_cell(Vector2i(100, 65), SRC_DUNGEON, Vector2i(4, 2)) # Ice Orb
	structs.set_cell(Vector2i(94, 69), SRC_DUNGEON, Vector2i(7, 2)) # Gold Orb
	structs.set_cell(Vector2i(100, 69), SRC_DUNGEON, Vector2i(5, 2)) # Light Orb
	structs.set_cell(Vector2i(97, 63), SRC_DUNGEON, Vector2i(2, 2)) # Central Altar
	_add_treasure_chest(ysort, root, "CitadelChestWest", "citadel_chest_west", true, 120, ["res://resources/items/catalog/guardian_plate.tres", "res://resources/items/catalog/life_potion.tres"], [1, 2], Vector2(96 * 16 + 8, 62 * 16 + 8))
	_add_treasure_chest(ysort, root, "CitadelChestEast", "citadel_chest_east", true, 120, ["res://resources/items/catalog/mana_potion.tres", "res://resources/items/catalog/fire_scroll.tres"], [2, 2], Vector2(98 * 16 + 8, 62 * 16 + 8))
	_add_seal_shrine(ysort, root, "ShadowfenSealShrine", &"shadowfen", "Spirit Seal Shrine", PackedStringArray(["GauntletSpirit1"]), 350.0, 180, "Renewal", Vector2(67 * 16 + 8, 69 * 16 + 8))
	_add_citadel_barrier(ysort, root, "CitadelBarrierWest", Vector2(16.0, 48.0), Vector2(82 * 16 + 8, 69 * 16 + 8))
	_add_citadel_barrier(ysort, root, "CitadelBarrierNorth", Vector2(64.0, 16.0), Vector2(101.5 * 16, 60 * 16))

	# Special Enemy Zone Guardians & Boss!
	_add_enemy_actor(ysort, root, "SwampSkull1", "res://Sprites/Actor/Monsters/Skull/SpriteSheet.png", Vector2(26 * 16, 58 * 16))
	_add_enemy_actor(ysort, root, "SwampSkull2", "res://Sprites/Actor/Monsters/Skull/SpriteSheet.png", Vector2(39 * 16, 57 * 16))
	_add_enemy_actor(ysort, root, "SwampReptile1", "res://resources/enemies/catalog/shadowfen_reptile.tres", Vector2(22 * 16, 67 * 16))
	_add_enemy_actor(ysort, root, "SwampReptile2", "res://resources/enemies/catalog/shadowfen_reptile.tres", Vector2(51 * 16, 69 * 16))
	_add_enemy_actor(ysort, root, "SwampSpider1", "res://Sprites/Actor/Monsters/SpiderRed/SpriteSheet.png", Vector2(40 * 16, 69 * 16))
	_add_enemy_actor(ysort, root, "SwampSpider2", "res://Sprites/Actor/Monsters/SpiderRed/SpriteSheet.png", Vector2(59 * 16, 72 * 16))
	_add_enemy_actor(ysort, root, "GauntletSpirit1", "res://Sprites/Actor/Monsters/Spirit/SpriteSheet.png", Vector2(64 * 16, 69 * 16))
	_add_enemy_actor(ysort, root, "CitadelGuardWest", "res://Sprites/Actor/Monsters/SkullBlue/SpriteSheet.png", Vector2(88 * 16, 67 * 16))
	_add_enemy_actor(ysort, root, "CitadelGuardEast", "res://Sprites/Actor/Monsters/Dragon/SpriteSheet.png", Vector2(106 * 16, 67 * 16))
	_add_enemy_actor(ysort, root, "CitadelWraith1", "res://Sprites/Actor/Monsters/Spirit/SpriteSheet.png", Vector2(97 * 16, 72 * 16))
	_add_boss_actor(ysort, root, "DemonCyclopBoss", "res://Sprites/Actor/Boss/DemonCyclop/Idle.png", Vector2i(50, 50), 5, Vector2(97 * 16 + 8, 67 * 16 + 8))


func _build_world_borders_and_flora(
	ground: TileMapLayer, details: TileMapLayer, cliffs: TileMapLayer,
	structs: TileMapLayer, overhead: TileMapLayer,
	biome_grid: Array, dirt_grid: Array, water_grid: Array, rng: RandomNumberGenerator
) -> void:
	# North Border (x: 0..127, y: 0..2)
	for x in range(0, MAP_W, 4):
		var b: int = biome_grid[1][x]
		if b == BIO_SAND:
			_place_tree_cluster_src(structs, overhead, SRC_DESERT, x, 0, 10, 4)
		elif b == BIO_DARK:
			_place_tree_cluster_src(structs, overhead, SRC_ABANDONED, x, 0, 0, 6)
		else:
			_place_tree_cluster(structs, overhead, x, 0, 0, 2)

	# South Border (x: 0..127, y: 80..82) - cursed dead trees & grey cliffs
	for x in range(0, MAP_W, 4):
		_place_tree_cluster_src(structs, overhead, SRC_NATURE, x, 80, 0, 5)

	# West Border (x: 0..3)
	for y in range(3, MAP_H - 3, 3):
		var b: int = biome_grid[y][1]
		if b == BIO_ASH:
			_place_tree_cluster_src(structs, overhead, SRC_NATURE, 0, y, 0, 5)
		else:
			_place_tree_cluster(structs, overhead, 0, y, 0, 2)

	# East Border (x: 124..127)
	for y in range(3, MAP_H - 3, 3):
		var b: int = biome_grid[y][125]
		if b == BIO_SAND:
			_place_tree_cluster_src(structs, overhead, SRC_DESERT, 124, y, 10, 7)
		else:
			_place_tree_cluster_src(structs, overhead, SRC_NATURE, 124, y, 16, 5)

	# Keep Oakvale's old south river bank framed nicely on the west side (x: 0..28, y: 48..50)
	# while leaving the South Road (34..36) and SE Shrine path (55..57) open into Zone 3!
	_place_small_tree(structs, overhead, 30, 48, 0)
	_place_small_tree(structs, overhead, 38, 48, 0)

	# Scattered flora / biome details
	var flora := [
		Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2), Vector2i(3, 2),
		Vector2i(5, 2), Vector2i(6, 2), Vector2i(7, 2)
	]
	var nature_flowers := [
		Vector2i(0, 11), Vector2i(1, 11), Vector2i(2, 11), Vector2i(3, 11), Vector2i(6, 11)
	]
	for y in range(4, MAP_H - 4):
		for x in range(4, MAP_W - 4):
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
			var b: int = biome_grid[y][x]
			var r := rng.randf()
			if b in [BIO_LIGHT, BIO_DARK]:
				if r < 0.08:
					details.set_cell(Vector2i(x, y), SRC_DETAIL, flora[rng.randi_range(0, flora.size() - 1)])
				elif b == BIO_LIGHT and r < 0.11:
					details.set_cell(Vector2i(x, y), SRC_NATURE, nature_flowers[rng.randi_range(0, nature_flowers.size() - 1)])
			elif b == BIO_SAND:
				if r < 0.04:
					details.set_cell(Vector2i(x, y), SRC_DETAIL, Vector2i(4, 0) if rng.randf() < 0.5 else Vector2i(5, 0))
			elif b == BIO_ASH:
				if r < 0.045:
					details.set_cell(Vector2i(x, y), SRC_DETAIL, Vector2i(0, 1) if rng.randf() < 0.7 else Vector2i(8, 0))


# ==============================================================================
# HELPERS
# ==============================================================================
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


func _pick_47_tile(
	n: bool, s: bool, w: bool, e: bool,
	nw: bool, ne: bool, sw: bool, se: bool,
	base_row: int, col_off: int = 0
) -> Vector2i:
	if n and s and w and e:
		if not nw and not se and ne and sw:
			return Vector2i(col_off + 9, base_row + 1)
		if not ne and not sw and nw and se:
			return Vector2i(col_off + 9, base_row)
		if not nw:
			return Vector2i(col_off + 6, base_row + 2)
		if not ne:
			return Vector2i(col_off + 5, base_row + 2)
		if not sw:
			return Vector2i(col_off + 6, base_row + 1)
		if not se:
			return Vector2i(col_off + 5, base_row + 1)
		return Vector2i(col_off + 1, base_row + 1)
	if not n and s and w and e: return Vector2i(col_off + 1, base_row)
	if n and not s and w and e: return Vector2i(col_off + 1, base_row + 2)
	if n and s and not w and e: return Vector2i(col_off + 0, base_row + 1)
	if n and s and w and not e: return Vector2i(col_off + 2, base_row + 1)
	if not n and s and not w and e: return Vector2i(col_off + 0, base_row)
	if not n and s and w and not e: return Vector2i(col_off + 2, base_row)
	if n and not s and not w and e: return Vector2i(col_off + 0, base_row + 2)
	if n and not s and w and not e: return Vector2i(col_off + 2, base_row + 2)
	if n and s and not w and not e: return Vector2i(col_off + 3, base_row + 1)
	if not n and s and not w and not e: return Vector2i(col_off + 3, base_row)
	if n and not s and not w and not e: return Vector2i(col_off + 3, base_row + 2)
	if not n and not s and w and e: return Vector2i(col_off + 1, base_row + 3)
	if not n and not s and not w and e: return Vector2i(col_off + 0, base_row + 3)
	if not n and not s and w and not e: return Vector2i(col_off + 2, base_row + 3)
	return Vector2i(col_off + 3, base_row + 3)


func _place_field_patch(layer: TileMapLayer, x0: int, y0: int, x1: int, y1: int, row_off: int) -> void:
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var ac := 1
			var ar := row_off + 1
			if x == x0: ac = 0
			elif x == x1: ac = 2
			if y == y0: ar = row_off
			elif y == y1: ar = row_off + 2
			layer.set_cell(Vector2i(x, y), SRC_FIELD, Vector2i(ac, ar))


func _place_bridge_v(water_layer: TileMapLayer, bridge_layer: TileMapLayer, x0: int, y0: int, y1: int, width: int) -> void:
	for y in range(y0, y1 + 1):
		for dx in width:
			var cell := Vector2i(x0 + dx, y)
			if water_layer.get_cell_source_id(cell) == SRC_WATER:
				water_layer.set_cell(cell, SRC_WATER, water_layer.get_cell_atlas_coords(cell), 1)
			var bcol := 1
			if width == 2: bcol = 0 if dx == 0 else 2
			elif dx == 0: bcol = 0
			elif dx == width - 1: bcol = 2
			bridge_layer.set_cell(cell, SRC_WATER, Vector2i(bcol, 12))


func _place_dock_south(water_layer: TileMapLayer, bridge_layer: TileMapLayer, x0: int, y0: int, x1: int, y1: int) -> void:
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var cell := Vector2i(x, y)
			if water_layer.get_cell_source_id(cell) == SRC_WATER:
				water_layer.set_cell(cell, SRC_WATER, water_layer.get_cell_atlas_coords(cell), 1)
			var bcol := 0 if x == x0 else (2 if x == x1 else 1)
			var brow := 14 if y == y1 - 1 else (15 if y == y1 else 12)
			bridge_layer.set_cell(cell, SRC_WATER, Vector2i(bcol, brow))


func _place_dock_north(water_layer: TileMapLayer, bridge_layer: TileMapLayer, x0: int, y0: int, x1: int, y1: int) -> void:
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var cell := Vector2i(x, y)
			if water_layer.get_cell_source_id(cell) == SRC_WATER:
				water_layer.set_cell(cell, SRC_WATER, water_layer.get_cell_atlas_coords(cell), 1)
			var bcol := 0 if x == x0 else (2 if x == x1 else 1)
			bridge_layer.set_cell(cell, SRC_WATER, Vector2i(bcol, 12 if y == y0 else 13))


func _set_cell_if_valid(layer: TileMapLayer, cell: Vector2i, src_id: int, ac: Vector2i, alt: int = 0) -> void:
	var src := layer.tile_set.get_source(src_id) as TileSetAtlasSource
	if src != null and src.has_tile(ac):
		layer.set_cell(cell, src_id, ac, alt)


func _place_cliff_plateau(
	ground: TileMapLayer,
	cliffs: TileMapLayer,
	x0: int,
	y0: int,
	x1: int,
	y1: int,
	stair_x: int,
	row_base: int = 5,
	custom_top_floor: Vector2i = Vector2i(-1, -1)
) -> void:
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var cell := Vector2i(x, y)
			if x == stair_x and y >= y1 - 2:
				if custom_top_floor.x >= 0:
					ground.set_cell(cell, SRC_FLOOR, custom_top_floor)
				else:
					ground.set_cell(cell, SRC_RELIEF, Vector2i(7, row_base + (y - (y1 - 2))))
				continue
			var ac := 1 if x == x0 else (3 if x == x1 else 2)
			var ar := row_base + 1
			if y == y0: ar = row_base
			elif y == y1: ar = row_base + 2
			if y == y0 or y == y1 or x == x0 or x == x1:
				cliffs.set_cell(cell, SRC_RELIEF, Vector2i(ac, ar))
			else:
				if custom_top_floor.x >= 0:
					ground.set_cell(cell, SRC_FLOOR, custom_top_floor)
				else:
					ground.set_cell(cell, SRC_RELIEF, Vector2i(2, row_base + 1))


func _place_building(structs: TileMapLayer, overhead: TileMapLayer, mx: int, my: int, ax: int, ay: int, w: int, h: int, overhead_rows: int) -> void:
	_place_building_src(structs, overhead, SRC_HOUSE, mx, my, ax, ay, w, h, overhead_rows)


func _place_building_src(structs: TileMapLayer, overhead: TileMapLayer, src_id: int, mx: int, my: int, ax: int, ay: int, w: int, h: int, overhead_rows: int) -> void:
	for dy in h:
		for dx in w:
			var target := overhead if dy < overhead_rows else structs
			_set_cell_if_valid(target, Vector2i(mx + dx, my + dy), src_id, Vector2i(ax + dx, ay + dy))


func _place_tower(structs: TileMapLayer, overhead: TileMapLayer, mx: int, my: int, ax: int, ay: int) -> void:
	_place_building_src(structs, overhead, SRC_TOWERS, mx, my, ax, ay, 2, 2, 1)


func _place_rect(layer: TileMapLayer, mx: int, my: int, ax: int, ay: int, w: int, h: int, src_id: int = SRC_HOUSE) -> void:
	for dy in h:
		for dx in w:
			_set_cell_if_valid(layer, Vector2i(mx + dx, my + dy), src_id, Vector2i(ax + dx, ay + dy))


func _place_tree_cluster(structs: TileMapLayer, overhead: TileMapLayer, mx: int, my: int, ax: int, ay: int) -> void:
	_place_tree_cluster_src(structs, overhead, SRC_NATURE, mx, my, ax, ay)


func _place_tree_cluster_src(structs: TileMapLayer, overhead: TileMapLayer, src_id: int, mx: int, my: int, ax: int, ay: int) -> void:
	for dy in 3:
		for dx in 4:
			var target := overhead if dy < 2 else structs
			_set_cell_if_valid(target, Vector2i(mx + dx, my + dy), src_id, Vector2i(ax + dx, ay + dy))


func _place_hero_tree(structs: TileMapLayer, overhead: TileMapLayer, mx: int, my: int, ax: int) -> void:
	for dy in 3:
		for dx in 3:
			var target := overhead if dy < 2 else structs
			_set_cell_if_valid(target, Vector2i(mx + dx, my + dy), SRC_NATURE, Vector2i(ax + dx, 18 + dy))


func _place_small_tree(structs: TileMapLayer, overhead: TileMapLayer, mx: int, my: int, ax: int) -> void:
	_place_small_tree_src(structs, overhead, SRC_NATURE, mx, my, ax, 0)


func _place_small_tree_src(structs: TileMapLayer, overhead: TileMapLayer, src_id: int, mx: int, my: int, ax: int, ay: int) -> void:
	for dy in 2:
		for dx in 2:
			var target := overhead if dy == 0 else structs
			_set_cell_if_valid(target, Vector2i(mx + dx, my + dy), src_id, Vector2i(ax + dx, ay + dy))


func _place_oakvale_npcs(ysort: Node2D, owner_node: Node) -> void:
	var npc_scene := load("res://scenes/world/npc.tscn") as PackedScene
	if npc_scene == null:
		return
	var npc_defs := [
		{
			"node_name": "ElderRowan",
			"npc_id": &"elder_rowan",
			"display_name": "Elder Rowan",
			"idle": "res://Sprites/Actor/Characters/OldMan/SeparateAnim/Idle.png",
			"face": "res://Sprites/Actor/Characters/OldMan/Faceset.png",
			"pos": Vector2(36 * 16 + 8, 17 * 16 + 8),
		},
		{
			"node_name": "MasterKaito",
			"npc_id": &"master_kaito",
			"display_name": "Master Kaito",
			"idle": "res://Sprites/Actor/Characters/Master/SeparateAnim/Idle.png",
			"face": "res://Sprites/Actor/Characters/Master/Faceset.png",
			"pos": Vector2(53 * 16 + 8, 18 * 16 + 8),
		},
		{
			"node_name": "MerchantMira",
			"npc_id": &"merchant_mira",
			"display_name": "Merchant Mira",
			"idle": "res://Sprites/Actor/Characters/Villager/SeparateAnim/Idle.png",
			"face": "res://Sprites/Actor/Characters/Villager/Faceset.png",
			"pos": Vector2(28 * 16 + 8, 21 * 16 + 8),
		},
		{
			"node_name": "PriestessLyra",
			"npc_id": &"priestess_lyra",
			"display_name": "Priestess Lyra",
			"idle": "res://Sprites/Actor/Characters/Princess/SeparateAnim/Idle.png",
			"face": "res://Sprites/Actor/Characters/Princess/Faceset.png",
			"pos": Vector2(60 * 16 + 8, 45 * 16 + 8),
		},
		{
			"node_name": "CaptainVance",
			"npc_id": &"captain_vance",
			"display_name": "Captain Vance",
			"idle": "res://Sprites/Actor/Characters/Knight/SeparateAnim/Idle.png",
			"face": "res://Sprites/Actor/Characters/Knight/Faceset.png",
			"pos": Vector2(65 * 16 + 8, 24 * 16 + 8),
		},
	]
	for cfg: Dictionary in npc_defs:
		var npc := npc_scene.instantiate()
		npc.name = str(cfg["node_name"])
		npc.position = cfg["pos"]
		npc.set("npc_id", cfg["npc_id"])
		npc.set("display_name", str(cfg["display_name"]))
		npc.set("idle_texture", load(str(cfg["idle"])))
		npc.set("portrait_texture", load(str(cfg["face"])))
		ysort.add_child(npc)
		npc.owner = owner_node


func _add_animated_strip(parent: Node2D, owner_node: Node, node_name: String, tex_path: String, frame_count: int, fps: float, pos: Vector2) -> void:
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


const ENEMY_PRESET_MAP := {
	"res://Sprites/Actor/Monsters/Slime/Slime.png": "res://resources/enemies/catalog/slime.tres",
	"res://Sprites/Actor/Monsters/Slime2/Slime2.png": "res://resources/enemies/catalog/slime2.tres",
	"res://Sprites/Actor/Monsters/Cyclope/SpriteSheet.png": "res://resources/enemies/catalog/cyclope_ruins.tres",
	"res://Sprites/Actor/Monsters/Mushroom/mushroom.png": "res://resources/enemies/catalog/mushroom.tres",
	"res://Sprites/Actor/Monsters/Snake/Snake.png": "res://resources/enemies/catalog/snake.tres",
	"res://Sprites/Actor/Monsters/Lizard/Lizard.png": "res://resources/enemies/catalog/lizard.tres",
	"res://Sprites/Actor/Monsters/Cyclope2/SpriteSheet.png": "res://resources/enemies/catalog/cyclope_desert.tres",
	"res://Sprites/Actor/Monsters/DragonYellow/SpriteSheet.png": "res://resources/enemies/catalog/desert_dragon.tres",
	"res://Sprites/Actor/Monsters/Skull/SpriteSheet.png": "res://resources/enemies/catalog/skull.tres",
	"res://Sprites/Actor/Monsters/SpiderRed/SpriteSheet.png": "res://resources/enemies/catalog/spider_red.tres",
	"res://Sprites/Actor/Monsters/Spirit/SpriteSheet.png": "res://resources/enemies/catalog/spirit.tres",
	"res://Sprites/Actor/Monsters/SkullBlue/SpriteSheet.png": "res://resources/enemies/catalog/skull_blue.tres",
	"res://Sprites/Actor/Monsters/Dragon/SpriteSheet.png": "res://resources/enemies/catalog/dragon_citadel.tres",
	"res://Sprites/Actor/Monsters/BlueBat/SpriteSheet.png": "res://resources/enemies/catalog/darkwood_bat.tres",
	"res://Sprites/Actor/Monsters/Bamboo/SpriteSheet.png": "res://resources/enemies/catalog/darkwood_bamboo.tres",
	"res://Sprites/Actor/Monsters/Flam/SpriteSheet.png": "res://resources/enemies/catalog/desert_flam.tres",
	"res://Sprites/Actor/Monsters/Reptile/Reptile.png": "res://resources/enemies/catalog/shadowfen_reptile.tres",
	"res://Sprites/Actor/Boss/DemonCyclop/Idle.png": "res://resources/enemies/catalog/demon_cyclop_boss.tres",
}


func _add_enemy_actor(parent: Node2D, owner_node: Node, node_name: String, tex_or_data_path: String, pos: Vector2) -> void:
	var enemy_scene := load("res://scenes/enemies/enemy.tscn") as PackedScene
	var data_path: String = ENEMY_PRESET_MAP.get(tex_or_data_path, tex_or_data_path)
	var ed := load(data_path) as Resource
	if enemy_scene == null or ed == null:
		return
	var enemy := enemy_scene.instantiate()
	enemy.name = node_name
	enemy.position = pos
	enemy.set("enemy_data", ed)
	parent.add_child(enemy)
	enemy.owner = owner_node


func _add_boss_actor(parent: Node2D, owner_node: Node, node_name: String, tex_path: String, _frame_size: Vector2i, _frames: int, pos: Vector2) -> void:
	_add_enemy_actor(parent, owner_node, node_name, tex_path, pos)


func _add_treasure_chest(
	parent: Node2D, owner_node: Node, node_name: String, chest_id: String,
	is_big: bool, gold_reward: int, item_paths: Array, item_qtys: Array, pos: Vector2
) -> void:
	var scene := load("res://scenes/world/treasure_chest.tscn") as PackedScene
	if scene == null:
		return
	var chest := scene.instantiate()
	chest.name = node_name
	chest.position = pos
	chest.set("chest_id", chest_id)
	chest.set("is_big", is_big)
	chest.set("gold_reward", gold_reward)
	var items: Array[ItemData] = []
	for p: String in item_paths:
		var item := load(p) as ItemData
		if item:
			items.append(item)
	var qtys: Array[int] = []
	for q in item_qtys:
		qtys.append(int(q))
	chest.set("item_rewards", items)
	chest.set("item_quantities", qtys)
	parent.add_child(chest)
	chest.owner = owner_node


func _add_seal_shrine(
	parent: Node2D, owner_node: Node, node_name: String, seal_id: StringName,
	shrine_name: String, guardians: PackedStringArray, reward_exp: float,
	reward_gold: int, spell_name: String, pos: Vector2
) -> void:
	var scene := load("res://scenes/world/seal_shrine.tscn") as PackedScene
	if scene == null:
		return
	var shrine := scene.instantiate()
	shrine.name = node_name
	shrine.position = pos
	shrine.set("seal_id", seal_id)
	shrine.set("shrine_name", shrine_name)
	shrine.set("required_guardians", guardians)
	shrine.set("reward_exp", reward_exp)
	shrine.set("reward_gold", reward_gold)
	shrine.set("unlocked_spell_name", spell_name)
	parent.add_child(shrine)
	shrine.owner = owner_node


func _add_citadel_barrier(parent: Node2D, owner_node: Node, node_name: String, size_px: Vector2, pos: Vector2) -> void:
	var scene := load("res://scenes/world/citadel_barrier.tscn") as PackedScene
	if scene == null:
		return
	var barrier := scene.instantiate()
	barrier.name = node_name
	barrier.position = pos
	barrier.set("barrier_size", size_px)
	parent.add_child(barrier)
	barrier.owner = owner_node


func _add_scene_portal(
	parent: Node2D,
	owner_node: Node,
	node_name: String,
	target_scene: String,
	label_text: String,
	town_return_pos: Vector2,
	pos: Vector2
) -> void:
	var scene := load("res://scenes/world/portal.tscn") as PackedScene
	if scene == null:
		return
	var portal := scene.instantiate()
	portal.name = node_name
	portal.position = pos
	portal.set("target_scene_path", target_scene)
	portal.set("portal_label", label_text)
	portal.set("return_pos_in_town", town_return_pos)
	parent.add_child(portal)
	portal.owner = owner_node


func _place_living_world_details(structs: TileMapLayer, ysort: Node2D, owner_node: Node) -> void:
	# Desert gate wooden signpost tile (other 3 signpost tiles already placed per biome)
	structs.set_cell(Vector2i(88, 23), SRC_ELEMENT, Vector2i(0, 2))

	var sign_scene := load("res://scenes/world/signpost.tscn") as PackedScene
	if sign_scene:
		var signs := [
			{
				"name": "TownSquareSign",
				"pos": Vector2(33 * 16 + 8, 28 * 16 + 8),
				"title": "Oakvale Town Crossroads",
				"lines": PackedStringArray([
					"North: Town Hall (Elder Rowan) & Oakvale Dojo (Master Kaito).",
					"West: Oakvale Outfitters (Merchant Mira) & Bakery.",
					"East: East Gate -> Darkwood Ruins & Sunscorched Desert.",
					"South: River Crossing -> Priestess Lyra & Shadowfen Swamp.",
				]),
			},
			{
				"name": "EastGateSign",
				"pos": Vector2(67 * 16 + 8, 23 * 16 + 8),
				"title": "East Gate Warning",
				"lines": PackedStringArray([
					"Ahead lie the overgrown Darkwood Ruins.",
					"Defeat the Ruins Cyclops to cleanse the Darkwood Seal Shrine at (77, 23), or continue east toward the Sunscorched Desert.",
				]),
			},
			{
				"name": "DesertTrailSign",
				"pos": Vector2(88 * 16 + 8, 23 * 16 + 8),
				"title": "Sunscorched Desert Trail",
				"lines": PackedStringArray([
					"Northeast: Sandstone Bandit Keep & Sun Seal Shrine guarded by the Desert Dragon.",
					"Travel south past the Oasis to reach the eastern cliff approach above the Demon Citadel.",
				]),
			},
			{
				"name": "ShadowfenSign",
				"pos": Vector2(37 * 16 + 8, 52 * 16 + 8),
				"title": "Shadowfen Marsh Marker",
				"lines": PackedStringArray([
					"Cross the timber bridges carefully over Shadowfen's cursed mire.",
					"Follow the gauntlet east to cleanse the Spirit Seal Shrine and confront the Demon Cyclops.",
				]),
			},
		]
		for cfg: Dictionary in signs:
			var sign_node := sign_scene.instantiate()
			sign_node.name = str(cfg["name"])
			sign_node.position = cfg["pos"]
			sign_node.set("sign_title", str(cfg["title"]))
			sign_node.set("sign_lines", cfg["lines"])
			ysort.add_child(sign_node)
			sign_node.owner = owner_node

	var animal_scene := load("res://scenes/world/town_animal.tscn") as PackedScene
	if animal_scene:
		var animals := [
			{
				"name": "OakvaleCat",
				"tex": "res://Sprites/Actor/Animals/Cat/SpriteSheet.png",
				"pos": Vector2(25 * 16 + 8, 21 * 16 + 8),
				"speed": 15.0,
				"hop": 1.4,
			},
			{
				"name": "OakvaleDog",
				"tex": "res://Sprites/Actor/Animals/Dog/SpriteSheet.png",
				"pos": Vector2(31 * 16 + 8, 25 * 16 + 8),
				"speed": 19.0,
				"hop": 1.8,
			},
			{
				"name": "FarmCow",
				"tex": "res://Sprites/Actor/Animals/Cow/SpriteSheetWhite.png",
				"pos": Vector2(10 * 16 + 8, 24 * 16 + 8),
				"speed": 10.0,
				"hop": 0.7,
			},
			{
				"name": "BakeryChicken1",
				"tex": "res://Sprites/Actor/Animals/Chicken/SpriteSheetWhite.png",
				"pos": Vector2(20 * 16 + 8, 22 * 16 + 8),
				"speed": 17.0,
				"hop": 2.0,
			},
			{
				"name": "BakeryChicken2",
				"tex": "res://Sprites/Actor/Animals/Chicken/SpriteSheetBrown.png",
				"pos": Vector2(21 * 16 + 8, 24 * 16 + 8),
				"speed": 16.0,
				"hop": 2.0,
			},
			{
				"name": "DojoCat",
				"tex": "res://Sprites/Actor/Animals/Cat/SpriteSheet.png",
				"pos": Vector2(49 * 16 + 8, 21 * 16 + 8),
				"speed": 14.0,
				"hop": 1.4,
			},
		]
		for cfg: Dictionary in animals:
			var animal := animal_scene.instantiate()
			animal.name = str(cfg["name"])
			animal.position = cfg["pos"]
			animal.set("sprite_sheet", load(str(cfg["tex"])))
			animal.set("move_speed", float(cfg["speed"]))
			animal.set("hop_amplitude", float(cfg["hop"]))
			ysort.add_child(animal)
			animal.owner = owner_node

	var particle_script := load("res://scenes/fx/ambient_particles.gd") as Script
	if particle_script:
		var emitters := [
			{ "name": "OakvaleLeaves", "kind": "leaf", "pos": Vector2(34 * 16, 24 * 16), "size": Vector2(680, 480), "count": 18 },
			{ "name": "DarkwoodSpores", "kind": "spore", "pos": Vector2(76 * 16, 26 * 16), "size": Vector2(360, 440), "count": 16 },
			{ "name": "DesertSparks", "kind": "spark", "pos": Vector2(104 * 16, 25 * 16), "size": Vector2(540, 480), "count": 16 },
			{ "name": "ShadowfenAsh", "kind": "ash", "pos": Vector2(72 * 16, 66 * 16), "size": Vector2(800, 360), "count": 18 },
			{ "name": "BakerySmoke", "kind": "smoke", "pos": Vector2(23.5 * 16, 19.0 * 16), "size": Vector2(18, 22), "count": 6 },
			{ "name": "CampfireSmoke", "kind": "smoke", "pos": Vector2(14.5 * 16, 9.6 * 16), "size": Vector2(16, 18), "count": 5 },
		]
		for cfg: Dictionary in emitters:
			var em := Node2D.new()
			em.name = str(cfg["name"])
			em.position = cfg["pos"]
			em.set_script(particle_script)
			em.set("effect_kind", str(cfg["kind"]))
			em.set("area_size", cfg["size"])
			em.set("particle_count", int(cfg["count"]))
			owner_node.add_child(em)
			em.owner = owner_node
