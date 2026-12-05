extends Node
## JSON-based campaign save/load manager persisting player progression,
## inventory, equipment, skill unlocks, and QuestManager world state.

const DEFAULT_SAVE_PATH := "user://save.json"
const ITEM_CATALOG_DIR := "res://resources/items/catalog/"
const FALLBACK_ITEM_PATHS := [
	"res://resources/items/catalog/desert_mirage_boots.tres",
	"res://resources/items/catalog/fire_scroll.tres",
	"res://resources/items/catalog/guardian_plate.tres",
	"res://resources/items/catalog/iron_bar.tres",
	"res://resources/items/catalog/iron_helm.tres",
	"res://resources/items/catalog/katana_blade.tres",
	"res://resources/items/catalog/knights_cuirass.tres",
	"res://resources/items/catalog/life_potion.tres",
	"res://resources/items/catalog/mana_potion.tres",
	"res://resources/items/catalog/oakvale_sword.tres",
	"res://resources/items/catalog/onigiri.tres",
	"res://resources/items/catalog/ruby_gem.tres",
	"res://resources/items/catalog/sapphire_ring.tres",
	"res://resources/items/catalog/scouts_greaves.tres",
	"res://resources/items/catalog/sunfire_blade.tres",
	"res://resources/items/catalog/tengu_demonblade.tres",
]
const SAVE_VERSION := 1

var _item_cache: Dictionary = {}


func has_save(path_override: String = "") -> bool:
	var path := _resolve_path(path_override)
	if FileAccess.file_exists(path):
		return true
	if path_override.is_empty():
		var cg := _get_cg()
		if cg and cg.has_method("has_cloud_key") and bool(cg.has_cloud_key("oakvale_save_v1")):
			return true
	return false


func _get_cg() -> Node:
	return get_node_or_null("/root/CrazyGamesManager") if is_inside_tree() else null


func clear_save(path_override: String = "") -> void:
	if path_override.is_empty():
		var cg := _get_cg()
		if cg and cg.has_method("remove_cloud_key"):
			cg.remove_cloud_key("oakvale_save_v1")
	var path := _resolve_path(path_override)
	if not FileAccess.file_exists(path):
		return
	if path.begins_with("user://"):
		var dir := DirAccess.open("user://")
		if dir:
			dir.remove(path.get_file())
	else:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func save_game(path_override: String = "") -> bool:
	var player := _get_player()
	if player == null:
		return false

	var qm := get_node_or_null("/root/QuestManager")
	var payload := export_player_snapshot(player)
	payload["version"] = SAVE_VERSION
	payload["quests"] = qm.to_dict() if qm and qm.has_method("to_dict") else {}

	var st := get_node_or_null("/root/SceneTransition")
	if st and st.get("return_to_town_pos") is Vector2 and (st.get("return_to_town_pos") as Vector2) != Vector2.ZERO:
		var rpos := st.get("return_to_town_pos") as Vector2
		payload["player"]["pos_x"] = rpos.x
		payload["player"]["pos_y"] = rpos.y

	var json_str := JSON.stringify(payload, "\t")
	var path := _resolve_path(path_override)
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(json_str)
	file.close()

	if path_override.is_empty():
		var cg := _get_cg()
		if cg and cg.has_method("save_cloud_json"):
			cg.save_cloud_json("oakvale_save_v1", JSON.stringify(payload))
	return true


func load_game(path_override: String = "") -> bool:
	var path := _resolve_path(path_override)
	var text := ""
	if FileAccess.file_exists(path):
		var file := FileAccess.open(path, FileAccess.READ)
		if file == null:
			return false
		text = file.get_as_text()
		file.close()
	elif path_override.is_empty():
		var cg := _get_cg()
		if cg and cg.has_method("load_cloud_json"):
			text = str(cg.load_cloud_json("oakvale_save_v1"))
	if text.is_empty():
		return false

	var parsed: Variant = JSON.parse_string(text)
	if not (parsed is Dictionary):
		return false
	var data := parsed as Dictionary

	var qm := get_node_or_null("/root/QuestManager")
	if qm and qm.has_method("from_dict") and data.has("quests"):
		qm.from_dict(data["quests"] as Dictionary)

	var player := _get_player()
	if player == null:
		return false

	apply_player_snapshot(player, data, true)
	return true


func export_player_snapshot(player: Node) -> Dictionary:
	var inv := player.get("inventory_component") as InventoryComponent
	var hc := player.get("health_component") as HealthComponent
	var sm := player.get_node_or_null("SkillManager")

	var player_data := {
		"pos_x": player.global_position.x,
		"pos_y": player.global_position.y,
		"curr_level": int(player.get("curr_level")),
		"curr_exp": float(player.get("curr_exp")),
		"next_level_exp": float(player.get("next_level_exp")),
		"curr_points": int(player.get("curr_points")),
		"strength": int(player.get("strength")),
		"dexterity": int(player.get("dexterity")),
		"intelligence": int(player.get("intelligence")),
		"base_max_health": float(player.get("_base_max_health")),
		"base_max_mana": float(player.get("_base_max_mana")),
		"base_damage": float(player.get("_base_damage")),
		"curr_health": hc.curr_health if hc else float(player.get("max_health")),
		"curr_mana": float(player.get("curr_mana")),
	}

	var inv_data := {}
	if inv:
		var slot_entries: Array = []
		for slot: Dictionary in inv.slots:
			if slot.is_empty():
				slot_entries.append({})
			else:
				var item := slot.get("item") as ItemData
				slot_entries.append({
					"id": String(item.id) if item else "",
					"quantity": int(slot.get("quantity", 0)),
				})
		var equip_entries := {}
		for eq_slot in inv.equipped:
			var eq_item := inv.equipped[eq_slot] as ItemData
			if eq_item:
				equip_entries[str(int(eq_slot))] = String(eq_item.id)
		inv_data = {
			"gold": inv.gold,
			"slots": slot_entries,
			"equipped": equip_entries,
		}

	var skills_data := {}
	if sm and sm.has_method("to_dict"):
		skills_data = sm.to_dict()

	return {
		"player": player_data,
		"inventory": inv_data,
		"skills": skills_data,
	}


func apply_player_snapshot(player: Node, data: Dictionary, restore_position: bool = true) -> void:
	var pdata: Dictionary = data.get("player", {})
	if not pdata.is_empty():
		if restore_position:
			var px := float(pdata.get("pos_x", player.global_position.x))
			var py := float(pdata.get("pos_y", player.global_position.y))
			if px > 8.0 and py > 8.0:
				player.global_position = Vector2(px, py)
				var cam := player.get_node_or_null("Camera2D") as Camera2D
				if cam:
					cam.reset_smoothing()
		player.set("input_locked", false)
		player.set("is_dead", false)
		player.set("curr_level", int(pdata.get("curr_level", 1)))
		player.set("curr_exp", float(pdata.get("curr_exp", 0.0)))
		player.set("next_level_exp", float(pdata.get("next_level_exp", 100.0)))
		player.set("curr_points", int(pdata.get("curr_points", 0)))
		player.set("strength", int(pdata.get("strength", 5)))
		player.set("dexterity", int(pdata.get("dexterity", 5)))
		player.set("intelligence", int(pdata.get("intelligence", 5)))
		if pdata.has("base_max_health"):
			player.set("_base_max_health", float(pdata["base_max_health"]))
		if pdata.has("base_max_mana"):
			player.set("_base_max_mana", float(pdata["base_max_mana"]))
		if pdata.has("base_damage"):
			player.set("_base_damage", float(pdata["base_damage"]))

	var inv := player.get("inventory_component") as InventoryComponent
	var idata: Dictionary = data.get("inventory", {})
	if inv and not idata.is_empty():
		inv.gold = int(idata.get("gold", inv.gold))
		inv.slots.clear()
		for entry in (idata.get("slots", []) as Array):
			if entry is Dictionary and not entry.is_empty():
				var item := _find_item_by_id(StringName(str(entry.get("id", ""))))
				var qty := int(entry.get("quantity", 0))
				inv.slots.append({ "item": item, "quantity": qty } if item and qty > 0 else {})
			else:
				inv.slots.append({})
		while inv.slots.size() < InventoryComponent.SLOT_COUNT:
			inv.slots.append({})

		inv.equipped.clear()
		var eq_in: Dictionary = idata.get("equipped", {})
		for slot_key in eq_in:
			var item := _find_item_by_id(StringName(str(eq_in[slot_key])))
			if item:
				inv.equipped[int(slot_key)] = item

	var sm := player.get_node_or_null("SkillManager")
	if sm and sm.has_method("from_dict") and data.has("skills"):
		sm.from_dict(data["skills"] as Dictionary)

	if player.has_method("refresh_equipment_stats"):
		player.refresh_equipment_stats()

	var hc := player.get("health_component") as HealthComponent
	if hc and pdata.has("curr_health"):
		hc.max_health = float(player.get("max_health"))
		hc.curr_health = clampf(float(pdata["curr_health"]), 1.0, hc.max_health)
	if pdata.has("curr_mana"):
		player.set("curr_mana", clampf(float(pdata["curr_mana"]), 0.0, float(player.get("max_mana"))))

	var bus := get_node_or_null("/root/EventBus")
	if bus:
		if bus.has_signal("on_inventory_updated"):
			bus.on_inventory_updated.emit()
		if bus.has_signal("on_equipment_updated"):
			bus.on_equipment_updated.emit()
		if bus.has_signal("on_player_health_updated") and hc:
			bus.on_player_health_updated.emit(hc.curr_health, hc.max_health)
		if bus.has_signal("on_player_mana_updated"):
			bus.on_player_mana_updated.emit(float(player.get("curr_mana")), float(player.get("max_mana")))
		if bus.has_signal("on_player_new_level"):
			bus.on_player_new_level.emit(float(player.get("curr_exp")), float(player.get("next_level_exp")))
		if bus.has_signal("on_player_stats_updated"):
			bus.on_player_stats_updated.emit()


func _resolve_path(path_override: String) -> String:
	return DEFAULT_SAVE_PATH if path_override.is_empty() else path_override


func _get_player() -> Node:
	if get_tree() == null:
		return null
	return get_tree().get_first_node_in_group("player")


func _find_item_by_id(item_id: StringName) -> ItemData:
	if item_id == &"":
		return null
	if _item_cache.is_empty():
		for item_path: String in FALLBACK_ITEM_PATHS:
			if ResourceLoader.exists(item_path):
				var item := load(item_path) as ItemData
				if item and item.id != &"":
					_item_cache[item.id] = item
		var dir := DirAccess.open(ITEM_CATALOG_DIR)
		if dir:
			dir.list_dir_begin()
			var file_name := dir.get_next()
			while not file_name.is_empty():
				var clean_name := file_name.trim_suffix(".remap")
				if clean_name.ends_with(".tres"):
					var item := load(ITEM_CATALOG_DIR + clean_name) as ItemData
					if item and item.id != &"":
						_item_cache[item.id] = item
				file_name = dir.get_next()
			dir.list_dir_end()
	return _item_cache.get(item_id, null) as ItemData
