@tool
extends VBoxContainer
## Interactive 25-slot (5x5) RPG inventory grid displaying live bag items,
## gold/capacity header, hover tooltips, drag-and-drop swapping, and item use/equip.

signal item_hovered(slot: Control, tooltip_data: Dictionary)
signal item_unhovered(slot: Control)

@export var slot_count: int = 25
@export var columns_count: int = 5
@export var slot_scene: PackedScene

@onready var bag_capacity_label: Label = get_node_or_null("%BagCapacityLabel") as Label
@onready var gold_label: Label = get_node_or_null("%GoldLabel") as Label
@onready var slot_grid: GridContainer = %SlotGrid


func _ready() -> void:
	if slot_grid:
		slot_grid.columns = columns_count
		if slot_grid.get_child_count() == 0 and slot_scene != null:
			for i in slot_count:
				var slot := slot_scene.instantiate()
				slot.name = "Slot_%02d" % (i + 1)
				slot_grid.add_child(slot)
	if Engine.is_editor_hint():
		return

	_wire_slots()
	var bus := get_node_or_null("/root/EventBus")
	if bus:
		if bus.has_signal("on_player_created"):
			bus.on_player_created.connect(_refresh)
		if bus.has_signal("on_inventory_updated"):
			bus.on_inventory_updated.connect(_refresh)

	call_deferred("_refresh")


func _wire_slots() -> void:
	if slot_grid == null:
		return
	for i in slot_grid.get_child_count():
		var slot := slot_grid.get_child(i)
		slot.set("slot_index", i)
		if slot.has_signal("slot_hovered") and not slot.slot_hovered.is_connected(_on_slot_hovered):
			slot.slot_hovered.connect(_on_slot_hovered)
		if slot.has_signal("slot_unhovered") and not slot.slot_unhovered.is_connected(_on_slot_unhovered):
			slot.slot_unhovered.connect(_on_slot_unhovered)
		if slot.has_signal("slot_activated") and not slot.slot_activated.is_connected(_on_slot_activated):
			slot.slot_activated.connect(_on_slot_activated)
		if slot.has_signal("slot_drop_requested") and not slot.slot_drop_requested.is_connected(_on_slot_drop_requested):
			slot.slot_drop_requested.connect(_on_slot_drop_requested)


func _get_inventory_component() -> InventoryComponent:
	if get_tree() == null:
		return null
	var player := get_tree().get_first_node_in_group("player")
	if player == null:
		return null
	return player.get("inventory_component") as InventoryComponent


func _refresh() -> void:
	var inv := _get_inventory_component()
	var used := 0
	var gold_val := 0

	if inv:
		used = inv.get_used_slot_count()
		gold_val = inv.gold
		if slot_grid:
			for i in mini(slot_grid.get_child_count(), inv.slots.size()):
				var slot := slot_grid.get_child(i)
				var entry: Dictionary = inv.slots[i]
				if slot.has_method("set_slot_entry"):
					if entry.is_empty():
						slot.set_slot_entry(null, 0)
					else:
						slot.set_slot_entry(entry.get("item") as ItemData, int(entry.get("quantity", 0)))
	elif slot_grid:
		for slot in slot_grid.get_children():
			if slot.has_method("clear_slot"):
				slot.clear_slot()

	if bag_capacity_label:
		bag_capacity_label.text = "Bag: %d / %d" % [used, slot_count]
	if gold_label:
		gold_label.text = "Gold: %d" % gold_val


func _on_slot_hovered(slot: Control, tooltip_data: Dictionary) -> void:
	item_hovered.emit(slot, tooltip_data)


func _on_slot_unhovered(slot: Control) -> void:
	item_unhovered.emit(slot)


func _on_slot_activated(slot_idx: int) -> void:
	var inv := _get_inventory_component()
	if inv and inv.use_or_equip_slot(slot_idx):
		item_unhovered.emit(slot_grid.get_child(slot_idx) as Control)


func _on_slot_drop_requested(from_idx: int, to_idx: int) -> void:
	var inv := _get_inventory_component()
	if inv and inv.swap_or_merge_slots(from_idx, to_idx):
		if slot_grid and from_idx >= 0 and from_idx < slot_grid.get_child_count():
			item_unhovered.emit(slot_grid.get_child(from_idx) as Control)
