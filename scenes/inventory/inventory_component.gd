extends Node
class_name InventoryComponent
## Manages the player's 25-slot bag, gold counter, and 5 equipped gear slots.
## Emits EventBus signals on bag or equipment changes and computes total gear bonuses.

const SLOT_COUNT := 25

const STARTER_EQUIP_PATHS := [
	"res://resources/items/catalog/iron_helm.tres",
	"res://resources/items/catalog/oakvale_sword.tres",
	"res://resources/items/catalog/knights_cuirass.tres",
	"res://resources/items/catalog/scouts_greaves.tres",
	"res://resources/items/catalog/sapphire_ring.tres",
]

const STARTER_BAG_ENTRIES := [
	["res://resources/items/catalog/life_potion.tres", 3],
	["res://resources/items/catalog/mana_potion.tres", 3],
	["res://resources/items/catalog/onigiri.tres", 2],
	["res://resources/items/catalog/katana_blade.tres", 1],
	["res://resources/items/catalog/iron_bar.tres", 5],
	["res://resources/items/catalog/ruby_gem.tres", 2],
	["res://resources/items/catalog/fire_scroll.tres", 1],
]

@export var gold: int = 150

var slots: Array[Dictionary] = []
var equipped: Dictionary = {}
var _owner_player: Node = null
var _initialized: bool = false


func setup(player_node: Node = null) -> void:
	if player_node != null:
		_owner_player = player_node
	if _initialized:
		return
	_initialized = true

	slots.clear()
	for _i in SLOT_COUNT:
		slots.append({})
	equipped.clear()

	for eq_path: String in STARTER_EQUIP_PATHS:
		var item := load(eq_path) as ItemData
		if item and item.equip_slot != ItemData.EquipSlot.NONE:
			equipped[item.equip_slot] = item

	for entry: Array in STARTER_BAG_ENTRIES:
		var item := load(str(entry[0])) as ItemData
		var qty: int = int(entry[1])
		if item:
			add_item(item, qty, false)

	_emit_changes(true, true)


func add_item(item: ItemData, amount: int = 1, notify: bool = true) -> int:
	if item == null or amount <= 0:
		return amount
	var remaining := amount

	if item.stackable:
		for i in slots.size():
			if remaining <= 0:
				break
			var slot: Dictionary = slots[i]
			if slot.is_empty():
				continue
			var existing := slot.get("item") as ItemData
			if existing and existing.id == item.id:
				var cur_qty: int = int(slot.get("quantity", 0))
				var space: int = maxi(0, item.max_stack - cur_qty)
				if space > 0:
					var to_add := mini(space, remaining)
					slot["quantity"] = cur_qty + to_add
					remaining -= to_add

	for i in slots.size():
		if remaining <= 0:
			break
		if slots[i].is_empty():
			var cap := item.max_stack if item.stackable else 1
			var to_add := mini(cap, remaining)
			slots[i] = { "item": item, "quantity": to_add }
			remaining -= to_add

	if notify and remaining < amount:
		_emit_changes(true, false)
	return remaining


func remove_at(slot_idx: int, amount: int = 1) -> bool:
	if not _is_valid_slot(slot_idx) or amount <= 0:
		return false
	var slot: Dictionary = slots[slot_idx]
	if slot.is_empty():
		return false
	var cur_qty: int = int(slot.get("quantity", 0))
	if cur_qty < amount:
		return false
	var new_qty := cur_qty - amount
	slots[slot_idx] = {} if new_qty <= 0 else { "item": slot["item"], "quantity": new_qty }
	_emit_changes(true, false)
	return true


func swap_or_merge_slots(from_idx: int, to_idx: int) -> bool:
	if from_idx == to_idx or not _is_valid_slot(from_idx) or not _is_valid_slot(to_idx):
		return false
	var src: Dictionary = slots[from_idx]
	if src.is_empty():
		return false
	var dst: Dictionary = slots[to_idx]
	var src_item := src.get("item") as ItemData
	var src_qty: int = int(src.get("quantity", 0))

	if not dst.is_empty():
		var dst_item := dst.get("item") as ItemData
		var dst_qty: int = int(dst.get("quantity", 0))
		if src_item and dst_item and src_item.stackable and src_item.id == dst_item.id and dst_qty < dst_item.max_stack:
			var move_qty := mini(src_qty, dst_item.max_stack - dst_qty)
			dst["quantity"] = dst_qty + move_qty
			var left := src_qty - move_qty
			slots[from_idx] = {} if left <= 0 else { "item": src_item, "quantity": left }
			_emit_changes(true, false)
			return true

	slots[from_idx] = dst
	slots[to_idx] = src
	_emit_changes(true, false)
	return true


func use_or_equip_slot(slot_idx: int) -> bool:
	if not _is_valid_slot(slot_idx):
		return false
	var slot: Dictionary = slots[slot_idx]
	if slot.is_empty():
		return false
	var item := slot.get("item") as ItemData
	if item == null:
		return false

	if item.category == ItemData.Category.CONSUMABLE:
		return _consume_item(slot_idx, item)
	if item.category == ItemData.Category.EQUIPMENT and item.equip_slot != ItemData.EquipSlot.NONE:
		return _equip_from_slot(slot_idx, item)
	return false


func unequip_slot(equip_slot: int) -> bool:
	if not equipped.has(equip_slot):
		return false
	var free_idx := _find_first_empty_slot()
	if free_idx == -1:
		return false
	var item := equipped[equip_slot] as ItemData
	equipped.erase(equip_slot)
	slots[free_idx] = { "item": item, "quantity": 1 }
	_recalc_owner_stats()
	_emit_changes(true, true)
	return true


func get_used_slot_count() -> int:
	var used := 0
	for slot: Dictionary in slots:
		if not slot.is_empty():
			used += 1
	return used


func get_total_equipment_bonuses() -> Dictionary:
	var totals := {
		"health": 0.0,
		"mana": 0.0,
		"damage": 0.0,
		"speed": 0.0,
		"crit_chance": 0.0,
		"crit_damage": 0.0,
	}
	for slot_key in equipped:
		var item := equipped[slot_key] as ItemData
		if item == null:
			continue
		totals["health"] = float(totals["health"]) + item.bonus_health
		totals["mana"] = float(totals["mana"]) + item.bonus_mana
		totals["damage"] = float(totals["damage"]) + item.bonus_damage
		totals["speed"] = float(totals["speed"]) + item.bonus_speed
		totals["crit_chance"] = float(totals["crit_chance"]) + item.bonus_crit_chance
		totals["crit_damage"] = float(totals["crit_damage"]) + item.bonus_crit_damage
	return totals


func _consume_item(slot_idx: int, item: ItemData) -> bool:
	var p := _get_player()
	if p == null:
		return false
	var healed := false
	var restored := false
	if item.heal_hp > 0.0 and p.has_method("heal_health"):
		healed = p.heal_health(item.heal_hp)
	if item.restore_mp > 0.0 and p.has_method("restore_mana"):
		restored = p.restore_mana(item.restore_mp)
	if not healed and not restored:
		return false
	return remove_at(slot_idx, 1)


func _equip_from_slot(slot_idx: int, item: ItemData) -> bool:
	var prev_item := equipped.get(item.equip_slot, null) as ItemData
	equipped[item.equip_slot] = item
	slots[slot_idx] = { "item": prev_item, "quantity": 1 } if prev_item != null else {}
	_recalc_owner_stats()
	_emit_changes(true, true)
	return true


func _recalc_owner_stats() -> void:
	var p := _get_player()
	if p and p.has_method("refresh_equipment_stats"):
		p.refresh_equipment_stats()


func _get_player() -> Node:
	if is_instance_valid(_owner_player):
		return _owner_player
	if get_parent() and get_parent().is_in_group("player"):
		_owner_player = get_parent()
		return _owner_player
	return null


func _is_valid_slot(idx: int) -> bool:
	return idx >= 0 and idx < slots.size()


func _find_first_empty_slot() -> int:
	for i in slots.size():
		if slots[i].is_empty():
			return i
	return -1


func _emit_changes(bag_changed: bool, equip_changed: bool) -> void:
	var bus := get_node_or_null("/root/EventBus")
	if bus == null:
		return
	if bag_changed and bus.has_signal("on_inventory_updated"):
		bus.on_inventory_updated.emit()
	if equip_changed and bus.has_signal("on_equipment_updated"):
		bus.on_equipment_updated.emit()
