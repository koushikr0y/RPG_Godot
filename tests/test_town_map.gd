extends SceneTree
## Headless verification for the extended multi-biome RPG world (128x84).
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
		_assert(ts.get_source_count() >= 13, "expected all 13 tileset sources")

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
	var water := town.get_node_or_null("Water") as TileMapLayer
	var bridges := town.get_node_or_null("Bridges") as TileMapLayer
	var cliffs := town.get_node_or_null("CliffsAndWalls") as TileMapLayer
	var structs := town.get_node_or_null("WorldYSort/StructuresBase") as TileMapLayer
	var player := town.get_node_or_null("WorldYSort/Player") as CharacterBody2D

	_assert(player != null, "Player missing")
	if player:
		var cam := player.get_node_or_null("Camera2D") as Camera2D
		_assert(cam != null, "Player Camera2D missing")
		if cam:
			_assert(cam.limit_right == 128 * 16, "Camera2D limit_right mismatch")
			_assert(cam.limit_bottom == 84 * 16, "Camera2D limit_bottom mismatch")

	# Check walkable roads connecting Town -> Enemy Zone -> Special Enemy Zone
	for walk_cell: Vector2i in [
		Vector2i(35, 29), # Oakvale Spawn
		Vector2i(67, 25), # East Gate into Darkwood Enemy Zone
		Vector2i(77, 25), # Darkwood Ruins Courtyard
		Vector2i(95, 25), # Desert Bazaar Road
		Vector2i(102, 48), # Desert to Special Enemy Zone road
		Vector2i(35, 52), # South Road into Shadowfen
		Vector2i(82, 69), # Approach into Demon Citadel Boss Arena
		Vector2i(97, 67), # Center of Demon Citadel Boss Arena
	]:
		_assert(ground.get_cell_source_id(walk_cell) != -1, "Missing ground at %s" % walk_cell)
		_assert(water.get_cell_source_id(walk_cell) == -1, "Blocked by water at %s" % walk_cell)
		_assert(cliffs.get_cell_source_id(walk_cell) == -1, "Blocked by cliff at %s" % walk_cell)
		_assert(structs.get_cell_source_id(walk_cell) == -1, "Blocked by structure at %s" % walk_cell)

	# Check bridges over Blue River AND Purple Swamp
	for bridge_cell: Vector2i in [Vector2i(35, 38), Vector2i(55, 39), Vector2i(35, 64), Vector2i(55, 65)]:
		_assert(bridges.get_cell_source_id(bridge_cell) != -1, "Bridge tile missing at %s" % bridge_cell)
		var wdata := water.get_cell_tile_data(bridge_cell)
		_assert(wdata != null and wdata.get_collision_polygons_count(0) == 0, "Water under bridge has collision at %s" % bridge_cell)

	# Check enemy & boss actors and HUD exist
	_assert(town.get_node_or_null("WorldYSort/RuinsSlime1") != null, "Enemy zone actor missing")
	_assert(town.get_node_or_null("WorldYSort/DesertDragon1") != null, "Desert enemy actor missing")
	_assert(town.get_node_or_null("WorldYSort/DemonCyclopBoss") != null, "Special enemy zone boss missing")
	_assert(town.get_node_or_null("HUD") != null, "HUD missing from Town scene")

	print("Results: %d failed" % failed)
	quit(1 if failed > 0 else 0)
