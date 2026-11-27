extends SceneTree
## Headless integration test verifying live Player <-> EventBus <-> StatsPanel
## synchronization and Strength / Dexterity / Intelligence point allocation.
## Run: godot --headless --path . --script res://tests/test_stats_panel.gd

var failed := 0


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		failed += 1
		push_error("ASSERT FAILED: %s" % msg)


func _initialize() -> void:
	var town_scene := load("res://scenes/town/town.tscn") as PackedScene
	_assert(town_scene != null, "town.tscn failed to load")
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
	var stats_panel := hud.get_node_or_null("%StatsPanel") as PanelContainer if hud else null
	_assert(player != null and hud != null and stats_panel != null, "Player, HUD, or StatsPanel missing")

	if player and stats_panel:
		var lvl := stats_panel.find_child("LevelLabel", true, false) as Label
		var pts := stats_panel.find_child("PointsLabel", true, false) as Label
		var str_lbl := stats_panel.find_child("StrValueLabel", true, false) as Label
		var dex_lbl := stats_panel.find_child("DexValueLabel", true, false) as Label
		var int_lbl := stats_panel.find_child("IntValueLabel", true, false) as Label
		var str_btn := stats_panel.find_child("StrPlusBtn", true, false) as Button
		var dex_btn := stats_panel.find_child("DexPlusBtn", true, false) as Button
		var int_btn := stats_panel.find_child("IntPlusBtn", true, false) as Button
		var hp_lbl := stats_panel.find_child("HpValueLabel", true, false) as Label
		var mp_lbl := stats_panel.find_child("MpValueLabel", true, false) as Label
		var dmg_lbl := stats_panel.find_child("DmgValueLabel", true, false) as Label
		var spd_lbl := stats_panel.find_child("SpdValueLabel", true, false) as Label
		var crit_lbl := stats_panel.find_child("CritValueLabel", true, false) as Label
		var cdmg_lbl := stats_panel.find_child("CdmgValueLabel", true, false) as Label

		_assert(lvl.text == "Lv. 1", "Initial level mismatch: %s" % lvl.text)
		_assert(pts.text == "Points: 0", "Initial points mismatch: %s" % pts.text)
		_assert(str_lbl.text == "5" and dex_lbl.text == "5" and int_lbl.text == "5", "Initial attributes mismatch")
		_assert(str_btn.disabled and dex_btn.disabled and int_btn.disabled, "+ buttons must be disabled when points == 0")

		# Trigger level up -> +4 stat points
		player.add_exp(100.0)
		await process_frame
		_assert(player.curr_level == 2 and player.curr_points == 4, "Level up did not grant 4 points")
		_assert(lvl.text == "Lv. 2" and pts.text == "Points: 4", "UI did not update on level up")
		_assert(not str_btn.disabled and not dex_btn.disabled and not int_btn.disabled, "+ buttons must enable after level up")

		# Allocate 1 STR -> +2 Max HP, +1.5 Damage
		str_btn.pressed.emit()
		await process_frame
		_assert(player.strength == 6 and player.curr_points == 3, "STR allocation failed")
		_assert(str_lbl.text == "6" and pts.text == "Points: 3", "STR UI did not update")
		_assert(hp_lbl.text == "12/12", "HP UI mismatch after STR: %s" % hp_lbl.text)
		_assert(dmg_lbl.text == "6.5", "DMG UI mismatch after STR: %s" % dmg_lbl.text)

		# Allocate 1 DEX -> +5 Move Speed, +2.5% Crit Chance
		dex_btn.pressed.emit()
		await process_frame
		_assert(player.dexterity == 6 and player.curr_points == 2, "DEX allocation failed")
		_assert(dex_lbl.text == "6" and spd_lbl.text == "65" and crit_lbl.text == "2.5%", "DEX UI mismatch")

		# Allocate 1 INT -> +2 Max Mana, +10% Crit Damage
		int_btn.pressed.emit()
		await process_frame
		_assert(player.intelligence == 6 and player.curr_points == 1, "INT allocation failed")
		_assert(int_lbl.text == "6" and mp_lbl.text == "12/12" and cdmg_lbl.text == "10%", "INT UI mismatch")

		# Spend final point and verify + buttons disable again
		str_btn.pressed.emit()
		await process_frame
		_assert(player.curr_points == 0, "Final point not spent")
		_assert(str_btn.disabled and dex_btn.disabled and int_btn.disabled, "+ buttons must disable at 0 points")

	town.free()
	print("Results: %d failed" % failed)
	quit(1 if failed > 0 else 0)
