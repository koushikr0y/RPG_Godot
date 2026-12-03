@tool
extends PanelContainer
## Interactive RPG inventory slot cell supporting item icons, stack counts,
## hover highlights/tooltips, right-click/double-click activation, and drag-and-drop.

signal slot_hovered(slot: Control, tooltip_data: Dictionary)
signal slot_unhovered(slot: Control)
signal slot_activated(slot_index: int)
signal slot_drop_requested(from_index: int, to_index: int)

@export var slot_index: int = 0

@onready var item_icon: TextureRect = %ItemIcon
@onready var count_label: Label = %CountLabel
@onready var hover_frame: NinePatchRect = get_node_or_null("%HoverFrame") as NinePatchRect

var item_data: ItemData = null
var quantity: int = 0


func _ready() -> void:
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)


func clear_slot() -> void:
	item_data = null
	quantity = 0
	if item_icon:
		item_icon.texture = null
		item_icon.visible = false
	if count_label:
		count_label.text = ""
		count_label.visible = false


func set_item(icon: Texture2D, amount: int = 1) -> void:
	quantity = amount
	if item_icon:
		item_icon.texture = icon
		item_icon.visible = icon != null
	if count_label:
		count_label.text = str(amount) if amount > 1 else ""
		count_label.visible = amount > 1


func set_slot_entry(item: ItemData, amount: int) -> void:
	if item == null or amount <= 0:
		clear_slot()
		return
	item_data = item
	set_item(item.icon, amount)


func _gui_input(event: InputEvent) -> void:
	var mobile_active := _is_mobile_active()
	if item_data == null or quantity <= 0:
		if mobile_active and _is_tap_press(event):
			slot_unhovered.emit(self)
		return
	if event is InputEventMouseButton and event.pressed:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_RIGHT or (mb.button_index == MOUSE_BUTTON_LEFT and mb.double_click):
			slot_activated.emit(slot_index)
			accept_event()
			return
		if mobile_active and mb.button_index == MOUSE_BUTTON_LEFT:
			_emit_hover_tooltip()
			accept_event()
	elif mobile_active and event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
		_emit_hover_tooltip()
		accept_event()


func _is_mobile_active() -> bool:
	var pm := get_node_or_null("/root/PlatformManager")
	return pm != null and pm.has_method("is_mobile_controls_active") and bool(pm.is_mobile_controls_active())


func _is_tap_press(event: InputEvent) -> bool:
	if event is InputEventScreenTouch:
		return (event as InputEventScreenTouch).pressed
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		return mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT
	return false


func _emit_hover_tooltip() -> void:
	if hover_frame:
		hover_frame.visible = true
	if item_data and quantity > 0:
		var mobile := _is_mobile_active()
		var hint := (
			("Tap Use button or Double-tap" if item_data.category == ItemData.Category.CONSUMABLE else ("Tap Equip button or Double-tap" if item_data.category == ItemData.Category.EQUIPMENT else "Drag to move"))
			if mobile else
			("Right-click to Use" if item_data.category == ItemData.Category.CONSUMABLE else ("Right-click to Equip" if item_data.category == ItemData.Category.EQUIPMENT else "Drag to move"))
		)
		slot_hovered.emit(self, item_data.to_tooltip_dict(quantity, hint))


func _get_drag_data(_at_position: Vector2) -> Variant:
	if item_data == null or quantity <= 0:
		return null
	var preview := TextureRect.new()
	preview.texture = item_data.icon
	preview.custom_minimum_size = Vector2(32, 32)
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	preview.modulate = Color(1.0, 1.0, 1.0, 0.85)
	set_drag_preview(preview)
	return { "type": "inventory_slot", "from_index": slot_index }


func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	return data is Dictionary and data.get("type", "") == "inventory_slot" and int(data.get("from_index", -1)) != slot_index


func _drop_data(_at_position: Vector2, data: Variant) -> void:
	if data is Dictionary and data.get("type", "") == "inventory_slot":
		slot_drop_requested.emit(int(data.get("from_index", -1)), slot_index)


func _on_mouse_entered() -> void:
	if hover_frame:
		hover_frame.visible = true
	if item_data and quantity > 0:
		_emit_hover_tooltip()


func _on_mouse_exited() -> void:
	if hover_frame:
		hover_frame.visible = false
	slot_unhovered.emit(self)
