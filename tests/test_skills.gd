extends SceneTree
## Headless integration test verifying Step 4: SkillManager Lv. 1-7 + Seal unlocks,
## Hotkey 1-4 casting, cooldowns, mana spending, Quick Slash cleave, Fireball projectile,
## Renewal healing, Battle Mastery passive, and SkillsPanel/Hotbar UI sync.
## Run: godot --headless --path . --script res://tests/test_skills.gd

var failed := 0


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		failed += 1
		push_error("ASSERT FAILED: %s" % msg)


func _initialize() -> void:
	var qm := root.get_node_or_null("QuestManager")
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
	var sm := player.get_node_or_null("SkillManager") if player else null
	var hud := town.get_node_or_null("HUD") as CanvasLayer
	var skills_panel := hud.get_node_or_null("%SkillsPanel") as PanelContainer if hud else null
	var hotbar_panel := hud.get_node_or_null("%SkillHotbarPanel") as PanelContainer if hud else null
	var slime := town.get_node_or_null("WorldYSort/DesertCyclope1") as CharacterBody2D
	_assert(player != null and sm != null and skills_panel != null and hotbar_panel != null and slime != null, "Missing Player, SkillManager, HUD, or DesertCyclope1")

	if player and sm and skills_panel and hotbar_panel and slime:
		skills_panel.visible = true
		await process_frame

		var unlocked_lbl := skills_panel.find_child("UnlockedLabel", true, false) as Label
		_assert(unlocked_lbl != null and unlocked_lbl.text == "Unlocked: 1 / 9", "Expected 1/9 unlocked at Lv. 1, got: %s" % (unlocked_lbl.text if unlocked_lbl else "null"))
		_assert(sm.is_unlocked(&"quick_slash") and not sm.is_unlocked(&"fireball"), "Only quick_slash should start unlocked")

		# Casting locked hotkey 2 must fail and spend 0 mana
		var mp_start := float(player.get("curr_mana"))
		_assert(not sm.cast_hotbar_slot(1), "Locked Fireball must not cast")
		_assert(is_equal_approx(float(player.get("curr_mana")), mp_start), "Locked skill should not spend mana")

		# Position player facing RuinsSlime1 and press Key 1 -> Quick Slash cleave + cooldown
		var slime_hc := slime.get("health_component") as HealthComponent
		var slime_hp0 := slime_hc.curr_health
		player.global_position = slime.global_position + Vector2(0.0, 14.0)
		player.set("last_direction", "up")
		await physics_frame

		var k1 := InputEventKey.new()
		k1.physical_keycode = KEY_1
		k1.pressed = true
		root.push_input(k1)
		await process_frame
		await process_frame

		_assert(slime_hc.curr_health < slime_hp0, "Quick Slash (Key 1) did not damage RuinsSlime1")
		_assert(is_equal_approx(float(player.get("curr_mana")), mp_start - 2.0), "Quick Slash did not spend 2 MP")
		_assert(sm.get_cooldown_remaining(&"quick_slash") > 0.0, "Quick Slash cooldown did not start")
		_assert(not sm.cast_hotbar_slot(0), "Quick Slash must respect cooldown")

		# Cleansing Darkwood Seal unlocks Fireball immediately
		qm.cleanse_seal(&"darkwood")
		await process_frame
		_assert(sm.is_unlocked(&"fireball"), "Cleansing darkwood seal did not unlock Fireball")

		var slime_hp1 := slime_hc.curr_health
		var mp_before_fb := float(player.get("curr_mana"))
		player.global_position = slime.global_position + Vector2(0.0, 26.0)
		player.set("last_direction", "up")
		await physics_frame
		_assert(sm.cast_hotbar_slot(1), "Fireball cast failed after darkwood unlock")
		_assert(is_equal_approx(float(player.get("curr_mana")), mp_before_fb - 5.0), "Fireball did not spend 5 MP")
		for _f in 10:
			await physics_frame
			await process_frame
		_assert(slime_hc.curr_health < slime_hp1, "Fireball projectile did not hit RuinsSlime1")

		# Level up to Lv. 7 -> unlocks Renewal + Battle Mastery passive (+4 DMG, +15% Crit)
		var dmg_lv1 := float(player.get("damage"))
		var crit_lv1 := float(player.get("crit_chance"))
		player.add_exp(2600.0)
		await process_frame
		await process_frame
		_assert(int(player.get("curr_level")) >= 7, "Expected Lv. 7+, got %d" % int(player.get("curr_level")))
		_assert(sm.is_unlocked(&"renewal") and sm.is_unlocked(&"battle_mastery"), "Lv. 7 skills did not unlock")
		_assert(unlocked_lbl.text == "Unlocked: 9 / 9", "Expected 9/9 unlocked at Lv. 7, got: %s" % unlocked_lbl.text)
		_assert(float(player.get("damage")) >= dmg_lv1 + 4.0, "Battle Mastery +4 DMG passive not applied")
		_assert(float(player.get("crit_chance")) >= crit_lv1 + 15.0, "Battle Mastery +15% Crit passive not applied")

		# Renewal heals hurt player
		player.health_component.take_damage(10.0)
		var hurt_hp: float = float(player.health_component.curr_health)
		_assert(sm.cast_hotbar_slot(3), "Renewal cast failed")
		await process_frame
		_assert(player.health_component.curr_health > hurt_hp, "Renewal did not heal player")

	print("Results: %d failed" % failed)
	quit(1 if failed > 0 else 0)
