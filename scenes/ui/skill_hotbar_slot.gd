@tool
extends PanelContainer
## Single bottom-left RPG hotbar skill slot displaying an equipped skill icon,
## its 1-4 keyboard keycap indicator, hover highlight, and tooltip signals.

signal slot_hovered(slot: Control, skill_data: Dictionary)
signal slot_unhovered(slot: Control)

@export var hotkey_index: int = 1:
	set(value):
		hotkey_index = value
		_sync_visuals()

@export var key_icon: Texture2D:
	set(value):
		key_icon = value
		_sync_visuals()

@onready var skill_icon: TextureRect = %SkillIcon
@onready var key_cap: TextureRect = %KeyCap
@onready var hover_frame: NinePatchRect = %HoverFrame

var skill_data: Dictionary = {}


func _ready() -> void:
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)
	_sync_visuals()


func set_slot_data(data: Dictionary) -> void:
	skill_data = data.duplicate(true)
	if skill_data.has("hotkey"):
		hotkey_index = int(skill_data["hotkey"])
	if skill_data.has("key_icon"):
		key_icon = skill_data["key_icon"]
	_sync_visuals()


func _sync_visuals() -> void:
	if not is_node_ready():
		return
	var icon_tex: Texture2D = skill_data.get("icon", null)
	if skill_icon:
		skill_icon.texture = icon_tex
		skill_icon.visible = icon_tex != null
	if key_cap:
		key_cap.texture = key_icon
		key_cap.visible = key_icon != null


func _on_mouse_entered() -> void:
	if hover_frame:
		hover_frame.visible = true
	if not skill_data.is_empty():
		slot_hovered.emit(self, skill_data)


func _on_mouse_exited() -> void:
	if hover_frame:
		hover_frame.visible = false
	slot_unhovered.emit(self)
