extends SceneTree
## Headless integration test verifying ItemData resources, InventoryComponent
## stacking/swapping, potion healing/mana restore, equipment swapping, and HUD sync.
## Run: godot --headless --path . --script res://tests/test_inventory.gd

const CATALOG_ITEMS := [
	"res://resources/items/catalog/life_potion.tres",
	"res://resources/items/catalog/mana_potion.tres",
	"res://resources/items/catalog/onigiri.tres",
	"res://resources/items/catalog/iron_helm.tres",
	"res://resources/items/catalog/oakvale_sword.tres",
	"res://resources/items/catalog/katana_blade.tres",
	"res://resources/items/catalog/knights_cuirass.tres",
	"res://resources/items/catalog/scouts_greaves.tres",
	"res://resources/items/catalog/sapphire_ring.tres",
	"res://resources/items/catalog/iron_bar.tres",
	"res://resources/items/catalog/ruby_gem.tres",
	"res://resources/items/catalog/fire_scroll.tres",
]

var failed := 0


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		failed += 1
		push_error("ASSERT FAILED: %s" % msg)


func _initialize() -> void:
	# 1. Verify catalog ItemData .tres resources load cleanly and duplicate independently
	for item_path: String in CATALOG_ITEMS:
		var res := load(item_path) as ItemData
		_assert(res != null and res.icon != null, "Failed to load ItemData + icon: %s" % item_path)

	var town_scene := load("res://scenes/town/town.tscn") as PackedScene
	_assert(town_scene != null, "town.tscn failed to load")
	var town := town_scene.instantiate() if town_scene else null
	if town == null:
		print("Results: %d failed" % failed)
		quit(1)
		return

	root.add_child(town)
	await process_frame
	await process_frame

	var player := town.get_node_or_null("WorldYSort/Player") as CharacterBody2D
	var hud := town.get_node_or_null("HUD") as CanvasLayer
	var inv_panel := hud.get_node_or_null("%InventoryPanel") as PanelContainer if hud else null
	var eq_panel := hud.get_node_or_null("%EquipmentPanel") as PanelContainer if hud else null
	var stats_panel := hud.get_node_or_null("%StatsPanel") as PanelContainer if hud else null
	var status_panel := hud.get_node_or_null("%PlayerStatusPanel") as PanelContainer if hud else null
	_assert(player != null and hud != null and inv_panel != null and eq_panel != null and stats_panel != null and status_panel != null, "Player or HUD panels missing")

	var inv := player.get("inventory_component") as InventoryComponent if player else null
	_assert(inv != null, "InventoryComponent missing on Player")

	if player and inv and hud and inv_panel and eq_panel and stats_panel and status_panel:
		inv_panel.visible = true
		eq_panel.visible = true
		await process_frame

		var bag_lbl := inv_panel.find_child("BagCapacityLabel", true, false) as Label
		var gold_lbl := inv_panel.find_child("GoldLabel", true, false) as Label
		var slot_grid := inv_panel.find_child("SlotGrid", true, false) as GridContainer
		var item_tooltip := hud.get_node_or_null("RootControl/ItemTooltip") as PanelContainer
		var tname := hud.get_node_or_null("RootControl/ItemTooltip/TooltipVBox/TooltipName") as Label

		_assert(bag_lbl.text == "Bag: 2 / 25", "Initial bag count mismatch: %s" % bag_lbl.text)
		_assert(gold_lbl.text == "Gold: 30", "Initial gold mismatch: %s" % gold_lbl.text)
		_assert(slot_grid.get_child_count() == 25, "Expected 25 inventory slots")

		# Verify hover tooltip opens on occupied slot 0 and stays hidden on empty slot 24
		var slot0 := slot_grid.get_child(0) as PanelContainer
		var slot24 := slot_grid.get_child(24) as PanelContainer
		slot0.mouse_entered.emit()
		await process_frame
		_assert(item_tooltip.visible and tname.text == "Crimson Life Potion", "Tooltip mismatch on slot 0: %s" % tname.text)
		slot0.mouse_exited.emit()
		await process_frame
		_assert(not item_tooltip.visible, "Tooltip must hide after unhover")

		slot24.mouse_entered.emit()
		await process_frame
		_assert(not item_tooltip.visible, "Empty slot hover must not open tooltip")
		slot24.mouse_exited.emit()

		# Verify stack add & drag/swap between bag slots
		var life_pot := load("res://resources/items/catalog/life_potion.tres") as ItemData
		inv.add_item(life_pot, 2)
		await process_frame
		_assert(int(inv.slots[0]["quantity"]) == 4, "Expected Crimson Life Potion stack of 4, got %d" % int(inv.slots[0]["quantity"]))
		_assert((slot0.find_child("CountLabel", true, false) as Label).text == "4", "CountLabel did not update to 4")

		inv.swap_or_merge_slots(0, 10)
		await process_frame
		_assert(inv.slots[0].is_empty() and not inv.slots[10].is_empty(), "Swap to empty slot 10 failed")
		inv.swap_or_merge_slots(10, 0)
		await process_frame

		# Verify consumable heals HP & restores Mana on live HUD bars
		var hp_bar := status_panel.find_child("HpBar", true, false) as ProgressBar
		var hp_lbl := status_panel.find_child("HpBarLabel", true, false) as Label
		var mp_bar := status_panel.find_child("MpBar", true, false) as ProgressBar
		var mp_lbl := status_panel.find_child("MpBarLabel", true, false) as Label

		player.health_component.take_damage(6.0)
		await process_frame
		_assert(is_equal_approx(hp_bar.value, 4.0), "Expected 4 HP after damage")

		_assert(inv.use_or_equip_slot(0), "Using Crimson Life Potion should succeed when hurt")
		await process_frame
		_assert(is_equal_approx(hp_bar.value, 9.0) and hp_lbl.text == "HP  9 / 10", "Potion heal did not update HpBar: %s" % hp_lbl.text)
		_assert(int(inv.slots[0]["quantity"]) == 3, "Potion quantity did not decrement")

		var mana_pot := load("res://resources/items/catalog/mana_potion.tres") as ItemData
		inv.add_item(mana_pot, 1)
		await process_frame
		player.use_mana(6.0)
		await process_frame
		_assert(is_equal_approx(mp_bar.value, 4.0), "Expected 4 MP after spend")
		_assert(inv.use_or_equip_slot(2), "Using Azure Mana Vial should succeed when mana spent")
		await process_frame
		_assert(is_equal_approx(mp_bar.value, 9.0) and mp_lbl.text == "MP  9 / 10", "Mana Vial did not update MpBar: %s" % mp_lbl.text)

		# Verify equipping Katana from bag (slot 2) swaps SwordSlot and boosts Player DMG + SPD live
		var katana := load("res://resources/items/catalog/katana_blade.tres") as ItemData
		inv.add_item(katana, 1)
		await process_frame
		var dmg_lbl := stats_panel.find_child("DmgValueLabel", true, false) as Label
		var spd_lbl := stats_panel.find_child("SpdValueLabel", true, false) as Label
		var sword_slot := eq_panel.find_child("SwordSlot", true, false) as PanelContainer
		_assert(is_equal_approx(player.damage, 11.0) and dmg_lbl.text == "11", "Expected 11 DMG before swap, got %s" % dmg_lbl.text)

		_assert(inv.use_or_equip_slot(2), "Equipping Wind-Forged Katana from slot 2 failed")
		await process_frame
		_assert(is_equal_approx(player.damage, 14.0) and dmg_lbl.text == "14", "Equipping Katana did not update DMG to 14: %s" % dmg_lbl.text)
		_assert(is_equal_approx(player.move_speed, 65.0) and spd_lbl.text == "65", "Equipping Katana did not update SPD to 65: %s" % spd_lbl.text)
		_assert(inv.slots[2]["item"].id == &"oakvale_sword", "Replaced Oakvale Steel Blade should return to slot 2")
		_assert(str(sword_slot.get_item_data().get("name", "")) == "Wind-Forged Katana", "SwordSlot UI did not swap to Katana")

		# Verify unequipping Katana moves it into an empty bag slot and reduces DMG by 9
		_assert(inv.unequip_slot(ItemData.EquipSlot.SWORD), "Unequipping sword failed")
		await process_frame
		_assert(bag_lbl.text == "Bag: 4 / 25", "Unequip should increase used slots to 4/25: %s" % bag_lbl.text)
		_assert(is_equal_approx(player.damage, 5.0) and dmg_lbl.text == "5", "Unequipping Katana should reduce DMG to 5: %s" % dmg_lbl.text)
		_assert(sword_slot.get_item_data().is_empty(), "SwordSlot should be empty after unequip")

	print("Results: %d failed" % failed)
	quit(1 if failed > 0 else 0)
