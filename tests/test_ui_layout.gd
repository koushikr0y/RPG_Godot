extends SceneTree
## Headless responsive layout, icon-only button, and hover-bubble verification
## for res://scenes/ui/hud.tscn.
## Run: godot --headless --path . --script res://tests/test_ui_layout.gd

const SIZES: Array[Vector2i] = [
	Vector2i(1280, 720),
	Vector2i(1536, 720),
	Vector2i(1707, 720),
	Vector2i(1280, 960),
]

var failed := 0


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		failed += 1
		push_error("ASSERT FAILED: %s" % msg)


func _initialize() -> void:
	var hud_scene := load("res://scenes/ui/hud.tscn") as PackedScene
	_assert(hud_scene != null, "hud.tscn failed to load")
	if hud_scene == null:
		print("Results: %d failed" % failed)
		quit(1)
		return

	var expected := [
		["EquipmentButton", "Equipment"],
		["InventoryButton", "Inventory"],
		["StatsButton", "Stats"],
		["SkillsButton", "Skills"],
	]

	for sz in SIZES:
		var vp := SubViewport.new()
		vp.size = sz
		root.add_child(vp)

		var hud := hud_scene.instantiate() as CanvasLayer
		vp.add_child(hud)
		await process_frame
		await process_frame

		var root_ctrl := hud.get_node_or_null("RootControl") as Control
		var shelf_margin := hud.get_node_or_null("RootControl/PanelShelfMargin") as MarginContainer
		var shelf := hud.get_node_or_null("RootControl/PanelShelfMargin/PanelShelf") as Container
		var safe_margin := hud.get_node_or_null("RootControl/SafeMargin") as MarginContainer
		var panel := hud.get_node_or_null("RootControl/SafeMargin/ActionPanel") as PanelContainer
		var row := hud.get_node_or_null("RootControl/SafeMargin/ActionPanel/ButtonRow") as HBoxContainer
		var bubble := hud.get_node_or_null("RootControl/HoverBubble") as PanelContainer
		var blabel := hud.get_node_or_null("RootControl/HoverBubble/BubbleLabel") as Label

		_assert(root_ctrl != null and shelf_margin != null and shelf != null and safe_margin != null and panel != null and row != null and bubble != null and blabel != null, "Missing HUD nodes at %s" % sz)
		if root_ctrl and shelf_margin and shelf and safe_margin and panel and row and bubble and blabel:
			_assert(root_ctrl.mouse_filter == Control.MOUSE_FILTER_IGNORE, "RootControl must ignore mouse")
			_assert(shelf_margin.mouse_filter == Control.MOUSE_FILTER_IGNORE, "PanelShelfMargin must ignore mouse")
			_assert(shelf.mouse_filter == Control.MOUSE_FILTER_IGNORE, "PanelShelf must ignore mouse")
			_assert(safe_margin.mouse_filter == Control.MOUSE_FILTER_IGNORE, "SafeMargin must ignore mouse")
			_assert(bubble.mouse_filter == Control.MOUSE_FILTER_IGNORE, "HoverBubble must ignore mouse")
			_assert(not bubble.visible, "HoverBubble must start hidden")

			# Verify 4 dynamic empty panels exist, start hidden, and fit side-by-side when opened
			var panel_names := ["EquipmentPanel", "InventoryPanel", "StatsPanel", "SkillsPanel"]
			_assert(shelf.get_child_count() == 4, "Expected 4 panels in PanelShelf")
			for i in panel_names.size():
				var wp := shelf.get_child(i) as PanelContainer
				_assert(wp != null and wp.name == panel_names[i], "Expected %s at index %d" % [panel_names[i], i])
				if wp:
					_assert(not wp.visible, "%s must start hidden" % wp.name)
					_assert(wp.get("panel_title") == expected[i][1], "%s title mismatch" % wp.name)

			# Test opening Equipment + Inventory side by side
			var eq_p := shelf.get_child(0) as Control
			var inv_p := shelf.get_child(1) as Control
			eq_p.visible = true
			inv_p.visible = true
			await process_frame
			await process_frame
			var eq_r := eq_p.get_global_rect()
			var inv_r := inv_p.get_global_rect()
			_assert(inv_r.position.x >= eq_r.end.x, "Equipment and Inventory not side-by-side at %s" % sz)
			_assert(is_equal_approx(eq_r.position.y, inv_r.position.y), "Equipment and Inventory not aligned horizontally at %s" % sz)

			# Verify InventoryPanel contains a 5x5 grid of 25 placeholder InventorySlot cells inside its rect
			var slot_grid := inv_p.find_child("SlotGrid", true, false) as GridContainer
			_assert(slot_grid != null, "SlotGrid missing inside InventoryPanel at %s" % sz)
			if slot_grid:
				_assert(slot_grid.columns == 5, "SlotGrid must have 5 columns")
				_assert(slot_grid.get_child_count() == 25, "SlotGrid must have 25 slots, got %d" % slot_grid.get_child_count())
				for slot_child in slot_grid.get_children():
					var sr := (slot_child as Control).get_global_rect()
					_assert(inv_r.encloses(sr), "%s overflows InventoryPanel at %s: %s vs %s" % [slot_child.name, sz, sr, inv_r])

			# Verify EquipmentPanel paper-doll has all 5 slots + portrait and floating ItemTooltip works on hover
			var screen := Rect2(Vector2.ZERO, Vector2(sz))
			var eq_slots := ["HelmetSlot", "SwordSlot", "ChestSlot", "LegsSlot", "RingSlot"]
			var item_tooltip := hud.get_node_or_null("RootControl/ItemTooltip") as PanelContainer
			var tname := hud.get_node_or_null("RootControl/ItemTooltip/TooltipVBox/TooltipName") as Label
			var tstats := hud.get_node_or_null("RootControl/ItemTooltip/TooltipVBox/TooltipStats") as Label
			_assert(item_tooltip != null and tname != null and tstats != null, "ItemTooltip nodes missing at %s" % sz)
			if item_tooltip:
				_assert(not item_tooltip.visible, "ItemTooltip must start hidden")
				_assert(item_tooltip.mouse_filter == Control.MOUSE_FILTER_IGNORE, "ItemTooltip must ignore mouse")

			var slot_rects := {}
			for sname: String in eq_slots:
				var slot := eq_p.find_child(sname, true, false) as PanelContainer
				_assert(slot != null, "%s missing inside EquipmentPanel" % sname)
				if slot:
					var sr := slot.get_global_rect()
					_assert(eq_r.encloses(sr), "%s overflows EquipmentPanel at %s" % [sname, sz])
					slot_rects[sname] = sr
					if item_tooltip:
						slot.mouse_entered.emit()
						await process_frame
						_assert(item_tooltip.visible, "ItemTooltip did not open on %s hover" % sname)
						_assert(not tname.text.is_empty() and not tstats.text.is_empty(), "Tooltip text empty for %s" % sname)
						_assert(screen.encloses(item_tooltip.get_global_rect()), "ItemTooltip clipped off-screen for %s at %s" % [sname, sz])
						slot.mouse_exited.emit()
						await process_frame
						_assert(not item_tooltip.visible, "ItemTooltip did not hide after unhover on %s" % sname)

			# Verify paper-doll relative positions: Helmet above Chest above Legs; Sword left of Ring
			if slot_rects.size() == 5:
				_assert(slot_rects["HelmetSlot"].position.y < slot_rects["ChestSlot"].position.y, "Helmet must be above Chest")
				_assert(slot_rects["ChestSlot"].position.y < slot_rects["LegsSlot"].position.y, "Chest must be above Legs")
				_assert(slot_rects["SwordSlot"].position.x < slot_rects["RingSlot"].position.x, "Sword must be left of Ring")

			# Test opening all 4 panels together without clipping or colliding with ActionPanel
			for child in shelf.get_children():
				(child as Control).visible = true
			await process_frame
			await process_frame
			var action_rect := panel.get_global_rect()
			for child in shelf.get_children():
				var cp := child as Control
				var cr := cp.get_global_rect()
				_assert(screen.encloses(cr), "%s off-screen when all 4 open at %s: %s" % [cp.name, sz, cr])
				_assert(not cr.intersects(action_rect), "%s overlaps ActionPanel at %s" % [cp.name, sz])
			if sz.x >= 1280:
				var prev_p_right := -1.0
				for child in shelf.get_children():
					var cr := (child as Control).get_global_rect()
					_assert(cr.position.x >= prev_p_right, "All 4 panels not side-by-side at %s" % sz)
					prev_p_right = cr.end.x

			for child in shelf.get_children():
				(child as Control).visible = false
			await process_frame
			for node in hud.find_children("*", "Control", true, false):
				var c := node as Control
				if c.is_visible_in_tree() and not screen.encloses(c.get_global_rect()):
					failed += 1
					push_error("%s off-screen at %s: %s" % [hud.get_path_to(c), sz, c.get_global_rect()])

			var pr := panel.get_global_rect()
			_assert(pr.end.x >= float(sz.x) - 32.0 and pr.get_center().x > float(sz.x) * 0.5, "Panel not anchored to right edge at %s: %s" % [sz, pr])
			_assert(pr.end.y >= float(sz.y) - 32.0 and pr.position.y > float(sz.y) * 0.7, "Panel not anchored to bottom edge at %s: %s" % [sz, pr])

			_assert(row.get_child_count() == 4, "Expected 4 buttons in ButtonRow")
			var prev_right := -1.0
			for i in expected.size():
				var btn := row.get_child(i) as Button
				var exp_name: String = expected[i][0]
				var exp_text: String = expected[i][1]
				_assert(btn != null and btn.name == exp_name, "Expected %s at index %d" % [exp_name, i])
				if btn:
					_assert(btn.text == "", "%s must have no button text" % btn.name)
					_assert(btn.icon != null, "%s must have an icon" % btn.name)
					_assert(btn.get_theme_constant("icon_max_width") >= 32, "%s icon_max_width must be enlarged" % btn.name)
					var br := btn.get_global_rect()
					_assert(br.size.x >= 52.0 and br.size.y >= 52.0, "%s too small: %s" % [btn.name, br.size])
					_assert(br.position.x >= prev_right, "Buttons overlap or not horizontal at %s" % sz)
					prev_right = br.end.x
					_assert(btn.focus_mode == Control.FOCUS_ALL, "%s must allow full focus" % btn.name)

					# Verify floating hover bubble appears above button and stays inside viewport
					btn.mouse_entered.emit()
					await process_frame
					_assert(bubble.visible, "HoverBubble did not show for %s" % btn.name)
					_assert(blabel.text == exp_text, "HoverBubble text mismatch for %s: got %s" % [btn.name, blabel.text])
					var bub_rect := bubble.get_global_rect()
					_assert(screen.encloses(bub_rect), "HoverBubble clipped off-screen for %s at %s: %s" % [btn.name, sz, bub_rect])
					_assert(bub_rect.end.y <= br.position.y + 4.0, "HoverBubble not floating above %s" % btn.name)
					btn.mouse_exited.emit()
					await process_frame
					_assert(not bubble.visible, "HoverBubble did not hide after mouse_exited on %s" % btn.name)

					# Verify pressing the button toggles its matching panel and keeps HoverBubble hidden when unhovered
					var target_panel := shelf.get_child(i) as Control
					_assert(not target_panel.visible, "%s should start hidden before press" % target_panel.name)
					btn.grab_focus()
					btn.pressed.emit()
					await process_frame
					_assert(target_panel.visible, "%s did not open on %s press" % [target_panel.name, btn.name])
					_assert(not bubble.visible, "HoverBubble must stay hidden after click when not hovered on %s" % btn.name)
					btn.pressed.emit()
					await process_frame
					_assert(not target_panel.visible, "%s did not close on second %s press" % [target_panel.name, btn.name])

		vp.free()

	print("Results: %d failed" % failed)
	quit(1 if failed > 0 else 0)
