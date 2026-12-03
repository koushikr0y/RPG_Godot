extends SceneTree
## Headless integration test verifying Step 3:
## - Dynamic equipped weapon sprites & slash tints on Player
## - Tactical World Map overlay (M key, Map button, Esc priority, markers/terrain)
## - Living town Signposts (DialogueBox), TownAnimals, and AmbientParticles
## Run: godot --headless --path . --script res://tests/test_world_map_and_living_town.gd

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
	var hud := town.get_node_or_null("HUD") as CanvasLayer
	var inv := player.get("inventory_component") as InventoryComponent if player else null
	_assert(player != null and hud != null and inv != null, "Player, HUD, or InventoryComponent missing")

	# 1. Dynamic Weapon Visuals
	if player and inv:
		var w_icon := player.get_node_or_null("Weapon/Icon") as Sprite2D
		_assert(w_icon != null and w_icon.texture != null, "Weapon/Icon missing or untextured")
		if w_icon:
			_assert(w_icon.texture.resource_path.ends_with("Sword/Sprite.png"), "Expected starter Oakvale Sword texture, got %s" % (w_icon.texture.resource_path if w_icon.texture else "null"))

			# Add and equip Katana Blade to verify weapon icon & slash tint update
			var katana := load("res://resources/items/catalog/katana_blade.tres") as ItemData
			_assert(katana != null, "katana_blade.tres missing")
			if katana:
				inv.add_item(katana, 1)
			var katana_idx := -1
			for i in inv.slots.size():
				var item := inv.slots[i].get("item") as ItemData
				if item and item.id == &"katana_blade":
					katana_idx = i
					break
			_assert(katana_idx != -1, "katana_blade failed to add to inventory")
			if katana_idx != -1:
				inv.use_or_equip_slot(katana_idx)
				await process_frame
				_assert(w_icon.texture.resource_path.ends_with("Katana/Sprite.png"), "Weapon/Icon did not update to Katana/Sprite.png: %s" % w_icon.texture.resource_path)
				var kat_tint: Color = player.call("get_weapon_slash_tint")
				_assert(kat_tint.b > kat_tint.r, "Katana slash tint should lean cool cyan")

			# Equip Sunfire Greatsword
			var sunfire := load("res://resources/items/catalog/sunfire_blade.tres") as ItemData
			_assert(sunfire != null, "sunfire_blade.tres missing")
			if sunfire:
				inv.add_item(sunfire, 1)
				for i in inv.slots.size():
					var item := inv.slots[i].get("item") as ItemData
					if item and item.id == &"sunfire_blade":
						inv.use_or_equip_slot(i)
						break
				await process_frame
				_assert(w_icon.texture.resource_path.ends_with("Sword2/Sprite.png"), "Weapon/Icon did not update to Sword2/Sprite.png: %s" % w_icon.texture.resource_path)
				var sun_tint: Color = player.call("get_weapon_slash_tint")
				_assert(sun_tint.r > sun_tint.b, "Sunfire slash tint should lean warm gold")

			# Unequip sword -> falls back to wooden Stick
			inv.unequip_slot(ItemData.EquipSlot.SWORD)
			await process_frame
			_assert(w_icon.texture.resource_path.ends_with("Stick/Sprite.png"), "Unequipped Weapon/Icon did not fall back to Stick/Sprite.png: %s" % w_icon.texture.resource_path)

	# 2. Tactical World Map Overlay (M / Button / Esc priority)
	if hud and player:
		var map_overlay := hud.get_node_or_null("%WorldMapOverlay") as PanelContainer
		var map_btn := hud.get_node_or_null("%WorldMapBtn") as Button
		var map_canvas := hud.get_node_or_null("%WorldMapCanvas") as Control
		var zone_badge := hud.get_node_or_null("%MapZoneBadge") as Label
		var seals_lbl := hud.get_node_or_null("%MapSealsLabel") as Label
		var close_btn := hud.get_node_or_null("%MapCloseBtn") as Button
		var camp_overlay := hud.get_node_or_null("%CampaignOverlay") as PanelContainer
		_assert(map_overlay != null and map_btn != null and map_canvas != null and close_btn != null, "WorldMap HUD nodes missing")
		if map_overlay and map_btn and map_canvas and close_btn:
			_assert(not map_overlay.visible, "WorldMapOverlay must start hidden")
			var m_ev := InputEventAction.new()
			m_ev.action = &"toggle_map"
			m_ev.pressed = true
			root.push_input(m_ev)
			await process_frame
			await process_frame
			_assert(map_overlay.visible, "Pressing M (toggle_map) did not open WorldMapOverlay")
			_assert(bool(player.get("input_locked")), "Opening WorldMapOverlay must lock player input")
			_assert(zone_badge != null and zone_badge.text.begins_with("Oakvale Valley"), "Unexpected MapZoneBadge: %s" % (zone_badge.text if zone_badge else "null"))
			_assert(seals_lbl != null and seals_lbl.text == "Seals: 0 / 3", "Unexpected MapSealsLabel: %s" % (seals_lbl.text if seals_lbl else "null"))
			_assert(map_canvas.get("_terrain_tex") != null, "WorldMapCanvas did not generate terrain texture")

			# Pressing Esc should close WorldMap WITHOUT opening Pause Menu
			var esc_ev := InputEventAction.new()
			esc_ev.action = &"pause_menu"
			esc_ev.pressed = true
			root.push_input(esc_ev)
			await process_frame
			await process_frame
			_assert(not map_overlay.visible, "Esc did not close WorldMapOverlay")
			_assert(not bool(player.get("input_locked")), "Closing WorldMapOverlay must unlock player input")
			if camp_overlay:
				_assert(not camp_overlay.visible, "Esc while closing WorldMapOverlay must not open Pause Menu")

			# HUD WorldMapBtn & CloseBtn toggle
			map_btn.pressed.emit()
			await process_frame
			_assert(map_overlay.visible, "WorldMapBtn did not open WorldMapOverlay")
			close_btn.pressed.emit()
			await process_frame
			_assert(not map_overlay.visible, "MapCloseBtn did not close WorldMapOverlay")

	# 3. Living Town: Signposts, Animals, and Ambient Particles
	for sname: String in ["TownSquareSign", "EastGateSign", "DesertTrailSign", "ShadowfenSign"]:
		var sign_node := town.get_node_or_null("WorldYSort/%s" % sname) as Area2D
		_assert(sign_node != null and sign_node.has_method("interact"), "Missing Signpost: %s" % sname)

	var sq_sign := town.get_node_or_null("WorldYSort/TownSquareSign") as Area2D
	var dlg := hud.get_node_or_null("%DialogueBox") as PanelContainer if hud else null
	if sq_sign and player and dlg:
		player.global_position = sq_sign.global_position + Vector2(0.0, 14.0)
		for _p in 4:
			await physics_frame
		sq_sign.call("interact", player)
		await process_frame
		var spk := dlg.find_child("DialogueSpeaker", true, false) as Label
		var port := dlg.find_child("DialoguePortrait", true, false) as TextureRect
		_assert(dlg.visible, "Interacting with TownSquareSign did not open DialogueBox")
		_assert(spk != null and spk.text == "Oakvale Town Crossroads", "Signpost speaker title mismatch")
		_assert(port == null or not port.visible, "Signpost dialogue should hide NPC portrait")
		dlg.call("close_dialogue")
		await process_frame

	for aname: String in ["OakvaleCat", "OakvaleDog", "FarmCow", "BakeryChicken1", "BakeryChicken2", "DojoCat"]:
		var animal := town.get_node_or_null("WorldYSort/%s" % aname) as CharacterBody2D
		_assert(animal != null, "Missing TownAnimal: %s" % aname)
		if animal:
			var spr := animal.get_node_or_null("AnimSprite") as AnimatedSprite2D
			_assert(spr != null and spr.sprite_frames != null, "TownAnimal %s missing SpriteFrames" % aname)

	for ename: String in ["OakvaleLeaves", "DarkwoodSpores", "DesertSparks", "ShadowfenAsh", "BakerySmoke", "CampfireSmoke"]:
		var em := town.get_node_or_null(ename) as Node2D
		_assert(em != null and em.get_child_count() > 0, "Missing or empty AmbientParticles emitter: %s" % ename)

	await physics_frame
	print("Results: %d failed" % failed)
	quit(1 if failed > 0 else 0)
