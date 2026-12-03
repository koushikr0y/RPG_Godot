extends SceneTree
## Headless integration test verifying Step 5: TreasureChests, SealShrines
## (guardian gating + spell unlocks), CitadelBarrier unsealing, and Merchant Shop buy/sell.
## Run: godot --headless --path . --script res://tests/test_world_interactables.gd

var failed := 0


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		failed += 1
		push_error("ASSERT FAILED: %s" % msg)


func _initialize() -> void:
	var qm := root.get_node_or_null("QuestManager")
	var sm := root.get_node_or_null("SaveManager")
	var bus := root.get_node_or_null("EventBus")
	if qm:
		qm.reset_campaign()

	var town_scene := load("res://scenes/town/town.tscn") as PackedScene
	var town := town_scene.instantiate() if town_scene else null
	_assert(town != null, "town.tscn failed to instantiate")
	if town == null:
		print("Results: %d failed" % failed)
		quit(1)
		return

	root.add_child(town)
	await process_frame
	await process_frame

	var player := town.get_node_or_null("WorldYSort/Player") as CharacterBody2D
	var inv := player.get("inventory_component") as InventoryComponent
	var hud := town.get_node_or_null("HUD") as CanvasLayer
	var shop_panel := hud.get_node_or_null("%ShopPanel") as PanelContainer if hud else null
	var dialogue := hud.get_node_or_null("%DialogueBox") as PanelContainer if hud else null

	var chest1 := town.get_node_or_null("WorldYSort/DarkwoodRuinChest") as Area2D
	var chest2 := town.get_node_or_null("WorldYSort/DesertKeepChest") as Area2D
	var shrine1 := town.get_node_or_null("WorldYSort/DarkwoodSealShrine") as Area2D
	var shrine2 := town.get_node_or_null("WorldYSort/DesertSealShrine") as Area2D
	var shrine3 := town.get_node_or_null("WorldYSort/ShadowfenSealShrine") as Area2D
	var barrier_w := town.get_node_or_null("WorldYSort/CitadelBarrierWest") as Area2D
	var barrier_n := town.get_node_or_null("WorldYSort/CitadelBarrierNorth") as Area2D

	_assert(player != null and inv != null and shop_panel != null and dialogue != null, "Player, Inventory, ShopPanel, or DialogueBox missing")
	_assert(chest1 != null and chest2 != null and shrine1 != null and shrine2 != null and shrine3 != null, "Chests or SealShrines missing")
	_assert(barrier_w != null and barrier_n != null, "CitadelBarriers missing")

	if player and inv and shop_panel and chest1 and shrine1 and shrine2 and shrine3 and barrier_w and barrier_n:
		# 1. Chest one-time loot
		var g0 := inv.gold
		chest1.interact(player)
		await process_frame
		_assert(inv.gold == g0 + 60, "Chest1 did not grant 60 Gold")
		_assert(bool(chest1.get("is_opened")) and qm.is_chest_opened("darkwood_ruin_chest"), "Chest1 did not mark opened")
		chest1.interact(player)
		_assert(inv.gold == g0 + 60, "Chest1 must not grant loot twice")

		# 2. Citadel Barrier starts solid & visible
		var bw_col := barrier_w.get_node("SolidBody/SolidCollision") as CollisionShape2D
		_assert(barrier_w.visible and not bw_col.disabled, "CitadelBarrierWest must start locked & solid")

		# 3. Shrine gated by guardian until defeated
		shrine1.interact(player)
		await process_frame
		_assert(dialogue.visible and not qm.is_seal_cleansed(&"darkwood"), "Shrine1 should block cleansing while RuinsCyclope1 is alive")
		dialogue.call("close_dialogue")
		await process_frame

		# Defeat all 3 shrine guardians and cleanse all 3 shrines
		for g_name: String in ["RuinsCyclope1", "DesertDragon1", "GauntletSpirit1"]:
			var guardian := town.get_node("WorldYSort/%s" % g_name)
			guardian.take_damage(999.0, Vector2.ZERO, false, player)
		await process_frame

		for sh: Area2D in [shrine1, shrine2, shrine3]:
			sh.interact(player)
			await process_frame
			if dialogue.visible:
				dialogue.call("close_dialogue")
				await process_frame

		_assert(qm.is_citadel_unsealed(), "All 3 seals should be cleansed")
		_assert(not barrier_w.visible and bw_col.disabled, "CitadelBarrierWest did not unlock after 3 seals")
		_assert(not barrier_n.visible, "CitadelBarrierNorth did not unlock after 3 seals")

		# 4. Merchant Shop buy & sell + Tier-2 unlock
		bus.on_shop_requested.emit(&"oakvale_merchant")
		await process_frame
		_assert(shop_panel.visible and bool(player.get("input_locked")), "ShopPanel did not open")

		var buy_list := shop_panel.find_child("ShopBuyList", true, false) as VBoxContainer
		var sell_list := shop_panel.find_child("ShopSellList", true, false) as VBoxContainer
		var initial_buy_count := buy_list.get_child_count()
		_assert(initial_buy_count == 8, "Expected 8 Tier-1 buy items, got %d" % initial_buy_count)

		var g_before_buy := inv.gold
		var first_buy_btn := buy_list.get_child(0).get_child(2) as Button
		first_buy_btn.pressed.emit()
		await process_frame
		_assert(inv.gold == g_before_buy - 25, "Shop buy did not deduct 25 Gold")

		qm.complete_quest(&"merchant_supply")
		await process_frame
		_assert(buy_list.get_child_count() == 11, "Tier-2 shop items did not unlock after merchant_supply")

		var g_before_sell := inv.gold
		var first_sell_btn := sell_list.get_child(0).get_child(2) as Button
		first_sell_btn.pressed.emit()
		await process_frame
		_assert(inv.gold > g_before_sell, "Shop sell did not add Gold")

		shop_panel.call("close_shop")
		await process_frame
		_assert(not shop_panel.visible and not bool(player.get("input_locked")), "ShopPanel close did not unlock player")

	if sm:
		sm.clear_save()
	print("Results: %d failed" % failed)
	quit(1 if failed > 0 else 0)
