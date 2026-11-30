extends SceneTree
## Headless integration test verifying Step 6: Biome detection + AudioManager
## track catalog, BossHealthBar live sync, CampaignOverlay death/pause/victory
## flows, and full Three-Seal campaign progression.
## Run: godot --headless --path . --script res://tests/test_end_to_end_campaign.gd

var failed := 0


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		failed += 1
		push_error("ASSERT FAILED: %s" % msg)


func _initialize() -> void:
	var qm := root.get_node_or_null("QuestManager")
	var sm := root.get_node_or_null("SaveManager")
	var am := root.get_node_or_null("AudioManager")
	var bus := root.get_node_or_null("EventBus")
	_assert(qm != null and sm != null and am != null and bus != null, "Missing autoload(s)")

	if am:
		var tracks: Dictionary = am.get("BGM_TRACKS")
		for key in tracks:
			_assert(ResourceLoader.exists(str(tracks[key])), "Missing BGM asset: %s" % str(tracks[key]))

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
	var boss_bar := hud.get_node_or_null("%BossHealthBar") as PanelContainer if hud else null
	var overlay := hud.get_node_or_null("%CampaignOverlay") as PanelContainer if hud else null
	var boss := town.get_node_or_null("WorldYSort/DemonCyclopBoss") as CharacterBody2D
	_assert(player != null and boss_bar != null and overlay != null and boss != null, "Missing Player, BossBar, CampaignOverlay, or Boss")

	if player and boss_bar and overlay and boss and bus:
		# 1. Biome change detection across 4 zones
		var biomes_seen: Array[StringName] = []
		bus.on_biome_changed.connect(func(b: StringName) -> void: biomes_seen.append(b))
		player.global_position = Vector2(72 * 16, 25 * 16) # Darkwood
		await process_frame
		player.global_position = Vector2(95 * 16, 25 * 16) # Desert
		await process_frame
		player.global_position = Vector2(50 * 16, 65 * 16) # Shadowfen
		await process_frame
		_assert(&"darkwood" in biomes_seen and &"desert" in biomes_seen and &"shadowfen" in biomes_seen, "Biome transitions not emitted: %s" % str(biomes_seen))

		# 2. Death & Respawn Now button in CampaignOverlay
		_assert(not overlay.visible, "CampaignOverlay must start hidden")
		player.set("_invuln_timer", 0.0)
		player.receive_damage(999.0, Vector2.ZERO)
		await process_frame
		var ov_title := overlay.find_child("CampaignTitleLabel", true, false) as Label
		var ov_btn1 := overlay.find_child("CampaignPrimaryBtn", true, false) as Button
		_assert(overlay.visible and ov_title.text == "You Fell in Battle", "Death overlay did not appear")
		ov_btn1.pressed.emit()
		await process_frame
		_assert(not overlay.visible and not bool(player.get("is_dead")), "Respawn Now button did not clear death overlay")

		# 3. Pause Menu via Escape key
		var esc := InputEventKey.new()
		esc.physical_keycode = KEY_ESCAPE
		esc.pressed = true
		root.push_input(esc)
		await process_frame
		_assert(overlay.visible and ov_title.text == "Journey Paused", "Escape did not open Pause Menu")
		ov_btn1.pressed.emit()
		await process_frame
		_assert(not overlay.visible, "Resume button did not close Pause Menu")

		# 4. BossHealthBar + Victory Epilogue
		_assert(not boss_bar.visible, "BossHealthBar must start hidden")
		boss.take_damage(120.0, Vector2.ZERO, false, player)
		await process_frame
		var bhp_lbl := boss_bar.find_child("BossHpLabel", true, false) as Label
		_assert(boss_bar.visible and bhp_lbl.text == "180 / 300", "BossHealthBar mismatch: %s" % bhp_lbl.text)

		# Complete 3 seals and slay Demon Cyclops
		for sid: StringName in [&"darkwood", &"desert", &"shadowfen"]:
			qm.cleanse_seal(sid)
		boss.take_damage(500.0, Vector2.ZERO, true, player)
		await process_frame
		_assert(not boss_bar.visible, "BossHealthBar did not hide after boss defeat")
		var ov_body := overlay.find_child("CampaignBodyLabel", true, false) as Label
		_assert(overlay.visible and ov_title.text == "Victory! Oakvale Is Saved", "Victory Epilogue did not open")
		_assert("Seals Cleansed: 3 / 3" in ov_body.text and "Monsters Defeated: 1" in ov_body.text, "Victory summary text mismatch: %s" % ov_body.text)

	if sm:
		sm.clear_save()
	print("Results: %d failed" % failed)
	quit(1 if failed > 0 else 0)
