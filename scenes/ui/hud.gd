extends CanvasLayer
## In-game HUD overlay hosting the bottom-right icon action bar and floating hover bubble.
## Button actions will be wired in a future step.

const BUTTON_LABELS := {
	&"EquipmentButton": "Equipment",
	&"InventoryButton": "Inventory",
	&"StatsButton": "Stats",
	&"SkillsButton": "Skills",
}

@onready var root_control: Control = $RootControl
@onready var safe_margin: MarginContainer = $RootControl/SafeMargin
@onready var button_row: HBoxContainer = %ButtonRow
@onready var hover_bubble: PanelContainer = %HoverBubble
@onready var bubble_label: Label = %BubbleLabel

var _active_button: Button = null
var _tween: Tween = null


func _ready() -> void:
	_apply_safe_area()
	get_viewport().size_changed.connect(_apply_safe_area)
	_wire_buttons()
	if hover_bubble:
		hover_bubble.visible = false


func _apply_safe_area() -> void:
	var base := 16
	var safe := Rect2(DisplayServer.get_display_safe_area())
	var win := Rect2(Rect2i(DisplayServer.window_get_position(), DisplayServer.window_get_size()))
	if win.size.x <= 0.0 or win.size.y <= 0.0 or safe.size == Vector2.ZERO:
		return
	var inner := safe.intersection(win)
	if inner.size == Vector2.ZERO:
		return
	var vp_size := get_viewport().get_visible_rect().size
	var to_ui := vp_size / win.size
	safe_margin.add_theme_constant_override("margin_right", base + maxi(0, int((win.end.x - inner.end.x) * to_ui.x)))
	safe_margin.add_theme_constant_override("margin_bottom", base + maxi(0, int((win.end.y - inner.end.y) * to_ui.y)))


func _wire_buttons() -> void:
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
	pass # Replace with function body.


func _on_inventory_button_pressed() -> void:
	pass # Replace with function body.


func _on_stats_button_pressed() -> void:
	pass # Replace with function body.


func _on_skills_button_pressed() -> void:
	pass # Replace with function body.
