@tool
extends SceneTree
## Generates res://scenes/ui/title_diorama.tscn — an authentic 16x16 pixel-art
## panoramic world diorama using res://tiles/world_tileset.tres and Sprites/.
## Run: godot --headless --path . --script res://tools/build_title_diorama.gd

const OUT_PATH := "res://scenes/ui/title_diorama.tscn"
const TILESET_PATH := "res://tiles/world_tileset.tres"

const W := 48
const H := 20

const SRC_FLOOR := 0
const SRC_WATER := 1
const SRC_NATURE := 2
const SRC_HOUSE := 3
const SRC_ELEMENT := 4
const SRC_DETAIL := 5
const SRC_DESERT := 8
const SRC_ABANDONED := 9
const SRC_DUNGEON := 10
const SRC_TOWERS := 11


func _initialize() -> void:
	var ts := load(TILESET_PATH) as TileSet
	if ts == null:
		push_error("Missing world_tileset.tres")
		quit(1)
		return

	var root := Node2D.new()
	root.name = "TitleDiorama"
	root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	root.set_script(load("res://scenes/ui/title_diorama.gd"))

	var ground := _make_layer("Ground", ts, 0, false)
	var details := _make_layer("Details", ts, 1, false)
	var water := _make_layer("Water", ts, 2, false)
	var bridges := _make_layer("Bridges", ts, 3, false)
	var ysort := Node2D.new()
	ysort.name = "YSort"
	ysort.z_index = 4
	ysort.y_sort_enabled = true
	var structs := _make_layer("Structures", ts, 0, false)
	var overhead := _make_layer("Overhead", ts, 8, false)

	for node in [ground, details, water, bridges, ysort, overhead]:
		root.add_child(node)
		node.owner = root
	ysort.add_child(structs)
	structs.owner = root

	var rng := RandomNumberGenerator.new()
	rng.seed = 20261130

	# 1. Ground biomes across panorama (Oakvale 0..17, Darkwood 18..28, Desert 29..36, Citadel 37..47)
	for y in H:
		for x in W:
			var c := Vector2i(x, y)
			if x <= 17:
				var tiles := [Vector2i(0, 12), Vector2i(1, 12), Vector2i(2, 12), Vector2i(2, 11)]
				ground.set_cell(c, SRC_FLOOR, tiles[rng.randi_range(0, tiles.size() - 1)])
			elif x <= 28:
				var tiles := [Vector2i(11, 12), Vector2i(12, 12), Vector2i(13, 12)]
				ground.set_cell(c, SRC_FLOOR, tiles[rng.randi_range(0, tiles.size() - 1)])
			elif x <= 36:
				var tiles := [Vector2i(0, 5), Vector2i(1, 5), Vector2i(2, 5)]
				ground.set_cell(c, SRC_FLOOR, tiles[rng.randi_range(0, tiles.size() - 1)])
			else:
				var tiles := [Vector2i(11, 19), Vector2i(12, 19), Vector2i(13, 19)]
				ground.set_cell(c, SRC_FLOOR, tiles[rng.randi_range(0, tiles.size() - 1)])

	# Biome transition seams
	for y in H:
		ground.set_cell(Vector2i(17, y), SRC_FLOOR, Vector2i(3, 13), 0)
		ground.set_cell(Vector2i(28, y), SRC_FLOOR, Vector2i(11, 13), 0)
		ground.set_cell(Vector2i(37, y), SRC_FLOOR, Vector2i(14, 20), 1)

	# 2. East-West dirt road & Demon Citadel rune floor
	for x in range(2, 39):
		for y in range(11, 14):
			var ac := Vector2i(1, 1)
			if y == 11: ac.y = 0
			elif y == 13: ac.y = 2
			ground.set_cell(Vector2i(x, y), SRC_FLOOR, ac)

	for y in range(6, 16):
		for x in range(39, 47):
			var ac := Vector2i(1, 22)
			if x == 39: ac.x = 0
			elif x == 46: ac.x = 2
			if y == 6: ac.y = 21
			elif y == 15: ac.y = 23
			ground.set_cell(Vector2i(x, y), SRC_FLOOR, ac)

	# 3. Oakvale River & Stone/Wood Bridge at x=12..14
	for y in range(14, H):
		for x in range(0, 17):
			var ac := Vector2i(1, 7)
			if y == 14: ac.y = 6
			water.set_cell(Vector2i(x, y), SRC_WATER, ac)
	for y in range(14, H):
		for dx in 3:
			var bcol := 0 if dx == 0 else (2 if dx == 2 else 1)
			bridges.set_cell(Vector2i(8 + dx, y), SRC_WATER, Vector2i(bcol, 12))

	# 4. Oakvale Town Hall, Shop, Trees, Lamps, Flags & Ripples
	_place_building(structs, overhead, 7, 5, 29, 0, 4, 4, 1)   # Town Hall
	_place_building(structs, overhead, 2, 7, 16, 0, 3, 3, 1)   # Shop
	_place_building(structs, overhead, 13, 6, 19, 0, 4, 3, 1)  # Tavern
	_place_tree(structs, overhead, 2, 2, 3, SRC_NATURE)
	_place_tree(structs, overhead, 14, 2, 9, SRC_NATURE)
	structs.set_cell(Vector2i(6, 10), SRC_ELEMENT, Vector2i(6, 3))
	structs.set_cell(Vector2i(11, 10), SRC_ELEMENT, Vector2i(6, 3))
	details.set_cell(Vector2i(5, 11), SRC_DETAIL, Vector2i(0, 0)) # Campfire

	_add_strip(ysort, root, "FlagW", "res://Sprites/Backgrounds/Animated/Flag/FlagRed16x16.png", 4, 6.0, Vector2(6.5 * 16, 9.5 * 16))
	_add_strip(ysort, root, "FlagE", "res://Sprites/Backgrounds/Animated/Flag/FlagRed16x16.png", 4, 6.0, Vector2(11.5 * 16, 9.5 * 16))
	_add_strip(details, root, "Ripple1", "res://Sprites/Backgrounds/Animated/Water Ripples/SpriteSheet16x16.png", 4, 6.0, Vector2(4 * 16 + 8, 16 * 16 + 8))
	_add_strip(details, root, "Ripple2", "res://Sprites/Backgrounds/Animated/Water Ripples/SpriteSheet16x16.png", 4, 6.0, Vector2(14 * 16 + 8, 17 * 16 + 8))

	# 5. Darkwood Ruins & Desert Outpost
	_place_building_src(structs, overhead, SRC_ABANDONED, 20, 6, 0, 0, 4, 3, 1)
	_place_building_src(structs, overhead, SRC_ABANDONED, 25, 5, 14, 0, 3, 5, 2)
	_place_building_src(structs, overhead, SRC_DESERT, 30, 7, 0, 0, 3, 3, 1)
	_place_building_src(structs, overhead, SRC_DESERT, 34, 6, 10, 4, 3, 4, 1) # Palm

	# 6. Demon Citadel Towers & Elemental Orbs
	_place_building_src(structs, overhead, SRC_TOWERS, 39, 5, 18, 2, 2, 2, 1)
	_place_building_src(structs, overhead, SRC_TOWERS, 45, 5, 18, 2, 2, 2, 1)
	structs.set_cell(Vector2i(41, 8), SRC_DUNGEON, Vector2i(6, 2))
	structs.set_cell(Vector2i(44, 8), SRC_DUNGEON, Vector2i(4, 2))
	structs.set_cell(Vector2i(42, 7), SRC_DUNGEON, Vector2i(2, 2))

	# 7. Scattered flora
	for x in range(1, 36, 3):
		if x >= 7 and x <= 11:
			continue
		if rng.randf() < 0.6:
			details.set_cell(Vector2i(x, 10 if x > 17 else 9), SRC_DETAIL, Vector2i(4, 0) if x > 28 else Vector2i(1, 2))

	# 8. Pixel-art characters, monsters, boss & glowing 3 Seals
	_add_char(ysort, root, "HeroBoy", "res://Sprites/Actor/Characters/Boy/SeparateAnim/Idle.png", Vector2(9 * 16 + 8, 12 * 16 + 8), 48)
	_add_char(ysort, root, "ElderRowan", "res://Sprites/Actor/Characters/OldMan/SeparateAnim/Idle.png", Vector2(10 * 16 + 8, 11 * 16 + 8), 0)
	_add_char(ysort, root, "TownChicken", "res://Sprites/Actor/Animals/Chicken/SpriteSheetWhite.png", Vector2(5 * 16 + 8, 12 * 16 + 8), 0)
	_add_monster(ysort, root, "RuinsSlime", "res://Sprites/Actor/Monsters/Slime/Slime.png", Vector2(23 * 16 + 8, 12 * 16 + 8))
	_add_monster(ysort, root, "DesertDragon", "res://Sprites/Actor/Monsters/DragonYellow/SpriteSheet.png", Vector2(33 * 16 + 8, 12 * 16 + 8))
	_add_strip_size(ysort, root, "DemonCyclops", "res://Sprites/Actor/Boss/DemonCyclop/Idle.png", Vector2i(50, 50), 5, 6.0, Vector2(42.5 * 16, 11.5 * 16), Color.WHITE)

	# Floating Three Seals over Citadel
	_add_strip_size(ysort, root, "SealGreen", "res://Sprites/FX/Magic/Aura/SpriteSheet.png", Vector2i(25, 24), 5, 8.0, Vector2(40 * 16, 6.5 * 16), Color(0.45, 1.0, 0.6, 0.9))
	_add_strip_size(ysort, root, "SealGold", "res://Sprites/FX/Magic/Aura/SpriteSheet.png", Vector2i(25, 24), 5, 8.0, Vector2(42.5 * 16, 5.5 * 16), Color(1.0, 0.85, 0.35, 0.9))
	_add_strip_size(ysort, root, "SealBlue", "res://Sprites/FX/Magic/Aura/SpriteSheet.png", Vector2i(25, 24), 5, 8.0, Vector2(45 * 16, 6.5 * 16), Color(0.45, 0.88, 1.0, 0.9))

	var cam := Camera2D.new()
	cam.name = "Camera2D"
	cam.zoom = Vector2(3, 3)
	cam.position = Vector2(216, 152)
	root.add_child(cam)
	cam.owner = root

	var packed := PackedScene.new()
	if packed.pack(root) != OK or ResourceSaver.save(packed, OUT_PATH) != OK:
		push_error("Failed saving title_diorama.tscn")
		root.free()
		quit(1)
		return
	root.free()
	print("Built %s" % OUT_PATH)
	quit(0)


func _make_layer(n: String, ts: TileSet, z: int, col: bool) -> TileMapLayer:
	var l := TileMapLayer.new()
	l.name = n
	l.tile_set = ts
	l.z_index = z
	l.collision_enabled = col
	return l


func _place_building(structs: TileMapLayer, overhead: TileMapLayer, mx: int, my: int, ax: int, ay: int, w: int, h: int, oh: int) -> void:
	_place_building_src(structs, overhead, SRC_HOUSE, mx, my, ax, ay, w, h, oh)


func _place_building_src(structs: TileMapLayer, overhead: TileMapLayer, src_id: int, mx: int, my: int, ax: int, ay: int, w: int, h: int, oh: int) -> void:
	for dy in h:
		for dx in w:
			var target := overhead if dy < oh else structs
			target.set_cell(Vector2i(mx + dx, my + dy), src_id, Vector2i(ax + dx, ay + dy))


func _place_tree(structs: TileMapLayer, overhead: TileMapLayer, mx: int, my: int, ax: int, src_id: int) -> void:
	for dy in 3:
		for dx in 3:
			var target := overhead if dy < 2 else structs
			target.set_cell(Vector2i(mx + dx, my + dy), src_id, Vector2i(ax + dx, 18 + dy))


func _add_char(parent: Node2D, owner_node: Node, n: String, tex_path: String, pos: Vector2, x_off: int) -> void:
	var sp := Sprite2D.new()
	sp.name = n
	sp.texture = load(tex_path)
	sp.region_enabled = true
	sp.region_rect = Rect2(x_off, 0, 16, 16)
	sp.position = pos
	parent.add_child(sp)
	sp.owner = owner_node


func _add_monster(parent: Node2D, owner_node: Node, n: String, tex_path: String, pos: Vector2) -> void:
	var tex := load(tex_path) as Texture2D
	var sf := SpriteFrames.new()
	sf.set_animation_speed(&"default", 5.0)
	sf.set_animation_loop(&"default", true)
	for r in 4:
		var at := AtlasTexture.new()
		at.atlas = tex
		at.region = Rect2(0, r * 16, 16, 16)
		sf.add_frame(&"default", at)
	var anim := AnimatedSprite2D.new()
	anim.name = n
	anim.sprite_frames = sf
	anim.autoplay = "default"
	anim.position = pos
	parent.add_child(anim)
	anim.owner = owner_node


func _add_strip(parent: Node2D, owner_node: Node, n: String, tex_path: String, count: int, fps: float, pos: Vector2) -> void:
	_add_strip_size(parent, owner_node, n, tex_path, Vector2i(16, 16), count, fps, pos, Color.WHITE)


func _add_strip_size(parent: Node2D, owner_node: Node, n: String, tex_path: String, fs: Vector2i, count: int, fps: float, pos: Vector2, tint: Color) -> void:
	var tex := load(tex_path) as Texture2D
	var sf := SpriteFrames.new()
	sf.set_animation_speed(&"default", fps)
	sf.set_animation_loop(&"default", true)
	for i in count:
		var at := AtlasTexture.new()
		at.atlas = tex
		at.region = Rect2(i * fs.x, 0, fs.x, fs.y)
		sf.add_frame(&"default", at)
	var anim := AnimatedSprite2D.new()
	anim.name = n
	anim.sprite_frames = sf
	anim.autoplay = "default"
	anim.modulate = tint
	anim.position = pos
	parent.add_child(anim)
	anim.owner = owner_node
