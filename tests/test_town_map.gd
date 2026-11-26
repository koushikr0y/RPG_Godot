extends SceneTree
## Headless verification for res://tiles/world_tileset.tres and res://scenes/town/town.tscn.
## Run: godot --headless --path . --script res://tests/test_town_map.gd

var failed := 0


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		failed += 1
		push_error("ASSERT FAILED: %s" % msg)


func _initialize() -> void:
	var ts := load("res://tiles/world_tileset.tres") as TileSet
	_assert(ts != null, "world_tileset.tres failed to load")
	if ts != null:
		_assert(ts.tile_size == Vector2i(16, 16), "tile_size must be 16x16")
		_assert(ts.get_physics_layers_count() >= 1, "physics layer 0 missing")
		_assert(ts.get_physics_layer_collision_layer(0) == 1, "physics layer 0 must target World (bit 1)")
		_assert(ts.get_custom_data_layers_count() >= 2, "custom data layers missing")

	var scene := load("res://scenes/town/town.tscn") as PackedScene
	_assert(scene != null, "town.tscn failed to load")
	var town := scene.instantiate() if scene else null
	_assert(town != null, "town.tscn failed to instantiate")
	if town == null:
		print("Results: %d failed" % failed)
		quit(1)
		return

	root.add_child(town)
	await process_frame

	var ground := town.get_node_or_null("Ground") as TileMapLayer
	var details := town.get_node_or_null("GroundDetails") as TileMapLayer
	var water := town.get_node_or_null("Water") as TileMapLayer
	var bridges := town.get_node_or_null("Bridges") as TileMapLayer
	var cliffs := town.get_node_or_null("CliffsAndWalls") as TileMapLayer
	var structs := town.get_node_or_null("WorldYSort/StructuresBase") as TileMapLayer
	var overhead := town.get_node_or_null("Overhead") as TileMapLayer
	var player := town.get_node_or_null("WorldYSort/Player") as CharacterBody2D

	for layer in [ground, details, water, bridges, cliffs, structs, overhead]:
		_assert(layer != null, "Missing required TileMapLayer")

	_assert(player != null, "Player not instanced under WorldYSort/Player")
	if player:
		var cam := player.get_node_or_null("Camera2D") as Camera2D
		_assert(cam != null, "Player Camera2D missing")
		if cam:
			_assert(cam.limit_right == 72 * 16, "Camera2D limit_right mismatch")
			_assert(cam.limit_bottom == 52 * 16, "Camera2D limit_bottom mismatch")

	# Check player spawn cell (35, 29) is open and walkable
	var spawn_cell := Vector2i(35, 29)
	_assert(ground.get_cell_source_id(spawn_cell) != -1, "Spawn cell has no ground tile")
	_assert(water.get_cell_source_id(spawn_cell) == -1, "Spawn cell blocked by water")
	_assert(cliffs.get_cell_source_id(spawn_cell) == -1, "Spawn cell blocked by cliff")
	_assert(structs.get_cell_source_id(spawn_cell) == -1, "Spawn cell blocked by structure")

	# Check river bridges are walkable (Water alt=1 has 0 collision polygons)
	for bridge_cell: Vector2i in [Vector2i(35, 38), Vector2i(55, 39)]:
		_assert(bridges.get_cell_source_id(bridge_cell) != -1, "Bridge tile missing at %s" % bridge_cell)
		var wdata := water.get_cell_tile_data(bridge_cell)
		_assert(wdata != null, "Water under bridge missing at %s" % bridge_cell)
		if wdata:
			_assert(wdata.get_collision_polygons_count(0) == 0, "Water under bridge still has collision at %s" % bridge_cell)

	# Check open water cell has collision
	var open_water := water.get_cell_tile_data(Vector2i(15, 39))
	_assert(open_water != null and open_water.get_collision_polygons_count(0) > 0, "Open water missing collision")

	# Check solid building & tree trunk have collision
	var town_hall_wall := structs.get_cell_tile_data(Vector2i(34, 15))
	_assert(town_hall_wall != null and town_hall_wall.get_collision_polygons_count(0) > 0, "Town Hall wall missing collision")
	var tree_base := structs.get_cell_tile_data(Vector2i(24, 29))
	_assert(tree_base != null and tree_base.get_collision_polygons_count(0) > 0, "Hero tree trunk missing collision")

	# Check cliff edge has collision, stairs are walkable
	var cliff_edge := cliffs.get_cell_tile_data(Vector2i(30, 9))
	_assert(cliff_edge != null and cliff_edge.get_collision_polygons_count(0) > 0, "Cliff edge missing collision")
	_assert(cliffs.get_cell_source_id(Vector2i(35, 9)) == -1, "Cliff stair cell should not be in CliffsAndWalls")

	print("Results: %d failed" % failed)
	quit(1 if failed > 0 else 0)
