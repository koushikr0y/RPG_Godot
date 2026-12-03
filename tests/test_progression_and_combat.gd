extends SceneTree
## Headless integration test verifying the Progression & Combat Engagement Overhaul:
## 1. Humble Ranger start (sword only, 4 armor/ring slots empty, 30g, minimal potions)
## 2. Early chests (OakvaleOutskirtsChest, DarkwoodCabinChest) & doubled monster density
## 3. Biome Slayer Bounties (bounty_darkwood, bounty_desert, bounty_shadowfen) via Captain Vance
## 4. Dodge Dash (Shift / try_dash) with i-frames + cooldown & Kill-Streak momentum
## Run: godot --headless --path . --script res://tests/test_progression_and_combat.gd

var failed := 0


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		failed += 1
		push_error("ASSERT FAILED: %s" % msg)


func _initialize() -> void:
	var qm := root.get_node_or_null("QuestManager")
	var sm := root.get_node_or_null("SaveManager")
	if sm:
		sm.clear_save()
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
	var inv := player.get("inventory_component") as InventoryComponent if player else null
	var hud := town.get_node_or_null("HUD") as CanvasLayer
	var tracker := hud.get_node_or_null("%QuestTrackerPanel") as PanelContainer if hud else null
	var status_panel := hud.get_node_or_null("%PlayerStatusPanel") as PanelContainer if hud else null
	var captain := town.get_node_or_null("WorldYSort/CaptainVance") as Area2D
	var dialogue := hud.get_node_or_null("%DialogueBox") as PanelContainer if hud else null

	_assert(player != null and inv != null and tracker != null and status_panel != null, "Core player or HUD nodes missing")
	_assert(captain != null and dialogue != null, "CaptainVance or DialogueBox missing")

	if player and inv and qm and captain and dialogue and tracker and status_panel:
		# 1. Humble Ranger start
		_assert(inv.gold == 30, "Starter gold expected 30, got %d" % inv.gold)
		_assert(inv.equipped.get(ItemData.EquipSlot.SWORD, null) != null, "Starter sword should be equipped")
		_assert(inv.equipped.get(ItemData.EquipSlot.HELMET, null) == null, "Starter helmet slot must be empty")
		_assert(inv.equipped.get(ItemData.EquipSlot.CHEST, null) == null, "Starter chest slot must be empty")
		_assert(inv.equipped.get(ItemData.EquipSlot.LEGS, null) == null, "Starter legs slot must be empty")
		_assert(inv.equipped.get(ItemData.EquipSlot.RING, null) == null, "Starter ring slot must be empty")

		# 2. Early progression chests & expanded monster density
		var outskirts_chest := town.get_node_or_null("WorldYSort/OakvaleOutskirtsChest") as Area2D
		var cabin_chest := town.get_node_or_null("WorldYSort/DarkwoodCabinChest") as Area2D
		_assert(outskirts_chest != null and cabin_chest != null, "New early chests missing in town.tscn")
		outskirts_chest.interact(player)
		await process_frame
		_assert(inv.gold == 70, "OakvaleOutskirtsChest should grant +40g, gold=%d" % inv.gold)

		var enemies := get_nodes_in_group("enemies")
		_assert(enemies.size() >= 28, "Expected >= 28 enemies in overworld, found %d" % enemies.size())
		for new_name: String in ["RuinsBat1", "RuinsBamboo1", "DesertFlam1", "SwampReptile1"]:
			_assert(town.get_node_or_null("WorldYSort/%s" % new_name) != null, "Missing new monster node: %s" % new_name)

		# 3. Slayer Bounties (Captain Vance -> kill 5 -> QuestTracker -> turn in -> auto-unlocks Desert)
		_assert(qm.get_next_available_bounty() == &"bounty_darkwood", "First available bounty should be bounty_darkwood")
		captain.interact(player)
		await process_frame
		_assert(dialogue.visible, "Talking to CaptainVance should open DialogueBox")
		dialogue.call("close_dialogue")
		await process_frame

		qm.start_quest(&"bounty_darkwood")
		for _k in 5:
			qm.record_enemy_kill(&"darkwood_bat", false)
		await process_frame
		_assert(qm.is_bounty_ready(&"bounty_darkwood"), "bounty_darkwood should be ready after 5 kills")

		var side_lbl := tracker.find_child("SideQuestsLabel", true, false) as Label
		_assert("5/5 - Turn in!" in side_lbl.text, "QuestTracker did not show bounty ready: %s" % side_lbl.text)

		var g_pre_turnin := inv.gold
		captain.call("_on_claim_bounty", player, &"bounty_darkwood", {
			"gold": 90,
			"exp": 90.0,
			"item": "res://resources/items/catalog/sapphire_ring.tres",
			"qty": 1,
		})
		await process_frame
		_assert(qm.is_quest_completed(&"bounty_darkwood"), "bounty_darkwood should mark completed")
		_assert(qm.is_quest_active(&"bounty_desert"), "Claiming bounty_darkwood should auto-start bounty_desert")
		_assert(inv.gold == g_pre_turnin + 90, "Claiming Darkwood bounty should grant +90 Gold")

		# 4. Dodge Dash state, i-frames, and cooldown
		_assert(player.can_dash() and player.try_dash(), "Player try_dash() failed from Idle")
		await process_frame
		_assert(player.fsm.curr_state.name == "Dash", "FSM should enter Dash state, got %s" % player.fsm.curr_state.name)
		_assert(not player.receive_damage(5.0), "Player should be invulnerable during dash i-frames")
		_assert(not player.try_dash(), "Dash cooldown must prevent immediate re-dash")

		# 5. Kill-Streak momentum & PlayerStatusPanel badge
		player.register_kill()
		_assert(is_equal_approx(player.get_kill_streak_multiplier(), 1.0), "1 kill multiplier should stay 1.0")
		player.register_kill()
		_assert(is_equal_approx(player.get_kill_streak_multiplier(), 1.1), "2 kill streak multiplier should be 1.1")
		for _i in 6:
			player.register_kill()
		await process_frame
		_assert(is_equal_approx(player.get_kill_streak_multiplier(), 1.5), "Kill streak multiplier must cap at 1.5")
		var sp_lvl := status_panel.find_child("PlayerLevelLabel", true, false) as Label
		_assert("x1.5" in sp_lvl.text, "PlayerStatusPanel did not display x1.5 streak: %s" % sp_lvl.text)

		# Verify decay after > 7.0s
		player._process(7.2)
		await process_frame
		_assert(player.kill_streak == 0 and is_equal_approx(player.get_kill_streak_multiplier(), 1.0), "Kill streak did not decay after 7s")

	if sm:
		sm.clear_save()
	print("Results: %d failed" % failed)
	quit(1 if failed > 0 else 0)
