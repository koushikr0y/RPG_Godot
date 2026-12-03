extends PanelContainer
## Top-right compact Quest Tracker displaying the active main quest objective,
## Three Seals counter, and any active side quests.

@onready var seals_badge_label: Label = %SealsBadgeLabel
@onready var main_quest_title: Label = %MainQuestTitle
@onready var main_quest_objective: Label = %MainQuestObjective
@onready var side_quests_label: Label = %SideQuestsLabel


func _ready() -> void:
	var bus := get_node_or_null("/root/EventBus")
	if bus:
		if bus.has_signal("on_quest_updated"):
			bus.on_quest_updated.connect(_on_quest_updated)
		if bus.has_signal("on_player_created"):
			bus.on_player_created.connect(_refresh)
	call_deferred("_refresh")


func _on_quest_updated(_quest_id: StringName) -> void:
	_refresh()


func _refresh() -> void:
	var qm := get_node_or_null("/root/QuestManager")
	if qm == null:
		return

	var seals_done: int = qm.get_cleansed_seal_count()
	if seals_badge_label:
		seals_badge_label.text = "Seals: %d / 3" % seals_done
		seals_badge_label.add_theme_color_override(
			"font_color",
			Color(0.52, 0.96, 0.62, 1.0) if seals_done >= 3 else Color(1.0, 0.85, 0.35, 1.0)
		)

	var active: Array[Dictionary] = qm.get_active_quests()
	var main_title := "Campaign Complete"
	var side_lines: PackedStringArray = PackedStringArray()
	for q: Dictionary in active:
		if bool(q.get("is_main", false)):
			if main_title == "Campaign Complete":
				main_title = str(q.get("title", "Quest"))
		else:
			var qid_str := str(q.get("id", ""))
			var prog := int(q.get("progress", 0))
			var tgt := int(q.get("target", 1))
			if qid_str.begins_with("bounty_") and tgt > 1:
				var suffix := " - Turn in!" if prog >= tgt else ""
				side_lines.append("• %s (%d/%d%s)" % [str(q.get("title", "Side Quest")), prog, tgt, suffix])
			else:
				side_lines.append("• %s" % str(q.get("title", "Side Quest")))

	if seals_done > 0 and seals_done < 3 and not qm.is_quest_active(&"main_seals"):
		main_title = "The Three Seals (%d/3)" % seals_done

	if main_quest_title:
		main_quest_title.text = main_title
	if main_quest_objective:
		main_quest_objective.text = qm.get_tracked_objective_text()
	if side_quests_label:
		side_quests_label.visible = not side_lines.is_empty()
		side_quests_label.text = "Side:\n" + "\n".join(side_lines)
