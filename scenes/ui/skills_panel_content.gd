extends VBoxContainer
## 9-skill (3x3) RPG Skills Panel synchronized with Player/SkillManager unlocks
## and supporting hotbar assignment on click.

signal skill_hovered(slot: Control, tooltip_data: Dictionary)
signal skill_unhovered(slot: Control)

const SkillDataRef := preload("res://resources/skills/skill_data.gd")

@onready var unlocked_label: Label = %UnlockedLabel
@onready var total_skills_label: Label = %TotalSkillsLabel
@onready var skill_grid: GridContainer = %SkillGrid


func _ready() -> void:
	var bus := get_node_or_null("/root/EventBus")
	if bus:
		if bus.has_signal("on_player_created"):
			bus.on_player_created.connect(_populate_skills)
		if bus.has_signal("on_skills_updated"):
			bus.on_skills_updated.connect(_populate_skills)
		if bus.has_signal("on_player_stats_updated"):
			bus.on_player_stats_updated.connect(_populate_skills)

	_populate_skills()
	call_deferred("_populate_skills")


func _get_skill_manager() -> Node:
	if get_tree() == null:
		return null
	var p := get_tree().get_first_node_in_group("player")
	return p.get_node_or_null("SkillManager") if p else null


func _populate_skills() -> void:
	if skill_grid == null:
		return
	var sm := _get_skill_manager()
	var slots := skill_grid.get_children()
	for i in mini(slots.size(), SkillDataRef.CATALOG.size()):
		var slot := slots[i] as PanelContainer
		var def: Dictionary = SkillDataRef.CATALOG[i]
		var sid: StringName = def["id"]
		var is_locked := true
		if sm and sm.has_method("is_unlocked"):
			is_locked = not sm.is_unlocked(sid)

		var data := {
			"id": sid,
			"name": def["name"],
			"locked": is_locked,
			"unlock_level": def["unlock_level"],
			"seal_unlock": def.get("seal_unlock", &""),
			"cost": def["cost"],
			"power": def["power"],
			"kind": def.get("kind", "active"),
			"description": def["description"],
			"icon": load(def["icon"]),
			"disabled_icon": load(def["disabled_icon"]),
		}
		if slot and slot.has_method("set_skill_data"):
			slot.set_skill_data(data)
		if slot and slot.has_signal("slot_hovered") and not slot.slot_hovered.is_connected(_on_slot_hovered):
			slot.slot_hovered.connect(_on_slot_hovered)
			slot.slot_unhovered.connect(_on_slot_unhovered)
		if slot and slot.has_signal("slot_pressed") and not slot.slot_pressed.is_connected(_on_slot_pressed):
			slot.slot_pressed.connect(_on_slot_pressed)
	_sync_totals()


func _sync_totals() -> void:
	var total := SkillDataRef.CATALOG.size()
	var unlocked := 0
	if skill_grid:
		total = skill_grid.get_child_count()
		for child in skill_grid.get_children():
			if child is PanelContainer and not bool(child.get("locked")):
				unlocked += 1
	if unlocked_label:
		unlocked_label.text = "Unlocked: %d / %d" % [unlocked, total]
	if total_skills_label:
		total_skills_label.text = "Total: %d" % total


func _on_slot_hovered(slot: Control, raw_data: Dictionary) -> void:
	var is_locked := bool(raw_data.get("locked", true))
	var unlock_lv := int(raw_data.get("unlock_level", 1))
	var seal_id: StringName = raw_data.get("seal_unlock", &"")
	var lock_hint := "Locked — reach Lv. %d to unlock." % unlock_lv
	if seal_id != &"":
		lock_hint = "Locked — cleanse %s Seal or reach Lv. %d." % [String(seal_id).capitalize(), unlock_lv]
	var action_hint := lock_hint if is_locked else ("Passive bonus (always active)." if str(raw_data.get("kind", "")) == "passive" else "Click to bind to Hotbar.")
	var tooltip_data := {
		"name": raw_data.get("name", "Skill"),
		"rarity": "Locked" if is_locked else "Unlocked",
		"slot": "Unlock Lv. %d" % unlock_lv if is_locked else str(raw_data.get("cost", "Skill")),
		"rarity_color": Color(0.78, 0.82, 0.88, 1.0) if is_locked else Color(1.0, 0.86, 0.42, 1.0),
		"stats": [str(raw_data.get("cost", "")), str(raw_data.get("power", ""))],
		"description": "%s\n%s" % [raw_data.get("description", ""), action_hint],
	}
	skill_hovered.emit(slot, tooltip_data)


func _on_slot_unhovered(slot: Control) -> void:
	skill_unhovered.emit(slot)


func _on_slot_pressed(_slot: Control, raw_data: Dictionary) -> void:
	var sm := _get_skill_manager()
	if sm and sm.has_method("assign_to_hotbar"):
		sm.assign_to_hotbar(raw_data.get("id", &""))
