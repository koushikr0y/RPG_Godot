@tool
extends SceneTree
## Generates res://ui/wood_theme.tres and res://scenes/ui/hud.tscn using
## Theme Wood + ThemeBubble assets and enlarged icon-only buttons with a hover bubble.
## Run: godot --headless --path . --script res://tools/build_ui.gd

const THEME_PATH := "res://ui/wood_theme.tres"
const HUD_SCENE_PATH := "res://scenes/ui/hud.tscn"


func _initialize() -> void:
	var theme := _build_theme()
	var t_err := ResourceSaver.save(theme, THEME_PATH)
	if t_err != OK:
		push_error("Failed to save theme: %s" % error_string(t_err))
		quit(1)
		return

	var saved_theme := load(THEME_PATH) as Theme
	var hud := _build_hud(saved_theme)
	var packed := PackedScene.new()
	var p_err := packed.pack(hud)
	if p_err != OK:
		push_error("Failed to pack HUD scene: %s" % error_string(p_err))
		hud.free()
		quit(1)
		return

	var s_err := ResourceSaver.save(packed, HUD_SCENE_PATH)
	hud.free()
	if s_err != OK:
		push_error("Failed to save HUD scene: %s" % error_string(s_err))
		quit(1)
		return

	print("Built %s and %s" % [THEME_PATH, HUD_SCENE_PATH])
	quit(0)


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


func _build_theme() -> Theme:
	var theme := Theme.new()
	theme.default_font = load("res://Sprites/Ui/Font/NormalFont.ttf")
	theme.default_font_size = 15

	# Outer wood panel container
	var panel_sb := _make_nine_patch(
		"res://Sprites/Ui/Theme/Theme Wood/nine_path_panel.png",
		5.0, 5.0, 10.0, 10.0
	)
	theme.set_stylebox("panel", "PanelContainer", panel_sb)

	# Floating speech/tooltip bubble variation
	var bubble_sb := _make_nine_patch(
		"res://Sprites/Ui/Theme/Wip/ThemeBubble/nine_path_panel.png",
		5.0, 5.0, 12.0, 6.0
	)
	theme.set_type_variation("HoverBubble", "PanelContainer")
	theme.set_stylebox("panel", "HoverBubble", bubble_sb)

	theme.set_type_variation("BubbleLabel", "Label")
	theme.set_color("font_color", "BubbleLabel", Color(0.18, 0.11, 0.08, 1.0))
	theme.set_font_size("font_size", "BubbleLabel", 15)

	# Wood buttons (compact padding for big centered icons)
	var btn_normal := _make_nine_patch(
		"res://Sprites/Ui/Theme/Theme Wood/button_normal.png",
		4.0, 3.0, 8.0, 8.0
	)
	var btn_hover := _make_nine_patch(
		"res://Sprites/Ui/Theme/Theme Wood/button_hover.png",
		4.0, 3.0, 8.0, 8.0
	)
	var btn_pressed := _make_nine_patch(
		"res://Sprites/Ui/Theme/Theme Wood/button_pressed.png",
		4.0, 3.0, 8.0, 8.0
	)
	var btn_disabled := _make_nine_patch(
		"res://Sprites/Ui/Theme/Theme Wood/button_disabled.png",
		4.0, 3.0, 8.0, 8.0
	)
	var btn_focus := _make_nine_patch(
		"res://Sprites/Ui/Theme/Theme Wood/nine_path_focus.png",
		3.0, 3.0, 0.0, 0.0
	)

	theme.set_stylebox("normal", "Button", btn_normal)
	theme.set_stylebox("hover", "Button", btn_hover)
	theme.set_stylebox("pressed", "Button", btn_pressed)
	theme.set_stylebox("disabled", "Button", btn_disabled)
	theme.set_stylebox("focus", "Button", btn_focus)
	theme.set_constant("icon_max_width", "Button", 36)

	return theme


func _build_hud(theme: Theme) -> CanvasLayer:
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

	var equip_icon := AtlasTexture.new()
	equip_icon.atlas = load("res://Sprites/armor-sheet.png")
	equip_icon.region = Rect2(0, 0, 32, 32)

	var defs := [
		["EquipmentButton", equip_icon],
		["InventoryButton", load("res://Sprites/Bag.png")],
		["StatsButton", load("res://Sprites/stats.png")],
		["SkillsButton", load("res://Sprites/Scroll.png")],
	]

	for entry: Array in defs:
		var btn := Button.new()
		btn.name = entry[0]
		btn.text = ""
		btn.icon = entry[1]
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

	return hud
