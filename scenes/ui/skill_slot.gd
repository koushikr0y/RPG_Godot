@tool
extends PanelContainer
## Placeholder skill slot tile. Locked by default with a disabled icon and padlock
## overlay; emits hover signals for floating skill tooltips.

signal slot_hovered(slot: Control, skill_data: Dictionary)
signal slot_unhovered(slot: Control)
signal slot_pressed(slot: Control, skill_data: Dictionary)

@export var locked: bool = true:
	set(value):
		locked = value
		_sync_visuals()

@onready var skill_icon: TextureRect = %SkillIcon
@onready var lock_dim: ColorRect = %LockDim
@onready var lock_icon: TextureRect = %LockIcon

var skill_data: Dictionary = {}


func _ready() -> void:
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)
	_sync_visuals()


func set_skill_data(data: Dictionary) -> void:
	skill_data = data.duplicate(true)
	locked = bool(skill_data.get("locked", true))
	_sync_visuals()


func set_locked(is_locked: bool) -> void:
	locked = is_locked
	skill_data["locked"] = is_locked
	_sync_visuals()


func _sync_visuals() -> void:
	if not is_node_ready():
		return
	var unlocked_tex: Texture2D = skill_data.get("icon", null)
	var disabled_tex: Texture2D = skill_data.get("disabled_icon", unlocked_tex)
	if skill_icon:
		skill_icon.texture = disabled_tex if locked else unlocked_tex
		skill_icon.modulate = Color(0.75, 0.75, 0.8, 1.0) if locked else Color(1.0, 1.0, 1.0, 1.0)
		skill_icon.visible = skill_icon.texture != null
	if lock_dim:
		lock_dim.visible = locked
	if lock_icon:
		lock_icon.visible = locked


func _on_mouse_entered() -> void:
	if not skill_data.is_empty():
		slot_hovered.emit(self, skill_data)


func _on_mouse_exited() -> void:
	slot_unhovered.emit(self)


func _gui_input(event: InputEvent) -> void:
	if locked or skill_data.is_empty():
		return
	if event is InputEventMouseButton and event.pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		slot_pressed.emit(self, skill_data)
		accept_event()
