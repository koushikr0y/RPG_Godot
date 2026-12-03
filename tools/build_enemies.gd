@tool
extends SceneTree
## Generates EnemyData .tres presets in res://resources/enemies/catalog/.
## Run: godot --headless --path . --script res://tools/build_enemies.gd

const OUT_DIR := "res://resources/enemies/catalog/"
const EnemyDataRes := preload("res://resources/enemies/enemy_data.gd")


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))

	var life_pot := load("res://resources/items/catalog/life_potion.tres") as ItemData
	var mana_pot := load("res://resources/items/catalog/mana_potion.tres") as ItemData
	var onigiri := load("res://resources/items/catalog/onigiri.tres") as ItemData
	var iron_bar := load("res://resources/items/catalog/iron_bar.tres") as ItemData
	var ruby_gem := load("res://resources/items/catalog/ruby_gem.tres") as ItemData
	var fire_scroll := load("res://resources/items/catalog/fire_scroll.tres") as ItemData
	var iron_helm := load("res://resources/items/catalog/iron_helm.tres") as ItemData
	var scouts_greaves := load("res://resources/items/catalog/scouts_greaves.tres") as ItemData
	var knights_cuirass := load("res://resources/items/catalog/knights_cuirass.tres") as ItemData
	var sapphire_ring := load("res://resources/items/catalog/sapphire_ring.tres") as ItemData
	var katana_blade := load("res://resources/items/catalog/katana_blade.tres") as ItemData

	var defs := [
		{ "file": "dojo_slime.tres", "id": &"dojo_slime", "name": "Dojo Sparring Slime", "hp": 16.0, "dmg": 2.0, "spd": 26.0, "aggro": 56.0, "exp": 30.0, "gmin": 10, "gmax": 15, "sheet": "res://Sprites/Actor/Monsters/Slime/Slime.png", "loot": [life_pot], "chances": [0.5], "respawn": 18.0 },
		{ "file": "slime.tres", "id": &"slime", "name": "Forest Slime", "hp": 18.0, "dmg": 2.5, "spd": 32.0, "aggro": 90.0, "exp": 26.0, "gmin": 10, "gmax": 16, "sheet": "res://Sprites/Actor/Monsters/Slime/Slime.png", "loot": [life_pot, onigiri, iron_helm], "chances": [0.30, 0.25, 0.14], "respawn": 15.0 },
		{ "file": "darkwood_bat.tres", "id": &"darkwood_bat", "name": "Duskwing Bat", "hp": 20.0, "dmg": 3.0, "spd": 46.0, "aggro": 98.0, "exp": 28.0, "gmin": 10, "gmax": 18, "sheet": "res://Sprites/Actor/Monsters/BlueBat/SpriteSheet.png", "loot": [life_pot, iron_bar, iron_helm], "chances": [0.25, 0.30, 0.18], "respawn": 16.0 },
		{ "file": "slime2.tres", "id": &"slime2", "name": "Venom Slime", "hp": 25.0, "dmg": 4.0, "spd": 34.0, "aggro": 92.0, "exp": 34.0, "gmin": 12, "gmax": 20, "sheet": "res://Sprites/Actor/Monsters/Slime2/Slime2.png", "loot": [mana_pot, iron_bar], "chances": [0.30, 0.40], "respawn": 16.0 },
		{ "file": "mushroom.tres", "id": &"mushroom", "name": "Spore Cap", "hp": 30.0, "dmg": 4.5, "spd": 36.0, "aggro": 96.0, "exp": 40.0, "gmin": 14, "gmax": 22, "sheet": "res://Sprites/Actor/Monsters/Mushroom/mushroom.png", "loot": [life_pot, onigiri, scouts_greaves], "chances": [0.30, 0.30, 0.16], "respawn": 16.0 },
		{ "file": "darkwood_bamboo.tres", "id": &"darkwood_bamboo", "name": "Moss Stalker", "hp": 34.0, "dmg": 5.0, "spd": 35.0, "aggro": 98.0, "exp": 46.0, "gmin": 16, "gmax": 24, "sheet": "res://Sprites/Actor/Monsters/Bamboo/SpriteSheet.png", "loot": [onigiri, iron_bar, scouts_greaves], "chances": [0.35, 0.45, 0.20], "respawn": 18.0 },
		{ "file": "cyclope_ruins.tres", "id": &"cyclope_ruins", "name": "Ruins Cyclops", "hp": 48.0, "dmg": 6.0, "spd": 34.0, "aggro": 100.0, "exp": 68.0, "gmin": 22, "gmax": 32, "sheet": "res://Sprites/Actor/Monsters/Cyclope/SpriteSheet.png", "loot": [iron_bar, ruby_gem, knights_cuirass], "chances": [0.60, 0.25, 0.16], "respawn": 18.0 },
		{ "file": "snake.tres", "id": &"snake", "name": "Sand Viper", "hp": 42.0, "dmg": 6.0, "spd": 42.0, "aggro": 102.0, "exp": 58.0, "gmin": 18, "gmax": 26, "sheet": "res://Sprites/Actor/Monsters/Snake/Snake.png", "loot": [onigiri, life_pot], "chances": [0.35, 0.30], "respawn": 18.0 },
		{ "file": "desert_flam.tres", "id": &"desert_flam", "name": "Ember Djinn", "hp": 50.0, "dmg": 8.0, "spd": 45.0, "aggro": 108.0, "exp": 74.0, "gmin": 24, "gmax": 36, "sheet": "res://Sprites/Actor/Monsters/Flam/SpriteSheet.png", "loot": [fire_scroll, mana_pot, sapphire_ring], "chances": [0.25, 0.35, 0.16], "respawn": 18.0 },
		{ "file": "lizard.tres", "id": &"lizard", "name": "Dune Stalker", "hp": 54.0, "dmg": 8.0, "spd": 44.0, "aggro": 108.0, "exp": 76.0, "gmin": 24, "gmax": 34, "sheet": "res://Sprites/Actor/Monsters/Lizard/Lizard.png", "loot": [iron_bar, mana_pot], "chances": [0.50, 0.30], "respawn": 18.0 },
		{ "file": "cyclope_desert.tres", "id": &"cyclope_desert", "name": "Sandstone Brute", "hp": 76.0, "dmg": 9.0, "spd": 36.0, "aggro": 108.0, "exp": 98.0, "gmin": 28, "gmax": 42, "sheet": "res://Sprites/Actor/Monsters/Cyclope2/SpriteSheet.png", "loot": [iron_bar, ruby_gem, katana_blade], "chances": [0.60, 0.35, 0.15], "respawn": 20.0 },
		{ "file": "desert_dragon.tres", "id": &"desert_dragon", "name": "Sunscorched Dragon", "hp": 140.0, "dmg": 12.0, "spd": 46.0, "aggro": 124.0, "exp": 190.0, "gmin": 60, "gmax": 85, "sheet": "res://Sprites/Actor/Monsters/DragonYellow/SpriteSheet.png", "loot": [ruby_gem, life_pot], "chances": [1.0, 0.8], "respawn": 0.0 },
		{ "file": "skull.tres", "id": &"skull", "name": "Cursed Skull", "hp": 72.0, "dmg": 10.0, "spd": 44.0, "aggro": 110.0, "exp": 105.0, "gmin": 28, "gmax": 42, "sheet": "res://Sprites/Actor/Monsters/Skull/SpriteSheet.png", "loot": [mana_pot, fire_scroll], "chances": [0.40, 0.25], "respawn": 20.0 },
		{ "file": "spider_red.tres", "id": &"spider_red", "name": "Crimson Widow", "hp": 84.0, "dmg": 11.0, "spd": 48.0, "aggro": 112.0, "exp": 120.0, "gmin": 32, "gmax": 48, "sheet": "res://Sprites/Actor/Monsters/SpiderRed/SpriteSheet.png", "loot": [life_pot, ruby_gem], "chances": [0.45, 0.30], "respawn": 20.0 },
		{ "file": "shadowfen_reptile.tres", "id": &"shadowfen_reptile", "name": "Marsh Stalker", "hp": 92.0, "dmg": 12.0, "spd": 48.0, "aggro": 114.0, "exp": 135.0, "gmin": 36, "gmax": 54, "sheet": "res://Sprites/Actor/Monsters/Reptile/Reptile.png", "loot": [ruby_gem, life_pot, sapphire_ring], "chances": [0.35, 0.40, 0.18], "respawn": 20.0 },
		{ "file": "spirit.tres", "id": &"spirit", "name": "Gauntlet Wraith", "hp": 96.0, "dmg": 12.0, "spd": 45.0, "aggro": 116.0, "exp": 140.0, "gmin": 38, "gmax": 56, "sheet": "res://Sprites/Actor/Monsters/Spirit/SpriteSheet.png", "loot": [mana_pot, fire_scroll], "chances": [0.50, 0.40], "respawn": 20.0 },
		{ "file": "skull_blue.tres", "id": &"skull_blue", "name": "Citadel Warden", "hp": 110.0, "dmg": 13.0, "spd": 46.0, "aggro": 116.0, "exp": 155.0, "gmin": 42, "gmax": 64, "sheet": "res://Sprites/Actor/Monsters/SkullBlue/SpriteSheet.png", "loot": [life_pot, mana_pot], "chances": [0.50, 0.50], "respawn": 20.0 },
		{ "file": "dragon_citadel.tres", "id": &"dragon_citadel", "name": "Abyssal Drake", "hp": 128.0, "dmg": 14.0, "spd": 48.0, "aggro": 120.0, "exp": 175.0, "gmin": 48, "gmax": 70, "sheet": "res://Sprites/Actor/Monsters/Dragon/SpriteSheet.png", "loot": [ruby_gem, fire_scroll], "chances": [0.60, 0.40], "respawn": 20.0 },
		{ "file": "giant_slime.tres", "id": &"giant_slime", "name": "Giant Slime", "hp": 180.0, "dmg": 11.0, "spd": 38.0, "aggro": 140.0, "exp": 220.0, "gmin": 100, "gmax": 140, "sheet": "res://Sprites/Actor/Boss/GiantSlime/Idle.png", "walk_sheet": "res://Sprites/Actor/Boss/GiantSlime/Jump.png", "hit_sheet": "res://Sprites/Actor/Boss/GiantSlime/Hit.png", "frame_size": Vector2i(62, 52), "boss": true, "attack_range": 26.0, "leash": 220.0, "loot": [ruby_gem, life_pot], "chances": [1.0, 1.0], "respawn": 0.0 },
		{ "file": "crimson_tengu.tres", "id": &"crimson_tengu", "name": "Crimson Tengu", "hp": 240.0, "dmg": 14.0, "spd": 48.0, "aggro": 150.0, "exp": 300.0, "gmin": 140, "gmax": 180, "sheet": "res://Sprites/Actor/Boss/TenguRed/Idle.png", "walk_sheet": "res://Sprites/Actor/Boss/TenguRed/Walk.png", "hit_sheet": "res://Sprites/Actor/Boss/TenguRed/Hit.png", "frame_size": Vector2i(82, 82), "boss": true, "attack_range": 28.0, "leash": 240.0, "loot": [ruby_gem, fire_scroll], "chances": [1.0, 1.0], "respawn": 0.0 },
		{ "file": "demon_cyclop_boss.tres", "id": &"demon_cyclop_boss", "name": "Demon Cyclops", "hp": 300.0, "dmg": 15.0, "spd": 42.0, "aggro": 150.0, "exp": 400.0, "gmin": 150, "gmax": 200, "sheet": "res://Sprites/Actor/Boss/DemonCyclop/Idle.png", "walk_sheet": "res://Sprites/Actor/Boss/DemonCyclop/Walk.png", "hit_sheet": "res://Sprites/Actor/Boss/DemonCyclop/Hit.png", "frame_size": Vector2i(50, 50), "boss": true, "attack_range": 28.0, "leash": 260.0, "loot": [ruby_gem, fire_scroll], "chances": [1.0, 1.0], "respawn": 0.0 },
	]

	for d: Dictionary in defs:
		var ed := EnemyDataRes.new()
		ed.id = d["id"]
		ed.display_name = str(d["name"])
		ed.max_health = float(d["hp"])
		ed.damage = float(d["dmg"])
		ed.move_speed = float(d["spd"])
		ed.aggro_range = float(d["aggro"])
		ed.attack_range = float(d.get("attack_range", 18.0))
		ed.leash_range = float(d.get("leash", 180.0))
		ed.exp_reward = float(d["exp"])
		ed.gold_min = int(d["gmin"])
		ed.gold_max = int(d["gmax"])
		ed.sprite_sheet = load(str(d["sheet"])) as Texture2D
		if d.has("walk_sheet"):
			ed.boss_walk_sheet = load(str(d["walk_sheet"])) as Texture2D
		if d.has("hit_sheet"):
			ed.boss_hit_sheet = load(str(d["hit_sheet"])) as Texture2D
		ed.frame_size = d.get("frame_size", Vector2i(16, 16))
		ed.is_boss = bool(d.get("boss", false))
		ed.respawn_delay = float(d.get("respawn", 35.0))
		for item in (d.get("loot", []) as Array):
			if item is ItemData:
				ed.loot_items.append(item)
		for ch in (d.get("chances", []) as Array):
			ed.loot_chances.append(float(ch))

		var err := ResourceSaver.save(ed, OUT_DIR + str(d["file"]))
		if err != OK:
			push_error("Failed saving %s" % d["file"])
			quit(1)
			return

	print("Built %d EnemyData resources in %s" % [defs.size(), OUT_DIR])
	quit(0)
