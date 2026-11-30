@tool
extends SceneTree
## Generates res://scenes/ui/intro_cinematic.tscn — a 4-panel pixel-art Comic /
## Visual-Novel Prologue built from authentic world_tileset.tres dioramas,
## animated monster/boss/seal sprites, and wood_theme.tres frames.
## Run: godot --headless --path . --script res://tools/build_intro_cinematic.gd

const OUT_PATH := "res://scenes/ui/intro_cinematic.tscn"
const THEME_PATH := "res://ui/wood_theme.tres"
const TILESET_PATH := "res://tiles/world_tileset.tres"
const DIORAMA_PATH := "res://scenes/ui/title_diorama.tscn"


func _initialize() -> void:
	var theme := load(THEME_PATH) as Theme
	var ts := load(TILESET_PATH) as TileSet
	var diorama_scene := load(DIORAMA_PATH) as PackedScene
	if theme == null or ts == null or diorama_scene == null:
		push_error("Missing wood_theme.tres, world_tileset.tres, or title_diorama.tscn")
		quit(1)
		return

	var root := Control.new()
	root.name = "IntroCinematic"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.theme = theme
	root.set_script(load("res://scenes/ui/intro_cinematic.gd"))

	var bg := ColorRect.new()
	bg.name = "Backdrop"
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.08, 0.05, 0.04, 1.0)
	root.add_child(bg)
	bg.owner = root

	var margin := MarginContainer.new()
	margin.name = "OuterMargin"
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_right", 28)
	margin.add_theme_constant_override("margin_bottom", 20)
	root.add_child(margin)
	margin.owner = root

	var main_vbox := VBoxContainer.new()
	main_vbox.name = "MainVBox"
	main_vbox.add_theme_constant_override("separation", 12)
	margin.add_child(main_vbox)
	main_vbox.owner = root

	# Top bar: Panel Badge + Chapter Title | Dots + Auto + Skip
	var top_bar := HBoxContainer.new()
	top_bar.name = "TopBar"
	top_bar.add_theme_constant_override("separation", 12)
	main_vbox.add_child(top_bar)
	top_bar.owner = root

	var badge_panel := PanelContainer.new()
	badge_panel.name = "BadgePanel"
	badge_panel.theme_type_variation = &"ItemTooltip"
	top_bar.add_child(badge_panel)
	badge_panel.owner = root

	var badge_lbl := Label.new()
	badge_lbl.name = "PanelBadge"
	badge_lbl.unique_name_in_owner = true
	badge_lbl.text = "PANEL 1 / 4"
	badge_lbl.theme_type_variation = &"PlayerLevelLabel"
	badge_panel.add_child(badge_lbl)
	badge_lbl.owner = root

	var ch_lbl := Label.new()
	ch_lbl.name = "ChapterTitleLabel"
	ch_lbl.unique_name_in_owner = true
	ch_lbl.text = "I. The Quiet Valley"
	ch_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ch_lbl.theme_type_variation = &"WindowTitleLabel"
	top_bar.add_child(ch_lbl)
	ch_lbl.owner = root

	var dots_row := HBoxContainer.new()
	dots_row.name = "PanelDotsRow"
	dots_row.unique_name_in_owner = true
	dots_row.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dots_row.add_theme_constant_override("separation", 6)
	top_bar.add_child(dots_row)
	dots_row.owner = root
	for i in 4:
		var dot := ColorRect.new()
		dot.name = "Dot_%d" % i
		dot.custom_minimum_size = Vector2(12, 12)
		dot.color = Color(1.0, 0.84, 0.32, 1.0) if i == 0 else Color(0.36, 0.22, 0.14, 1.0)
		dots_row.add_child(dot)
		dot.owner = root

	var auto_btn := Button.new()
	auto_btn.name = "AutoPlayBtn"
	auto_btn.unique_name_in_owner = true
	auto_btn.text = "Auto: Off"
	auto_btn.custom_minimum_size = Vector2(104, 34)
	top_bar.add_child(auto_btn)
	auto_btn.owner = root

	var skip_btn := Button.new()
	skip_btn.name = "SkipIntroBtn"
	skip_btn.unique_name_in_owner = true
	skip_btn.text = "Skip Intro >>"
	skip_btn.custom_minimum_size = Vector2(132, 34)
	top_bar.add_child(skip_btn)
	skip_btn.owner = root

	# Center Comic Stage Holder (4 Panels switched by current_panel)
	var stage_holder := Control.new()
	stage_holder.name = "ComicStageHolder"
	stage_holder.unique_name_in_owner = true
	stage_holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main_vbox.add_child(stage_holder)
	stage_holder.owner = root

	_build_panel_1(stage_holder, root, diorama_scene)
	_build_panel_2(stage_holder, root, ts)
	_build_panel_3(stage_holder, root, ts)
	_build_panel_4(stage_holder, root, ts)

	# Bottom Visual-Novel Narration Box
	var vn_box := PanelContainer.new()
	vn_box.name = "StoryDialogueBox"
	vn_box.theme_type_variation = &"ItemTooltip"
	vn_box.custom_minimum_size = Vector2(0, 146)
	main_vbox.add_child(vn_box)
	vn_box.owner = root

	var vn_row := HBoxContainer.new()
	vn_row.name = "VnRow"
	vn_row.add_theme_constant_override("separation", 16)
	vn_box.add_child(vn_row)
	vn_row.owner = root

	var port_col := VBoxContainer.new()
	port_col.name = "PortraitCol"
	port_col.alignment = BoxContainer.ALIGNMENT_CENTER
	port_col.add_theme_constant_override("separation", 4)
	vn_row.add_child(port_col)
	port_col.owner = root

	var pframe := PanelContainer.new()
	pframe.name = "PortraitFrame"
	pframe.custom_minimum_size = Vector2(76, 76)
	pframe.theme_type_variation = &"PortraitFrame"
	port_col.add_child(pframe)
	pframe.owner = root

	var p_rect := TextureRect.new()
	p_rect.name = "StoryPortrait"
	p_rect.unique_name_in_owner = true
	p_rect.custom_minimum_size = Vector2(58, 58)
	p_rect.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	p_rect.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	p_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	p_rect.texture = load("res://Sprites/Actor/Characters/OldMan/Faceset.png")
	pframe.add_child(p_rect)
	p_rect.owner = root

	var spk_lbl := Label.new()
	spk_lbl.name = "StorySpeakerLabel"
	spk_lbl.unique_name_in_owner = true
	spk_lbl.text = "Elder Rowan"
	spk_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	spk_lbl.theme_type_variation = &"PlayerLevelLabel"
	port_col.add_child(spk_lbl)
	spk_lbl.owner = root

	var text_col := VBoxContainer.new()
	text_col.name = "TextCol"
	text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_col.add_theme_constant_override("separation", 8)
	vn_row.add_child(text_col)
	text_col.owner = root

	var cap_lbl := Label.new()
	cap_lbl.name = "StoryCaptionLabel"
	cap_lbl.unique_name_in_owner = true
	cap_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cap_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cap_lbl.theme_type_variation = &"TooltipTitle"
	text_col.add_child(cap_lbl)
	cap_lbl.owner = root

	var ctrl_row := HBoxContainer.new()
	ctrl_row.name = "CtrlRow"
	ctrl_row.add_theme_constant_override("separation", 10)
	text_col.add_child(ctrl_row)
	ctrl_row.owner = root

	var hint_lbl := Label.new()
	hint_lbl.name = "HintLabel"
	hint_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint_lbl.text = "Space / E: Continue   •   Left / Right: Browse   •   Esc: Skip"
	hint_lbl.theme_type_variation = &"TooltipMeta"
	ctrl_row.add_child(hint_lbl)
	hint_lbl.owner = root

	var back_btn := Button.new()
	back_btn.name = "StoryBackBtn"
	back_btn.unique_name_in_owner = true
	back_btn.text = "Back"
	back_btn.custom_minimum_size = Vector2(96, 34)
	ctrl_row.add_child(back_btn)
	back_btn.owner = root

	var next_btn := Button.new()
	next_btn.name = "StoryNextBtn"
	next_btn.unique_name_in_owner = true
	next_btn.text = "Continue →"
	next_btn.custom_minimum_size = Vector2(154, 34)
	ctrl_row.add_child(next_btn)
	next_btn.owner = root

	var packed := PackedScene.new()
	if packed.pack(root) != OK or ResourceSaver.save(packed, OUT_PATH) != OK:
		push_error("Failed saving intro_cinematic.tscn")
		root.free()
		quit(1)
		return
	root.free()
	print("Built %s" % OUT_PATH)
	quit(0)


func _build_panel_1(holder: Control, owner_node: Node, diorama_scene: PackedScene) -> void:
	var row := HBoxContainer.new()
	row.name = "Panel1_QuietValley"
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.add_theme_constant_override("separation", 12)
	holder.add_child(row)
	row.owner = owner_node

	# Left comic frame: Oakvale Town live pixel diorama
	var left_frame := _make_comic_frame("LeftFrame", owner_node, row, 2.0)
	var sv := _make_pixel_viewport(left_frame, owner_node, Vector2i(760, 420))
	var diorama := diorama_scene.instantiate()
	diorama.set_script(null) # static camera focused on Oakvale center
	sv.add_child(diorama)
	diorama.owner = owner_node
	var cam := diorama.get_node_or_null("Camera2D") as Camera2D
	if cam:
		cam.position = Vector2(158, 162)
		cam.zoom = Vector2(3.5, 3.5)
	_add_frame_banner(left_frame, owner_node, "OAKVALE VALLEY — BEFORE THE TREMOR")

	# Right comic frame: Three Elemental Seals
	var right_frame := _make_comic_frame("RightFrame", owner_node, row, 1.0)
	var rsv := _make_pixel_viewport(right_frame, owner_node, Vector2i(360, 420))
	var world := Node2D.new()
	world.name = "SealsScene"
	rsv.add_child(world)
	world.owner = owner_node
	var bg := ColorRect.new()
	bg.size = Vector2(360, 420)
	bg.color = Color(0.11, 0.14, 0.18, 1.0)
	world.add_child(bg)
	bg.owner = owner_node
	var rcam := Camera2D.new()
	rcam.position = Vector2(180, 210)
	rcam.zoom = Vector2(3.5, 3.5)
	world.add_child(rcam)
	rcam.owner = owner_node
	_add_anim_sprite(world, owner_node, "SealForest", "res://Sprites/FX/Magic/Aura/SpriteSheet.png", Vector2i(25, 24), 5, 7.0, Vector2(148, 210), Color(0.45, 1.0, 0.58))
	_add_anim_sprite(world, owner_node, "SealSun", "res://Sprites/FX/Magic/Aura/SpriteSheet.png", Vector2i(25, 24), 5, 7.0, Vector2(180, 185), Color(1.0, 0.85, 0.35))
	_add_anim_sprite(world, owner_node, "SealSpirit", "res://Sprites/FX/Magic/Aura/SpriteSheet.png", Vector2i(25, 24), 5, 7.0, Vector2(212, 210), Color(0.45, 0.88, 1.0))
	_add_frame_banner(right_frame, owner_node, "THE THREE ANCIENT SEALS")


func _build_panel_2(holder: Control, owner_node: Node, ts: TileSet) -> void:
	var frame := _make_comic_frame("Panel2_Shattering", owner_node, holder, 1.0)
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.visible = false
	var sv := _make_pixel_viewport(frame, owner_node, Vector2i(1180, 420))
	var world := Node2D.new()
	world.name = "CitadelScene"
	sv.add_child(world)
	world.owner = owner_node

	var ground := _make_tile_layer("Ground", ts, 0)
	world.add_child(ground)
	ground.owner = owner_node
	for y in 12:
		for x in 24:
			ground.set_cell(Vector2i(x, y), 0, Vector2i(1, 22))
	ground.set_cell(Vector2i(9, 4), 10, Vector2i(6, 2))
	ground.set_cell(Vector2i(14, 4), 10, Vector2i(4, 2))

	_add_anim_sprite(world, owner_node, "AwakenedAura", "res://Sprites/FX/Magic/Aura/SpriteSheet.png", Vector2i(25, 24), 5, 10.0, Vector2(188, 92), Color(1.0, 0.25, 0.45, 0.9), Vector2(2.4, 2.4))
	_add_anim_sprite(world, owner_node, "DemonCyclops", "res://Sprites/Actor/Boss/DemonCyclop/Idle.png", Vector2i(50, 50), 5, 8.0, Vector2(188, 86), Color(1.0, 0.88, 0.9), Vector2(1.45, 1.45))

	var cam := Camera2D.new()
	cam.position = Vector2(188, 86)
	cam.zoom = Vector2(4.2, 4.2)
	world.add_child(cam)
	cam.owner = owner_node
	_add_frame_banner(frame, owner_node, "KRAAAK!! — THE DEMON CITADEL AWAKENS", Color(1.0, 0.55, 0.62, 1.0))


func _build_panel_3(holder: Control, owner_node: Node, ts: TileSet) -> void:
	var row := HBoxContainer.new()
	row.name = "Panel3_ThreeSeals"
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.visible = false
	row.add_theme_constant_override("separation", 12)
	holder.add_child(row)
	row.owner = owner_node

	var cards := [
		{ "title": "1. DARKWOOD RUINS", "sub": "Unlocks: Fireball", "floor": Vector2i(12, 12), "mob": "res://Sprites/Actor/Monsters/Cyclope/SpriteSheet.png", "tint": Color(0.45, 1.0, 0.58) },
		{ "title": "2. DESERT KEEP", "sub": "Unlocks: Water Canon", "floor": Vector2i(1, 5), "mob": "res://Sprites/Actor/Monsters/DragonYellow/SpriteSheet.png", "tint": Color(1.0, 0.78, 0.32) },
		{ "title": "3. SHADOWFEN", "sub": "Unlocks: Renewal", "floor": Vector2i(12, 19), "mob": "res://Sprites/Actor/Monsters/Spirit/SpriteSheet.png", "tint": Color(0.72, 0.52, 1.0) },
	]
	for i in cards.size():
		var c: Dictionary = cards[i]
		var f := _make_comic_frame("SealCard_%d" % i, owner_node, row, 1.0)
		var sv := _make_pixel_viewport(f, owner_node, Vector2i(380, 420))
		var world := Node2D.new()
		sv.add_child(world)
		world.owner = owner_node
		var ground := _make_tile_layer("Ground", ts, 0)
		world.add_child(ground)
		ground.owner = owner_node
		for y in 12:
			for x in 14:
				ground.set_cell(Vector2i(x, y), 0, c["floor"])
		ground.set_cell(Vector2i(6, 5), 10, Vector2i(2, 2))
		_add_anim_sprite(world, owner_node, "Aura", "res://Sprites/FX/Magic/Aura/SpriteSheet.png", Vector2i(25, 24), 5, 8.0, Vector2(104, 80), c["tint"], Vector2(1.4, 1.4))
		_add_anim_sprite(world, owner_node, "Mob", str(c["mob"]), Vector2i(16, 16), 4, 5.0, Vector2(104, 108), Color.WHITE, Vector2(1.2, 1.2), true)
		var cam := Camera2D.new()
		cam.position = Vector2(104, 92)
		cam.zoom = Vector2(4.0, 4.0)
		world.add_child(cam)
		cam.owner = owner_node
		_add_frame_banner(f, owner_node, "%s  •  %s" % [c["title"], c["sub"]], c["tint"])


func _build_panel_4(holder: Control, owner_node: Node, ts: TileSet) -> void:
	var frame := _make_comic_frame("Panel4_CallToArms", owner_node, holder, 1.0)
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.visible = false
	var sv := _make_pixel_viewport(frame, owner_node, Vector2i(1180, 420))
	var world := Node2D.new()
	world.name = "HeroStage"
	sv.add_child(world)
	world.owner = owner_node

	var ground := _make_tile_layer("Ground", ts, 0)
	world.add_child(ground)
	ground.owner = owner_node
	for y in 12:
		for x in 24:
			ground.set_cell(Vector2i(x, y), 0, Vector2i(1, 12) if y < 6 else Vector2i(1, 1))

	_add_anim_sprite(world, owner_node, "HeroAura", "res://Sprites/FX/Magic/Circle/SpriteSheetSpark2.png", Vector2i(32, 32), 5, 7.0, Vector2(176, 98), Color(1.0, 0.9, 0.45, 0.9), Vector2(1.4, 1.4))

	var hero := Sprite2D.new()
	hero.name = "Hero"
	hero.texture = load("res://Sprites/Actor/Characters/Boy/SeparateAnim/Attack.png")
	hero.region_enabled = true
	hero.region_rect = Rect2(48, 0, 16, 16)
	hero.position = Vector2(172, 100)
	world.add_child(hero)
	hero.owner = owner_node

	var sword := Sprite2D.new()
	sword.name = "Sword"
	sword.texture = load("res://Sprites/Items/Weapons/Sword/Sprite.png")
	sword.position = Vector2(186, 98)
	sword.rotation_degrees = 90.0
	world.add_child(sword)
	sword.owner = owner_node

	var elder := Sprite2D.new()
	elder.name = "Elder"
	elder.texture = load("res://Sprites/Actor/Characters/OldMan/SeparateAnim/Idle.png")
	elder.region_enabled = true
	elder.region_rect = Rect2(32, 0, 16, 16)
	elder.position = Vector2(212, 100)
	world.add_child(elder)
	elder.owner = owner_node

	var cam := Camera2D.new()
	cam.position = Vector2(188, 96)
	cam.zoom = Vector2(4.6, 4.6)
	world.add_child(cam)
	cam.owner = owner_node
	_add_frame_banner(frame, owner_node, "DAWN OF THE THREE SEALS — ENTER OAKVALE", Color(1.0, 0.88, 0.45, 1.0))


func _make_comic_frame(frame_name: String, owner_node: Node, parent: Node, stretch_ratio: float) -> PanelContainer:
	var pc := PanelContainer.new()
	pc.name = frame_name
	pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pc.size_flags_stretch_ratio = stretch_ratio
	pc.theme_type_variation = &"ItemTooltip"
	parent.add_child(pc)
	pc.owner = owner_node
	return pc


func _make_pixel_viewport(parent: Control, owner_node: Node, vp_size: Vector2i) -> SubViewport:
	var svc := SubViewportContainer.new()
	svc.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	svc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	svc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	svc.stretch = true
	parent.add_child(svc)
	svc.owner = owner_node

	var sv := SubViewport.new()
	sv.handle_input_locally = false
	sv.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	sv.size = vp_size
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	svc.add_child(sv)
	sv.owner = owner_node
	return sv


func _make_tile_layer(n: String, ts: TileSet, z: int) -> TileMapLayer:
	var l := TileMapLayer.new()
	l.name = n
	l.tile_set = ts
	l.z_index = z
	l.collision_enabled = false
	return l


func _add_frame_banner(parent_panel: Control, owner_node: Node, text: String, col: Color = Color(1.0, 0.94, 0.78, 1.0)) -> void:
	var margin := MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 10)
	margin.add_theme_constant_override("margin_top", 8)
	parent_panel.add_child(margin)
	margin.owner = owner_node

	var lbl := Label.new()
	lbl.text = text
	lbl.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	lbl.theme_type_variation = &"TooltipTitle"
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_constant_override("outline_size", 5)
	margin.add_child(lbl)
	lbl.owner = owner_node


func _add_anim_sprite(
	parent: Node2D, owner_node: Node, n: String, tex_path: String, fs: Vector2i,
	frames: int, fps: float, pos: Vector2, tint: Color, sc: Vector2 = Vector2.ONE, vertical_rows: bool = false
) -> void:
	var tex := load(tex_path) as Texture2D
	if tex == null:
		return
	var sf := SpriteFrames.new()
	sf.set_animation_speed(&"default", fps)
	sf.set_animation_loop(&"default", true)
	for i in frames:
		var at := AtlasTexture.new()
		at.atlas = tex
		at.region = Rect2(0, i * fs.y, fs.x, fs.y) if vertical_rows else Rect2(i * fs.x, 0, fs.x, fs.y)
		sf.add_frame(&"default", at)
	var anim := AnimatedSprite2D.new()
	anim.name = n
	anim.sprite_frames = sf
	anim.autoplay = "default"
	anim.modulate = tint
	anim.scale = sc
	anim.position = pos
	parent.add_child(anim)
	anim.owner = owner_node
