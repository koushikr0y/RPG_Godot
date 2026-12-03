extends PanelContainer
## Centered tactical World Map modal toggled via M (toggle_map) or the HUD Map button.

@onready var zone_badge: Label = %MapZoneBadge
@onready var seals_label: Label = %MapSealsLabel
@onready var close_btn: Button = %MapCloseBtn
@onready var map_canvas: Control = %WorldMapCanvas
@onready var status_label: Label = %MapStatusLabel

var _locked_player_by_map: bool = false


func _ready() -> void:
	visible = false
	if close_btn:
		close_btn.pressed.connect(close_map)
	if map_canvas and map_canvas.has_signal("landmark_hovered"):
		map_canvas.landmark_hovered.connect(_on_landmark_hovered)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_map"):
		if visible:
			get_viewport().set_input_as_handled()
			close_map()
		elif not _is_modal_blocked():
			get_viewport().set_input_as_handled()
			open_map()
	elif visible and event.is_action_pressed("pause_menu"):
		get_viewport().set_input_as_handled()
		close_map()


func toggle_map() -> void:
	if visible:
		close_map()
	elif not _is_modal_blocked():
		open_map()


func open_map() -> void:
	_refresh_header()
	if map_canvas and map_canvas.has_method("refresh_map"):
		map_canvas.refresh_map()
	_set_player_locked(true)
	visible = true


func close_map() -> void:
	if not visible:
		return
	visible = false
	_set_player_locked(false)


func _refresh_header() -> void:
	if zone_badge:
		zone_badge.text = _get_current_zone_label()
	if seals_label:
		var qm := get_node_or_null("/root/QuestManager")
		var count: int = qm.get_cleansed_seal_count() if qm and qm.has_method("get_cleansed_seal_count") else 0
		seals_label.text = "Seals: %d / 3" % count
	if status_label:
		var pm := get_node_or_null("/root/PlatformManager")
		var is_mob := pm != null and pm.has_method("is_mobile_controls_active") and bool(pm.is_mobile_controls_active())
		status_label.text = "Tap any marker to inspect" if is_mob else "Hover any marker to inspect   •   [M] or [Esc] to close"


func _on_landmark_hovered(info_text: String) -> void:
	if status_label == null:
		return
	if info_text.is_empty():
		var pm := get_node_or_null("/root/PlatformManager")
		var is_mob := pm != null and pm.has_method("is_mobile_controls_active") and bool(pm.is_mobile_controls_active())
		status_label.text = "Tap any marker to inspect" if is_mob else "Hover any marker to inspect   •   [M] or [Esc] to close"
	else:
		status_label.text = info_text


func _get_current_zone_label() -> String:
	var p := _get_player() as Node2D
	if p == null:
		return "Oakvale Realm"
	var tx := int(p.global_position.x / 16.0)
	var ty := int(p.global_position.y / 16.0)
	if ty >= 52:
		return "Demon Citadel (%d, %d)" % [tx, ty] if tx >= 80 else "Shadowfen Swamp (%d, %d)" % [tx, ty]
	if tx >= 84:
		return "Sunscorched Desert (%d, %d)" % [tx, ty]
	if tx >= 66:
		return "Darkwood Ruins (%d, %d)" % [tx, ty]
	return "Oakvale Valley (%d, %d)" % [tx, ty]


func _get_player() -> Node:
	return get_tree().get_first_node_in_group("player") if get_tree() else null


func _is_modal_blocked() -> bool:
	var p := _get_player()
	if p and (bool(p.get("input_locked")) or bool(p.get("is_dead"))):
		return true
	var hud := get_parent().get_parent().get_parent() if get_parent() and get_parent().get_parent() else null
	if hud:
		for nname: String in ["%DialogueBox", "%ShopPanel", "%CampaignOverlay"]:
			var node := hud.get_node_or_null(nname) as Control
			if node and node.visible:
				return true
	return false


func _set_player_locked(locked: bool) -> void:
	var p := _get_player()
	if p == null or not p.has_method("set_input_locked"):
		return
	if locked:
		if not bool(p.get("input_locked")):
			p.set_input_locked(true)
			_locked_player_by_map = true
	elif _locked_player_by_map:
		_locked_player_by_map = false
		p.set_input_locked(false)
