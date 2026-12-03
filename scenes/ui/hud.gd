extends CanvasLayer
## In-game HUD overlay hosting the bottom-right icon action bar and floating hover bubble.
## Button actions will be wired in a future step.

const BUTTON_LABELS := {
	&"EquipmentButton": "Equipment",
	&"InventoryButton": "Inventory",
	&"StatsButton": "Stats",
	&"SkillsButton": "Skills",
	&"WorldMapBtn": "World Map",
}

@onready var root_control: Control = $RootControl
@onready var safe_margin: MarginContainer = $RootControl/SafeMargin
@onready var action_panel: PanelContainer = get_node_or_null("RootControl/SafeMargin/ActionPanel") as PanelContainer
@onready var hotbar_margin: MarginContainer = $RootControl/HotbarMargin
@onready var player_status_margin: MarginContainer = $RootControl/PlayerStatusMargin
@onready var quest_tracker_margin: MarginContainer = get_node_or_null("RootControl/QuestTrackerMargin") as MarginContainer
@onready var dialogue_margin: MarginContainer = get_node_or_null("RootControl/DialogueMargin") as MarginContainer
@onready var skill_hotbar_panel: PanelContainer = %SkillHotbarPanel
@onready var button_row: HBoxContainer = %ButtonRow
@onready var hover_bubble: PanelContainer = %HoverBubble
@onready var bubble_label: Label = %BubbleLabel
@onready var item_tooltip: PanelContainer = %ItemTooltip
@onready var tooltip_name: Label = %TooltipName
@onready var tooltip_meta: Label = %TooltipMeta
@onready var tooltip_stats: Label = %TooltipStats
@onready var tooltip_desc: Label = %TooltipDesc
@onready var tooltip_action_btn: Button = get_node_or_null("%TooltipActionBtn") as Button
@onready var equipment_panel: PanelContainer = %EquipmentPanel
@onready var inventory_panel: PanelContainer = %InventoryPanel
@onready var stats_panel: PanelContainer = %StatsPanel
@onready var skills_panel: PanelContainer = %SkillsPanel
@onready var world_map_btn: Button = get_node_or_null("%WorldMapBtn") as Button
@onready var world_map_overlay: PanelContainer = get_node_or_null("%WorldMapOverlay") as PanelContainer
@onready var mobile_pause_margin: MarginContainer = get_node_or_null("%MobilePauseMargin") as MarginContainer
@onready var mobile_pause_btn: Button = get_node_or_null("%MobilePauseBtn") as Button
@onready var mobile_controls_root: Control = get_node_or_null("%MobileControlsRoot") as Control
@onready var dialogue_box: PanelContainer = get_node_or_null("%DialogueBox") as PanelContainer
@onready var shop_panel: PanelContainer = get_node_or_null("%ShopPanel") as PanelContainer
@onready var campaign_overlay: PanelContainer = get_node_or_null("%CampaignOverlay") as PanelContainer

var _is_mobile_ui: bool = false


var _active_button: Button = null
var _active_slot: Control = null
var _tween: Tween = null


func _ready() -> void:
	_apply_safe_area()
	get_viewport().size_changed.connect(_apply_safe_area)
	_wire_buttons()
	_wire_equipment_tooltips()
	_wire_inventory_tooltips()
	_wire_skills_tooltips()
	_wire_hotbar_tooltips()
	if world_map_btn and world_map_overlay and world_map_overlay.has_method("toggle_map"):
		world_map_btn.pressed.connect(func() -> void: world_map_overlay.toggle_map())
	if mobile_pause_btn:
		mobile_pause_btn.pressed.connect(_on_mobile_pause_pressed)
	for modal: Control in [dialogue_box, shop_panel, world_map_overlay, campaign_overlay, equipment_panel, inventory_panel, stats_panel, skills_panel]:
		if modal and not modal.visibility_changed.is_connected(_refresh_mobile_overlay_visibility):
			modal.visibility_changed.connect(_refresh_mobile_overlay_visibility)
	if hover_bubble:
		hover_bubble.visible = false
	if item_tooltip:
		item_tooltip.visible = false
	if tooltip_action_btn:
		tooltip_action_btn.visible = false
		tooltip_action_btn.pressed.connect(_on_tooltip_action_pressed)
	var pm := get_node_or_null("/root/PlatformManager")
	if pm:
		if pm.has_signal("mobile_mode_changed"):
			pm.mobile_mode_changed.connect(_on_mobile_mode_changed)
		_on_mobile_mode_changed(pm.has_method("is_mobile_controls_active") and bool(pm.is_mobile_controls_active()))


func _input(event: InputEvent) -> void:
	var click_pos := Vector2.ZERO
	var is_press := false
	if event is InputEventScreenTouch:
		var te := event as InputEventScreenTouch
		if te.pressed:
			is_press = true
			click_pos = te.position
	elif event is InputEventMouseButton and event.device != -1:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			is_press = true
			click_pos = mb.position

	if not is_press or (get_viewport() and get_viewport().gui_is_dragging()):
		return

	if world_map_overlay and world_map_overlay.visible:
		var in_map := world_map_overlay.get_global_rect().has_point(click_pos)
		var on_action := action_panel != null and action_panel.get_global_rect().has_point(click_pos)
		if not in_map and not on_action and world_map_overlay.has_method("close_map"):
			world_map_overlay.close_map()
			if get_viewport():
				get_viewport().set_input_as_handled()
			return

	if shop_panel and shop_panel.visible:
		if not shop_panel.get_global_rect().has_point(click_pos) and shop_panel.has_method("close_shop"):
			shop_panel.close_shop()
			if get_viewport():
				get_viewport().set_input_as_handled()
			return

	var has_open_drawer := false
	for p: PanelContainer in [equipment_panel, inventory_panel, stats_panel, skills_panel]:
		if p and p.visible:
			has_open_drawer = true
			if p.get_global_rect().has_point(click_pos):
				return

	if not has_open_drawer:
		return

	if action_panel and action_panel.get_global_rect().has_point(click_pos):
		return
	if item_tooltip and item_tooltip.visible and item_tooltip.get_global_rect().has_point(click_pos):
		return

	for p: PanelContainer in [equipment_panel, inventory_panel, stats_panel, skills_panel]:
		if p and p.visible:
			p.visible = false
	_hide_item_tooltip()
	if get_viewport():
		get_viewport().set_input_as_handled()


func _apply_safe_area() -> void:
	_apply_responsive_layout()
	var base := 16
	if OS.has_feature("web") or DisplayServer.get_name() == "headless":
		return
	var safe := Rect2(DisplayServer.get_display_safe_area())
	var win := Rect2(Rect2i(DisplayServer.window_get_position(), DisplayServer.window_get_size()))
	if win.size.x <= 0.0 or win.size.y <= 0.0 or safe.size == Vector2.ZERO:
		return
	var inner := safe.intersection(win)
	if inner.size == Vector2.ZERO:
		return
	var vp_size := get_viewport().get_visible_rect().size
	var to_ui := vp_size / win.size
	var pad_left := clampi(int((inner.position.x - win.position.x) * to_ui.x), 0, 48)
	var pad_top := clampi(int((inner.position.y - win.position.y) * to_ui.y), 0, 48)
	var pad_right := clampi(int((win.end.x - inner.end.x) * to_ui.x), 0, 48)
	var pad_bottom := clampi(int((win.end.y - inner.end.y) * to_ui.y), 0, 48)

	if _is_mobile_ui:
		safe_margin.add_theme_constant_override("margin_left", base + pad_left)
		hotbar_margin.add_theme_constant_override("margin_bottom", base + pad_bottom)
		if mobile_pause_margin:
			mobile_pause_margin.add_theme_constant_override("margin_top", base + pad_top)
			mobile_pause_margin.add_theme_constant_override("margin_right", base + pad_right)
	else:
		safe_margin.add_theme_constant_override("margin_right", base + pad_right)
		safe_margin.add_theme_constant_override("margin_bottom", base + pad_bottom)
		if hotbar_margin:
			hotbar_margin.add_theme_constant_override("margin_left", base + pad_left)
			hotbar_margin.add_theme_constant_override("margin_bottom", base + pad_bottom)
	if player_status_margin:
		player_status_margin.add_theme_constant_override("margin_left", base + pad_left)
		player_status_margin.add_theme_constant_override("margin_top", base + pad_top)
	if quest_tracker_margin:
		quest_tracker_margin.add_theme_constant_override("margin_right", (80 if _is_mobile_ui else base) + pad_right)
		quest_tracker_margin.add_theme_constant_override("margin_top", base + pad_top)
	if dialogue_margin:
		var dlg_base := 22 if _is_mobile_ui else 96
		dialogue_margin.add_theme_constant_override("margin_bottom", dlg_base + pad_bottom)


func _wire_buttons() -> void:
	var handlers := {
		&"EquipmentButton": _on_equipment_button_pressed,
		&"InventoryButton": _on_inventory_button_pressed,
		&"StatsButton": _on_stats_button_pressed,
		&"SkillsButton": _on_skills_button_pressed,
	}
	var buttons: Array[Button] = []
	for child in button_row.get_children():
		if child is Button:
			buttons.append(child)
	for i in buttons.size():
		var btn := buttons[i]
		var prev_btn := buttons[(i - 1 + buttons.size()) % buttons.size()]
		var next_btn := buttons[(i + 1) % buttons.size()]
		btn.focus_neighbor_left = btn.get_path_to(prev_btn)
		btn.focus_neighbor_right = btn.get_path_to(next_btn)
		btn.mouse_entered.connect(_show_bubble_for.bind(btn))
		btn.mouse_exited.connect(_on_button_unhovered.bind(btn))
		btn.pressed.connect(btn.release_focus)
		var handler: Callable = handlers.get(btn.name, Callable())
		if handler.is_valid():
			btn.pressed.connect(handler)


func _show_bubble_for(btn: Button) -> void:
	if hover_bubble == null or bubble_label == null:
		return
	var label_text: String = BUTTON_LABELS.get(btn.name, "")
	if label_text.is_empty():
		return
	_active_button = btn
	bubble_label.text = label_text
	hover_bubble.visible = true
	hover_bubble.reset_size()
	_position_bubble(btn)

	if _tween and _tween.is_running():
		_tween.kill()
	var target_pos := hover_bubble.position
	hover_bubble.position = target_pos + Vector2(0.0, 4.0)
	hover_bubble.modulate.a = 0.0
	_tween = create_tween().set_parallel(true)
	_tween.tween_property(hover_bubble, "position:y", target_pos.y, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween.tween_property(hover_bubble, "modulate:a", 1.0, 0.12)


func _on_button_unhovered(btn: Button) -> void:
	if _active_button != btn:
		return
	for child in button_row.get_children():
		if child is Button and child.is_hovered():
			_show_bubble_for(child)
			return
	_active_button = null
	if _tween and _tween.is_running():
		_tween.kill()
	if hover_bubble:
		hover_bubble.visible = false


func _position_bubble(btn: Button) -> void:
	var btn_rect := btn.get_global_rect()
	var bsize := hover_bubble.get_combined_minimum_size()
	hover_bubble.size = bsize
	var vp_rect := root_control.get_global_rect()
	var x := btn_rect.position.x + (btn_rect.size.x - bsize.x) * 0.5
	x = clampf(x, 8.0, maxf(8.0, vp_rect.size.x - bsize.x - 8.0))
	var y := btn_rect.position.y - bsize.y - 8.0
	hover_bubble.global_position = Vector2(roundf(x), roundf(y))


func _on_equipment_button_pressed() -> void:
	_toggle_panel(equipment_panel)


func _on_inventory_button_pressed() -> void:
	_toggle_panel(inventory_panel)


func _on_stats_button_pressed() -> void:
	_toggle_panel(stats_panel)


func _on_skills_button_pressed() -> void:
	_toggle_panel(skills_panel)


#Helper Container
func _toggle_panel(panel: PanelContainer) -> void:
	if panel == null:
		return
	var next_visible := not panel.visible
	if next_visible:
		if panel == stats_panel or panel == skills_panel:
			for other: PanelContainer in [equipment_panel, inventory_panel, stats_panel, skills_panel]:
				if other and other != panel:
					other.visible = false
		else:
			if stats_panel:
				stats_panel.visible = false
			if skills_panel:
				skills_panel.visible = false
	panel.visible = next_visible
	if (panel == equipment_panel or panel == inventory_panel or panel == skills_panel) and not panel.visible:
		_hide_item_tooltip()


func _wire_inventory_tooltips() -> void:
	if inventory_panel == null:
		return
	inventory_panel.visibility_changed.connect(_on_tooltip_panel_visibility_changed.bind(inventory_panel))
	var inv_content := inventory_panel.find_child("InventoryGrid", true, false)
	if inv_content:
		if inv_content.has_signal("item_hovered"):
			inv_content.item_hovered.connect(_show_item_tooltip)
		if inv_content.has_signal("item_unhovered"):
			inv_content.item_unhovered.connect(_on_item_unhovered)


func _wire_equipment_tooltips() -> void:
	if equipment_panel == null:
		return
	equipment_panel.visibility_changed.connect(_on_tooltip_panel_visibility_changed.bind(equipment_panel))
	var eq_content := equipment_panel.find_child("EquipmentPanelContent", true, false)
	if eq_content:
		if eq_content.has_signal("item_hovered"):
			eq_content.item_hovered.connect(_show_item_tooltip)
		if eq_content.has_signal("item_unhovered"):
			eq_content.item_unhovered.connect(_on_item_unhovered)


func _wire_skills_tooltips() -> void:
	if skills_panel == null:
		return
	skills_panel.visibility_changed.connect(_on_tooltip_panel_visibility_changed.bind(skills_panel))
	var sk_content := skills_panel.find_child("SkillsPanelContent", true, false)
	if sk_content:
		if sk_content.has_signal("skill_hovered"):
			sk_content.skill_hovered.connect(_show_item_tooltip)
		if sk_content.has_signal("skill_unhovered"):
			sk_content.skill_unhovered.connect(_on_item_unhovered)


func _wire_hotbar_tooltips() -> void:
	if skill_hotbar_panel == null:
		return
	if skill_hotbar_panel.has_signal("skill_hovered"):
		skill_hotbar_panel.skill_hovered.connect(_show_item_tooltip)
	if skill_hotbar_panel.has_signal("skill_unhovered"):
		skill_hotbar_panel.skill_unhovered.connect(_on_item_unhovered)


func _on_tooltip_panel_visibility_changed(panel: PanelContainer) -> void:
	if panel and not panel.visible and _active_slot and panel.is_ancestor_of(_active_slot):
		_hide_item_tooltip()


func _show_item_tooltip(slot: Control, item_data: Dictionary) -> void:
	if item_tooltip == null or item_data.is_empty():
		return
	_active_slot = slot
	if tooltip_name:
		tooltip_name.text = str(item_data.get("name", "Item"))
		var rcol: Color = item_data.get("rarity_color", Color(1.0, 0.96, 0.88, 1.0))
		tooltip_name.add_theme_color_override("font_color", rcol)
	if tooltip_meta:
		tooltip_meta.text = "%s • %s" % [item_data.get("rarity", "Common"), item_data.get("slot", "Gear")]
	if tooltip_stats:
		var stat_lines: Array = item_data.get("stats", [])
		tooltip_stats.text = "\n".join(PackedStringArray(stat_lines))
		tooltip_stats.visible = not stat_lines.is_empty()
	if tooltip_desc:
		tooltip_desc.text = str(item_data.get("description", ""))
		tooltip_desc.visible = not tooltip_desc.text.is_empty()

	if tooltip_action_btn:
		var action_lbl := _get_slot_touch_action_label(slot, item_data)
		var show_action := _is_mobile_ui and not action_lbl.is_empty()
		tooltip_action_btn.visible = show_action
		if show_action:
			tooltip_action_btn.text = action_lbl
		item_tooltip.mouse_filter = Control.MOUSE_FILTER_STOP if show_action else Control.MOUSE_FILTER_IGNORE

	item_tooltip.visible = true
	item_tooltip.reset_size()
	var tsize := item_tooltip.get_combined_minimum_size()
	item_tooltip.size = tsize

	var srect := slot.get_global_rect()
	var vp_rect := root_control.get_global_rect()
	var x := srect.end.x + 10.0
	var y := clampf(srect.position.y - 6.0, 8.0, maxf(8.0, vp_rect.size.y - tsize.y - 8.0))
	if skill_hotbar_panel and skill_hotbar_panel.is_ancestor_of(slot):
		x = clampf(srect.position.x, 8.0, maxf(8.0, vp_rect.size.x - tsize.x - 8.0))
		y = maxf(8.0, srect.position.y - tsize.y - 10.0)
	elif x + tsize.x > vp_rect.size.x - 8.0:
		x = maxf(8.0, srect.position.x - tsize.x - 10.0)
	item_tooltip.global_position = Vector2(roundf(x), roundf(y))


func _on_item_unhovered(slot: Control) -> void:
	if _active_slot == slot:
		_hide_item_tooltip()


func _hide_item_tooltip() -> void:
	_active_slot = null
	if tooltip_action_btn:
		tooltip_action_btn.visible = false
	if item_tooltip:
		item_tooltip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		item_tooltip.visible = false


func _get_slot_touch_action_label(slot: Control, item_data: Dictionary) -> String:
	if slot == null:
		return ""
	if slot.has_method("get_item_data") and slot.has_signal("slot_activated"):
		return "Unequip"
	if slot.get("slot_index") != null and slot.has_signal("slot_activated"):
		var slot_txt := str(item_data.get("slot", ""))
		if slot_txt == "Consumable":
			return "Use"
		if slot_txt != "Material" and slot_txt != "":
			return "Equip"
	return ""


func _on_tooltip_action_pressed() -> void:
	var target_slot := _active_slot
	_hide_item_tooltip()
	if target_slot == null or not is_instance_valid(target_slot):
		return
	if target_slot.has_method("get_item_data") and target_slot.has_signal("slot_activated"):
		target_slot.slot_activated.emit(target_slot)
	elif target_slot.get("slot_index") != null and target_slot.has_signal("slot_activated"):
		target_slot.slot_activated.emit(int(target_slot.get("slot_index")))


func _on_mobile_mode_changed(active: bool) -> void:
	_is_mobile_ui = active
	_apply_responsive_layout()
	_refresh_mobile_overlay_visibility()


func _apply_responsive_layout() -> void:
	if safe_margin:
		if _is_mobile_ui:
			safe_margin.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
			safe_margin.grow_horizontal = Control.GROW_DIRECTION_END
			safe_margin.grow_vertical = Control.GROW_DIRECTION_END
			safe_margin.add_theme_constant_override("margin_left", 16)
			safe_margin.add_theme_constant_override("margin_top", 124)
			safe_margin.add_theme_constant_override("margin_right", 8)
			safe_margin.add_theme_constant_override("margin_bottom", 8)
		else:
			safe_margin.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
			safe_margin.grow_horizontal = Control.GROW_DIRECTION_BEGIN
			safe_margin.grow_vertical = Control.GROW_DIRECTION_BEGIN
			safe_margin.add_theme_constant_override("margin_left", 16)
			safe_margin.add_theme_constant_override("margin_top", 16)
			safe_margin.add_theme_constant_override("margin_right", 16)
			safe_margin.add_theme_constant_override("margin_bottom", 16)

	if button_row:
		var btn_sz := Vector2(44, 44) if _is_mobile_ui else Vector2(56, 56)
		button_row.add_theme_constant_override("separation", 6 if _is_mobile_ui else 8)
		for child in button_row.get_children():
			if child is Button:
				(child as Button).custom_minimum_size = btn_sz
	if safe_margin:
		safe_margin.reset_size()

	if hotbar_margin:
		if _is_mobile_ui:
			hotbar_margin.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
			hotbar_margin.grow_horizontal = Control.GROW_DIRECTION_BOTH
			hotbar_margin.grow_vertical = Control.GROW_DIRECTION_BEGIN
			hotbar_margin.add_theme_constant_override("margin_left", 8)
			hotbar_margin.add_theme_constant_override("margin_right", 8)
			hotbar_margin.add_theme_constant_override("margin_bottom", 16)
		else:
			hotbar_margin.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
			hotbar_margin.grow_horizontal = Control.GROW_DIRECTION_END
			hotbar_margin.grow_vertical = Control.GROW_DIRECTION_BEGIN
			hotbar_margin.add_theme_constant_override("margin_left", 16)
			hotbar_margin.add_theme_constant_override("margin_right", 16)
			hotbar_margin.add_theme_constant_override("margin_bottom", 16)
		hotbar_margin.reset_size()

	if mobile_pause_margin:
		mobile_pause_margin.visible = _is_mobile_ui
		mobile_pause_margin.add_theme_constant_override("margin_top", 16)
		mobile_pause_margin.add_theme_constant_override("margin_right", 16)
		mobile_pause_margin.reset_size()

	if quest_tracker_margin:
		quest_tracker_margin.add_theme_constant_override("margin_top", 16)
		quest_tracker_margin.add_theme_constant_override("margin_right", 80 if _is_mobile_ui else 16)
		quest_tracker_margin.reset_size()

	if dialogue_margin:
		dialogue_margin.add_theme_constant_override("margin_bottom", 22 if _is_mobile_ui else 96)


func _refresh_mobile_overlay_visibility() -> void:
	var any_blocking := _has_blocking_overlay_open()
	if mobile_controls_root:
		mobile_controls_root.visible = _is_mobile_ui and not any_blocking
	if hotbar_margin:
		var dlg_open := dialogue_box != null and dialogue_box.visible
		hotbar_margin.visible = not (_is_mobile_ui and dlg_open)


func _has_blocking_overlay_open() -> bool:
	for modal: Control in [dialogue_box, shop_panel, world_map_overlay, campaign_overlay, equipment_panel, inventory_panel, stats_panel, skills_panel]:
		if modal and modal.visible:
			return true
	return false


func _on_mobile_pause_pressed() -> void:
	if campaign_overlay == null or _has_blocking_overlay_open():
		return
	if campaign_overlay.has_method("open_pause_menu"):
		campaign_overlay.open_pause_menu()
