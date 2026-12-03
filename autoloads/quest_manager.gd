extends Node
## Manages campaign quests, the Three Seals progression, defeated bosses,
## opened chests, checkpoints, and campaign statistics.

const DEFAULT_RESPAWN_POS := Vector2(35.0 * 16.0 + 8.0, 29.0 * 16.0 + 8.0)

const SEAL_TO_QUEST := {
	&"darkwood": &"seal_darkwood",
	&"desert": &"seal_desert",
	&"shadowfen": &"seal_shadowfen",
}

const QUEST_DEFS := {
	&"main_seals": {
		"title": "The Shattered Seals",
		"description": "Speak with Elder Rowan near Oakvale Town Hall to learn about the Demon Citadel threat.",
		"objective": "Speak with Elder Rowan at Oakvale Town Hall",
		"is_main": true,
		"target": 1,
		"reward": "50 Gold, 2x Life Potion, 30 XP",
	},
	&"seal_darkwood": {
		"title": "Seal of Darkwood",
		"description": "Enter Darkwood Ruins to the east, clear its guardians, and cleanse the Darkwood Shrine.",
		"objective": "Cleanse the Darkwood Seal Shrine (East of Oakvale)",
		"is_main": true,
		"target": 1,
		"reward": "150 XP, 80 Gold, Fireball Spell",
	},
	&"seal_desert": {
		"title": "Seal of the Sun",
		"description": "Cross into Sunscorched Desert, defeat the Desert Dragon at Bandit Keep, and cleanse the Sun Shrine.",
		"objective": "Defeat Desert Dragon & cleanse the Sun Shrine",
		"is_main": true,
		"target": 1,
		"reward": "250 XP, 140 Gold, Water Canon Spell",
	},
	&"seal_shadowfen": {
		"title": "Seal of Shadowfen",
		"description": "Venture south into Shadowfen Swamp, brave the Tower Gauntlet, and cleanse the Spirit Shrine.",
		"objective": "Cleanse the Shadowfen Spirit Shrine (South)",
		"is_main": true,
		"target": 1,
		"reward": "350 XP, 180 Gold, Renewal Spell",
	},
	&"boss_citadel": {
		"title": "Lord of the Citadel",
		"description": "The Demon Citadel barrier has shattered! Enter the arena and defeat Demon Cyclops.",
		"objective": "Defeat Demon Cyclops in the Demon Citadel",
		"is_main": true,
		"target": 1,
		"reward": "500 Gold & Oakvale Saved",
	},
	&"dojo_trial": {
		"title": "Way of the Blade",
		"description": "Train with Master Kaito at the Oakvale Dojo and defeat the sparring slime.",
		"objective": "Defeat the Dojo Sparring Slime for Master Kaito",
		"is_main": false,
		"target": 1,
		"reward": "80 XP & +2 Base DMG",
	},
	&"merchant_supply": {
		"title": "Desert Caravan Stock",
		"description": "Bring 3 Refined Iron Ingots to Merchant Mira outside the Oakvale Shop.",
		"objective": "Deliver 3 Refined Iron Ingots to Merchant Mira",
		"is_main": false,
		"target": 3,
		"reward": "120 Gold & 2x Azure Mana Vial",
	},
	&"shrine_blessing": {
		"title": "River Shrine Prayer",
		"description": "Visit Priestess Lyra at the SE Shrine Island across the river.",
		"objective": "Receive Priestess Lyra's blessing at SE Shrine Island",
		"is_main": false,
		"target": 1,
		"reward": "+10 Max HP/MP & 100 XP",
	},
	&"bounty_darkwood": {
		"title": "Darkwood Culling",
		"description": "Clear 5 monsters prowling the Darkwood Abandoned Ruins for Captain Vance.",
		"objective": "Slay 5 Darkwood monsters for Captain Vance",
		"is_main": false,
		"target": 5,
		"reward": "90 Gold, 90 XP & Sapphire Ring",
	},
	&"bounty_desert": {
		"title": "Sandswept Hunt",
		"description": "Thin the monster packs across the Sunscorched Desert for Captain Vance.",
		"objective": "Slay 5 Sunscorched Desert monsters",
		"is_main": false,
		"target": 5,
		"reward": "140 Gold, 150 XP & Katana Blade",
	},
	&"bounty_shadowfen": {
		"title": "Purge of Shadowfen",
		"description": "Slay 5 cursed fiends across Shadowfen Swamp and the outer Citadel.",
		"objective": "Slay 5 Shadowfen monsters",
		"is_main": false,
		"target": 5,
		"reward": "220 Gold, 240 XP & 2x Life Potion",
	},
}

const BOUNTY_ORDER: Array[StringName] = [&"bounty_darkwood", &"bounty_desert", &"bounty_shadowfen"]

const ENEMY_ZONE_BOUNTY := {
	&"slime": &"bounty_darkwood",
	&"slime2": &"bounty_darkwood",
	&"cyclope_ruins": &"bounty_darkwood",
	&"mushroom": &"bounty_darkwood",
	&"darkwood_bat": &"bounty_darkwood",
	&"darkwood_bamboo": &"bounty_darkwood",
	&"snake": &"bounty_desert",
	&"lizard": &"bounty_desert",
	&"cyclope_desert": &"bounty_desert",
	&"desert_flam": &"bounty_desert",
	&"desert_dragon": &"bounty_desert",
	&"skull": &"bounty_shadowfen",
	&"spider_red": &"bounty_shadowfen",
	&"spirit": &"bounty_shadowfen",
	&"shadowfen_reptile": &"bounty_shadowfen",
	&"skull_blue": &"bounty_shadowfen",
	&"dragon_citadel": &"bounty_shadowfen",
}

var quest_states: Dictionary = {}
var cleansed_seals: Dictionary = {}
var opened_chests: Dictionary = {}
var defeated_bosses: Dictionary = {}
var enemies_defeated: int = 0
var playtime_seconds: float = 0.0
var respawn_position: Vector2 = DEFAULT_RESPAWN_POS
var tracking_playtime: bool = true
var campaign_victory: bool = false


func _ready() -> void:
	reset_campaign()


func _process(delta: float) -> void:
	if tracking_playtime and not campaign_victory and not get_tree().paused:
		playtime_seconds += delta


func reset_campaign() -> void:
	quest_states.clear()
	for qid: StringName in QUEST_DEFS:
		var def: Dictionary = QUEST_DEFS[qid]
		quest_states[qid] = {
			"status": "locked",
			"progress": 0,
			"target": int(def.get("target", 1)),
		}
	cleansed_seals = {
		&"darkwood": false,
		&"desert": false,
		&"shadowfen": false,
	}
	opened_chests.clear()
	defeated_bosses.clear()
	enemies_defeated = 0
	playtime_seconds = 0.0
	respawn_position = DEFAULT_RESPAWN_POS
	campaign_victory = false
	start_quest(&"main_seals")


func start_quest(quest_id: StringName) -> bool:
	if not quest_states.has(quest_id):
		return false
	var st: Dictionary = quest_states[quest_id]
	if st["status"] != "locked":
		return false
	st["status"] = "active"
	_emit_quest_updated(quest_id)
	return true


func advance_quest_progress(quest_id: StringName, delta_count: int = 1) -> bool:
	if not quest_states.has(quest_id) or delta_count <= 0:
		return false
	var st: Dictionary = quest_states[quest_id]
	if st["status"] != "active":
		return false
	var target: int = int(st["target"])
	st["progress"] = mini(target, int(st["progress"]) + delta_count)
	if int(st["progress"]) >= target:
		return complete_quest(quest_id)
	_emit_quest_updated(quest_id)
	return true


func complete_quest(quest_id: StringName) -> bool:
	if not quest_states.has(quest_id):
		return false
	var st: Dictionary = quest_states[quest_id]
	if st["status"] == "completed":
		return false
	st["status"] = "completed"
	st["progress"] = int(st["target"])
	if quest_id == &"main_seals":
		start_quest(&"seal_darkwood")
		start_quest(&"seal_desert")
		start_quest(&"seal_shadowfen")
	_emit_quest_updated(quest_id)
	return true


func is_quest_active(quest_id: StringName) -> bool:
	return quest_states.has(quest_id) and quest_states[quest_id]["status"] == "active"


func is_quest_completed(quest_id: StringName) -> bool:
	return quest_states.has(quest_id) and quest_states[quest_id]["status"] == "completed"


func cleanse_seal(seal_id: StringName, checkpoint_pos: Vector2 = Vector2.ZERO) -> bool:
	if not cleansed_seals.has(seal_id) or bool(cleansed_seals[seal_id]):
		return false
	cleansed_seals[seal_id] = true
	if checkpoint_pos != Vector2.ZERO:
		respawn_position = checkpoint_pos

	# Ensure the opening breadcrumb completes if player explored ahead early
	if not is_quest_completed(&"main_seals"):
		complete_quest(&"main_seals")

	var qid: StringName = SEAL_TO_QUEST.get(seal_id, &"")
	if qid != &"":
		if not is_quest_active(qid) and not is_quest_completed(qid):
			start_quest(qid)
		complete_quest(qid)

	if is_citadel_unsealed() and not is_quest_active(&"boss_citadel") and not is_quest_completed(&"boss_citadel"):
		start_quest(&"boss_citadel")
	else:
		_emit_quest_updated(qid)
	return true


func is_seal_cleansed(seal_id: StringName) -> bool:
	return bool(cleansed_seals.get(seal_id, false))


func get_cleansed_seal_count() -> int:
	var count := 0
	for key: StringName in cleansed_seals:
		if bool(cleansed_seals[key]):
			count += 1
	return count


func is_citadel_unsealed() -> bool:
	return get_cleansed_seal_count() >= 3


func mark_chest_opened(chest_id: String) -> void:
	if not chest_id.is_empty():
		opened_chests[chest_id] = true


func is_chest_opened(chest_id: String) -> bool:
	return bool(opened_chests.get(chest_id, false))


func record_enemy_kill(enemy_id: StringName, is_boss: bool = false) -> void:
	enemies_defeated += 1
	var bounty_id: StringName = ENEMY_ZONE_BOUNTY.get(enemy_id, &"")
	if bounty_id != &"" and is_quest_active(bounty_id):
		var st: Dictionary = quest_states[bounty_id]
		var target := int(st.get("target", 5))
		var prev := int(st.get("progress", 0))
		if prev < target:
			st["progress"] = mini(target, prev + 1)
			_emit_quest_updated(bounty_id)
	if is_boss:
		defeated_bosses[String(enemy_id)] = true
		if enemy_id == &"demon_cyclop_boss":
			campaign_victory = true
			if not is_quest_active(&"boss_citadel") and not is_quest_completed(&"boss_citadel"):
				start_quest(&"boss_citadel")
			complete_quest(&"boss_citadel")
			var bus := get_node_or_null("/root/EventBus")
			if bus and bus.has_signal("on_campaign_completed"):
				bus.on_campaign_completed.emit()


func is_boss_defeated(boss_id: String) -> bool:
	return bool(defeated_bosses.get(boss_id, false))


func is_bounty_ready(quest_id: StringName) -> bool:
	if not is_quest_active(quest_id):
		return false
	var st: Dictionary = quest_states.get(quest_id, {})
	return int(st.get("progress", 0)) >= int(st.get("target", 1))


func get_next_available_bounty() -> StringName:
	for qid in BOUNTY_ORDER:
		var st: Dictionary = quest_states.get(qid, {})
		var status := str(st.get("status", ""))
		if status == "locked":
			return qid
		if status == "active":
			return &""
	return &""


func get_completed_quest_count() -> int:
	var done := 0
	for qid: StringName in quest_states:
		if quest_states[qid]["status"] == "completed":
			done += 1
	return done


func get_total_quest_count() -> int:
	return QUEST_DEFS.size()


func get_active_quests() -> Array[Dictionary]:
	var active: Array[Dictionary] = []
	for qid: StringName in QUEST_DEFS:
		if is_quest_active(qid):
			var def: Dictionary = QUEST_DEFS[qid]
			var st: Dictionary = quest_states[qid]
			active.append({
				"id": qid,
				"title": str(def["title"]),
				"objective": str(def["objective"]),
				"is_main": bool(def["is_main"]),
				"progress": int(st["progress"]),
				"target": int(st["target"]),
			})
	return active


func get_tracked_objective_text() -> String:
	if campaign_victory:
		return "Oakvale Saved! Feel free to explore or start a New Journey."
	for qid: StringName in [&"main_seals", &"boss_citadel", &"seal_darkwood", &"seal_desert", &"seal_shadowfen"]:
		if is_quest_active(qid):
			return str(QUEST_DEFS[qid]["objective"])
	return "Explore Oakvale & cleanse the Three Seals."


func to_dict() -> Dictionary:
	var q_out := {}
	for qid: StringName in quest_states:
		q_out[String(qid)] = quest_states[qid].duplicate()
	var seals_out := {}
	for sid: StringName in cleansed_seals:
		seals_out[String(sid)] = bool(cleansed_seals[sid])
	return {
		"quests": q_out,
		"seals": seals_out,
		"opened_chests": opened_chests.duplicate(),
		"defeated_bosses": defeated_bosses.duplicate(),
		"enemies_defeated": enemies_defeated,
		"playtime_seconds": playtime_seconds,
		"respawn_x": respawn_position.x,
		"respawn_y": respawn_position.y,
		"campaign_victory": campaign_victory,
	}


func from_dict(data: Dictionary) -> void:
	reset_campaign()
	var q_in: Dictionary = data.get("quests", {})
	for qkey in q_in:
		var qid := StringName(str(qkey))
		if quest_states.has(qid) and q_in[qkey] is Dictionary:
			quest_states[qid]["status"] = str(q_in[qkey].get("status", "locked"))
			quest_states[qid]["progress"] = int(q_in[qkey].get("progress", 0))

	var s_in: Dictionary = data.get("seals", {})
	for skey in s_in:
		var sid := StringName(str(skey))
		if cleansed_seals.has(sid):
			cleansed_seals[sid] = bool(s_in[skey])

	opened_chests = (data.get("opened_chests", {}) as Dictionary).duplicate()
	defeated_bosses = (data.get("defeated_bosses", {}) as Dictionary).duplicate()
	enemies_defeated = int(data.get("enemies_defeated", 0))
	playtime_seconds = float(data.get("playtime_seconds", 0.0))
	respawn_position = Vector2(
		float(data.get("respawn_x", DEFAULT_RESPAWN_POS.x)),
		float(data.get("respawn_y", DEFAULT_RESPAWN_POS.y))
	)
	campaign_victory = bool(data.get("campaign_victory", false))
	_emit_quest_updated(&"")


func _emit_quest_updated(quest_id: StringName) -> void:
	if not is_inside_tree():
		return
	var bus := get_node_or_null("/root/EventBus")
	if bus and bus.has_signal("on_quest_updated"):
		bus.on_quest_updated.emit(quest_id)
