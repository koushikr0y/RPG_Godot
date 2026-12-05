extends Node
## Detects runtime platform capabilities (Native Android/iOS, Mobile Web, Desktop)
## and bridges multi-touch virtual joystick / action buttons with Player & UI input.

signal mobile_mode_changed(active: bool)

const SETTINGS_PATH := "user://settings.cfg"
const MODES := ["auto", "on", "off"]

var controls_mode: String = "auto"
var is_mobile: bool = false
var virtual_move_vector: Vector2 = Vector2.ZERO

var _touch_detected: bool = false
var _test_override: int = -1
var _web_mobile_cached: int = -1


func _ready() -> void:
	_load_settings()
	refresh_platform_state()
	if (OS.has_feature("android") or OS.has_feature("ios")) and DisplayServer.get_name() != "headless":
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		DisplayServer.screen_set_orientation(DisplayServer.SCREEN_SENSOR_LANDSCAPE)


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_touch_controls") and not event.is_echo():
		toggle_pc_mobile_controls()
		if get_viewport():
			get_viewport().set_input_as_handled()
		return
	if controls_mode == "auto" and _test_override < 0 and not _touch_detected:
		if event is InputEventScreenTouch and (OS.has_feature("web") or OS.has_feature("android") or OS.has_feature("ios")):
			_touch_detected = true
			refresh_platform_state()


func toggle_pc_mobile_controls() -> bool:
	var next_mode := "off" if is_mobile else "on"
	set_controls_mode(next_mode, false)
	var label := "Mobile (Touch)" if is_mobile else "PC (Keyboard)"
	if DisplayServer.get_name() != "headless":
		print("[PlatformManager] Toggled controls -> %s" % label)
	var player := get_tree().get_first_node_in_group("player") if get_tree() else null
	if player and player.has_method("spawn_floating_text"):
		player.spawn_floating_text("Controls: %s" % label, Color(0.75, 0.94, 1.0, 1.0) if is_mobile else Color(1.0, 0.92, 0.68, 1.0), false)
	return is_mobile


func is_mobile_controls_active() -> bool:
	return is_mobile


func evaluate_platform(mode: String, native_mobile: bool, is_web: bool, web_mobile_hint: bool, touch_seen: bool) -> bool:
	match mode:
		"on":
			return true
		"off":
			return false
		_:
			if native_mobile:
				return true
			if is_web:
				return web_mobile_hint or touch_seen
			return false


func refresh_platform_state() -> void:
	var next_mobile := false
	if _test_override >= 0:
		next_mobile = (_test_override == 1)
	else:
		var native_mobile := OS.has_feature("android") or OS.has_feature("ios") or (OS.get_name() in ["Android", "iOS"])
		var is_web := OS.has_feature("web")
		next_mobile = evaluate_platform(controls_mode, native_mobile, is_web, _is_web_mobile(), _touch_detected)

	var changed := (next_mobile != is_mobile)
	is_mobile = next_mobile
	if not is_mobile:
		virtual_move_vector = Vector2.ZERO
	if changed:
		mobile_mode_changed.emit(is_mobile)


func _is_web_mobile() -> bool:
	if _web_mobile_cached >= 0:
		return _web_mobile_cached == 1
	if not OS.has_feature("web"):
		_web_mobile_cached = 0
		return false
	if OS.has_feature("web_android") or OS.has_feature("web_ios"):
		_web_mobile_cached = 1
		return true
	if Engine.has_singleton("JavaScriptBridge"):
		var js_bridge := Engine.get_singleton("JavaScriptBridge")
		var res: Variant = js_bridge.eval(
			"(function(){var ua=navigator.userAgent||'';var m=/Android|webOS|iPhone|iPad|iPod|BlackBerry|IEMobile|Opera Mini|Mobi/i.test(ua);var c=window.matchMedia&&window.matchMedia('(pointer: coarse)').matches;var t=(navigator.maxTouchPoints||0)>0;var ipad=(navigator.platform==='MacIntel'&&t);return Boolean(m||ipad||(c&&t));})()"
		)
		if bool(res):
			_web_mobile_cached = 1
			return true
	_web_mobile_cached = 0
	return false


func set_controls_mode(mode: String, save_cfg: bool = true) -> void:
	controls_mode = mode if mode in MODES else "auto"
	_test_override = -1
	refresh_platform_state()
	if save_cfg:
		_save_settings()


func cycle_controls_mode() -> String:
	var idx := MODES.find(controls_mode)
	if idx < 0:
		idx = 0
	var next_mode: String = str(MODES[(idx + 1) % MODES.size()])
	set_controls_mode(next_mode, true)
	return next_mode


func get_controls_mode_label() -> String:
	match controls_mode:
		"on":
			return "Always On"
		"off":
			return "Off (Desktop)"
		_:
			return "Auto (%s)" % ("Mobile" if is_mobile else "Desktop")


func set_test_override(state: int) -> void:
	_test_override = state
	refresh_platform_state()


func set_virtual_move_vector(vec: Vector2) -> void:
	virtual_move_vector = vec.limit_length(1.0) if vec.length_squared() > 1.0 else vec


func set_action_pressed(action: StringName, pressed: bool) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = pressed
	ev.strength = 1.0 if pressed else 0.0
	Input.parse_input_event(ev)


func _save_settings(path_override: String = "") -> void:
	var target := SETTINGS_PATH if path_override.is_empty() else path_override
	var cfg := ConfigFile.new()
	cfg.load(target)
	cfg.set_value("controls", "mode", controls_mode)
	cfg.save(target)


func _load_settings(path_override: String = "") -> void:
	var target := SETTINGS_PATH if path_override.is_empty() else path_override
	var cfg := ConfigFile.new()
	if cfg.load(target) == OK:
		var loaded := str(cfg.get_value("controls", "mode", "auto"))
		controls_mode = loaded if loaded in MODES else "auto"
