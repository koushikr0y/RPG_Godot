extends SceneTree
## Headless integration test verifying CrazyGames SDK v3 autoload initialization,
## Web-only safety guards, gameplayStart/Stop deduplication, happytime triggers,
## ad pause/mute/resume compliance on finished & error outcomes, rewarded Shop/Revive UI,
## and SaveManager cloud DataModule save mirroring/fallback.
## Run: godot --headless --path . --script res://tests/test_crazygames_sdk.gd

var failed := 0


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		failed += 1
		push_error("ASSERT FAILED: %s" % msg)


func _run_rewarded_capture(cg: Node, out: Dictionary) -> void:
	out["rewarded"] = await cg.request_rewarded_ad()
	out["done"] = true


func _initialize() -> void:
	await process_frame

	# 1. Verify CrazyGames autoloads initialize cleanly without errors on non-Web
	var bridge := root.get_node_or_null("CrazyGamesBridge")
	var cg_sdk := root.get_node_or_null("CrazyGames")
	var cg := root.get_node_or_null("CrazyGamesManager")
	var sm := root.get_node_or_null("SaveManager")
	var qm := root.get_node_or_null("QuestManager")
	var bus := root.get_node_or_null("EventBus")

	_assert(bridge != null, "CrazyGamesBridge autoload missing")
	_assert(cg_sdk != null, "CrazyGames autoload missing")
	_assert(cg != null, "CrazyGamesManager autoload missing")
	_assert(sm != null and qm != null and bus != null, "Core autoloads missing")
	if cg == null or sm == null or qm == null or bus == null:
		print("Results: %d failed" % failed)
		quit(1)
		return

	_assert(not cg.is_sdk_ready(), "is_sdk_ready() must default to false off Web")
	_assert(not cg.is_ad_available(), "is_ad_available() must default to false off Web")
	cg.happy_time()

	# 2. Verify TitleScreen -> Town -> Pause -> Close -> Dungeon -> IntroCinematic gameplay state
	var title_scene := load("res://scenes/ui/title_screen.tscn") as PackedScene
	var title := title_scene.instantiate() if title_scene else null
	_assert(title != null, "title_screen.tscn failed to instantiate")
	if title:
		root.add_child(title)
		await process_frame
		_assert(not cg.gameplay_active, "TitleScreen should keep gameplay_active = false")
		title.queue_free()
		await process_frame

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
	_assert(cg.gameplay_active, "Town._ready() should activate CrazyGames gameplay tracking")

	var overlay := town.find_child("CampaignOverlay", true, false) as PanelContainer
	_assert(overlay != null, "CampaignOverlay missing in Town")
	if overlay:
		overlay.open_pause_menu()
		await process_frame
		_assert(not cg.gameplay_active, "Opening Pause Menu must stop CrazyGames gameplay")
		var resume_btn := overlay.find_child("CampaignPrimaryBtn", true, false) as Button
		_assert(resume_btn != null, "CampaignPrimaryBtn missing")
		if resume_btn:
			resume_btn.pressed.emit()
			await process_frame
			_assert(cg.gameplay_active, "Resuming from Pause Menu must restart CrazyGames gameplay")

	# 3. Verify Happytime milestones on seal cleanse & boss defeat
	qm.reset_campaign()
	qm.complete_quest(&"main_seals")
	var happy_before: int = cg.happy_time_count
	qm.cleanse_seal(&"darkwood")
	_assert(cg.happy_time_count == happy_before + 1, "Cleansing a seal should trigger happy_time()")
	bus.on_boss_defeated.emit(&"demon_cyclop_boss")
	_assert(cg.happy_time_count == happy_before + 2, "Boss defeat should trigger happy_time()")

	# 4. Verify Ad pause, audio mute, and restoration on finished & error outcomes
	AudioServer.set_bus_mute(0, false)
	paused = false
	cg.set_test_override(1, "finished")
	cg.gameplay_start()
	_assert(cg.is_sdk_ready() and cg.is_ad_available(), "Test override did not enable CrazyGames SDK/Ads")

	var ad_out := {"done": false, "rewarded": false}
	_run_rewarded_capture(cg, ad_out)
	_assert(cg.ad_in_progress, "ad_in_progress should be true while awaiting ad")
	_assert(AudioServer.is_bus_mute(0), "Master audio bus must be muted during CrazyGames ad")
	_assert(paused, "SceneTree must be paused during CrazyGames ad")
	_assert(not cg.gameplay_active, "gameplay_active must be stopped during CrazyGames ad")

	await process_frame
	await process_frame
	_assert(ad_out["done"] and ad_out["rewarded"], "Rewarded ad did not resolve true on 'finished'")
	_assert(not cg.ad_in_progress, "ad_in_progress should clear after ad completes")
	_assert(not AudioServer.is_bus_mute(0), "Master audio bus must unmute after ad completes")
	_assert(not paused, "SceneTree must unpause after ad completes")
	_assert(cg.gameplay_active, "gameplay_active should restore after ad completes")

	cg.set_test_override(1, "error")
	var ad_err_out := {"done": false, "rewarded": true}
	_run_rewarded_capture(cg, ad_err_out)
	await process_frame
	await process_frame
	_assert(ad_err_out["done"] and not ad_err_out["rewarded"], "Rewarded ad should return false on 'error'")
	_assert(not AudioServer.is_bus_mute(0) and not paused, "Audio mute and pause must still restore after adError")

	# 5. Verify ShopPanel '+75g (Ad)' button visibility & reward
	var player := town.get_node_or_null("WorldYSort/Player") as CharacterBody2D
	var inv := player.get("inventory_component") as InventoryComponent if player else null
	var shop := town.find_child("ShopPanel", true, false)
	_assert(player != null and inv != null and shop != null, "Player, inventory, or ShopPanel missing")
	if player and inv and shop:
		var ad_btn := shop.find_child("ShopRewardedAdBtn", true, false) as Button
		_assert(ad_btn != null, "ShopRewardedAdBtn missing in ShopPanel")
		if ad_btn:
			cg.set_test_override(-1)
			shop.refresh()
			_assert(not ad_btn.visible, "ShopRewardedAdBtn must stay hidden when CrazyGames ads unavailable")

			cg.set_test_override(1, "finished")
			shop.refresh()
			_assert(ad_btn.visible and ad_btn.text == "+75g (Ad)", "ShopRewardedAdBtn should show '+75g (Ad)' when SDK ready")

			var gold_before: int = inv.gold
			ad_btn.pressed.emit()
			await process_frame
			await process_frame
			_assert(inv.gold == gold_before + 75, "Shop rewarded ad should grant +75g (got %d vs %d)" % [inv.gold, gold_before + 75])

			cg.set_test_override(1, "error")
			ad_btn.pressed.emit()
			await process_frame
			await process_frame
			_assert(inv.gold == gold_before + 75, "Failed shop rewarded ad must not grant gold")

	# 6. Verify CampaignOverlay death revive via rewarded ad (+50g)
	if overlay and player and inv:
		cg.set_test_override(1, "finished")
		var gold_before_revive: int = inv.gold
		bus.on_player_died.emit()
		await process_frame
		var sec_btn := overlay.find_child("CampaignSecondaryBtn", true, false) as Button
		_assert(overlay.visible, "CampaignOverlay should open on player death")
		_assert(sec_btn != null and sec_btn.visible and sec_btn.text == "Revive Here +50g (Ad)", "Death overlay secondary button should show 'Revive Here +50g (Ad)'")
		if sec_btn:
			sec_btn.pressed.emit()
			await process_frame
			await process_frame
			_assert(inv.gold == gold_before_revive + 50, "Revive rewarded ad should grant +50g")
			_assert(not overlay.visible, "CampaignOverlay should close after rewarded ad revive")

	# 7. Verify SaveManager cloud mirroring and fallback when local save is absent
	if player and inv:
		cg.set_test_override(1, "finished")
		sm.clear_save()
		inv.gold = 333
		_assert(sm.save_game(), "Default save_game() should succeed with cloud mirror active")
		_assert(cg.has_cloud_key("oakvale_save_v1"), "save_game() must mirror payload to CrazyGames cloud key 'oakvale_save_v1'")
		var cloud_json: String = cg.load_cloud_json("oakvale_save_v1")
		_assert(not cloud_json.is_empty(), "Cloud save payload should be non-empty JSON")

		# Wipe local & cloud, then restore ONLY cloud payload to verify cloud-only fallback
		sm.clear_save()
		_assert(not sm.has_save(), "has_save() should be false after clear_save()")
		cg.save_cloud_json("oakvale_save_v1", cloud_json)
		_assert(sm.has_save(), "has_save() should fall back to CrazyGames cloud save when local file missing")

		inv.gold = 0
		_assert(sm.load_game(), "load_game() should restore from CrazyGames cloud save")
		_assert(inv.gold == 333, "Cloud-restored gold mismatch: expected 333, got %d" % inv.gold)
		sm.clear_save()

	# 8. Verify IntroCinematic stops gameplay and Dungeon starts gameplay
	town.queue_free()
	await process_frame

	cg.gameplay_start()
	var intro_scene := load("res://scenes/ui/intro_cinematic.tscn") as PackedScene
	var intro := intro_scene.instantiate() if intro_scene else null
	if intro:
		root.add_child(intro)
		await process_frame
		_assert(not cg.gameplay_active, "IntroCinematic should stop CrazyGames gameplay")
		intro.queue_free()
		await process_frame

	var dungeon_scene := load("res://scenes/dungeons/sandstone_cavern.tscn") as PackedScene
	var dungeon := dungeon_scene.instantiate() if dungeon_scene else null
	_assert(dungeon != null, "sandstone_cavern.tscn failed to instantiate")
	if dungeon:
		root.add_child(dungeon)
		await process_frame
		_assert(cg.gameplay_active, "Dungeon._ready() should start CrazyGames gameplay")
		dungeon.queue_free()
		await process_frame

	# Clean up test overrides & state
	cg.set_test_override(-1)
	cg.gameplay_stop()
	AudioServer.set_bus_mute(0, false)
	paused = false
	qm.reset_campaign()

	print("Results: %d failed" % failed)
	quit(1 if failed > 0 else 0)
