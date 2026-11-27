extends SceneTree
## Headless responsive layout, icon-only button, and hover-bubble verification
## for res://scenes/ui/hud.tscn.
## Run: godot --headless --path . --script res://tests/test_ui_layout.gd

const SIZES: Array[Vector2i] = [
	Vector2i(1280, 720),
	Vector2i(1536, 648),
	Vector2i(1920, 1080),
	Vector2i(800, 600),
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
		var safe_margin := hud.get_node_or_null("RootControl/SafeMargin") as MarginContainer
		var panel := hud.get_node_or_null("RootControl/SafeMargin/ActionPanel") as PanelContainer
		var row := hud.get_node_or_null("RootControl/SafeMargin/ActionPanel/ButtonRow") as HBoxContainer
		var bubble := hud.get_node_or_null("RootControl/HoverBubble") as PanelContainer
		var blabel := hud.get_node_or_null("RootControl/HoverBubble/BubbleLabel") as Label

		_assert(root_ctrl != null and safe_margin != null and panel != null and row != null and bubble != null and blabel != null, "Missing HUD nodes at %s" % sz)
		if root_ctrl and safe_margin and panel and row and bubble and blabel:
			_assert(root_ctrl.mouse_filter == Control.MOUSE_FILTER_IGNORE, "RootControl must ignore mouse")
			_assert(safe_margin.mouse_filter == Control.MOUSE_FILTER_IGNORE, "SafeMargin must ignore mouse")
			_assert(bubble.mouse_filter == Control.MOUSE_FILTER_IGNORE, "HoverBubble must ignore mouse")
			_assert(not bubble.visible, "HoverBubble must start hidden")

			var screen := Rect2(Vector2.ZERO, Vector2(sz))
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

					# Verify clicking/focusing alone never keeps the bubble visible when not hovered
					btn.grab_focus()
					btn.pressed.emit()
					await process_frame
					_assert(not bubble.visible, "HoverBubble must stay hidden after click when not hovered on %s" % btn.name)

		vp.free()

	print("Results: %d failed" % failed)
	quit(1 if failed > 0 else 0)
