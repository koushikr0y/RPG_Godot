extends CenterContainer
## Paper-doll equipment layout (Helmet, Sword, Portrait, Ring, Chest, Legs)
## synchronized with Player InventoryComponent equipped gear and supporting
## hover inspection plus right-click/double-click unequipping.

signal item_hovered(slot: Control, item_data: Dictionary)
signal item_unhovered(slot: Control)

const FALLBACK_CATALOG := {
	ItemData.EquipSlot.HELMET: "res://resources/items/catalog/iron_helm.tres",
	ItemData.EquipSlot.SWORD: "res://resources/items/catalog/oakvale_sword.tres",
	ItemData.EquipSlot.CHEST: "res://resources/items/catalog/knights_cuirass.tres",
	ItemData.EquipSlot.LEGS: "res://resources/items/catalog/scouts_greaves.tres",
	ItemData.EquipSlot.RING: "res://resources/items/catalog/sapphire_ring.tres",
}

@onready var helmet_slot: PanelContainer = %HelmetSlot
@onready var sword_slot: PanelContainer = %SwordSlot
@onready var ring_slot: PanelContainer = %RingSlot
@onready var chest_slot: PanelContainer = %ChestSlot
@onready var legs_slot: PanelContainer = %LegsSlot


func _ready() -> void:
	for slot: PanelContainer in [helmet_slot, sword_slot, ring_slot, chest_slot, legs_slot]:
		if slot:
			slot.slot_hovered.connect(_on_slot_hovered)
			slot.slot_unhovered.connect(_on_slot_unhovered)
			if slot.has_signal("slot_activated"):
				slot.slot_activated.connect(_on_slot_activated)

	var bus := get_node_or_null("/root/EventBus")
	if bus:
		if bus.has_signal("on_player_created"):
			bus.on_player_created.connect(_refresh)
		if bus.has_signal("on_equipment_updated"):
			bus.on_equipment_updated.connect(_refresh)

	_refresh()


func _get_inventory_component() -> InventoryComponent:
	if get_tree() == null:
		return null
	var player := get_tree().get_first_node_in_group("player")
	if player == null:
		return null
	return player.get("inventory_component") as InventoryComponent


func _slot_map() -> Dictionary:
	return {
		ItemData.EquipSlot.HELMET: helmet_slot,
		ItemData.EquipSlot.SWORD: sword_slot,
		ItemData.EquipSlot.CHEST: chest_slot,
		ItemData.EquipSlot.LEGS: legs_slot,
		ItemData.EquipSlot.RING: ring_slot,
	}


func _refresh() -> void:
	var inv := _get_inventory_component()
	var mapping := _slot_map()
	for equip_key: int in mapping:
		var slot := mapping[equip_key] as PanelContainer
		if slot == null:
			continue
		var item: ItemData = null
		if inv:
			item = inv.equipped.get(equip_key, null) as ItemData
		elif FALLBACK_CATALOG.has(equip_key):
			item = load(str(FALLBACK_CATALOG[equip_key])) as ItemData

		if item and slot.has_method("set_item_data"):
			var hint := "Right-click to Unequip" if inv else ""
			slot.set_item_data(item.to_tooltip_dict(1, hint))
		elif slot.has_method("clear_item"):
			slot.clear_item()


func _on_slot_hovered(slot: Control, item_data: Dictionary) -> void:
	item_hovered.emit(slot, item_data)


func _on_slot_unhovered(slot: Control) -> void:
	item_unhovered.emit(slot)


func _on_slot_activated(slot: Control) -> void:
	var inv := _get_inventory_component()
	if inv == null:
		return
	var mapping := _slot_map()
	for equip_key: int in mapping:
		if mapping[equip_key] == slot and inv.unequip_slot(equip_key):
			item_unhovered.emit(slot)
			return
