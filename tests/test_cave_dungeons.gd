extends SceneTree
## Headless integration test verifying Step 4 (Two Enterable Cave Dungeons & Optional Bosses):
## - SandstoneCavePortal & ShadowfenCavePortal placement & config in town.tscn
## - sandstone_cavern.tscn (GiantSlime boss, guards, SandstoneRelicChest -> Desert Mirage Boots, ExitPortal)
## - shadowfen_crypt.tscn  (CrimsonTengu boss, guards, CryptRelicChest -> Tengu Demonblade, ExitPortal)
## - SceneTransition player snapshot carryover & return_to_town_pos restore
## - Demonblade weapon visual + crimson slash tint
## Run: godot --headless --path . --script res://tests/test_cave_dungeons.gd

var failed := 0


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		failed += 1
		push_error("ASSERT FAILED: %s" % msg)


func _find_slot_by_id(inv: InventoryComponent, target_id: StringName) -> int:
	if inv == null:
		return -1
	for i: int in range(inv.slots.size()):
		var entry: Dictionary = inv.slots[i]
		var item := entry.get("item") as ItemData
		if item != null and item.id == target_id:
			return i
	return -1


func _initialize() -> void:
	var qm := root.get_node_or_null("QuestManager")
	if qm:
		qm.reset_campaign()
	var transition := root.get_node_or_null("SceneTransition")
	var save_mgr := root.get_node_or_null("SaveManager")
	_assert(transition != null and save_mgr != null, "SceneTransition or SaveManager autoload missing")

	# 1. Verify town.tscn portals & prepare player state to carry over
	var town_scene := load("res://scenes/town/town.tscn") as PackedScene
	var town := town_scene.instantiate() if town_scene else null
	_assert(town != null, "town.tscn failed to load")
	if town == null:
		print("Results: %d failed" % failed)
		quit(1)
		return

	root.add_child(town)
	await process_frame
	await process_frame

	var sand_portal := town.find_child("SandstoneCavePortal", true, false) as Area2D
	var crypt_portal := town.find_child("ShadowfenCavePortal", true, false) as Area2D
	_assert(sand_portal != null, "SandstoneCavePortal missing in town.tscn")
	_assert(crypt_portal != null, "ShadowfenCavePortal missing in town.tscn")
	if sand_portal:
		_assert(String(sand_portal.get("target_scene_path")) == "res://scenes/dungeons/sandstone_cavern.tscn", "SandstoneCavePortal target mismatch")
		_assert(sand_portal.position.is_equal_approx(Vector2(92 * 16 + 8, 10 * 16 + 8)), "SandstoneCavePortal position mismatch: %s" % str(sand_portal.position))
	if crypt_portal:
		_assert(String(crypt_portal.get("target_scene_path")) == "res://scenes/dungeons/shadowfen_crypt.tscn", "ShadowfenCavePortal target mismatch")
		_assert(crypt_portal.position.is_equal_approx(Vector2(20 * 16 + 8, 62 * 16 + 8)), "ShadowfenCavePortal position mismatch: %s" % str(crypt_portal.position))

	var town_player := town.get_node_or_null("WorldYSort/Player") as CharacterBody2D
	_assert(town_player != null, "Town Player missing")
	var town_inv := town_player.get("inventory_component") as InventoryComponent if town_player else null
	_assert(town_inv != null, "Town Player InventoryComponent missing")
	var boots_res := load("res://resources/items/catalog/desert_mirage_boots.tres") as ItemData
	var blade_res := load("res://resources/items/catalog/tengu_demonblade.tres") as ItemData
	_assert(boots_res != null and blade_res != null, "Dungeon relic ItemData resources missing")

	if town_player and town_inv and transition and save_mgr:
		town_inv.gold = 450
		town_player.set("curr_level", 3)
		var town_hc := town_player.get("health_component") as Node
		if town_hc:
			town_hc.set("curr_health", 22.0)
		transition.set("cached_player_state", save_mgr.call("export_player_snapshot", town_player))
		transition.set("return_to_town_pos", sand_portal.get("return_pos_in_town"))

	town.queue_free()
	await process_frame

	# 2. Load Sandstone Cavern & verify carryover + GiantSlime + Relic Chest + Exit Portal
	var cavern_scene := load("res://scenes/dungeons/sandstone_cavern.tscn") as PackedScene
	var cavern := cavern_scene.instantiate() if cavern_scene else null
	_assert(cavern != null, "sandstone_cavern.tscn failed to instantiate")
	if cavern:
		root.add_child(cavern)
		await process_frame
		await process_frame

		var c_player := cavern.get_node_or_null("WorldYSort/Player") as CharacterBody2D
		var c_hud := cavern.get_node_or_null("HUD") as CanvasLayer
		var c_exit := cavern.find_child("ExitPortal", true, false) as Area2D
		var giant_slime := cavern.find_child("GiantSlime", true, false) as CharacterBody2D
		var sand_chest := cavern.find_child("SandstoneRelicChest", true, false) as Area2D
		_assert(c_player != null and c_hud != null, "Sandstone Cavern Player or HUD missing")
		_assert(c_exit != null, "Sandstone Cavern ExitPortal missing")
		_assert(giant_slime != null, "GiantSlime boss missing")
		_assert(sand_chest != null, "SandstoneRelicChest missing")

		var c_inv := c_player.get("inventory_component") as InventoryComponent if c_player else null
		if c_player and c_inv:
			_assert(c_inv.gold == 450, "Carryover gold expected 450, got %d" % c_inv.gold)
			_assert(int(c_player.get("curr_level")) == 3, "Carryover level expected 3, got %d" % int(c_player.get("curr_level")))
			var c_hc := c_player.get("health_component") as Node
			var c_hp: float = float(c_hc.get("curr_health")) if c_hc else -1.0
			_assert(is_equal_approx(c_hp, 22.0), "Carryover HP expected 22.0, got %.1f" % c_hp)
			_assert(c_player.position.y > 300.0 and c_player.position.y < 365.0, "Cavern player spawned at unexpected Y: %.1f" % c_player.position.y)
			var cam := c_player.get_node_or_null("Camera2D") as Camera2D
			_assert(cam != null and cam.limit_right == 36 * 16 and cam.limit_bottom == 26 * 16, "Sandstone Cavern camera limits mismatch")

		if c_exit:
			_assert(String(c_exit.get("target_scene_path")) == "res://scenes/town/town.tscn", "Sandstone ExitPortal should target town.tscn")
			_assert((c_exit.get("return_pos_in_town") as Vector2).is_equal_approx(Vector2(92 * 16 + 8, 11 * 16 + 10)), "Sandstone ExitPortal return_pos mismatch")

		if giant_slime:
			var g_data := giant_slime.get("enemy_data") as EnemyData
			_assert(g_data != null and g_data.is_boss, "GiantSlime must have is_boss=true")
			_assert(g_data != null and is_equal_approx(g_data.max_health, 180.0), "GiantSlime max_health expected 180.0")
			var g_anim := giant_slime.get_node_or_null("AnimSprite") as AnimatedSprite2D
			_assert(g_anim != null and g_anim.sprite_frames != null and g_anim.sprite_frames.get_frame_count("idle_down") == 5, "GiantSlime idle_down should have 5 frames")

		if sand_chest and c_player and c_inv:
			sand_chest.call("interact", c_player)
			await process_frame
			_assert(c_inv.gold == 570, "Gold after SandstoneRelicChest expected 570, got %d" % c_inv.gold)
			_assert(_find_slot_by_id(c_inv, &"desert_mirage_boots") >= 0, "Desert Mirage Boots missing after opening SandstoneRelicChest")
			transition.set("cached_player_state", save_mgr.call("export_player_snapshot", c_player))

		cavern.queue_free()
		await process_frame

	# 3. Load Shadowfen Crypt & verify CrimsonTengu + CryptRelicChest + Demonblade visual + return to town
	var crypt_scene := load("res://scenes/dungeons/shadowfen_crypt.tscn") as PackedScene
	var crypt := crypt_scene.instantiate() if crypt_scene else null
	_assert(crypt != null, "shadowfen_crypt.tscn failed to instantiate")
	if crypt:
		root.add_child(crypt)
		await process_frame
		await process_frame

		var s_player := crypt.get_node_or_null("WorldYSort/Player") as CharacterBody2D
		var s_hud := crypt.get_node_or_null("HUD") as CanvasLayer
		var s_exit := crypt.find_child("ExitPortal", true, false) as Area2D
		var tengu := crypt.find_child("CrimsonTengu", true, false) as CharacterBody2D
		var crypt_chest := crypt.find_child("CryptRelicChest", true, false) as Area2D
		_assert(s_player != null and s_hud != null, "Shadowfen Crypt Player or HUD missing")
		_assert(s_exit != null and tengu != null and crypt_chest != null, "Crypt ExitPortal, CrimsonTengu, or CryptRelicChest missing")

		if s_player:
			var cam := s_player.get_node_or_null("Camera2D") as Camera2D
			_assert(cam != null and cam.limit_right == 40 * 16 and cam.limit_bottom == 28 * 16, "Shadowfen Crypt camera limits mismatch")

		if tengu:
			var t_data := tengu.get("enemy_data") as EnemyData
			_assert(t_data != null and t_data.is_boss, "CrimsonTengu must have is_boss=true")
			_assert(t_data != null and is_equal_approx(t_data.max_health, 240.0), "CrimsonTengu max_health expected 240.0")
			var t_anim := tengu.get_node_or_null("AnimSprite") as AnimatedSprite2D
			_assert(t_anim != null and t_anim.sprite_frames != null and t_anim.sprite_frames.get_frame_count("idle_down") == 6, "CrimsonTengu idle_down should have 6 frames")

		if crypt_chest and s_player:
			crypt_chest.call("interact", s_player)
			await process_frame
			var s_inv := s_player.get("inventory_component") as InventoryComponent
			var idx := _find_slot_by_id(s_inv, &"tengu_demonblade")
			_assert(idx >= 0, "Tengu Demonblade missing after opening CryptRelicChest")
			if idx >= 0:
				s_inv.use_or_equip_slot(idx)
				await process_frame
				var w_icon := s_player.get_node_or_null("Weapon/Icon") as Sprite2D
				_assert(w_icon != null and w_icon.texture != null and w_icon.texture.resource_path.ends_with("Rapier/Sprite.png"), "Weapon sprite should update to Tengu Demonblade (Rapier)")
				var tint := s_player.call("get_weapon_slash_tint") as Color
				_assert(tint.is_equal_approx(Color(0.96, 0.36, 0.56, 1.0)), "Tengu Demonblade should emit crimson slash tint, got %s" % str(tint))

			# Prepare return transition to Oakvale exterior near Shadowfen Cave Mouth
			transition.set("cached_player_state", save_mgr.call("export_player_snapshot", s_player))
			transition.set("return_to_town_pos", s_exit.get("return_pos_in_town"))

		crypt.queue_free()
		await process_frame

	# 4. Return to town.tscn and verify player exits right outside Shadowfen Cave Mouth
	var town_return := town_scene.instantiate() if town_scene else null
	_assert(town_return != null, "town.tscn return instantiation failed")
	if town_return:
		root.add_child(town_return)
		await process_frame
		await process_frame
		var r_player := town_return.get_node_or_null("WorldYSort/Player") as CharacterBody2D
		_assert(r_player != null, "Returned town Player missing")
		if r_player:
			_assert(r_player.position.is_equal_approx(Vector2(20 * 16 + 8, 63 * 16 + 10)), "Returned town position mismatch: %s" % str(r_player.position))
			_assert((transition.get("return_to_town_pos") as Vector2) == Vector2.ZERO, "SceneTransition.return_to_town_pos should be cleared after returning to town")
			var r_inv := r_player.get("inventory_component") as InventoryComponent
			_assert(_find_slot_by_id(r_inv, &"desert_mirage_boots") >= 0, "Desert Mirage Boots did not persist back to town")
		town_return.queue_free()

	print("Results: %d failed" % failed)
	quit(1 if failed > 0 else 0)
