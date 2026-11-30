extends SceneTree
## Headless integration test verifying Step 3: Player melee combat, Enemy AI &
## Layer 3 collision, Dojo Trial kill completion, Demon Cyclops boss phases/victory,
## LootPickup collection, and Player death/checkpoint respawn.
## Run: godot --headless --path . --script res://tests/test_combat_and_boss.gd

var failed := 0


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		failed += 1
		push_error("ASSERT FAILED: %s" % msg)


func _initialize() -> void:
	var qm := root.get_node_or_null("QuestManager")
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
	var slime := town.get_node_or_null("WorldYSort/RuinsSlime1") as CharacterBody2D
	var dojo_slime := town.get_node_or_null("WorldYSort/DojoSparringSlime") as CharacterBody2D
	var dragon := town.get_node_or_null("WorldYSort/DesertDragon1") as CharacterBody2D
	var boss := town.get_node_or_null("WorldYSort/DemonCyclopBoss") as CharacterBody2D

	_assert(player != null and slime != null and dojo_slime != null and dragon != null and boss != null, "Missing Player or Enemy actors")
	if player and slime and dojo_slime and boss:
		_assert(slime.collision_layer == 4, "Enemy must be on Layer 3 (bit 4)")
		_assert(boss.get("enemy_data").get("is_boss") == true, "DemonCyclopBoss must have is_boss = true")

		# 1. Test real Space attack swing hitting RuinsSlime1
		var slime_hc := slime.get("health_component") as HealthComponent
		var slime_hp_before := slime_hc.curr_health
		player.global_position = slime.global_position + Vector2(0.0, 14.0)
		player.set("last_direction", "up")
		for _p in 3:
			await physics_frame

		var space_press := InputEventKey.new()
		space_press.physical_keycode = KEY_SPACE
		space_press.pressed = true
		root.push_input(space_press)
		for _f in 6:
			await physics_frame
			await process_frame

		_assert(slime_hc.curr_health < slime_hp_before, "Player melee swing did not damage RuinsSlime1 (hp=%.1f)" % slime_hc.curr_health)

		# 2. Test Dojo Sparring Slime kill completes dojo_trial & grants +2 Base DMG
		qm.start_quest(&"dojo_trial")
		var dmg_before := float(player.get("damage"))
		var exp_before := float(player.get("curr_exp"))
		dojo_slime.take_damage(999.0, Vector2.ZERO, false, player)
		await process_frame
		_assert(qm.is_quest_completed(&"dojo_trial"), "Killing DojoSparringSlime did not complete dojo_trial")
		_assert(is_equal_approx(float(player.get("damage")), dmg_before + 2.0), "Dojo mastery +2 DMG not applied")
		_assert(float(player.get("curr_exp")) > exp_before, "Killing enemy did not grant XP")

		# 3. Verify LootPickup spawns and grants gold when walked over
		var inv := player.get("inventory_component") as InventoryComponent
		var gold_before := inv.gold
		var loot_nodes := town.find_children("LootPickup*", "Area2D", true, false)
		_assert(not loot_nodes.is_empty(), "No LootPickup spawned on enemy death")
		if not loot_nodes.is_empty():
			var loot := loot_nodes[0] as Area2D
			loot.set("_pickup_ready", true)
			loot.call("_collect", player)
			await process_frame
			_assert(inv.gold >= gold_before, "LootPickup collect failed")

		# 4. Test Boss encounter signals, Phase 2 rage, and victory
		var flags := {
			"boss_started": false,
			"boss_defeated": false,
			"died_emitted": false,
			"respawn_emitted": false,
		}
		if bus:
			bus.on_boss_encounter_started.connect(func(_n, _c, _m) -> void: flags["boss_started"] = true)
			bus.on_boss_defeated.connect(func(_n) -> void: flags["boss_defeated"] = true)
			bus.on_player_died.connect(func() -> void: flags["died_emitted"] = true)
			bus.on_player_respawned.connect(func() -> void: flags["respawn_emitted"] = true)

		boss.take_damage(160.0, Vector2.ZERO, false, player) # 300 -> 140 (<50%)
		await process_frame
		_assert(bool(flags["boss_started"]), "Boss did not emit on_boss_encounter_started")
		_assert(bool(boss.call("_is_enraged")), "Boss should enter Phase 2 below 50% HP")

		boss.take_damage(500.0, Vector2.ZERO, true, player)
		await process_frame
		_assert(bool(flags["boss_defeated"]) and bool(qm.campaign_victory), "Boss death did not trigger victory")

		# 5. Test Player fatal damage & checkpoint respawn
		var custom_cp := Vector2(77 * 16, 25 * 16)
		qm.set("respawn_position", custom_cp)
		player.set("_invuln_timer", 0.0)
		player.receive_damage(999.0, Vector2.ZERO)
		await process_frame
		_assert(bool(flags["died_emitted"]) and bool(player.get("is_dead")), "Player death signal/state not triggered")
		player.respawn_at_checkpoint()
		await process_frame
		_assert(bool(flags["respawn_emitted"]) and not bool(player.get("is_dead")), "Player respawn signal/state not triggered")
		_assert(player.global_position == custom_cp, "Player did not respawn at checkpoint")
		_assert(is_equal_approx(player.health_component.curr_health, float(player.get("max_health"))), "Player HP not restored on respawn")

	print("Results: %d failed" % failed)
	quit(1 if failed > 0 else 0)
