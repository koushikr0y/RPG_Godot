extends Control
## Multi-touch virtual joystick and right-thumb combat cluster (Attack, Dash,
## Contextual Interact) that bridge into PlatformManager and Player/Interactables.

const JOY_DEADZONE := 0.15
const JOY_MAX_RADIUS := 66.0
const DEVICE_ID_EMULATED_TOUCH := -1

@onready var joystick_zone: Control = %MobileJoystickZone
@onready var joystick_base: Control = %JoystickBase
@onready var joystick_knob: Control = %JoystickKnob
@onready var combat_cluster: Control = %MobileCombatCluster
@onready var attack_btn: Button = %MobileAttackBtn
@onready var dash_btn: Button = %MobileDashBtn
@onready var dash_cd_dim: ColorRect = %DashCooldownDim
@onready var dash_cd_label: Label = %DashCooldownLabel
@onready var interact_btn: Button = %MobileInteractBtn
@onready var interact_label: Label = %InteractContextLabel

var _joy_touch_id: int = -1
var _joy_mouse_active: bool = false
var _attack_touch_id: int = -1
var _dash_touch_id: int = -1
var _interact_touch_id: int = -1
var _interact_in_range: bool = false
var _player_ref: Node = null


func _ready() -> void:
	var bus := get_node_or_null("/root/EventBus")
	if bus and bus.has_signal("on_interactable_changed"):
		bus.on_interactable_changed.connect(_on_interactable_changed)

	if joystick_zone:
		joystick_zone.resized.connect(_reset_base_to_home)
	if joystick_base:
		joystick_base.resized.connect(_center_knob_idle)
	if attack_btn:
		attack_btn.button_down.connect(func() -> void: _trigger_action(&"attack", true))
		attack_btn.button_up.connect(func() -> void: _trigger_action(&"attack", false))
	if dash_btn:
		dash_btn.button_down.connect(func() -> void: _trigger_action(&"dash", true))
		dash_btn.button_up.connect(func() -> void: _trigger_action(&"dash", false))
	if interact_btn:
		interact_btn.pressed.connect(func() -> void: _pulse_action(&"interact"))

	_set_interactable_ui(false, "")
	_reset_joystick()
	call_deferred("_center_knob_idle")


func _process(_delta: float) -> void:
	if not visible:
		if _joy_touch_id != -1 or _joy_mouse_active or _attack_touch_id != -1:
			release_all()
		return

	var p := _get_player()
	if p and dash_cd_dim and dash_cd_label:
		var cd := float(p.get("_dash_cooldown_timer"))
		var on_cd := cd > 0.02
		dash_cd_dim.visible = on_cd
		dash_cd_label.visible = on_cd
		if on_cd:
			dash_cd_label.text = "%.1f" % cd


func _input(event: InputEvent) -> void:
	if not visible:
		return

	if event is InputEventScreenTouch:
		var te := event as InputEventScreenTouch
		if te.pressed:
			if joystick_zone and _joy_touch_id == -1 and joystick_zone.get_global_rect().has_point(te.position):
				_joy_touch_id = te.index
				_anchor_floating_joystick(te.position)
				_update_joystick_at(te.position)
				get_viewport().set_input_as_handled()
				return
			if attack_btn and _attack_touch_id == -1 and attack_btn.get_global_rect().has_point(te.position):
				_attack_touch_id = te.index
				attack_btn.modulate = Color(1.2, 1.12, 0.92, 1.0)
				_trigger_action(&"attack", true)
				get_viewport().set_input_as_handled()
				return
			if dash_btn and _dash_touch_id == -1 and dash_btn.get_global_rect().has_point(te.position):
				_dash_touch_id = te.index
				dash_btn.modulate = Color(0.82, 0.96, 1.2, 1.0)
				_trigger_action(&"dash", true)
				get_viewport().set_input_as_handled()
				return
			if interact_btn and _interact_in_range and _interact_touch_id == -1 and interact_btn.get_global_rect().has_point(te.position):
				_interact_touch_id = te.index
				_trigger_action(&"interact", true)
				get_viewport().set_input_as_handled()
				return
		else:
			if te.index == _joy_touch_id:
				_reset_joystick()
				get_viewport().set_input_as_handled()
				return
			if te.index == _attack_touch_id:
				_attack_touch_id = -1
				if attack_btn:
					attack_btn.modulate = Color.WHITE
				_trigger_action(&"attack", false)
				get_viewport().set_input_as_handled()
				return
			if te.index == _dash_touch_id:
				_dash_touch_id = -1
				if dash_btn:
					dash_btn.modulate = Color.WHITE
				_trigger_action(&"dash", false)
				get_viewport().set_input_as_handled()
				return
			if te.index == _interact_touch_id:
				_interact_touch_id = -1
				_trigger_action(&"interact", false)
				get_viewport().set_input_as_handled()
				return

	elif event is InputEventScreenDrag:
		var de := event as InputEventScreenDrag
		if de.index == _joy_touch_id:
			_update_joystick_at(de.position)
			get_viewport().set_input_as_handled()
			return

	# Allow single-pointer real mouse drag on joystick when Desktop user turns Touch Controls ON
	elif event is InputEventMouseButton and event.device != DEVICE_ID_EMULATED_TOUCH and _joy_touch_id == -1:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed and joystick_zone and joystick_zone.get_global_rect().has_point(mb.position):
				_joy_mouse_active = true
				_anchor_floating_joystick(mb.position)
				_update_joystick_at(mb.position)
				get_viewport().set_input_as_handled()
			elif not mb.pressed and _joy_mouse_active:
				_joy_mouse_active = false
				_reset_joystick()
				get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and _joy_mouse_active and event.device != DEVICE_ID_EMULATED_TOUCH:
		_update_joystick_at((event as InputEventMouseMotion).position)
		get_viewport().set_input_as_handled()


func release_all() -> void:
	_reset_joystick()
	if _attack_touch_id != -1:
		_attack_touch_id = -1
		if attack_btn:
			attack_btn.modulate = Color.WHITE
		_trigger_action(&"attack", false)
	_dash_touch_id = -1
	_interact_touch_id = -1


func _update_joystick_at(global_pt: Vector2) -> void:
	if joystick_base == null:
		return
	var base_rect := joystick_base.get_global_rect()
	var center := base_rect.position + base_rect.size * 0.5
	var delta := global_pt - center
	var dist := delta.length()
	var clamped := delta.normalized() * minf(dist, JOY_MAX_RADIUS) if dist > 0.001 else Vector2.ZERO
	if joystick_knob:
		joystick_knob.global_position = center + clamped - joystick_knob.size * 0.5
	if joystick_base:
		joystick_base.modulate.a = 0.95

	var norm := dist / JOY_MAX_RADIUS
	var pm := get_node_or_null("/root/PlatformManager")
	if pm and pm.has_method("set_virtual_move_vector"):
		if norm < JOY_DEADZONE:
			pm.set_virtual_move_vector(Vector2.ZERO)
		else:
			var strength := clampf((norm - JOY_DEADZONE) / (1.0 - JOY_DEADZONE), 0.0, 1.0)
			pm.set_virtual_move_vector(delta.normalized() * strength)


func _anchor_floating_joystick(global_pt: Vector2) -> void:
	if joystick_zone == null or joystick_base == null:
		return
	var zr := joystick_zone.get_global_rect()
	var half := joystick_base.size * 0.5
	var min_x := zr.position.x + half.x
	var max_x := maxf(min_x, zr.end.x - half.x)
	var min_y := zr.position.y + half.y
	var max_y := maxf(min_y, zr.end.y - half.y)
	var clamped_center := Vector2(clampf(global_pt.x, min_x, max_x), clampf(global_pt.y, min_y, max_y))
	joystick_base.global_position = clamped_center - half


func _reset_base_to_home() -> void:
	if joystick_zone == null or joystick_base == null:
		return
	var z_size := joystick_zone.size
	var b_size := joystick_base.size
	var home_center := Vector2(maxf(b_size.x * 0.5 + 16.0, 98.0), maxf(b_size.y * 0.5 + 16.0, z_size.y - b_size.y * 0.5 - 18.0))
	joystick_base.position = home_center - b_size * 0.5
	_center_knob_idle()


func _reset_joystick() -> void:
	_joy_touch_id = -1
	_joy_mouse_active = false
	var pm := get_node_or_null("/root/PlatformManager")
	if pm and pm.has_method("set_virtual_move_vector"):
		pm.set_virtual_move_vector(Vector2.ZERO)
	_reset_base_to_home()


func _center_knob_idle() -> void:
	if joystick_base:
		joystick_base.modulate.a = 0.55
		if joystick_knob:
			var center := joystick_base.size * 0.5
			joystick_knob.position = center - joystick_knob.size * 0.5


func _on_interactable_changed(in_range: bool, label: String) -> void:
	_set_interactable_ui(in_range, label)


func _set_interactable_ui(in_range: bool, label: String) -> void:
	_interact_in_range = in_range
	if interact_btn:
		interact_btn.disabled = not in_range
		interact_btn.modulate = Color(1.0, 0.95, 0.72, 1.0) if in_range else Color(0.75, 0.75, 0.75, 0.36)
	if interact_label:
		if not in_range or label.is_empty():
			interact_label.text = "USE"
		else:
			var lower := label.to_lower()
			if "chest" in lower:
				interact_label.text = "OPEN"
			elif "enter" in lower:
				interact_label.text = "ENTER"
			elif "shrine" in lower or "cleanse" in lower:
				interact_label.text = "SEAL"
			elif "sign" in lower:
				interact_label.text = "READ"
			else:
				interact_label.text = "TALK"


func _trigger_action(action: StringName, pressed: bool) -> void:
	var pm := get_node_or_null("/root/PlatformManager")
	if pm and pm.has_method("set_action_pressed"):
		pm.set_action_pressed(action, pressed)


func _pulse_action(action: StringName) -> void:
	_trigger_action(action, true)
	if is_inside_tree():
		await get_tree().process_frame
		_trigger_action(action, false)


func _get_player() -> Node:
	if is_instance_valid(_player_ref):
		return _player_ref
	if get_tree():
		_player_ref = get_tree().get_first_node_in_group("player")
	return _player_ref
