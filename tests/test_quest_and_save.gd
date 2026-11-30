extends SceneTree
## Headless integration test verifying QuestManager progression, Three Seals
## unsealing logic, input map actions, EventBus signals, and SaveManager round-trip.
## Run: godot --headless --path . --script res://tests/test_quest_and_save.gd

const TEST_SAVE_PATH := "user://test_quest_save.json"

var failed := 0


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		failed += 1
		push_error("ASSERT FAILED: %s" % msg)


func _initialize() -> void:
	# 1. Verify InputMap actions
	for action: StringName in [&"interact", &"skill_1", &"skill_2", &"skill_3", &"skill_4", &"pause_menu"]:
		_assert(InputMap.has_action(action), "Missing InputMap action: %s" % action)

	# 2. Verify EventBus signals
	var bus := root.get_node_or_null("EventBus")
	_assert(bus != null, "EventBus autoload missing")
	if bus:
		for sig: StringName in [
			&"on_player_died", &"on_player_respawned", &"on_skills_updated",
			&"on_quest_updated", &"on_dialogue_requested", &"on_shop_requested",
			&"on_boss_encounter_started", &"on_boss_defeated", &"on_campaign_completed",
		]:
			_assert(bus.has_signal(sig), "Missing EventBus signal: %s" % sig)

	# 3. Verify QuestManager progression
	var qm := root.get_node_or_null("QuestManager")
	var sm := root.get_node_or_null("SaveManager")
	_assert(qm != null and sm != null, "QuestManager or SaveManager autoload missing")

	var town_scene := load("res://scenes/town/town.tscn") as PackedScene
	var town := town_scene.instantiate() if town_scene else null
	_assert(town != null, "town.tscn failed to instantiate")
	if town == null or qm == null or sm == null:
		print("Results: %d failed" % failed)
		quit(1)
		return

	root.add_child(town)
	await process_frame
	await process_frame

	qm.reset_campaign()
	_assert(qm.is_quest_active(&"main_seals"), "main_seals should be active on new campaign")
	_assert(not qm.is_citadel_unsealed(), "Citadel must start sealed")
	_assert(qm.get_cleansed_seal_count() == 0, "Expected 0 seals cleansed initially")

	# Complete Q1 -> activates 3 seal quests
	_assert(qm.complete_quest(&"main_seals"), "Completing main_seals failed")
	_assert(qm.is_quest_active(&"seal_darkwood") and qm.is_quest_active(&"seal_desert") and qm.is_quest_active(&"seal_shadowfen"), "Seal quests did not activate")

	# Cleanse 3 seals -> Citadel unseals & boss_citadel activates
	_assert(qm.cleanse_seal(&"darkwood", Vector2(77 * 16, 25 * 16)), "Cleanse darkwood failed")
	_assert(not qm.cleanse_seal(&"darkwood"), "Duplicate cleanse should return false")
	_assert(not qm.is_citadel_unsealed(), "Citadel should remain sealed at 1/3")
	_assert(qm.cleanse_seal(&"desert"), "Cleanse desert failed")
	_assert(qm.cleanse_seal(&"shadowfen", Vector2(66 * 16, 69 * 16)), "Cleanse shadowfen failed")
	_assert(qm.is_citadel_unsealed(), "Citadel must unseal at 3/3")
	_assert(qm.is_quest_active(&"boss_citadel"), "boss_citadel should activate once 3/3 seals cleansed")
	_assert(qm.respawn_position == Vector2(66 * 16, 69 * 16), "Respawn checkpoint did not update")

	# Side quest incremental progress
	_assert(qm.start_quest(&"merchant_supply"), "Starting merchant_supply failed")
	_assert(qm.advance_quest_progress(&"merchant_supply", 2), "Advancing merchant_supply 2/3 failed")
	_assert(qm.is_quest_active(&"merchant_supply"), "merchant_supply should still be active at 2/3")
	_assert(qm.advance_quest_progress(&"merchant_supply", 1), "Completing merchant_supply 3/3 failed")
	_assert(qm.is_quest_completed(&"merchant_supply"), "merchant_supply should be completed at 3/3")

	# Modify player & inventory, then test SaveManager round-trip
	var player := town.get_node_or_null("WorldYSort/Player") as CharacterBody2D
	var inv := player.get("inventory_component") as InventoryComponent
	_assert(player != null and inv != null, "Player or InventoryComponent missing")

	if player and inv:
		player.add_exp(100.0)
		player.allocate_attribute(&"strength")
		inv.gold = 420
		qm.mark_chest_opened("darkwood_ruin_chest")

		_assert(sm.save_game(TEST_SAVE_PATH), "save_game failed")
		_assert(sm.has_save(TEST_SAVE_PATH), "has_save returned false")

		# Mutate state away from saved values
		qm.reset_campaign()
		player.set("curr_level", 1)
		player.set("strength", 5)
		inv.gold = 0

		_assert(sm.load_game(TEST_SAVE_PATH), "load_game failed")
		_assert(int(player.get("curr_level")) == 2, "Loaded level mismatch: %d" % int(player.get("curr_level")))
		_assert(int(player.get("strength")) == 6, "Loaded strength mismatch: %d" % int(player.get("strength")))
		_assert(inv.gold == 420, "Loaded gold mismatch: %d" % inv.gold)
		_assert(qm.is_citadel_unsealed(), "Loaded Citadel seal state mismatch")
		_assert(qm.is_quest_completed(&"merchant_supply"), "Loaded side quest completion mismatch")
		_assert(qm.is_chest_opened("darkwood_ruin_chest"), "Loaded opened chest flag mismatch")

		# Boss kill triggers victory
		qm.record_enemy_kill(&"demon_cyclop_boss", true)
		_assert(bool(qm.campaign_victory) and qm.is_quest_completed(&"boss_citadel"), "Boss kill did not trigger campaign victory")

		sm.clear_save(TEST_SAVE_PATH)

	print("Results: %d failed" % failed)
	quit(1 if failed > 0 else 0)
