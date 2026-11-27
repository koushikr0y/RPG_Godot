@tool
extends SceneTree
## Generates res://ui/wood_theme.tres, res://scenes/ui/window_panel.tscn,
## res://scenes/ui/inventory_slot.tscn, res://scenes/ui/inventory_grid.tscn,
## res://scenes/ui/equipment_slot.tscn, res://scenes/ui/equipment_panel_content.tscn,
## and res://scenes/ui/hud.tscn with readable Pixelify Sans RPG typography and
## enlarged 292x340 panels.
## Run: godot --headless --path . --script res://tools/build_ui.gd

const THEME_PATH := "res://ui/wood_theme.tres"
const WINDOW_PANEL_PATH := "res://scenes/ui/window_panel.tscn"
const INVENTORY_SLOT_PATH := "res://scenes/ui/inventory_slot.tscn"
const INVENTORY_GRID_PATH := "res://scenes/ui/inventory_grid.tscn"
const EQUIPMENT_SLOT_PATH := "res://scenes/ui/equipment_slot.tscn"
const EQUIPMENT_CONTENT_PATH := "res://scenes/ui/equipment_panel_content.tscn"
const HUD_SCENE_PATH := "res://scenes/ui/hud.tscn"
const RPG_FONT_PATH := "res://ui/fonts/PixelifySans.ttf"


func _initialize() -> void:
	var theme := _build_theme()
	if ResourceSaver.save(theme, THEME_PATH) != OK:
		push_error("Failed to save theme")
		quit(1)
		return

	var saved_theme := load(THEME_PATH) as Theme

	if not _save_packed(_build_window_panel(), WINDOW_PANEL_PATH):
		quit(1)
		return

	if not _save_packed(_build_inventory_slot(), INVENTORY_SLOT_PATH):
		quit(1)
		return

	var saved_inv_slot := load(INVENTORY_SLOT_PATH) as PackedScene
	if not _save_packed(_build_inventory_grid(saved_inv_slot), INVENTORY_GRID_PATH):
		quit(1)
		return

	if not _save_packed(_build_equipment_slot(), EQUIPMENT_SLOT_PATH):
		quit(1)
		return

	var saved_eq_slot := load(EQUIPMENT_SLOT_PATH) as PackedScene
	if not _save_packed(_build_equipment_content(saved_eq_slot), EQUIPMENT_CONTENT_PATH):
		quit(1)
		return

	var saved_panel := load(WINDOW_PANEL_PATH) as PackedScene
	var saved_grid := load(INVENTORY_GRID_PATH) as PackedScene
	var saved_eq_content := load(EQUIPMENT_CONTENT_PATH) as PackedScene
	if not _save_packed(_build_hud(saved_theme, saved_panel, saved_grid, saved_eq_content), HUD_SCENE_PATH):
		quit(1)
		return

	print("Built theme, window_panel, inventory, equipment, and hud")
	quit(0)


func _save_packed(root_node: Node, path: String) -> bool:
	var packed := PackedScene.new()
	if packed.pack(root_node) != OK:
		push_error("Failed to pack %s" % path)
		root_node.free()
		return false
	var err := ResourceSaver.save(packed, path)
	root_node.free()
	if err != OK:
		push_error("Failed to save %s: %s" % [path, error_string(err)])
		return false
	return true


func _make_nine_patch(tex_path: String, margin_h: float, margin_v: float, pad_h: float, pad_v: float) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = load(tex_path)
	sb.texture_margin_left = margin_h
	sb.texture_margin_right = margin_h
	sb.texture_margin_top = margin_v
	sb.texture_margin_bottom = margin_v
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v
	return sb


func _make_font_weight(base_font: Font, weight: int) -> FontVariation:
	var fv := FontVariation.new()
	fv.base_font = base_font
	fv.variation_opentype = { "wght": weight }
	return fv


func _build_theme() -> Theme:
	var base_font := load(RPG_FONT_PATH) as Font
	var regular_font := _make_font_weight(base_font, 400)
	var semibold_font := _make_font_weight(base_font, 600)
	var bold_font := _make_font_weight(base_font, 700)

	var theme := Theme.new()
	theme.default_font = regular_font
	theme.default_font_size = 18

	var panel_sb := _make_nine_patch(
		"res://Sprites/Ui/Theme/Theme Wood/nine_path_panel.png",
		5.0, 5.0, 10.0, 10.0
	)
	theme.set_stylebox("panel", "PanelContainer", panel_sb)

	theme.set_type_variation("WindowPanel", "PanelContainer")
	theme.set_stylebox("panel", "WindowPanel", _make_nine_patch(
		"res://Sprites/Ui/Theme/Theme Wood/nine_path_panel.png",
		5.0, 5.0, 10.0, 10.0
	))

	theme.set_type_variation("WindowHeader", "PanelContainer")
	theme.set_stylebox("panel", "WindowHeader", _make_nine_patch(
		"res://Sprites/Ui/Theme/Theme Wood/nine_path_panel_interior.png",
		5.0, 5.0, 10.0, 7.0
	))

	theme.set_type_variation("WindowWell", "PanelContainer")
	theme.set_stylebox("panel", "WindowWell", _make_nine_patch(
		"res://Sprites/Ui/Theme/Theme Wood/nine_path_bg.png",
		5.0, 5.0, 8.0, 8.0
	))

	theme.set_type_variation("WindowTitleLabel", "Label")
	theme.set_font("font", "WindowTitleLabel", bold_font)
	theme.set_color("font_color", "WindowTitleLabel", Color(1.0, 0.965, 0.89, 1.0))
	theme.set_color("font_outline_color", "WindowTitleLabel", Color(0.17, 0.09, 0.06, 1.0))
	theme.set_constant("outline_size", "WindowTitleLabel", 4)
	theme.set_font_size("font_size", "WindowTitleLabel", 20)

	# Inventory & Equipment slot cell style
	theme.set_type_variation("InventorySlot", "PanelContainer")
	theme.set_stylebox("panel", "InventorySlot", _make_nine_patch(
		"res://Sprites/Ui/Theme/Theme Wood/inventory_cell.png",
		3.0, 3.0, 5.0, 5.0
	))

	theme.set_type_variation("PortraitFrame", "PanelContainer")
	theme.set_stylebox("panel", "PortraitFrame", _make_nine_patch(
		"res://Sprites/Ui/Dialog/FacesetBox.png",
		6.0, 6.0, 5.0, 5.0
	))

	theme.set_type_variation("SlotCountLabel", "Label")
	theme.set_font("font", "SlotCountLabel", bold_font)
	theme.set_color("font_color", "SlotCountLabel", Color(1.0, 0.97, 0.9, 1.0))
	theme.set_color("font_outline_color", "SlotCountLabel", Color(0.12, 0.07, 0.04, 1.0))
	theme.set_constant("outline_size", "SlotCountLabel", 3)
	theme.set_font_size("font_size", "SlotCountLabel", 14)

	# Floating speech/tooltip bubble for HUD icon bar
	theme.set_type_variation("HoverBubble", "PanelContainer")
	theme.set_stylebox("panel", "HoverBubble", _make_nine_patch(
		"res://Sprites/Ui/Theme/Wip/ThemeBubble/nine_path_panel.png",
		5.0, 5.0, 14.0, 7.0
	))

	theme.set_type_variation("BubbleLabel", "Label")
	theme.set_font("font", "BubbleLabel", semibold_font)
	theme.set_color("font_color", "BubbleLabel", Color(0.18, 0.11, 0.08, 1.0))
	theme.set_font_size("font_size", "BubbleLabel", 17)

	# Floating dark RPG item tooltip card
	theme.set_type_variation("ItemTooltip", "PanelContainer")
	theme.set_stylebox("panel", "ItemTooltip", _make_nine_patch(
		"res://Sprites/Ui/Theme/Theme Wood/nine_path_bg_2.png",
		5.0, 5.0, 14.0, 10.0
	))

	theme.set_type_variation("TooltipTitle", "Label")
	theme.set_font("font", "TooltipTitle", bold_font)
	theme.set_color("font_color", "TooltipTitle", Color(1.0, 0.96, 0.88, 1.0))
	theme.set_color("font_outline_color", "TooltipTitle", Color(0.1, 0.06, 0.04, 1.0))
	theme.set_constant("outline_size", "TooltipTitle", 3)
	theme.set_font_size("font_size", "TooltipTitle", 18)

	theme.set_type_variation("TooltipMeta", "Label")
	theme.set_font("font", "TooltipMeta", semibold_font)
	theme.set_color("font_color", "TooltipMeta", Color(0.95, 0.82, 0.54, 1.0))
	theme.set_font_size("font_size", "TooltipMeta", 15)

	theme.set_type_variation("TooltipStats", "Label")
	theme.set_font("font", "TooltipStats", semibold_font)
	theme.set_color("font_color", "TooltipStats", Color(0.56, 0.96, 0.62, 1.0))
	theme.set_font_size("font_size", "TooltipStats", 15)

	theme.set_type_variation("TooltipDesc", "Label")
	theme.set_font("font", "TooltipDesc", regular_font)
	theme.set_color("font_color", "TooltipDesc", Color(0.92, 0.88, 0.8, 1.0))
	theme.set_font_size("font_size", "TooltipDesc", 14)

	theme.set_font("font", "Button", semibold_font)
	theme.set_font_size("font_size", "Button", 17)
	theme.set_color("font_color", "Button", Color(1.0, 0.965, 0.89, 1.0))
	theme.set_color("font_outline_color", "Button", Color(0.17, 0.09, 0.06, 1.0))
	theme.set_constant("outline_size", "Button", 3)
	theme.set_stylebox("normal", "Button", _make_nine_patch("res://Sprites/Ui/Theme/Theme Wood/button_normal.png", 4.0, 3.0, 8.0, 8.0))
	theme.set_stylebox("hover", "Button", _make_nine_patch("res://Sprites/Ui/Theme/Theme Wood/button_hover.png", 4.0, 3.0, 8.0, 8.0))
	theme.set_stylebox("pressed", "Button", _make_nine_patch("res://Sprites/Ui/Theme/Theme Wood/button_pressed.png", 4.0, 3.0, 8.0, 8.0))
	theme.set_stylebox("disabled", "Button", _make_nine_patch("res://Sprites/Ui/Theme/Theme Wood/button_disabled.png", 4.0, 3.0, 8.0, 8.0))
	theme.set_stylebox("focus", "Button", _make_nine_patch("res://Sprites/Ui/Theme/Theme Wood/nine_path_focus.png", 3.0, 3.0, 0.0, 0.0))
	theme.set_constant("icon_max_width", "Button", 36)

	return theme


func _build_window_panel() -> PanelContainer:
	var root := PanelContainer.new()
	root.name = "WindowPanel"
	root.custom_minimum_size = Vector2(292, 340)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	root.theme_type_variation = &"WindowPanel"
	root.set_script(load("res://scenes/ui/window_panel.gd"))

	var vbox := VBoxContainer.new()
	vbox.name = "Layout"
	vbox.add_theme_constant_override("separation", 8)
	root.add_child(vbox)
	vbox.owner = root

	var header := PanelContainer.new()
	header.name = "HeaderBar"
	header.theme_type_variation = &"WindowHeader"
	vbox.add_child(header)
	header.owner = root

	var hrow := HBoxContainer.new()
	hrow.name = "HeaderRow"
	hrow.add_theme_constant_override("separation", 10)
	header.add_child(hrow)
	hrow.owner = root

	var icon_rect := TextureRect.new()
	icon_rect.name = "TitleIcon"
	icon_rect.unique_name_in_owner = true
	icon_rect.custom_minimum_size = Vector2(26, 26)
	icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hrow.add_child(icon_rect)
	icon_rect.owner = root

	var label := Label.new()
	label.name = "TitleLabel"
	label.unique_name_in_owner = true
	label.text = "Panel"
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.theme_type_variation = &"WindowTitleLabel"
	hrow.add_child(label)
	label.owner = root

	var well := PanelContainer.new()
	well.name = "ContentWell"
	well.theme_type_variation = &"WindowWell"
	well.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(well)
	well.owner = root

	var body := VBoxContainer.new()
	body.name = "BodyContainer"
	body.unique_name_in_owner = true
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	well.add_child(body)
	body.owner = root

	return root


func _build_inventory_slot() -> PanelContainer:
	var slot := PanelContainer.new()
	slot.name = "InventorySlot"
	slot.custom_minimum_size = Vector2(46, 46)
	slot.focus_mode = Control.FOCUS_ALL
	slot.mouse_filter = Control.MOUSE_FILTER_STOP
	slot.theme_type_variation = &"InventorySlot"
	slot.set_script(load("res://scenes/ui/inventory_slot.gd"))

	var icon := TextureRect.new()
	icon.name = "ItemIcon"
	icon.unique_name_in_owner = true
	icon.visible = false
	icon.custom_minimum_size = Vector2(32, 32)
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_child(icon)
	icon.owner = slot

	var count := Label.new()
	count.name = "CountLabel"
	count.unique_name_in_owner = true
	count.visible = false
	count.size_flags_horizontal = Control.SIZE_SHRINK_END
	count.size_flags_vertical = Control.SIZE_SHRINK_END
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	count.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	count.mouse_filter = Control.MOUSE_FILTER_IGNORE
	count.theme_type_variation = &"SlotCountLabel"
	slot.add_child(count)
	count.owner = slot

	return slot


func _build_inventory_grid(slot_scene: PackedScene) -> CenterContainer:
	var center := CenterContainer.new()
	center.name = "InventoryGrid"
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	center.set_script(load("res://scenes/ui/inventory_grid.gd"))
	center.set("slot_scene", slot_scene)

	var grid := GridContainer.new()
	grid.name = "SlotGrid"
	grid.unique_name_in_owner = true
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 5)
	grid.add_theme_constant_override("v_separation", 5)
	center.add_child(grid)
	grid.owner = center

	for i in 25:
		var slot := slot_scene.instantiate()
		slot.name = "Slot_%02d" % (i + 1)
		grid.add_child(slot)
		slot.owner = center

	return center


func _build_equipment_slot() -> PanelContainer:
	var slot := PanelContainer.new()
	slot.name = "EquipmentSlot"
	slot.custom_minimum_size = Vector2(48, 48)
	slot.focus_mode = Control.FOCUS_ALL
	slot.mouse_filter = Control.MOUSE_FILTER_STOP
	slot.theme_type_variation = &"InventorySlot"
	slot.set_script(load("res://scenes/ui/equipment_slot.gd"))

	var ph := TextureRect.new()
	ph.name = "PlaceholderIcon"
	ph.unique_name_in_owner = true
	ph.modulate = Color(1.0, 1.0, 1.0, 0.3)
	ph.custom_minimum_size = Vector2(30, 30)
	ph.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ph.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ph.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ph.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_child(ph)
	ph.owner = slot

	var icon := TextureRect.new()
	icon.name = "ItemIcon"
	icon.unique_name_in_owner = true
	icon.visible = false
	icon.custom_minimum_size = Vector2(32, 32)
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_child(icon)
	icon.owner = slot

	return slot


func _build_equipment_content(eq_slot_scene: PackedScene) -> CenterContainer:
	var center := CenterContainer.new()
	center.name = "EquipmentPanelContent"
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	center.set_script(load("res://scenes/ui/equipment_panel_content.gd"))

	var paperdoll := VBoxContainer.new()
	paperdoll.name = "PaperDoll"
	paperdoll.add_theme_constant_override("separation", 8)
	center.add_child(paperdoll)
	paperdoll.owner = center

	var helmet := _make_eq_slot(eq_slot_scene, "HelmetSlot", "Helmet", "res://Sprites/Equipment/placeholder_helmet.png")
	helmet.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	paperdoll.add_child(helmet)
	helmet.owner = center

	var mid_row := HBoxContainer.new()
	mid_row.name = "MiddleRow"
	mid_row.alignment = BoxContainer.ALIGNMENT_CENTER
	mid_row.add_theme_constant_override("separation", 14)
	paperdoll.add_child(mid_row)
	mid_row.owner = center

	var sword := _make_eq_slot(eq_slot_scene, "SwordSlot", "Sword", "res://Sprites/Equipment/placeholder_weapon.png")
	sword.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mid_row.add_child(sword)
	sword.owner = center

	var portrait_frame := PanelContainer.new()
	portrait_frame.name = "PortraitFrame"
	portrait_frame.custom_minimum_size = Vector2(60, 60)
	portrait_frame.theme_type_variation = &"PortraitFrame"
	portrait_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mid_row.add_child(portrait_frame)
	portrait_frame.owner = center

	var portrait := TextureRect.new()
	portrait.name = "Portrait"
	portrait.texture = load("res://Sprites/Actor/Characters/Boy/Faceset.png")
	portrait.custom_minimum_size = Vector2(48, 48)
	portrait.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	portrait.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait_frame.add_child(portrait)
	portrait.owner = center

	var ring := _make_eq_slot(eq_slot_scene, "RingSlot", "Ring", "res://Sprites/Equipment/placeholder_ring.png")
	ring.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mid_row.add_child(ring)
	ring.owner = center

	var chest := _make_eq_slot(eq_slot_scene, "ChestSlot", "Chest", "res://Sprites/Equipment/placeholder_body.png")
	chest.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	paperdoll.add_child(chest)
	chest.owner = center

	var legs := _make_eq_slot(eq_slot_scene, "LegsSlot", "Legs", "res://Sprites/Equipment/placeholder_legs.png")
	legs.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	paperdoll.add_child(legs)
	legs.owner = center

	return center


func _make_eq_slot(eq_slot_scene: PackedScene, node_name: String, slot_type: String, ph_path: String) -> PanelContainer:
	var slot := eq_slot_scene.instantiate() as PanelContainer
	slot.name = node_name
	slot.unique_name_in_owner = true
	slot.set("slot_type", slot_type)
	slot.set("placeholder_icon", load(ph_path))
	return slot


func _build_hud(
	theme: Theme,
	panel_scene: PackedScene,
	inventory_grid_scene: PackedScene,
	equipment_content_scene: PackedScene
) -> CanvasLayer:
	var hud := CanvasLayer.new()
	hud.name = "HUD"
	hud.layer = 10
	hud.set_script(load("res://scenes/ui/hud.gd"))

	var root_ctrl := Control.new()
	root_ctrl.name = "RootControl"
	root_ctrl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_ctrl.theme = theme
	hud.add_child(root_ctrl)
	root_ctrl.owner = hud

	var shelf_margin := MarginContainer.new()
	shelf_margin.name = "PanelShelfMargin"
	shelf_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shelf_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shelf_margin.add_theme_constant_override("margin_left", 16)
	shelf_margin.add_theme_constant_override("margin_top", 16)
	shelf_margin.add_theme_constant_override("margin_right", 16)
	shelf_margin.add_theme_constant_override("margin_bottom", 90)
	root_ctrl.add_child(shelf_margin)
	shelf_margin.owner = hud

	var shelf := HFlowContainer.new()
	shelf.name = "PanelShelf"
	shelf.unique_name_in_owner = true
	shelf.alignment = FlowContainer.ALIGNMENT_CENTER
	shelf.last_wrap_alignment = FlowContainer.LAST_WRAP_ALIGNMENT_CENTER
	shelf.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shelf.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	shelf.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shelf.add_theme_constant_override("h_separation", 10)
	shelf.add_theme_constant_override("v_separation", 10)
	shelf_margin.add_child(shelf)
	shelf.owner = hud

	var equip_icon := AtlasTexture.new()
	equip_icon.atlas = load("res://Sprites/armor-sheet.png")
	equip_icon.region = Rect2(0, 0, 32, 32)

	var defs := [
		["Equipment", equip_icon, equipment_content_scene],
		["Inventory", load("res://Sprites/Bag.png"), inventory_grid_scene],
		["Stats", load("res://Sprites/stats.png"), null],
		["Skills", load("res://Sprites/Scroll.png"), null],
	]

	for entry: Array in defs:
		var title: String = entry[0]
		var icon: Texture2D = entry[1]
		var content: PackedScene = entry[2]
		var win := panel_scene.instantiate()
		win.name = "%sPanel" % title
		win.unique_name_in_owner = true
		win.visible = false
		win.set("panel_title", title)
		win.set("panel_icon", icon)
		if content != null:
			win.set("content_scene", content)
		shelf.add_child(win)
		win.owner = hud

	var safe_margin := MarginContainer.new()
	safe_margin.name = "SafeMargin"
	safe_margin.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	safe_margin.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	safe_margin.grow_vertical = Control.GROW_DIRECTION_BEGIN
	safe_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	safe_margin.add_theme_constant_override("margin_left", 16)
	safe_margin.add_theme_constant_override("margin_top", 16)
	safe_margin.add_theme_constant_override("margin_right", 16)
	safe_margin.add_theme_constant_override("margin_bottom", 16)
	root_ctrl.add_child(safe_margin)
	safe_margin.owner = hud

	var panel := PanelContainer.new()
	panel.name = "ActionPanel"
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	safe_margin.add_child(panel)
	panel.owner = hud

	var row := HBoxContainer.new()
	row.name = "ButtonRow"
	row.unique_name_in_owner = true
	row.add_theme_constant_override("separation", 8)
	panel.add_child(row)
	row.owner = hud

	for entry: Array in defs:
		var title: String = entry[0]
		var icon: Texture2D = entry[1]
		var btn := Button.new()
		btn.name = "%sButton" % title
		btn.unique_name_in_owner = true
		btn.text = ""
		btn.icon = icon
		btn.expand_icon = true
		btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		btn.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
		btn.focus_mode = Control.FOCUS_ALL
		btn.custom_minimum_size = Vector2(56, 56)
		row.add_child(btn)
		btn.owner = hud

	var bubble := PanelContainer.new()
	bubble.name = "HoverBubble"
	bubble.unique_name_in_owner = true
	bubble.visible = false
	bubble.z_index = 20
	bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bubble.theme_type_variation = &"HoverBubble"
	root_ctrl.add_child(bubble)
	bubble.owner = hud

	var blabel := Label.new()
	blabel.name = "BubbleLabel"
	blabel.unique_name_in_owner = true
	blabel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	blabel.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	blabel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	blabel.theme_type_variation = &"BubbleLabel"
	bubble.add_child(blabel)
	blabel.owner = hud

	var tooltip := PanelContainer.new()
	tooltip.name = "ItemTooltip"
	tooltip.unique_name_in_owner = true
	tooltip.visible = false
	tooltip.z_index = 25
	tooltip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tooltip.theme_type_variation = &"ItemTooltip"
	root_ctrl.add_child(tooltip)
	tooltip.owner = hud

	var tvbox := VBoxContainer.new()
	tvbox.name = "TooltipVBox"
	tvbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tvbox.add_theme_constant_override("separation", 5)
	tooltip.add_child(tvbox)
	tvbox.owner = hud

	var tname := Label.new()
	tname.name = "TooltipName"
	tname.unique_name_in_owner = true
	tname.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tname.theme_type_variation = &"TooltipTitle"
	tvbox.add_child(tname)
	tname.owner = hud

	var tmeta := Label.new()
	tmeta.name = "TooltipMeta"
	tmeta.unique_name_in_owner = true
	tmeta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tmeta.theme_type_variation = &"TooltipMeta"
	tvbox.add_child(tmeta)
	tmeta.owner = hud

	var tsep := HSeparator.new()
	tsep.name = "TooltipSep"
	tsep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tvbox.add_child(tsep)
	tsep.owner = hud

	var tstats := Label.new()
	tstats.name = "TooltipStats"
	tstats.unique_name_in_owner = true
	tstats.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tstats.theme_type_variation = &"TooltipStats"
	tvbox.add_child(tstats)
	tstats.owner = hud

	var tdesc := Label.new()
	tdesc.name = "TooltipDesc"
	tdesc.unique_name_in_owner = true
	tdesc.custom_minimum_size = Vector2(230, 0)
	tdesc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tdesc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tdesc.theme_type_variation = &"TooltipDesc"
	tvbox.add_child(tdesc)
	tdesc.owner = hud

	return hud
