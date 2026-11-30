extends SceneTree
## Headless integration test verifying Step 2: QuestTracker HUD, DialogueBox
## faceset & choice flow, player input locking, and Oakvale NPC interactions.
## Run: godot --headless --path . --script res://tests/test_npcs_and_dialogue.gd

const TEST_SAVE_PATH := "user://test_npc_autosave.json"

var failed := 0


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		failed += 1
		push_error("ASSERT FAILED: %s" % msg)


func _initialize() -> void:
	var qm := root.get_node_or_null("QuestManager")
	var sm := root.get_node_or_null("SaveManager")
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
	var hud := town.get_node_or_null("HUD") as CanvasLayer
	var tracker := hud.get_node_or_null("%QuestTrackerPanel") as PanelContainer if hud else null
	var dialogue := hud.get_node_or_null("%DialogueBox") as PanelContainer if hud else null
	_assert(player != null and hud != null and tracker != null and dialogue != null, "Player, HUD, QuestTracker, or DialogueBox missing")

	var npcs := ["ElderRowan", "MasterKaito", "MerchantMira", "PriestessLyra", "CaptainVance"]
	for nname: String in npcs:
		var node := town.get_node_or_null("WorldYSort/%s" % nname)
		_assert(node != null and node.has_method("interact"), "Missing Oakvale NPC: %s" % nname)

	if player and tracker and dialogue:
		var seals_lbl := tracker.find_child("SealsBadgeLabel", true, false) as Label
		var mq_title := tracker.find_child("MainQuestTitle", true, false) as Label
		_assert(seals_lbl != null and seals_lbl.text == "Seals: 0 / 3", "SealsBadgeLabel mismatch: %s" % (seals_lbl.text if seals_lbl else "null"))
		_assert(mq_title != null and mq_title.text == "The Shattered Seals", "MainQuestTitle mismatch: %s" % (mq_title.text if mq_title else "null"))
		_assert(not dialogue.visible, "DialogueBox must start hidden")

		# Move Player physically next to Elder Rowan, wait physics frames, verify [E] prompt, and press E
		var elder := town.get_node("WorldYSort/ElderRowan") as Area2D
		var prompt_lbl := elder.find_child("PromptLabel", true, false) as Label
		var inv := player.get("inventory_component") as InventoryComponent
		var start_gold := inv.gold
		player.global_position = elder.global_position + Vector2(0.0, 18.0)
		for _p in 4:
			await physics_frame
		await process_frame
		_assert(prompt_lbl != null and prompt_lbl.is_visible_in_tree(), "PromptLabel did not appear when Player approached ElderRowan")

		var e_press := InputEventKey.new()
		e_press.physical_keycode = KEY_E
		e_press.pressed = true
		root.push_input(e_press)
		await process_frame
		await process_frame

		var spk_lbl := dialogue.find_child("DialogueSpeaker", true, false) as Label
		_assert(dialogue.visible and bool(player.get("input_locked")), "DialogueBox should open and lock player input")
		_assert(spk_lbl != null and spk_lbl.text == "Elder Rowan", "Speaker label mismatch")

		# Advance through all 3 lines to reach choice button
		for _i in 6:
			if not dialogue.visible:
				break
			var choices_row := dialogue.find_child("DialogueChoices", true, false) as HBoxContainer
			if choices_row and choices_row.get_child_count() > 0:
				var btn := choices_row.get_child(0) as Button
				btn.pressed.emit()
				break
			dialogue.call("advance")
			await process_frame

		await process_frame
		_assert(not dialogue.visible and not bool(player.get("input_locked")), "DialogueBox should close and unlock player after choice")
		_assert(qm.is_quest_completed(&"main_seals"), "main_seals should be completed after accepting Elder Rowan quest")
		_assert(inv.gold == start_gold + 50, "Expected +50 gold from Elder Rowan, got %d" % inv.gold)
		_assert(is_equal_approx(float(player.get("curr_exp")), 30.0), "Expected 30 XP from Elder Rowan")

		# Talk to Priestess Lyra -> heals HP/MP and grants +10 Max HP/MP blessing
		player.health_component.take_damage(5.0)
		var prev_max_hp := float(player.get("max_health"))
		var priestess := town.get_node("WorldYSort/PriestessLyra")
		priestess.interact(player)
		await process_frame
		_assert(is_equal_approx(player.health_component.curr_health, prev_max_hp), "Priestess Lyra should heal to full on talk")
		for _i in 4:
			var choices_row := dialogue.find_child("DialogueChoices", true, false) as HBoxContainer
			if choices_row and choices_row.get_child_count() > 0:
				(choices_row.get_child(0) as Button).pressed.emit()
				break
			dialogue.call("advance")
			await process_frame
		await process_frame
		_assert(qm.is_quest_completed(&"shrine_blessing"), "shrine_blessing should complete")
		_assert(is_equal_approx(float(player.get("max_health")), prev_max_hp + 10.0), "Shrine blessing did not add +10 Max HP")

	if sm:
		sm.clear_save()
	print("Results: %d failed" % failed)
	quit(1 if failed > 0 else 0)
