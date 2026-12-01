extends SceneTree
## Captures 7 crisp 1280x720 showcase screenshots for itch.io upload.
## Run with an active display (not --headless):
##   DISPLAY=:0 godot --path . --script res://tools/capture_itch_screenshots.gd

const OUT_DIR := "res://screenshots/"


func _snap(filename: String, frames: int = 8) -> void:
	for _i in frames:
		await process_frame
	RenderingServer.force_draw(false)
	var img := root.get_texture().get_image()
	if img == null:
		push_error("Null viewport image for " + filename)
		return
	var abs_path := ProjectSettings.globalize_path(OUT_DIR + filename)
	var err := img.save_png(abs_path)
	if err != OK:
		push_error("Failed saving %s: %d" % [abs_path, err])
	else:
		print("Saved screenshot: ", abs_path, " (", img.get_width(), "x", img.get_height(), ")")


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	DisplayServer.window_set_size(Vector2i(1280, 720))

	# 1. Title Screen Diorama
	var title_scene := load("res://scenes/ui/title_screen.tscn") as PackedScene
	var title := title_scene.instantiate() if title_scene else null
	if title:
		root.add_child(title)
		await _snap("itch_01_title_screen.png", 18)
		title.queue_free()
		await process_frame

	# 2. Comic Intro Prologue (Panel 0: Oakvale Valley + Elder Rowan Lore)
	var intro_scene := load("res://scenes/ui/intro_cinematic.tscn") as PackedScene
	var intro := intro_scene.instantiate() if intro_scene else null
	if intro:
		root.add_child(intro)
		await process_frame
		await process_frame
		if intro.has_method("_complete_typing"):
			intro.call("_complete_typing")
		await _snap("itch_02_prologue_story.png", 14)
		intro.queue_free()
		await process_frame

	# Reset campaign state for clean RPG shots
	var qm := root.get_node_or_null("QuestManager")
	if qm:
		qm.reset_campaign()

	# 3. Oakvale Town Square + Elder Rowan DialogueBox
	var town_scene := load("res://scenes/town/town.tscn") as PackedScene
	var town := town_scene.instantiate() if town_scene else null
	if town:
		root.add_child(town)
		await process_frame
		await process_frame

		var player := town.get_node_or_null("WorldYSort/Player") as CharacterBody2D
		var hud := town.get_node_or_null("HUD") as CanvasLayer
		var elder := town.find_child("ElderRowan", true, false) as Node2D
		if player and elder:
			player.global_position = elder.global_position + Vector2(0.0, 22.0)
			player.set("last_direction", "up")
			player.call("play_direction_anim", "idle")
			if elder.has_method("interact"):
				elder.call("interact", player)
			var dlg := hud.get_node_or_null("%DialogueBox") as Control if hud else null
			if dlg and dlg.has_method("_finish_typing"):
				dlg.call("_finish_typing")
			await _snap("itch_03_oakvale_dialogue.png", 10)
			if dlg and dlg.has_method("close_dialogue"):
				dlg.call("close_dialogue")
			player.call("set_input_locked", false)

		# 4. Tactical World Map Overlay
		if hud:
			var map_overlay := hud.get_node_or_null("%WorldMapOverlay")
			if map_overlay and map_overlay.has_method("toggle_map"):
				map_overlay.call("toggle_map")
				await _snap("itch_04_world_map.png", 8)
				map_overlay.call("toggle_map")

		# 5. Inventory & Equipment Panels showcase in Town
		if hud:
			var inv_win := hud.get("inventory_panel") as Control
			var eq_win := hud.get("equipment_panel") as Control
			if inv_win:
				inv_win.visible = true
			if eq_win:
				eq_win.visible = true
			if player and elder:
				player.global_position = elder.global_position + Vector2(-48.0, 36.0)
				player.set("last_direction", "down")
				player.call("play_direction_anim", "idle")
			await _snap("itch_05_inventory_gear.png", 8)
			if inv_win:
				inv_win.visible = false
			if eq_win:
				eq_win.visible = false

		# 6. Citadel Boss Arena + Live Skills + BossHealthBar
		var boss := town.find_child("DemonCyclopBoss", true, false) as CharacterBody2D
		if player and boss:
			player.call("add_exp", 400.0)
			if qm:
				qm.call("cleanse_seal", &"darkwood")
				qm.call("cleanse_seal", &"desert")
				qm.call("cleanse_seal", &"shadowfen")
			player.call("reset_mana")
			var inv := player.get("inventory_component") as InventoryComponent
			var sunfire := load("res://resources/items/catalog/sunfire_blade.tres") as ItemData
			if inv and sunfire:
				inv.add_item(sunfire, 1, false)
				for i: int in range(inv.slots.size()):
					var it := (inv.slots[i] as Dictionary).get("item") as ItemData
					if it and it.id == &"sunfire_blade":
						inv.use_or_equip_slot(i)
						break
			var sm := player.get("skill_manager") as Node
			player.global_position = boss.global_position + Vector2(0.0, 48.0)
			var cam := player.get_node_or_null("Camera2D") as Camera2D
			if cam:
				cam.reset_smoothing()
			player.set("last_direction", "up")
			var bus := root.get_node_or_null("EventBus")
			if bus:
				bus.on_boss_encounter_started.emit("Demon Cyclops", 210.0, 320.0)
				bus.on_boss_health_updated.emit(210.0, 320.0)
			player.call("play_direction_anim", "attack")
			if sm and sm.has_method("cast_hotbar_slot"):
				sm.call("cast_hotbar_slot", 1)
			await _snap("itch_06_citadel_boss_combat.png", 6)

		town.queue_free()
		await process_frame

	# 7. Shadowfen Crypt Dungeon Showcase (Crimson Tengu + Tengu Demonblade)
	var crypt_scene := load("res://scenes/dungeons/shadowfen_crypt.tscn") as PackedScene
	var crypt := crypt_scene.instantiate() if crypt_scene else null
	if crypt:
		root.add_child(crypt)
		await process_frame
		await process_frame
		var s_player := crypt.get_node_or_null("WorldYSort/Player") as CharacterBody2D
		var tengu := crypt.find_child("CrimsonTengu", true, false) as CharacterBody2D
		if s_player and tengu:
			s_player.set("curr_level", 5)
			var s_inv := s_player.get("inventory_component") as InventoryComponent
			var demonblade := load("res://resources/items/catalog/tengu_demonblade.tres") as ItemData
			if s_inv and demonblade:
				s_inv.add_item(demonblade, 1, false)
				for i: int in range(s_inv.slots.size()):
					var it := (s_inv.slots[i] as Dictionary).get("item") as ItemData
					if it and it.id == &"tengu_demonblade":
						s_inv.use_or_equip_slot(i)
						break
			s_player.global_position = tengu.global_position + Vector2(0.0, 56.0)
			var s_cam := s_player.get_node_or_null("Camera2D") as Camera2D
			if s_cam:
				s_cam.reset_smoothing()
			s_player.set("last_direction", "up")
			s_player.call("play_direction_anim", "attack")
			await _snap("itch_07_shadowfen_crypt.png", 6)
		crypt.queue_free()
		await process_frame

	# 8. Sandstone Cavern Showcase (Giant Slime + Desert Mirage Boots Chest)
	var cavern_scene := load("res://scenes/dungeons/sandstone_cavern.tscn") as PackedScene
	var cavern := cavern_scene.instantiate() if cavern_scene else null
	if cavern:
		root.add_child(cavern)
		await process_frame
		await process_frame
		var c_player := cavern.get_node_or_null("WorldYSort/Player") as CharacterBody2D
		var giant_slime := cavern.find_child("GiantSlime", true, false) as CharacterBody2D
		if c_player and giant_slime:
			c_player.global_position = giant_slime.global_position + Vector2(0.0, 52.0)
			var c_cam := c_player.get_node_or_null("Camera2D") as Camera2D
			if c_cam:
				c_cam.reset_smoothing()
			c_player.set("last_direction", "up")
			c_player.call("play_direction_anim", "idle")
			await _snap("itch_08_sandstone_cavern.png", 8)
		cavern.queue_free()

	print("All itch.io showcase screenshots captured.")
	quit(0)
