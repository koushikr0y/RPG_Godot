extends Control
## Custom pixel-art World Map canvas rendering the 128x84 Oakvale realm from live
## Town tilemap data (with biome fallback when standalone) plus real-time player,
## NPC, Shrine, Chest, Barrier, and Boss pins.

signal landmark_hovered(info_text: String)

const MAP_W := 128
const MAP_H := 84
const TILE_PX := 16.0

const STATIC_CHESTS := [
	["Oakvale Outskirts Chest", "oakvale_outskirts_chest", Vector2(58.5 * 16.0, 29.5 * 16.0)],
	["Darkwood Cabin Chest", "darkwood_cabin_chest", Vector2(72.5 * 16.0, 35.5 * 16.0)],
	["Darkwood Ruin Chest", "darkwood_ruin_chest", Vector2(76.5 * 16.0, 37.5 * 16.0)],
	["Desert Keep Chest", "desert_keep_chest", Vector2(113.5 * 16.0, 13.5 * 16.0)],
	["Citadel West Chest", "citadel_chest_west", Vector2(96.5 * 16.0, 62.5 * 16.0)],
	["Citadel East Chest", "citadel_chest_east", Vector2(98.5 * 16.0, 62.5 * 16.0)],
]

const STATIC_SHRINES := [
	["Darkwood Seal Shrine", &"darkwood", Vector2(77.5 * 16.0, 23.5 * 16.0)],
	["Sun Seal Shrine", &"desert", Vector2(115.5 * 16.0, 13.5 * 16.0)],
	["Spirit Seal Shrine", &"shadowfen", Vector2(67.5 * 16.0, 69.5 * 16.0)],
]

const STATIC_NPCS := [
	["Elder Rowan (Town Hall)", Vector2(36.5 * 16.0, 17.5 * 16.0)],
	["Master Kaito (Dojo)", Vector2(53.5 * 16.0, 18.5 * 16.0)],
	["Merchant Mira (Shop)", Vector2(28.5 * 16.0, 21.5 * 16.0)],
	["Priestess Lyra (Shrine)", Vector2(60.5 * 16.0, 45.5 * 16.0)],
	["Captain Vance (East Gate)", Vector2(65.5 * 16.0, 24.5 * 16.0)],
]

var _terrain_tex: Texture2D = null
var _pulse_time: float = 0.0
var _markers: Array[Dictionary] = []
var _hovered_label: String = ""


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_PASS
	mouse_exited.connect(_on_mouse_exited)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_pulse_time += delta
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_update_hover((event as InputEventMouseMotion).position)
	elif event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
		_update_hover((event as InputEventScreenTouch).position)
		accept_event()
	elif event is InputEventMouseButton and (event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		_update_hover((event as InputEventMouseButton).position)
		accept_event()


func _on_mouse_exited() -> void:
	if not _hovered_label.is_empty():
		_hovered_label = ""
		landmark_hovered.emit("")


func refresh_map() -> void:
	if _terrain_tex == null:
		_build_terrain_texture()
	_rebuild_markers()
	queue_redraw()


func _find_town_root() -> Node:
	var player := get_tree().get_first_node_in_group("player") if get_tree() else null
	if player:
		var cur := player.get_parent()
		while cur:
			if cur.get_node_or_null("Ground") != null:
				return cur
			cur = cur.get_parent()
	return null


func _build_terrain_texture() -> void:
	var img := Image.create(MAP_W, MAP_H, false, Image.FORMAT_RGBA8)
	var town := _find_town_root()
	var ground := town.get_node_or_null("Ground") as TileMapLayer if town else null
	var water := town.get_node_or_null("Water") as TileMapLayer if town else null
	var bridges := town.get_node_or_null("Bridges") as TileMapLayer if town else null
	var cliffs := town.get_node_or_null("CliffsAndWalls") as TileMapLayer if town else null
	var structs := town.get_node_or_null("WorldYSort/StructuresBase") as TileMapLayer if town else null

	for y in MAP_H:
		for x in MAP_W:
			var c := _biome_base_color(x, y)
			var cell := Vector2i(x, y)
			if ground and ground.get_cell_source_id(cell) != -1:
				var td := ground.get_cell_tile_data(cell)
				if td:
					var ttype := str(td.get_custom_data("terrain_type"))
					if ttype in ["dirt", "path", "cobble", "road", "sand_path"]:
						c = c.lightened(0.24)
					elif x >= 83 and x <= 111 and y >= 60 and y <= 74:
						c = Color(0.28, 0.22, 0.30, 1.0)
			if water and water.get_cell_source_id(cell) != -1:
				c = Color(0.42, 0.18, 0.56, 1.0) if y >= 52 else Color(0.18, 0.48, 0.76, 1.0)
			elif water == null:
				if y >= 36 and y <= 40 and x < 67:
					c = Color(0.18, 0.48, 0.76, 1.0)
				elif y >= 62 and y <= 66 and x < 79:
					c = Color(0.42, 0.18, 0.56, 1.0)

			if bridges and bridges.get_cell_source_id(cell) != -1:
				c = Color(0.76, 0.56, 0.32, 1.0)
			elif cliffs and cliffs.get_cell_source_id(cell) != -1:
				c = Color(0.62, 0.48, 0.32, 1.0) if (x >= 84 and y < 52) else Color(0.26, 0.24, 0.28, 1.0)
			elif structs and structs.get_cell_source_id(cell) != -1:
				if x < 66 and y < 50:
					c = Color(0.64, 0.38, 0.22, 1.0)
				elif x < 84 and y < 52:
					c = Color(0.28, 0.36, 0.28, 1.0)
				elif x >= 84 and y < 52:
					c = Color(0.78, 0.56, 0.30, 1.0)
				else:
					c = Color(0.42, 0.24, 0.44, 1.0)

			img.set_pixel(x, y, c)

	_terrain_tex = ImageTexture.create_from_image(img)


func _biome_base_color(x: int, y: int) -> Color:
	if y >= 52:
		if x >= 80:
			return Color(0.19, 0.14, 0.22, 1.0)
		return Color(0.24, 0.18, 0.28, 1.0)
	if x >= 84:
		return Color(0.74, 0.61, 0.36, 1.0)
	if x >= 66:
		return Color(0.24, 0.35, 0.24, 1.0)
	return Color(0.36, 0.55, 0.29, 1.0)


func _rebuild_markers() -> void:
	_markers.clear()
	var qm := get_node_or_null("/root/QuestManager")
	var town := _find_town_root()

	for cdef: Array in STATIC_CHESTS:
		var opened: bool = qm != null and qm.has_method("is_chest_opened") and qm.is_chest_opened(str(cdef[1]))
		_markers.append({
			"kind": "chest",
			"label": "%s (%s)" % [str(cdef[0]), "Opened" if opened else "Unopened"],
			"world_pos": cdef[2],
			"active": not opened,
		})

	for ndef: Array in STATIC_NPCS:
		_markers.append({
			"kind": "npc",
			"label": str(ndef[0]),
			"world_pos": ndef[1],
			"active": true,
		})

	for sdef: Array in STATIC_SHRINES:
		var sid: StringName = sdef[1]
		var cleansed: bool = qm != null and qm.has_method("is_seal_cleansed") and qm.is_seal_cleansed(sid)
		_markers.append({
			"kind": "shrine",
			"label": "%s — %s" % [str(sdef[0]), "Cleansed" if cleansed else "Corrupted"],
			"world_pos": sdef[2],
			"active": cleansed,
		})

	var boss_dead: bool = qm != null and qm.has_method("is_boss_defeated") and qm.is_boss_defeated(&"demon_cyclop")
	var boss_pos := Vector2(97.5 * TILE_PX, 67.5 * TILE_PX)
	if town:
		var boss_node := town.get_node_or_null("WorldYSort/DemonCyclopBoss") as Node2D
		if boss_node:
			boss_pos = boss_node.global_position
	var unsealed: bool = qm != null and qm.has_method("is_citadel_unsealed") and qm.is_citadel_unsealed()
	_markers.append({
		"kind": "boss",
		"label": "Demon Cyclops (%s)" % ("Defeated" if boss_dead else ("Citadel Unsealed" if unsealed else "Sealed — Cleanse 3 Shrines")),
		"world_pos": boss_pos,
		"active": not boss_dead,
	})


func _world_to_canvas(world_pos: Vector2) -> Vector2:
	var nx := clampf(world_pos.x / (float(MAP_W) * TILE_PX), 0.0, 1.0)
	var ny := clampf(world_pos.y / (float(MAP_H) * TILE_PX), 0.0, 1.0)
	return Vector2(nx * size.x, ny * size.y)


func _update_hover(mouse_pos: Vector2) -> void:
	var best_label := ""
	var best_dist := 14.0
	for m: Dictionary in _markers:
		var p := _world_to_canvas(m["world_pos"] as Vector2)
		var d := p.distance_to(mouse_pos)
		if d < best_dist:
			best_dist = d
			best_label = str(m["label"])
	var player := get_tree().get_first_node_in_group("player") as Node2D if get_tree() else null
	if player:
		var pp := _world_to_canvas(player.global_position)
		if pp.distance_to(mouse_pos) < best_dist:
			best_label = "You (Oakvale Ranger)"
	if best_label != _hovered_label:
		_hovered_label = best_label
		landmark_hovered.emit(_hovered_label)


func _draw() -> void:
	if size.x <= 4.0 or size.y <= 4.0:
		return
	if _terrain_tex:
		draw_texture_rect(_terrain_tex, Rect2(Vector2.ZERO, size), false)
	else:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.24, 0.34, 0.24, 1.0))

	# Map frame border
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.16, 0.10, 0.06, 0.9), false, 2.0)

	# Zone captions
	var font := get_theme_default_font()
	if font:
		var labels := [
			["OAKVALE", Vector2(0.24, 0.11)],
			["DARKWOOD", Vector2(0.58, 0.11)],
			["SUNSCORCHED DESERT", Vector2(0.82, 0.11)],
			["SHADOWFEN", Vector2(0.24, 0.92)],
			["DEMON CITADEL", Vector2(0.76, 0.92)],
		]
		for item: Array in labels:
			var pt := Vector2((item[1] as Vector2).x * size.x, (item[1] as Vector2).y * size.y)
			draw_string(font, pt + Vector2(-28.0, 1.0), str(item[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.05, 0.03, 0.02, 0.85))
			draw_string(font, pt + Vector2(-29.0, 0.0), str(item[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1.0, 0.95, 0.84, 0.88))

	var pulse := 0.5 + 0.5 * sin(_pulse_time * 4.2)

	for m: Dictionary in _markers:
		var p := _world_to_canvas(m["world_pos"] as Vector2)
		var kind := str(m["kind"])
		var active := bool(m["active"])
		match kind:
			"chest":
				var col := Color(1.0, 0.86, 0.25, 1.0) if active else Color(0.55, 0.52, 0.48, 0.6)
				draw_rect(Rect2(p - Vector2(3, 3), Vector2(6, 6)), Color(0.1, 0.06, 0.04, 0.95))
				draw_rect(Rect2(p - Vector2(2, 2), Vector2(4, 4)), col)
			"npc":
				var col := Color(0.40, 0.92, 1.0, 1.0)
				_draw_diamond(p, 4.5, Color(0.08, 0.06, 0.05, 0.95))
				_draw_diamond(p, 3.2, col)
			"shrine":
				var col := Color(0.35, 0.96, 0.58, 1.0) if active else Color(0.96, 0.32, 0.62, 0.85 + 0.15 * pulse)
				_draw_diamond(p, 7.0, Color(0.08, 0.04, 0.06, 0.95))
				_draw_diamond(p, 5.2, col)
			"boss":
				var col := Color(1.0, 0.28 + 0.2 * pulse, 0.28, 1.0) if active else Color(0.52, 0.54, 0.58, 0.75)
				draw_circle(p, 7.2, Color(0.10, 0.04, 0.04, 0.95))
				draw_circle(p, 5.2, col)

	# Player marker
	var player := get_tree().get_first_node_in_group("player") as Node2D if get_tree() else null
	if player:
		var pp := _world_to_canvas(player.global_position)
		var ring_r := 6.5 + 2.5 * pulse
		draw_arc(pp, ring_r, 0.0, TAU, 20, Color(1.0, 0.95, 0.52, 0.55 + 0.35 * pulse), 1.5)
		_draw_diamond(pp, 5.5, Color(0.1, 0.06, 0.04, 1.0))
		_draw_diamond(pp, 4.0, Color(1.0, 0.96, 0.42, 1.0))


func _draw_diamond(center: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array([
		center + Vector2(0.0, -r),
		center + Vector2(r, 0.0),
		center + Vector2(0.0, r),
		center + Vector2(-r, 0.0),
	])
	draw_colored_polygon(pts, col)
