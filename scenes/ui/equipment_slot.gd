@tool
extends PanelContainer
## Paper-doll equipment slot displaying an equipped item or a dimmed slot placeholder,
## emitting hover signals for floating item tooltips.

signal slot_hovered(slot: Control, item_data: Dictionary)
signal slot_unhovered(slot: Control)
signal slot_activated(slot: Control)

@export var slot_type: String = "Helmet"
@export var placeholder_icon: Texture2D:
	set(value):
		placeholder_icon = value
		_sync_visuals()

@onready var placeholder_rect: TextureRect = %PlaceholderIcon
@onready var item_rect: TextureRect = %ItemIcon

var item_data: Dictionary = {}


func _ready() -> void:
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)
	_sync_visuals()


func set_item_data(data: Dictionary) -> void:
	item_data = data.duplicate(true)
	_sync_visuals()


func clear_item() -> void:
	item_data = {}
	_sync_visuals()


func get_item_data() -> Dictionary:
	return item_data


func _sync_visuals() -> void:
	if not is_node_ready():
		return
	var tex: Texture2D = item_data.get("icon", null)
	var has_item := tex != null
	if item_rect:
		item_rect.texture = tex
		item_rect.visible = has_item
	if placeholder_rect:
		placeholder_rect.texture = placeholder_icon
		placeholder_rect.visible = (not has_item) and (placeholder_icon != null)


func _on_mouse_entered() -> void:
	if not item_data.is_empty():
		slot_hovered.emit(self, item_data)


func _on_mouse_exited() -> void:
	slot_unhovered.emit(self)


func _gui_input(event: InputEvent) -> void:
	var pm := get_node_or_null("/root/PlatformManager")
	var mobile_active := pm != null and pm.has_method("is_mobile_controls_active") and bool(pm.is_mobile_controls_active())
	if item_data.is_empty():
		if mobile_active and ((event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed) or (event is InputEventMouseButton and (event as InputEventMouseButton).pressed)):
			slot_unhovered.emit(self)
		return
	if event is InputEventMouseButton and event.pressed:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_RIGHT or (mb.button_index == MOUSE_BUTTON_LEFT and mb.double_click):
			slot_activated.emit(self)
			accept_event()
			return
		if mobile_active and mb.button_index == MOUSE_BUTTON_LEFT:
			slot_hovered.emit(self, item_data)
			accept_event()
	elif mobile_active and event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
		slot_hovered.emit(self, item_data)
		accept_event()
