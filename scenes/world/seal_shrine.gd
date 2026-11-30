extends "res://scenes/world/interactable.gd"
class_name SealShrine
## Elemental Seal Shrine for Darkwood, Sunscorched Desert, and Shadowfen.
## Cleansing requires defeating the named zone guardian(s), unlocks the zone spell,
## advances QuestManager, and updates the player's respawn checkpoint.

const FLOATING_TEXT_SCENE := preload("res://scenes/fx/floating_text.tscn")
const AOE_FX_SCRIPT := preload("res://scenes/fx/aoe_burst_fx.gd")
const PURIFY_TEX := preload("res://Sprites/FX/Magic/Circle/SpriteSheetSpark2.png")
const SHRINE_PORTRAIT := preload("res://Sprites/Actor/Characters/Princess/Faceset.png")

@export var seal_id: StringName = &"darkwood"
@export var shrine_name: String = "Darkwood Seal Shrine"
@export var required_guardians: PackedStringArray = PackedStringArray()
@export var reward_exp: float = 150.0
@export var reward_gold: int = 80
@export var unlocked_spell_name: String = "Fireball"

@onready var aura_sprite: AnimatedSprite2D = $AuraSprite
@onready var pedestal_sprite: Sprite2D = $PedestalSprite


func _ready() -> void:
	super._ready()
	_sync_visuals()
	var bus := get_node_or_null("/root/EventBus")
	if bus and bus.has_signal("on_quest_updated"):
		bus.on_quest_updated.connect(_on_quest_updated)


func _on_quest_updated(_qid: StringName) -> void:
	_sync_visuals()


func _sync_visuals() -> void:
	var cleansed := _is_cleansed()
	set_prompt_text("Rest at Shrine" if cleansed else "Cleanse %s" % shrine_name)
	if aura_sprite:
		aura_sprite.modulate = Color(0.45, 0.95, 1.0, 0.9) if cleansed else Color(0.95, 0.25, 0.55, 0.9)
	if pedestal_sprite:
		pedestal_sprite.modulate = Color(0.85, 1.0, 1.0, 1.0) if cleansed else Color(0.72, 0.55, 0.85, 1.0)


func _is_cleansed() -> bool:
	var qm := get_node_or_null("/root/QuestManager")
	return qm != null and qm.has_method("is_seal_cleansed") and bool(qm.is_seal_cleansed(seal_id))


func _has_undefeated_guardian() -> String:
	var ysort := get_parent()
	if ysort == null:
		return ""
	for g_name: String in required_guardians:
		var node := ysort.get_node_or_null(g_name)
		if is_instance_valid(node):
			var dead_once := bool(node.get("defeated_once"))
			if not dead_once:
				var ed: Resource = node.get("enemy_data")
				return str(ed.get("display_name")) if ed else g_name
	return ""


func interact(player: Node) -> void:
	if _is_cleansed():
		if player.has_method("reset_health"):
			player.reset_health()
		if player.has_method("reset_mana"):
			player.reset_mana()
		var qm := get_node_or_null("/root/QuestManager")
		if qm:
			qm.set("respawn_position", global_position + Vector2(0.0, 18.0))
		_spawn_popup("HP & MP Restored!", Color(0.55, 0.96, 0.65, 1.0))
		return

	var blocker := _has_undefeated_guardian()
	if not blocker.is_empty():
		var bus := get_node_or_null("/root/EventBus")
		if bus and bus.has_signal("on_dialogue_requested"):
			bus.on_dialogue_requested.emit(
				shrine_name,
				SHRINE_PORTRAIT,
				["A dark ward grips this shrine! Defeat %s nearby before cleansing the %s." % [blocker, shrine_name]],
				[]
			)
		return

	var qm := get_node_or_null("/root/QuestManager")
	if qm and qm.has_method("cleanse_seal"):
		qm.cleanse_seal(seal_id, global_position + Vector2(0.0, 18.0))

	if player.has_method("reset_health"):
		player.reset_health()
	if player.has_method("reset_mana"):
		player.reset_mana()
	if player.has_method("add_exp"):
		player.add_exp(reward_exp)

	var inv := player.get("inventory_component") as InventoryComponent
	if inv and reward_gold > 0:
		inv.gold += reward_gold
		var bus := get_node_or_null("/root/EventBus")
		if bus and bus.has_signal("on_inventory_updated"):
			bus.on_inventory_updated.emit()

	_play_purify_fx()
	_spawn_popup("%s Cleansed!" % shrine_name, Color(0.52, 0.96, 1.0, 1.0))
	_sync_visuals()

	var sm := get_node_or_null("/root/SaveManager")
	if sm and sm.has_method("save_game"):
		sm.save_game()

	var unsealed := qm != null and qm.has_method("is_citadel_unsealed") and bool(qm.is_citadel_unsealed())
	var lines := [
		"The %s shines pure once more! (+%d XP, +%d Gold, %s unlocked)" % [shrine_name, roundi(reward_exp), reward_gold, unlocked_spell_name]
	]
	if unsealed:
		lines.append("All Three Elemental Seals are restored—the Demon Citadel Barrier has shattered! Face Demon Cyclops to the southeast.")
	var bus := get_node_or_null("/root/EventBus")
	if bus and bus.has_signal("on_dialogue_requested"):
		bus.on_dialogue_requested.emit(shrine_name, SHRINE_PORTRAIT, lines, [])


func _play_purify_fx() -> void:
	var parent := get_parent()
	if parent == null:
		return
	var fx := AnimatedSprite2D.new()
	fx.set_script(AOE_FX_SCRIPT)
	fx.global_position = global_position + Vector2(0.0, -8.0)
	parent.add_child(fx)
	fx.play_strip(PURIFY_TEX, Vector2i(32, 32), 14.0, 1.35, Color(0.6, 0.95, 1.0, 1.0))


func _spawn_popup(text: String, col: Color) -> void:
	var parent := get_parent()
	if parent == null:
		return
	var ft := FLOATING_TEXT_SCENE.instantiate()
	ft.global_position = global_position + Vector2(0.0, -22.0)
	parent.add_child(ft)
	ft.setup(text, col, true)
