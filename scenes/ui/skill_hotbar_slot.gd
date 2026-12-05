@tool
extends PanelContainer
## Single bottom-left RPG hotbar skill slot displaying an equipped skill icon,
## its 1-4 keyboard keycap indicator, lock dimming, live cooldown countdown, and click-to-cast.

signal slot_hovered(slot: Control, skill_data: Dictionary)
signal slot_unhovered(slot: Control)
signal slot_clicked(hotkey_index: int)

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
@onready var cooldown_dim: ColorRect = get_node_or_null("%CooldownDim") as ColorRect
@onready var cooldown_label: Label = get_node_or_null("%CooldownLabel") as Label

var skill_data: Dictionary = {}
var _cooldown_remaining: float = 0.0
var _show_keycap: bool = true


func _ready() -> void:
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)
	_sync_visuals()


func _process(delta: float) -> void:
	if _cooldown_remaining > 0.0:
		_cooldown_remaining = maxf(0.0, _cooldown_remaining - delta)
		_sync_cooldown_ui()


func set_slot_data(data: Dictionary) -> void:
	skill_data = data.duplicate(true)
	if skill_data.has("hotkey"):
		hotkey_index = int(skill_data["hotkey"])
	if skill_data.has("key_icon"):
		key_icon = skill_data["key_icon"]
	_sync_visuals()


func start_cooldown(duration: float) -> void:
	_cooldown_remaining = maxf(0.0, duration)
	_sync_cooldown_ui()


func set_keycap_visible(show_cap: bool) -> void:
	_show_keycap = show_cap
	if key_cap:
		key_cap.visible = _show_keycap and key_icon != null


func set_mobile_slot_size(mobile: bool) -> void:
	custom_minimum_size = Vector2(68, 68) if mobile else Vector2(56, 56)
	if skill_icon:
		skill_icon.custom_minimum_size = Vector2(48, 48) if mobile else Vector2(38, 38)


func _sync_visuals() -> void:
	if not is_node_ready():
		return
	var is_locked := bool(skill_data.get("locked", false))
	var icon_tex: Texture2D = skill_data.get("disabled_icon" if is_locked else "icon", skill_data.get("icon", null))
	if skill_icon:
		skill_icon.texture = icon_tex
		skill_icon.modulate = Color(0.55, 0.55, 0.62, 0.8) if is_locked else Color(1.0, 1.0, 1.0, 1.0)
		skill_icon.visible = icon_tex != null
	if key_cap:
		key_cap.texture = key_icon
		key_cap.visible = _show_keycap and key_icon != null
	_sync_cooldown_ui()


func _sync_cooldown_ui() -> void:
	var on_cd := _cooldown_remaining > 0.05
	var is_locked := bool(skill_data.get("locked", false))
	if cooldown_dim:
		cooldown_dim.visible = on_cd or is_locked
	if cooldown_label:
		cooldown_label.visible = on_cd
		if on_cd:
			cooldown_label.text = "%.1f" % _cooldown_remaining


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		slot_clicked.emit(hotkey_index)
		accept_event()


func _on_mouse_entered() -> void:
	if hover_frame:
		hover_frame.visible = true
	if not skill_data.is_empty():
		slot_hovered.emit(self, skill_data)


func _on_mouse_exited() -> void:
	if hover_frame:
		hover_frame.visible = false
	slot_unhovered.emit(self)
