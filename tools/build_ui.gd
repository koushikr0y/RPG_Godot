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
const STATS_CONTENT_PATH := "res://scenes/ui/stats_panel_content.tscn"
const SKILL_SLOT_PATH := "res://scenes/ui/skill_slot.tscn"
const SKILLS_CONTENT_PATH := "res://scenes/ui/skills_panel_content.tscn"
const SKILL_HOTBAR_SLOT_PATH := "res://scenes/ui/skill_hotbar_slot.tscn"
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

	if not _save_packed(_build_stats_content(), STATS_CONTENT_PATH):
		quit(1)
		return

	if not _save_packed(_build_skill_slot(), SKILL_SLOT_PATH):
		quit(1)
		return

	var saved_skill_slot := load(SKILL_SLOT_PATH) as PackedScene
	if not _save_packed(_build_skills_content(saved_skill_slot), SKILLS_CONTENT_PATH):
		quit(1)
		return

	if not _save_packed(_build_skill_hotbar_slot(), SKILL_HOTBAR_SLOT_PATH):
		quit(1)
		return

	var saved_panel := load(WINDOW_PANEL_PATH) as PackedScene
	var saved_grid := load(INVENTORY_GRID_PATH) as PackedScene
	var saved_eq_content := load(EQUIPMENT_CONTENT_PATH) as PackedScene
	var saved_stats_content := load(STATS_CONTENT_PATH) as PackedScene
	var saved_skills_content := load(SKILLS_CONTENT_PATH) as PackedScene
	var saved_hotbar_slot := load(SKILL_HOTBAR_SLOT_PATH) as PackedScene
	if not _save_packed(_build_hud(saved_theme, saved_panel, saved_grid, saved_eq_content, saved_stats_content, saved_skills_content, saved_hotbar_slot), HUD_SCENE_PATH):
		quit(1)
		return

	print("Built theme, window_panel, inventory, equipment, stats, skills, and hud")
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
	theme.set_color("font_outline_color", "TooltipDesc", Color(0.08, 0.05, 0.03, 1.0))
	theme.set_constant("outline_size", "TooltipDesc", 2)
	theme.set_font_size("font_size", "TooltipDesc", 15)

	# Stats Panel typography & compact + buttons
	theme.set_type_variation("StatsHeaderLabel", "Label")
	theme.set_font("font", "StatsHeaderLabel", bold_font)
	theme.set_color("font_color", "StatsHeaderLabel", Color(1.0, 0.96, 0.88, 1.0))
	theme.set_font_size("font_size", "StatsHeaderLabel", 17)

	theme.set_type_variation("StatsAttrName", "Label")
	theme.set_font("font", "StatsAttrName", semibold_font)
	theme.set_color("font_color", "StatsAttrName", Color(0.96, 0.93, 0.86, 1.0))
	theme.set_font_size("font_size", "StatsAttrName", 16)

	theme.set_type_variation("StatsAttrValue", "Label")
	theme.set_font("font", "StatsAttrValue", bold_font)
	theme.set_color("font_color", "StatsAttrValue", Color(1.0, 0.88, 0.45, 1.0))
	theme.set_font_size("font_size", "StatsAttrValue", 17)

	theme.set_type_variation("StatsDerivedKey", "Label")
	theme.set_font("font", "StatsDerivedKey", regular_font)
	theme.set_color("font_color", "StatsDerivedKey", Color(0.84, 0.8, 0.72, 1.0))
	theme.set_font_size("font_size", "StatsDerivedKey", 14)

	theme.set_type_variation("StatsDerivedVal", "Label")
	theme.set_font("font", "StatsDerivedVal", bold_font)
	theme.set_color("font_color", "StatsDerivedVal", Color(0.62, 0.96, 0.68, 1.0))
	theme.set_font_size("font_size", "StatsDerivedVal", 14)

	theme.set_type_variation("StatsPlusBtn", "Button")
	theme.set_stylebox("normal", "StatsPlusBtn", _make_nine_patch("res://Sprites/Ui/Theme/Theme Wood/button_normal.png", 4.0, 3.0, 4.0, 4.0))
	theme.set_stylebox("hover", "StatsPlusBtn", _make_nine_patch("res://Sprites/Ui/Theme/Theme Wood/button_hover.png", 4.0, 3.0, 4.0, 4.0))
	theme.set_stylebox("pressed", "StatsPlusBtn", _make_nine_patch("res://Sprites/Ui/Theme/Theme Wood/button_pressed.png", 4.0, 3.0, 4.0, 4.0))
	theme.set_stylebox("disabled", "StatsPlusBtn", _make_nine_patch("res://Sprites/Ui/Theme/Theme Wood/button_disabled.png", 4.0, 3.0, 4.0, 4.0))
	theme.set_stylebox("focus", "StatsPlusBtn", _make_nine_patch("res://Sprites/Ui/Theme/Theme Wood/nine_path_focus.png", 3.0, 3.0, 0.0, 0.0))
	theme.set_constant("icon_max_width", "StatsPlusBtn", 16)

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

	# Top-left Player Status Panel (Level, HP, MP, EXP bars)
	theme.set_type_variation("PlayerLevelLabel", "Label")
	theme.set_font("font", "PlayerLevelLabel", bold_font)
	theme.set_color("font_color", "PlayerLevelLabel", Color(1.0, 0.88, 0.45, 1.0))
	theme.set_color("font_outline_color", "PlayerLevelLabel", Color(0.14, 0.08, 0.05, 1.0))
	theme.set_constant("outline_size", "PlayerLevelLabel", 3)
	theme.set_font_size("font_size", "PlayerLevelLabel", 15)

	theme.set_type_variation("StatusBarLabel", "Label")
	theme.set_font("font", "StatusBarLabel", bold_font)
	theme.set_color("font_color", "StatusBarLabel", Color(1.0, 0.98, 0.92, 1.0))
	theme.set_color("font_outline_color", "StatusBarLabel", Color(0.1, 0.06, 0.04, 1.0))
	theme.set_constant("outline_size", "StatusBarLabel", 3)
	theme.set_font_size("font_size", "StatusBarLabel", 13)

	_register_bar_variation(theme, &"HpProgressBar", Color(0.82, 0.19, 0.22, 1.0), Color(0.96, 0.48, 0.46, 0.85))
	_register_bar_variation(theme, &"MpProgressBar", Color(0.18, 0.46, 0.88, 1.0), Color(0.48, 0.76, 1.0, 0.85))
	_register_bar_variation(theme, &"ExpProgressBar", Color(0.86, 0.66, 0.18, 1.0), Color(1.0, 0.88, 0.48, 0.85))

	return theme


func _register_bar_variation(theme: Theme, variation_name: StringName, fill_color: Color, top_border_color: Color) -> void:
	theme.set_type_variation(variation_name, "ProgressBar")

	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.14, 0.09, 0.07, 0.92)
	bg.border_color = Color(0.28, 0.17, 0.11, 1.0)
	bg.set_border_width_all(2)
	bg.set_corner_radius_all(3)

	var fill := StyleBoxFlat.new()
	fill.bg_color = fill_color
	fill.border_color = top_border_color
	fill.border_width_top = 1
	fill.border_width_left = 1
	fill.border_width_right = 1
	fill.border_width_bottom = 1
	fill.set_corner_radius_all(2)

	theme.set_stylebox("background", variation_name, bg)
	theme.set_stylebox("fill", variation_name, fill)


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
	slot.custom_minimum_size = Vector2(42, 42)
	slot.focus_mode = Control.FOCUS_ALL
	slot.mouse_filter = Control.MOUSE_FILTER_STOP
	slot.theme_type_variation = &"InventorySlot"
	slot.set_script(load("res://scenes/ui/inventory_slot.gd"))

	var icon := TextureRect.new()
	icon.name = "ItemIcon"
	icon.unique_name_in_owner = true
	icon.visible = false
	icon.custom_minimum_size = Vector2(28, 28)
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

	var hover_frame := NinePatchRect.new()
	hover_frame.name = "HoverFrame"
	hover_frame.unique_name_in_owner = true
	hover_frame.visible = false
	hover_frame.texture = load("res://Sprites/Ui/Theme/Theme Wood/nine_path_focus.png")
	hover_frame.patch_margin_left = 3
	hover_frame.patch_margin_right = 3
	hover_frame.patch_margin_top = 3
	hover_frame.patch_margin_bottom = 3
	hover_frame.modulate = Color(1.0, 0.9, 0.5, 0.95)
	hover_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_child(hover_frame)
	hover_frame.owner = slot

	return slot


func _build_inventory_grid(slot_scene: PackedScene) -> VBoxContainer:
	var root := VBoxContainer.new()
	root.name = "InventoryGrid"
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_theme_constant_override("separation", 4)
	root.set_script(load("res://scenes/ui/inventory_grid.gd"))
	root.set("slot_scene", slot_scene)

	var top_strip := HBoxContainer.new()
	top_strip.name = "TopStrip"
	root.add_child(top_strip)
	top_strip.owner = root

	var cap := Label.new()
	cap.name = "BagCapacityLabel"
	cap.unique_name_in_owner = true
	cap.text = "Bag: 0 / 25"
	cap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cap.theme_type_variation = &"StatsDerivedKey"
	top_strip.add_child(cap)
	cap.owner = root

	var gold := Label.new()
	gold.name = "GoldLabel"
	gold.unique_name_in_owner = true
	gold.text = "Gold: 0"
	gold.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	gold.theme_type_variation = &"StatsAttrValue"
	top_strip.add_child(gold)
	gold.owner = root

	var sep := HSeparator.new()
	sep.name = "InventorySep"
	root.add_child(sep)
	sep.owner = root

	var center := CenterContainer.new()
	center.name = "GridCenter"
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(center)
	center.owner = root

	var grid := GridContainer.new()
	grid.name = "SlotGrid"
	grid.unique_name_in_owner = true
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 4)
	center.add_child(grid)
	grid.owner = root

	for i in 25:
		var slot := slot_scene.instantiate()
		slot.name = "Slot_%02d" % (i + 1)
		grid.add_child(slot)
		slot.owner = root

	return root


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


func _build_stats_content() -> VBoxContainer:
	var root := VBoxContainer.new()
	root.name = "StatsPanelContent"
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_theme_constant_override("separation", 6)
	root.set_script(load("res://scenes/ui/stats_panel_content.gd"))

	var top_strip := HBoxContainer.new()
	top_strip.name = "TopStrip"
	root.add_child(top_strip)
	top_strip.owner = root

	var lvl := Label.new()
	lvl.name = "LevelLabel"
	lvl.unique_name_in_owner = true
	lvl.text = "Lv. 1"
	lvl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lvl.theme_type_variation = &"StatsHeaderLabel"
	top_strip.add_child(lvl)
	lvl.owner = root

	var pts := Label.new()
	pts.name = "PointsLabel"
	pts.unique_name_in_owner = true
	pts.text = "Points: 0"
	pts.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	pts.theme_type_variation = &"StatsHeaderLabel"
	top_strip.add_child(pts)
	pts.owner = root

	var sep1 := HSeparator.new()
	sep1.name = "AttrSep"
	root.add_child(sep1)
	sep1.owner = root

	var attr_box := VBoxContainer.new()
	attr_box.name = "AttributesBox"
	attr_box.add_theme_constant_override("separation", 5)
	root.add_child(attr_box)
	attr_box.owner = root

	var plus_tex := load("res://Sprites/Plus.png") as Texture2D
	var attr_defs := [
		["Strength", "StrValueLabel", "StrPlusBtn"],
		["Dexterity", "DexValueLabel", "DexPlusBtn"],
		["Intelligence", "IntValueLabel", "IntPlusBtn"],
	]
	for entry: Array in attr_defs:
		var attr_name: String = entry[0]
		var val_name: String = entry[1]
		var btn_name: String = entry[2]

		var row := HBoxContainer.new()
		row.name = "%sRow" % attr_name
		row.add_theme_constant_override("separation", 8)
		attr_box.add_child(row)
		row.owner = root

		var k := Label.new()
		k.name = "%sLabel" % attr_name
		k.text = attr_name
		k.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		k.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		k.theme_type_variation = &"StatsAttrName"
		row.add_child(k)
		k.owner = root

		var v := Label.new()
		v.name = val_name
		v.unique_name_in_owner = true
		v.text = "5"
		v.custom_minimum_size = Vector2(30, 0)
		v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		v.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		v.theme_type_variation = &"StatsAttrValue"
		row.add_child(v)
		v.owner = root

		var pbtn := Button.new()
		pbtn.name = btn_name
		pbtn.unique_name_in_owner = true
		pbtn.icon = plus_tex
		pbtn.expand_icon = true
		pbtn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pbtn.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
		pbtn.custom_minimum_size = Vector2(28, 28)
		pbtn.disabled = true
		pbtn.theme_type_variation = &"StatsPlusBtn"
		row.add_child(pbtn)
		pbtn.owner = root

	var sep2 := HSeparator.new()
	sep2.name = "CombatSep"
	root.add_child(sep2)
	sep2.owner = root

	var grid := GridContainer.new()
	grid.name = "CombatStatsGrid"
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 6)
	root.add_child(grid)
	grid.owner = root

	var derived_defs := [
		["HP", "HpValueLabel", "10/10"],
		["MP", "MpValueLabel", "10/10"],
		["DMG", "DmgValueLabel", "5"],
		["SPD", "SpdValueLabel", "60"],
		["CRIT", "CritValueLabel", "0%"],
		["CDMG", "CdmgValueLabel", "0%"],
	]
	for dentry: Array in derived_defs:
		var cell := HBoxContainer.new()
		cell.name = "%sCell" % dentry[0]
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(cell)
		cell.owner = root

		var dk := Label.new()
		dk.name = "%sKey" % dentry[0]
		dk.text = dentry[0]
		dk.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		dk.theme_type_variation = &"StatsDerivedKey"
		cell.add_child(dk)
		dk.owner = root

		var dv := Label.new()
		dv.name = dentry[1]
		dv.unique_name_in_owner = true
		dv.text = dentry[2]
		dv.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		dv.theme_type_variation = &"StatsDerivedVal"
		cell.add_child(dv)
		dv.owner = root

	return root


func _build_skill_slot() -> PanelContainer:
	var slot := PanelContainer.new()
	slot.name = "SkillSlot"
	slot.custom_minimum_size = Vector2(58, 58)
	slot.focus_mode = Control.FOCUS_ALL
	slot.mouse_filter = Control.MOUSE_FILTER_STOP
	slot.theme_type_variation = &"InventorySlot"
	slot.set_script(load("res://scenes/ui/skill_slot.gd"))

	var icon := TextureRect.new()
	icon.name = "SkillIcon"
	icon.unique_name_in_owner = true
	icon.custom_minimum_size = Vector2(42, 42)
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_child(icon)
	icon.owner = slot

	var dim := ColorRect.new()
	dim.name = "LockDim"
	dim.unique_name_in_owner = true
	dim.color = Color(0.05, 0.04, 0.06, 0.38)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_child(dim)
	dim.owner = slot

	var lock_rect := TextureRect.new()
	lock_rect.name = "LockIcon"
	lock_rect.unique_name_in_owner = true
	lock_rect.texture = load("res://Sprites/Lock.png")
	lock_rect.modulate = Color(1.0, 0.9, 0.55, 1.0)
	lock_rect.custom_minimum_size = Vector2(20, 22)
	lock_rect.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	lock_rect.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	lock_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	lock_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	lock_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_child(lock_rect)
	lock_rect.owner = slot

	return slot


func _build_skills_content(skill_slot_scene: PackedScene) -> VBoxContainer:
	var root := VBoxContainer.new()
	root.name = "SkillsPanelContent"
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_theme_constant_override("separation", 6)
	root.set_script(load("res://scenes/ui/skills_panel_content.gd"))

	var top_strip := HBoxContainer.new()
	top_strip.name = "TopStrip"
	root.add_child(top_strip)
	top_strip.owner = root

	var unlocked := Label.new()
	unlocked.name = "UnlockedLabel"
	unlocked.unique_name_in_owner = true
	unlocked.text = "Unlocked: 0 / 9"
	unlocked.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	unlocked.theme_type_variation = &"StatsDerivedKey"
	top_strip.add_child(unlocked)
	unlocked.owner = root

	var total_lbl := Label.new()
	total_lbl.name = "TotalSkillsLabel"
	total_lbl.unique_name_in_owner = true
	total_lbl.text = "Total: 9"
	total_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	total_lbl.theme_type_variation = &"StatsHeaderLabel"
	top_strip.add_child(total_lbl)
	total_lbl.owner = root

	var sep := HSeparator.new()
	sep.name = "SkillsSep"
	root.add_child(sep)
	sep.owner = root

	var center := CenterContainer.new()
	center.name = "SkillCenter"
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(center)
	center.owner = root

	var grid := GridContainer.new()
	grid.name = "SkillGrid"
	grid.unique_name_in_owner = true
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 10)
	center.add_child(grid)
	grid.owner = root

	for i in 9:
		var slot := skill_slot_scene.instantiate()
		slot.name = "SkillSlot_%02d" % (i + 1)
		grid.add_child(slot)
		slot.owner = root

	return root


func _build_skill_hotbar_slot() -> PanelContainer:
	var slot := PanelContainer.new()
	slot.name = "SkillHotbarSlot"
	slot.custom_minimum_size = Vector2(56, 56)
	slot.focus_mode = Control.FOCUS_ALL
	slot.mouse_filter = Control.MOUSE_FILTER_STOP
	slot.theme_type_variation = &"InventorySlot"
	slot.set_script(load("res://scenes/ui/skill_hotbar_slot.gd"))

	var icon := TextureRect.new()
	icon.name = "SkillIcon"
	icon.unique_name_in_owner = true
	icon.custom_minimum_size = Vector2(38, 38)
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_child(icon)
	icon.owner = slot

	var key_cap := TextureRect.new()
	key_cap.name = "KeyCap"
	key_cap.unique_name_in_owner = true
	key_cap.custom_minimum_size = Vector2(18, 18)
	key_cap.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	key_cap.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	key_cap.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	key_cap.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	key_cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_child(key_cap)
	key_cap.owner = slot

	var cd_dim := ColorRect.new()
	cd_dim.name = "CooldownDim"
	cd_dim.unique_name_in_owner = true
	cd_dim.visible = false
	cd_dim.color = Color(0.05, 0.04, 0.06, 0.52)
	cd_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_child(cd_dim)
	cd_dim.owner = slot

	var cd_lbl := Label.new()
	cd_lbl.name = "CooldownLabel"
	cd_lbl.unique_name_in_owner = true
	cd_lbl.visible = false
	cd_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cd_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cd_lbl.theme_type_variation = &"TooltipTitle"
	cd_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_child(cd_lbl)
	cd_lbl.owner = slot

	var hover_frame := NinePatchRect.new()
	hover_frame.name = "HoverFrame"
	hover_frame.unique_name_in_owner = true
	hover_frame.visible = false
	hover_frame.texture = load("res://Sprites/Ui/Theme/Theme Wood/nine_path_focus.png")
	hover_frame.patch_margin_left = 3
	hover_frame.patch_margin_right = 3
	hover_frame.patch_margin_top = 3
	hover_frame.patch_margin_bottom = 3
	hover_frame.modulate = Color(1.0, 0.9, 0.5, 0.95)
	hover_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_child(hover_frame)
	hover_frame.owner = slot

	return slot


func _add_status_bar(
	parent: Control,
	owner_node: Node,
	bar_name: String,
	label_name: String,
	variation_name: StringName,
	height_px: int,
	initial_text: String,
	max_val: float,
	curr_val: float
) -> void:
	var bar := ProgressBar.new()
	bar.name = bar_name
	bar.unique_name_in_owner = true
	bar.custom_minimum_size = Vector2(188, height_px)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.show_percentage = false
	bar.min_value = 0.0
	bar.max_value = max_val
	bar.value = curr_val
	bar.theme_type_variation = variation_name
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(bar)
	bar.owner = owner_node

	var lbl := Label.new()
	lbl.name = label_name
	lbl.unique_name_in_owner = true
	lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lbl.text = initial_text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.theme_type_variation = &"StatusBarLabel"
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(lbl)
	lbl.owner = owner_node


func _build_hud(
	theme: Theme,
	panel_scene: PackedScene,
	inventory_grid_scene: PackedScene,
	equipment_content_scene: PackedScene,
	stats_content_scene: PackedScene,
	skills_content_scene: PackedScene,
	hotbar_slot_scene: PackedScene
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
		["Stats", load("res://Sprites/stats.png"), stats_content_scene],
		["Skills", load("res://Sprites/Scroll.png"), skills_content_scene],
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

	var hotbar_margin := MarginContainer.new()
	hotbar_margin.name = "HotbarMargin"
	hotbar_margin.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	hotbar_margin.grow_horizontal = Control.GROW_DIRECTION_END
	hotbar_margin.grow_vertical = Control.GROW_DIRECTION_BEGIN
	hotbar_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hotbar_margin.add_theme_constant_override("margin_left", 16)
	hotbar_margin.add_theme_constant_override("margin_top", 16)
	hotbar_margin.add_theme_constant_override("margin_right", 16)
	hotbar_margin.add_theme_constant_override("margin_bottom", 16)
	root_ctrl.add_child(hotbar_margin)
	hotbar_margin.owner = hud

	var hotbar_panel := PanelContainer.new()
	hotbar_panel.name = "SkillHotbarPanel"
	hotbar_panel.unique_name_in_owner = true
	hotbar_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	hotbar_panel.set_script(load("res://scenes/ui/skill_hotbar.gd"))
	hotbar_margin.add_child(hotbar_panel)
	hotbar_panel.owner = hud

	var hotbar_row := HBoxContainer.new()
	hotbar_row.name = "HotbarRow"
	hotbar_row.unique_name_in_owner = true
	hotbar_row.add_theme_constant_override("separation", 8)
	hotbar_panel.add_child(hotbar_row)
	hotbar_row.owner = hud

	for i in 4:
		var hslot := hotbar_slot_scene.instantiate()
		hslot.name = "HotbarSlot_%d" % (i + 1)
		hotbar_row.add_child(hslot)
		hslot.owner = hud

	var status_margin := MarginContainer.new()
	status_margin.name = "PlayerStatusMargin"
	status_margin.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	status_margin.grow_horizontal = Control.GROW_DIRECTION_END
	status_margin.grow_vertical = Control.GROW_DIRECTION_END
	status_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status_margin.add_theme_constant_override("margin_left", 16)
	status_margin.add_theme_constant_override("margin_top", 16)
	status_margin.add_theme_constant_override("margin_right", 16)
	status_margin.add_theme_constant_override("margin_bottom", 16)
	root_ctrl.add_child(status_margin)
	status_margin.owner = hud

	var status_panel := PanelContainer.new()
	status_panel.name = "PlayerStatusPanel"
	status_panel.unique_name_in_owner = true
	status_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	status_panel.set_script(load("res://scenes/ui/player_status_panel.gd"))
	status_margin.add_child(status_panel)
	status_panel.owner = hud

	var status_row := HBoxContainer.new()
	status_row.name = "StatusRow"
	status_row.add_theme_constant_override("separation", 10)
	status_panel.add_child(status_row)
	status_row.owner = hud

	var left_col := VBoxContainer.new()
	left_col.name = "PortraitColumn"
	left_col.add_theme_constant_override("separation", 3)
	left_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	status_row.add_child(left_col)
	left_col.owner = hud

	var pframe := PanelContainer.new()
	pframe.name = "PlayerPortraitFrame"
	pframe.custom_minimum_size = Vector2(54, 54)
	pframe.theme_type_variation = &"PortraitFrame"
	pframe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left_col.add_child(pframe)
	pframe.owner = hud

	var portrait := TextureRect.new()
	portrait.name = "PlayerPortrait"
	portrait.texture = load("res://Sprites/Actor/Characters/Boy/Faceset.png")
	portrait.custom_minimum_size = Vector2(42, 42)
	portrait.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	portrait.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pframe.add_child(portrait)
	portrait.owner = hud

	var lv_lbl := Label.new()
	lv_lbl.name = "PlayerLevelLabel"
	lv_lbl.unique_name_in_owner = true
	lv_lbl.text = "Lv. 1"
	lv_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lv_lbl.theme_type_variation = &"PlayerLevelLabel"
	lv_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left_col.add_child(lv_lbl)
	lv_lbl.owner = hud

	var bars_col := VBoxContainer.new()
	bars_col.name = "BarsColumn"
	bars_col.custom_minimum_size = Vector2(188, 0)
	bars_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bars_col.add_theme_constant_override("separation", 5)
	status_row.add_child(bars_col)
	bars_col.owner = hud

	_add_status_bar(bars_col, hud, "HpBar", "HpBarLabel", &"HpProgressBar", 22, "HP  10 / 10", 10.0, 10.0)
	_add_status_bar(bars_col, hud, "MpBar", "MpBarLabel", &"MpProgressBar", 20, "MP  10 / 10", 10.0, 10.0)
	_add_status_bar(bars_col, hud, "ExpBar", "ExpBarLabel", &"ExpProgressBar", 18, "EXP  0 / 100", 100.0, 0.0)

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

	var map_btn := Button.new()
	map_btn.name = "WorldMapBtn"
	map_btn.unique_name_in_owner = true
	map_btn.text = ""
	map_btn.icon = load("res://Sprites/Items/Scroll/ScrollEmpty.png")
	map_btn.expand_icon = true
	map_btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	map_btn.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
	map_btn.focus_mode = Control.FOCUS_ALL
	map_btn.custom_minimum_size = Vector2(56, 56)
	row.add_child(map_btn)
	map_btn.owner = hud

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

	var t_act_btn := Button.new()
	t_act_btn.name = "TooltipActionBtn"
	t_act_btn.unique_name_in_owner = true
	t_act_btn.visible = false
	t_act_btn.custom_minimum_size = Vector2(180, 32)
	t_act_btn.text = "Use / Equip"
	tvbox.add_child(t_act_btn)
	t_act_btn.owner = hud

	_add_quest_tracker_to_hud(root_ctrl, hud)
	_add_dialogue_box_to_hud(root_ctrl, hud)
	_add_shop_panel_to_hud(root_ctrl, hud)
	_add_boss_bar_to_hud(root_ctrl, hud)
	_add_campaign_overlay_to_hud(root_ctrl, hud)
	_add_world_map_to_hud(root_ctrl, hud)
	_add_mobile_pause_to_hud(root_ctrl, hud)
	_add_mobile_controls_to_hud(root_ctrl, hud)

	return hud


func _add_quest_tracker_to_hud(root_ctrl: Control, hud: CanvasLayer) -> void:
	var q_margin := MarginContainer.new()
	q_margin.name = "QuestTrackerMargin"
	q_margin.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	q_margin.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	q_margin.grow_vertical = Control.GROW_DIRECTION_END
	q_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	q_margin.add_theme_constant_override("margin_left", 16)
	q_margin.add_theme_constant_override("margin_top", 16)
	q_margin.add_theme_constant_override("margin_right", 16)
	q_margin.add_theme_constant_override("margin_bottom", 16)
	root_ctrl.add_child(q_margin)
	q_margin.owner = hud

	var q_panel := PanelContainer.new()
	q_panel.name = "QuestTrackerPanel"
	q_panel.unique_name_in_owner = true
	q_panel.custom_minimum_size = Vector2(260, 0)
	q_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	q_panel.theme_type_variation = &"ItemTooltip"
	q_panel.set_script(load("res://scenes/ui/quest_tracker.gd"))
	q_margin.add_child(q_panel)
	q_panel.owner = hud

	var q_vbox := VBoxContainer.new()
	q_vbox.name = "QuestVBox"
	q_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	q_vbox.add_theme_constant_override("separation", 4)
	q_panel.add_child(q_vbox)
	q_vbox.owner = hud

	var q_hdr := HBoxContainer.new()
	q_hdr.name = "QuestHeaderRow"
	q_hdr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	q_vbox.add_child(q_hdr)
	q_hdr.owner = hud

	var q_hdr_lbl := Label.new()
	q_hdr_lbl.name = "QuestHeaderLabel"
	q_hdr_lbl.text = "Quest Log"
	q_hdr_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	q_hdr_lbl.theme_type_variation = &"TooltipMeta"
	q_hdr_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	q_hdr.add_child(q_hdr_lbl)
	q_hdr_lbl.owner = hud

	var seals_lbl := Label.new()
	seals_lbl.name = "SealsBadgeLabel"
	seals_lbl.unique_name_in_owner = true
	seals_lbl.text = "Seals: 0 / 3"
	seals_lbl.theme_type_variation = &"PlayerLevelLabel"
	seals_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	q_hdr.add_child(seals_lbl)
	seals_lbl.owner = hud

	var mq_title := Label.new()
	mq_title.name = "MainQuestTitle"
	mq_title.unique_name_in_owner = true
	mq_title.text = "The Shattered Seals"
	mq_title.theme_type_variation = &"TooltipTitle"
	mq_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	q_vbox.add_child(mq_title)
	mq_title.owner = hud

	var mq_obj := Label.new()
	mq_obj.name = "MainQuestObjective"
	mq_obj.unique_name_in_owner = true
	mq_obj.custom_minimum_size = Vector2(228, 0)
	mq_obj.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mq_obj.text = "Speak with Elder Rowan at Oakvale Town Hall"
	mq_obj.theme_type_variation = &"TooltipDesc"
	mq_obj.mouse_filter = Control.MOUSE_FILTER_IGNORE
	q_vbox.add_child(mq_obj)
	mq_obj.owner = hud

	var side_lbl := Label.new()
	side_lbl.name = "SideQuestsLabel"
	side_lbl.unique_name_in_owner = true
	side_lbl.visible = false
	side_lbl.custom_minimum_size = Vector2(228, 0)
	side_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	side_lbl.theme_type_variation = &"TooltipStats"
	side_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	q_vbox.add_child(side_lbl)
	side_lbl.owner = hud


func _add_dialogue_box_to_hud(root_ctrl: Control, hud: CanvasLayer) -> void:
	var d_margin := MarginContainer.new()
	d_margin.name = "DialogueMargin"
	d_margin.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	d_margin.grow_horizontal = Control.GROW_DIRECTION_BOTH
	d_margin.grow_vertical = Control.GROW_DIRECTION_BEGIN
	d_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	d_margin.add_theme_constant_override("margin_left", 16)
	d_margin.add_theme_constant_override("margin_right", 16)
	d_margin.add_theme_constant_override("margin_bottom", 96)
	root_ctrl.add_child(d_margin)
	d_margin.owner = hud

	var d_box := PanelContainer.new()
	d_box.name = "DialogueBox"
	d_box.unique_name_in_owner = true
	d_box.visible = false
	d_box.z_index = 18
	d_box.custom_minimum_size = Vector2(560, 132)
	d_box.mouse_filter = Control.MOUSE_FILTER_STOP
	d_box.theme_type_variation = &"ItemTooltip"
	d_box.set_script(load("res://scenes/ui/dialogue_box.gd"))
	d_margin.add_child(d_box)
	d_box.owner = hud

	var d_row := HBoxContainer.new()
	d_row.name = "DialogueRow"
	d_row.add_theme_constant_override("separation", 12)
	d_box.add_child(d_row)
	d_row.owner = hud

	var pframe := PanelContainer.new()
	pframe.name = "DialoguePortraitFrame"
	pframe.custom_minimum_size = Vector2(72, 72)
	pframe.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pframe.theme_type_variation = &"PortraitFrame"
	pframe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	d_row.add_child(pframe)
	pframe.owner = hud

	var d_port := TextureRect.new()
	d_port.name = "DialoguePortrait"
	d_port.unique_name_in_owner = true
	d_port.custom_minimum_size = Vector2(56, 56)
	d_port.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	d_port.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	d_port.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	d_port.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	d_port.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pframe.add_child(d_port)
	d_port.owner = hud

	var d_col := VBoxContainer.new()
	d_col.name = "DialogueTextColumn"
	d_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	d_col.add_theme_constant_override("separation", 6)
	d_row.add_child(d_col)
	d_col.owner = hud

	var d_spk := Label.new()
	d_spk.name = "DialogueSpeaker"
	d_spk.unique_name_in_owner = true
	d_spk.text = "Speaker"
	d_spk.theme_type_variation = &"TooltipTitle"
	d_spk.mouse_filter = Control.MOUSE_FILTER_IGNORE
	d_col.add_child(d_spk)
	d_spk.owner = hud

	var d_body := Label.new()
	d_body.name = "DialogueBody"
	d_body.unique_name_in_owner = true
	d_body.custom_minimum_size = Vector2(440, 48)
	d_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	d_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d_body.theme_type_variation = &"TooltipDesc"
	d_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	d_col.add_child(d_body)
	d_body.owner = hud

	var d_choices := HBoxContainer.new()
	d_choices.name = "DialogueChoices"
	d_choices.unique_name_in_owner = true
	d_choices.add_theme_constant_override("separation", 8)
	d_col.add_child(d_choices)
	d_choices.owner = hud

	var d_hint := Label.new()
	d_hint.name = "DialogueHint"
	d_hint.unique_name_in_owner = true
	d_hint.text = "[E / Space] Continue"
	d_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	d_hint.theme_type_variation = &"TooltipMeta"
	d_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	d_col.add_child(d_hint)
	d_hint.owner = hud


func _add_shop_panel_to_hud(root_ctrl: Control, hud: CanvasLayer) -> void:
	var s_center := CenterContainer.new()
	s_center.name = "ShopCenter"
	s_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	s_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_ctrl.add_child(s_center)
	s_center.owner = hud

	var s_panel := PanelContainer.new()
	s_panel.name = "ShopPanel"
	s_panel.unique_name_in_owner = true
	s_panel.visible = false
	s_panel.z_index = 22
	s_panel.custom_minimum_size = Vector2(660, 360)
	s_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	s_panel.theme_type_variation = &"ItemTooltip"
	s_panel.set_script(load("res://scenes/ui/shop_panel.gd"))
	s_center.add_child(s_panel)
	s_panel.owner = hud

	var s_vbox := VBoxContainer.new()
	s_vbox.name = "ShopVBox"
	s_vbox.add_theme_constant_override("separation", 8)
	s_panel.add_child(s_vbox)
	s_vbox.owner = hud

	var s_hdr := HBoxContainer.new()
	s_hdr.name = "ShopHeader"
	s_hdr.add_theme_constant_override("separation", 10)
	s_vbox.add_child(s_hdr)
	s_hdr.owner = hud

	var s_title := Label.new()
	s_title.name = "ShopTitle"
	s_title.text = "Oakvale Outfitters"
	s_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s_title.theme_type_variation = &"TooltipTitle"
	s_hdr.add_child(s_title)
	s_title.owner = hud

	var s_gold := Label.new()
	s_gold.name = "ShopGoldLabel"
	s_gold.unique_name_in_owner = true
	s_gold.text = "Gold: 150"
	s_gold.theme_type_variation = &"PlayerLevelLabel"
	s_hdr.add_child(s_gold)
	s_gold.owner = hud

	var s_close := Button.new()
	s_close.name = "ShopCloseBtn"
	s_close.unique_name_in_owner = true
	s_close.text = "Close"
	s_close.custom_minimum_size = Vector2(72, 28)
	s_hdr.add_child(s_close)
	s_close.owner = hud

	var s_stock := Label.new()
	s_stock.name = "ShopStockLabel"
	s_stock.unique_name_in_owner = true
	s_stock.text = "Complete Caravan Supply for Tier-2 Gear"
	s_stock.theme_type_variation = &"TooltipMeta"
	s_vbox.add_child(s_stock)
	s_stock.owner = hud

	var s_cols := HBoxContainer.new()
	s_cols.name = "ShopColumns"
	s_cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	s_cols.add_theme_constant_override("separation", 14)
	s_vbox.add_child(s_cols)
	s_cols.owner = hud

	for col_def: Array in [["Buy Goods", "ShopBuyList"], ["Sell Bag Items", "ShopSellList"]]:
		var col_box := VBoxContainer.new()
		col_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
		col_box.add_theme_constant_override("separation", 4)
		s_cols.add_child(col_box)
		col_box.owner = hud

		var chdr := Label.new()
		chdr.text = str(col_def[0])
		chdr.theme_type_variation = &"TooltipMeta"
		col_box.add_child(chdr)
		chdr.owner = hud

		var scroll := ScrollContainer.new()
		scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		col_box.add_child(scroll)
		scroll.owner = hud

		var list := VBoxContainer.new()
		list.name = str(col_def[1])
		list.unique_name_in_owner = true
		list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		list.add_theme_constant_override("separation", 4)
		scroll.add_child(list)
		list.owner = hud


func _add_boss_bar_to_hud(root_ctrl: Control, hud: CanvasLayer) -> void:
	var b_margin := MarginContainer.new()
	b_margin.name = "BossBarMargin"
	b_margin.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	b_margin.grow_horizontal = Control.GROW_DIRECTION_BOTH
	b_margin.grow_vertical = Control.GROW_DIRECTION_END
	b_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b_margin.add_theme_constant_override("margin_top", 16)
	root_ctrl.add_child(b_margin)
	b_margin.owner = hud

	var b_panel := PanelContainer.new()
	b_panel.name = "BossHealthBar"
	b_panel.unique_name_in_owner = true
	b_panel.visible = false
	b_panel.z_index = 16
	b_panel.custom_minimum_size = Vector2(360, 0)
	b_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b_panel.theme_type_variation = &"ItemTooltip"
	b_panel.set_script(load("res://scenes/ui/boss_health_bar.gd"))
	b_margin.add_child(b_panel)
	b_panel.owner = hud

	var b_vbox := VBoxContainer.new()
	b_vbox.name = "BossVBox"
	b_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b_vbox.add_theme_constant_override("separation", 4)
	b_panel.add_child(b_vbox)
	b_vbox.owner = hud

	var b_name := Label.new()
	b_name.name = "BossNameLabel"
	b_name.unique_name_in_owner = true
	b_name.text = "Demon Cyclops"
	b_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b_name.theme_type_variation = &"TooltipTitle"
	b_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b_vbox.add_child(b_name)
	b_name.owner = hud

	var b_bar := ProgressBar.new()
	b_bar.name = "BossHpBar"
	b_bar.unique_name_in_owner = true
	b_bar.custom_minimum_size = Vector2(336, 22)
	b_bar.show_percentage = false
	b_bar.theme_type_variation = &"HpProgressBar"
	b_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b_vbox.add_child(b_bar)
	b_bar.owner = hud

	var b_lbl := Label.new()
	b_lbl.name = "BossHpLabel"
	b_lbl.unique_name_in_owner = true
	b_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	b_lbl.text = "300 / 300"
	b_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	b_lbl.theme_type_variation = &"StatusBarLabel"
	b_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b_bar.add_child(b_lbl)
	b_lbl.owner = hud


func _add_campaign_overlay_to_hud(root_ctrl: Control, hud: CanvasLayer) -> void:
	var c_center := CenterContainer.new()
	c_center.name = "CampaignCenter"
	c_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_ctrl.add_child(c_center)
	c_center.owner = hud

	var c_panel := PanelContainer.new()
	c_panel.name = "CampaignOverlay"
	c_panel.unique_name_in_owner = true
	c_panel.visible = false
	c_panel.z_index = 30
	c_panel.custom_minimum_size = Vector2(440, 210)
	c_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	c_panel.theme_type_variation = &"ItemTooltip"
	c_panel.set_script(load("res://scenes/ui/campaign_overlay.gd"))
	c_center.add_child(c_panel)
	c_panel.owner = hud

	var c_vbox := VBoxContainer.new()
	c_vbox.name = "CampaignVBox"
	c_vbox.add_theme_constant_override("separation", 12)
	c_panel.add_child(c_vbox)
	c_vbox.owner = hud

	var c_title := Label.new()
	c_title.name = "CampaignTitleLabel"
	c_title.unique_name_in_owner = true
	c_title.text = "Victory!"
	c_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	c_title.theme_type_variation = &"TooltipTitle"
	c_vbox.add_child(c_title)
	c_title.owner = hud

	var c_body := Label.new()
	c_body.name = "CampaignBodyLabel"
	c_body.unique_name_in_owner = true
	c_body.custom_minimum_size = Vector2(400, 72)
	c_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	c_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	c_body.theme_type_variation = &"TooltipDesc"
	c_vbox.add_child(c_body)
	c_body.owner = hud

	var c_btns := HBoxContainer.new()
	c_btns.name = "CampaignButtons"
	c_btns.alignment = BoxContainer.ALIGNMENT_CENTER
	c_btns.add_theme_constant_override("separation", 10)
	c_vbox.add_child(c_btns)
	c_btns.owner = hud

	for bname: String in ["CampaignPrimaryBtn", "CampaignSecondaryBtn", "CampaignTertiaryBtn"]:
		var btn := Button.new()
		btn.name = bname
		btn.unique_name_in_owner = true
		btn.custom_minimum_size = Vector2(128, 32)
		c_btns.add_child(btn)
		btn.owner = hud


func _add_world_map_to_hud(root_ctrl: Control, hud: CanvasLayer) -> void:
	var m_center := CenterContainer.new()
	m_center.name = "WorldMapCenter"
	m_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	m_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_ctrl.add_child(m_center)
	m_center.owner = hud

	var m_panel := PanelContainer.new()
	m_panel.name = "WorldMapOverlay"
	m_panel.unique_name_in_owner = true
	m_panel.visible = false
	m_panel.z_index = 28
	m_panel.custom_minimum_size = Vector2(552, 468)
	m_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	m_panel.theme_type_variation = &"ItemTooltip"
	m_panel.set_script(load("res://scenes/ui/world_map_overlay.gd"))
	m_center.add_child(m_panel)
	m_panel.owner = hud

	var m_vbox := VBoxContainer.new()
	m_vbox.name = "MapVBox"
	m_vbox.add_theme_constant_override("separation", 8)
	m_panel.add_child(m_vbox)
	m_vbox.owner = hud

	var hdr := HBoxContainer.new()
	hdr.name = "MapHeaderRow"
	hdr.add_theme_constant_override("separation", 10)
	m_vbox.add_child(hdr)
	hdr.owner = hud

	var m_title := Label.new()
	m_title.name = "MapTitleLabel"
	m_title.text = "World Map"
	m_title.theme_type_variation = &"TooltipTitle"
	hdr.add_child(m_title)
	m_title.owner = hud

	var z_badge := Label.new()
	z_badge.name = "MapZoneBadge"
	z_badge.unique_name_in_owner = true
	z_badge.text = "Oakvale Valley"
	z_badge.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	z_badge.theme_type_variation = &"TooltipMeta"
	hdr.add_child(z_badge)
	z_badge.owner = hud

	var s_lbl := Label.new()
	s_lbl.name = "MapSealsLabel"
	s_lbl.unique_name_in_owner = true
	s_lbl.text = "Seals: 0 / 3"
	s_lbl.theme_type_variation = &"PlayerLevelLabel"
	hdr.add_child(s_lbl)
	s_lbl.owner = hud

	var close_btn := Button.new()
	close_btn.name = "MapCloseBtn"
	close_btn.unique_name_in_owner = true
	close_btn.text = "Close"
	close_btn.custom_minimum_size = Vector2(68, 28)
	hdr.add_child(close_btn)
	close_btn.owner = hud

	var canvas := Control.new()
	canvas.name = "WorldMapCanvas"
	canvas.unique_name_in_owner = true
	canvas.custom_minimum_size = Vector2(512, 336)
	canvas.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	canvas.set_script(load("res://scenes/ui/world_map_canvas.gd"))
	m_vbox.add_child(canvas)
	canvas.owner = hud

	var legend := HBoxContainer.new()
	legend.name = "MapLegendRow"
	legend.alignment = BoxContainer.ALIGNMENT_CENTER
	legend.add_theme_constant_override("separation", 14)
	m_vbox.add_child(legend)
	legend.owner = hud

	var legend_defs := [
		["You", Color(1.0, 0.96, 0.42, 1.0)],
		["NPC", Color(0.40, 0.92, 1.0, 1.0)],
		["Corrupted Seal", Color(0.96, 0.32, 0.62, 1.0)],
		["Cleansed Seal", Color(0.35, 0.96, 0.58, 1.0)],
		["Chest", Color(1.0, 0.86, 0.25, 1.0)],
		["Boss", Color(1.0, 0.30, 0.30, 1.0)],
	]
	for entry: Array in legend_defs:
		var item_row := HBoxContainer.new()
		item_row.name = "Legend_%s" % str(entry[0]).replace(" ", "")
		item_row.add_theme_constant_override("separation", 5)
		legend.add_child(item_row)
		item_row.owner = hud

		var swatch := ColorRect.new()
		swatch.custom_minimum_size = Vector2(10, 10)
		swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		swatch.color = entry[1]
		item_row.add_child(swatch)
		swatch.owner = hud

		var lbl := Label.new()
		lbl.text = str(entry[0])
		lbl.theme_type_variation = &"TooltipDesc"
		item_row.add_child(lbl)
		lbl.owner = hud

	var status_lbl := Label.new()
	status_lbl.name = "MapStatusLabel"
	status_lbl.unique_name_in_owner = true
	status_lbl.text = "Hover any marker to inspect   •   [M] or [Esc] to close"
	status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_lbl.theme_type_variation = &"TooltipMeta"
	m_vbox.add_child(status_lbl)
	status_lbl.owner = hud


func _add_mobile_pause_to_hud(root_ctrl: Control, hud: CanvasLayer) -> void:
	var p_margin := MarginContainer.new()
	p_margin.name = "MobilePauseMargin"
	p_margin.unique_name_in_owner = true
	p_margin.visible = false
	p_margin.z_index = 18
	p_margin.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	p_margin.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	p_margin.grow_vertical = Control.GROW_DIRECTION_END
	p_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p_margin.add_theme_constant_override("margin_left", 8)
	p_margin.add_theme_constant_override("margin_top", 16)
	p_margin.add_theme_constant_override("margin_right", 16)
	p_margin.add_theme_constant_override("margin_bottom", 8)
	root_ctrl.add_child(p_margin)
	p_margin.owner = hud

	var p_panel := PanelContainer.new()
	p_panel.name = "MobilePausePanel"
	p_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	p_margin.add_child(p_panel)
	p_panel.owner = hud

	var p_btn := Button.new()
	p_btn.name = "MobilePauseBtn"
	p_btn.unique_name_in_owner = true
	p_btn.text = "||"
	p_btn.custom_minimum_size = Vector2(60, 60)
	p_btn.focus_mode = Control.FOCUS_NONE
	p_panel.add_child(p_btn)
	p_btn.owner = hud


func _add_mobile_controls_to_hud(root_ctrl: Control, hud: CanvasLayer) -> void:
	var m_root := Control.new()
	m_root.name = "MobileControlsRoot"
	m_root.unique_name_in_owner = true
	m_root.visible = false
	m_root.z_index = 12
	m_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	m_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m_root.set_script(load("res://scenes/ui/mobile_controls.gd"))
	root_ctrl.add_child(m_root)
	m_root.owner = hud

	# Left-side floating virtual joystick zone (anchors below top-left ActionPanel, clear of center hotbar)
	var j_zone := Control.new()
	j_zone.name = "MobileJoystickZone"
	j_zone.unique_name_in_owner = true
	j_zone.anchor_left = 0.0
	j_zone.anchor_top = 0.30
	j_zone.anchor_right = 0.35
	j_zone.anchor_bottom = 1.0
	j_zone.offset_left = 12.0
	j_zone.offset_top = 0.0
	j_zone.offset_right = 0.0
	j_zone.offset_bottom = -12.0
	j_zone.mouse_filter = Control.MOUSE_FILTER_PASS
	m_root.add_child(j_zone)
	j_zone.owner = hud

	var j_base := TextureRect.new()
	j_base.name = "JoystickBase"
	j_base.unique_name_in_owner = true
	j_base.texture = load("res://Sprites/Ui/Receptacle/Receptacle Sphere/BackgroundWood.png")
	j_base.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	j_base.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	j_base.size = Vector2(156.0, 156.0)
	j_base.position = Vector2(20.0, 310.0)
	j_base.modulate = Color(1.0, 1.0, 1.0, 0.58)
	j_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	j_zone.add_child(j_base)
	j_base.owner = hud

	var j_knob := TextureRect.new()
	j_knob.name = "JoystickKnob"
	j_knob.unique_name_in_owner = true
	j_knob.texture = load("res://Sprites/Ui/Input/Gamepad/JoystickLeft.png")
	j_knob.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	j_knob.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	j_knob.custom_minimum_size = Vector2(68, 68)
	j_knob.size = Vector2(68, 68)
	j_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	j_base.add_child(j_knob)
	j_knob.owner = hud

	# Bottom-right combat cluster: Attack, Dash, Contextual Interact (large mobile touch targets)
	var c_cluster := Control.new()
	c_cluster.name = "MobileCombatCluster"
	c_cluster.unique_name_in_owner = true
	c_cluster.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	c_cluster.offset_left = -288.0
	c_cluster.offset_top = -244.0
	c_cluster.offset_right = -20.0
	c_cluster.offset_bottom = -20.0
	c_cluster.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m_root.add_child(c_cluster)
	c_cluster.owner = hud

	var atk_btn := Button.new()
	atk_btn.name = "MobileAttackBtn"
	atk_btn.unique_name_in_owner = true
	atk_btn.position = Vector2(160.0, 114.0)
	atk_btn.size = Vector2(104.0, 104.0)
	atk_btn.custom_minimum_size = Vector2(104.0, 104.0)
	atk_btn.icon = load("res://Sprites/Items/Weapons/Sword/Sprite.png")
	atk_btn.expand_icon = true
	atk_btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	atk_btn.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
	atk_btn.focus_mode = Control.FOCUS_NONE
	c_cluster.add_child(atk_btn)
	atk_btn.owner = hud

	var atk_lbl := Label.new()
	atk_lbl.text = "ATK"
	atk_lbl.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	atk_lbl.offset_top = -22.0
	atk_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	atk_lbl.theme_type_variation = &"SlotCountLabel"
	atk_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	atk_btn.add_child(atk_lbl)
	atk_lbl.owner = hud

	var boot_tex := AtlasTexture.new()
	boot_tex.atlas = load("res://Sprites/armor-sheet.png")
	boot_tex.region = Rect2(96, 0, 32, 32)

	var dash_btn := Button.new()
	dash_btn.name = "MobileDashBtn"
	dash_btn.unique_name_in_owner = true
	dash_btn.position = Vector2(56.0, 134.0)
	dash_btn.size = Vector2(82.0, 82.0)
	dash_btn.custom_minimum_size = Vector2(82.0, 82.0)
	dash_btn.icon = boot_tex
	dash_btn.expand_icon = true
	dash_btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dash_btn.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
	dash_btn.focus_mode = Control.FOCUS_NONE
	c_cluster.add_child(dash_btn)
	dash_btn.owner = hud

	var dash_lbl := Label.new()
	dash_lbl.text = "DASH"
	dash_lbl.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	dash_lbl.offset_top = -20.0
	dash_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dash_lbl.theme_type_variation = &"SlotCountLabel"
	dash_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dash_btn.add_child(dash_lbl)
	dash_lbl.owner = hud

	var dash_cd_dim := ColorRect.new()
	dash_cd_dim.name = "DashCooldownDim"
	dash_cd_dim.unique_name_in_owner = true
	dash_cd_dim.visible = false
	dash_cd_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dash_cd_dim.color = Color(0.05, 0.04, 0.08, 0.58)
	dash_cd_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dash_btn.add_child(dash_cd_dim)
	dash_cd_dim.owner = hud

	var dash_cd_lbl := Label.new()
	dash_cd_lbl.name = "DashCooldownLabel"
	dash_cd_lbl.unique_name_in_owner = true
	dash_cd_lbl.visible = false
	dash_cd_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dash_cd_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dash_cd_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	dash_cd_lbl.theme_type_variation = &"TooltipTitle"
	dash_cd_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dash_btn.add_child(dash_cd_lbl)
	dash_cd_lbl.owner = hud

	var int_btn := Button.new()
	int_btn.name = "MobileInteractBtn"
	int_btn.unique_name_in_owner = true
	int_btn.position = Vector2(174.0, 12.0)
	int_btn.size = Vector2(84.0, 84.0)
	int_btn.custom_minimum_size = Vector2(84.0, 84.0)
	int_btn.icon = load("res://Sprites/Ui/Skill Icon/Job & Action/Interact.png")
	int_btn.expand_icon = true
	int_btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	int_btn.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
	int_btn.focus_mode = Control.FOCUS_NONE
	c_cluster.add_child(int_btn)
	int_btn.owner = hud

	var int_lbl := Label.new()
	int_lbl.name = "InteractContextLabel"
	int_lbl.unique_name_in_owner = true
	int_lbl.text = "USE"
	int_lbl.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	int_lbl.offset_top = -18.0
	int_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	int_lbl.theme_type_variation = &"SlotCountLabel"
	int_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	int_btn.add_child(int_lbl)
	int_lbl.owner = hud
