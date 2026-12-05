extends PanelContainer
## Bottom-left 4-slot skill hotbar synchronized with Player/SkillManager
## bindings, unlock state, cooldown indicators, and mouse click casting.

signal skill_hovered(slot: Control, tooltip_data: Dictionary)
signal skill_unhovered(slot: Control)

const SkillDataRef := preload("res://resources/skills/skill_data.gd")
const KEY_ICONS := [
	"res://Sprites/Ui/Input/Keyboard/Key1.png",
	"res://Sprites/Ui/Input/Keyboard/Key2.png",
	"res://Sprites/Ui/Input/Keyboard/Key3.png",
	"res://Sprites/Ui/Input/Keyboard/Key4.png",
]

@onready var hotbar_row: HBoxContainer = %HotbarRow


func _ready() -> void:
	var bus := get_node_or_null("/root/EventBus")
	if bus:
		if bus.has_signal("on_player_created"):
			bus.on_player_created.connect(_populate_hotbar)
		if bus.has_signal("on_skills_updated"):
			bus.on_skills_updated.connect(_populate_hotbar)
		if bus.has_signal("on_skill_cooldown_started"):
			bus.on_skill_cooldown_started.connect(_on_cooldown_started)
	var pm := get_node_or_null("/root/PlatformManager")
	if pm and pm.has_signal("mobile_mode_changed"):
		pm.mobile_mode_changed.connect(_on_mobile_mode_changed)
	_populate_hotbar()
	call_deferred("_populate_hotbar")


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or hotbar_row == null:
		return
	if event is InputEventScreenTouch:
		var te := event as InputEventScreenTouch
		if te.pressed:
			for i in mini(4, hotbar_row.get_child_count()):
				var slot := hotbar_row.get_child(i) as Control
				if slot and slot.get_global_rect().has_point(te.position):
					_on_slot_clicked(i + 1)
					get_viewport().set_input_as_handled()
					return


func _on_mobile_mode_changed(_active: bool) -> void:
	_sync_keycaps()


func _sync_keycaps() -> void:
	if hotbar_row == null:
		return
	var pm := get_node_or_null("/root/PlatformManager")
	var is_mob := pm != null and pm.has_method("is_mobile_controls_active") and bool(pm.is_mobile_controls_active())
	for child in hotbar_row.get_children():
		if child.has_method("set_keycap_visible"):
			child.set_keycap_visible(not is_mob)
		if child.has_method("set_mobile_slot_size"):
			child.set_mobile_slot_size(is_mob)


func _get_skill_manager() -> Node:
	if get_tree() == null:
		return null
	var p := get_tree().get_first_node_in_group("player")
	return p.get_node_or_null("SkillManager") if p else null


func _populate_hotbar() -> void:
	if hotbar_row == null:
		return
	var sm := _get_skill_manager()
	var count := mini(4, hotbar_row.get_child_count())
	for i in count:
		var slot := hotbar_row.get_child(i)
		var sid: StringName = sm.get_hotbar_skill_id(i) if sm and sm.has_method("get_hotbar_skill_id") else SkillDataRef.DEFAULT_HOTBAR[i]
		var def := SkillDataRef.get_by_id(sid)
		if def.is_empty():
			def = SkillDataRef.CATALOG[i]
		var is_locked := false
		if sm and sm.has_method("is_unlocked"):
			is_locked = not sm.is_unlocked(sid)

		var slot_payload := {
			"id": sid,
			"hotkey": i + 1,
			"key_icon": load(KEY_ICONS[i]),
			"name": str(def["name"]),
			"icon": load(str(def["icon"])),
			"disabled_icon": load(str(def["disabled_icon"])),
			"locked": is_locked,
			"unlock_level": int(def["unlock_level"]),
			"cost": str(def["cost"]),
			"power": str(def["power"]),
			"description": str(def["description"]),
		}
		if slot.has_method("set_slot_data"):
			slot.set_slot_data(slot_payload)
		if slot.has_signal("slot_hovered") and not slot.slot_hovered.is_connected(_on_slot_hovered):
			slot.slot_hovered.connect(_on_slot_hovered)
		if slot.has_signal("slot_unhovered") and not slot.slot_unhovered.is_connected(_on_slot_unhovered):
			slot.slot_unhovered.connect(_on_slot_unhovered)
		if slot.has_signal("slot_clicked") and not slot.slot_clicked.is_connected(_on_slot_clicked):
			slot.slot_clicked.connect(_on_slot_clicked)
	_sync_keycaps()


func _on_cooldown_started(hotkey: int, duration: float) -> void:
	if hotbar_row == null:
		return
	var idx := hotkey - 1
	if idx >= 0 and idx < hotbar_row.get_child_count():
		var slot := hotbar_row.get_child(idx)
		if slot.has_method("start_cooldown"):
			slot.start_cooldown(duration)


func _on_slot_clicked(hotkey_idx: int) -> void:
	var sm := _get_skill_manager()
	if sm and sm.has_method("cast_hotbar_slot"):
		sm.cast_hotbar_slot(hotkey_idx - 1)


func _on_slot_hovered(slot: Control, skill_data: Dictionary) -> void:
	var hk := int(skill_data.get("hotkey", 1))
	var is_locked := bool(skill_data.get("locked", false))
	var lv_req := int(skill_data.get("unlock_level", 1))
	var tooltip_data := {
		"name": str(skill_data.get("name", "Skill")),
		"rarity": ("Locked [Key %d]" % hk) if is_locked else ("Hotkey [%d]" % hk),
		"rarity_color": Color(0.76, 0.8, 0.86, 1.0) if is_locked else Color(0.55, 0.9, 1.0, 1.0),
		"slot": ("Unlock Lv. %d / Seal" % lv_req) if is_locked else "Active Skill",
		"stats": [
			"Cost: %s" % str(skill_data.get("cost", "-")),
			"Effect: %s" % str(skill_data.get("power", "-")),
		],
		"description": str(skill_data.get("description", "")),
	}
	skill_hovered.emit(slot, tooltip_data)


func _on_slot_unhovered(slot: Control) -> void:
	skill_unhovered.emit(slot)
