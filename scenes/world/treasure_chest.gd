extends "res://scenes/world/interactable.gd"
class_name TreasureChest
## One-time interactable chest granting Gold and ItemData rewards, persisted by QuestManager.

const FLOATING_TEXT_SCENE := preload("res://scenes/fx/floating_text.tscn")
const TEX_BIG := preload("res://Sprites/Items/Treasure/BigTreasureChest.png")
const TEX_SMALL := preload("res://Sprites/Items/Treasure/LittleTreasureChest.png")

@export var chest_id: String = "chest_1"
@export var is_big: bool = false
@export var gold_reward: int = 60
@export var item_rewards: Array[ItemData] = []
@export var item_quantities: Array[int] = []

@onready var chest_sprite: Sprite2D = $ChestSprite

var is_opened: bool = false


func _ready() -> void:
	super._ready()
	set_prompt_text("Open Chest")
	var qm := get_node_or_null("/root/QuestManager")
	if qm and qm.has_method("is_chest_opened") and qm.is_chest_opened(chest_id):
		is_opened = true
	_sync_sprite()


func _sync_sprite() -> void:
	if chest_sprite == null:
		return
	var tex := TEX_BIG if is_big else TEX_SMALL
	var h := 14 if is_big else 16
	chest_sprite.texture = tex
	chest_sprite.region_enabled = true
	chest_sprite.region_rect = Rect2(16 if is_opened else 0, 0, 16, h)
	if is_opened:
		_set_prompt_visible(false)


func _on_body_entered(body: Node2D) -> void:
	if is_opened:
		return
	super._on_body_entered(body)


func interact(player: Node) -> void:
	if is_opened:
		return
	is_opened = true
	_sync_sprite()

	var qm := get_node_or_null("/root/QuestManager")
	if qm and qm.has_method("mark_chest_opened"):
		qm.mark_chest_opened(chest_id)

	var inv := player.get("inventory_component") as InventoryComponent
	var parts: PackedStringArray = PackedStringArray()
	if inv:
		if gold_reward > 0:
			inv.gold += gold_reward
			parts.append("+%d Gold" % gold_reward)
		for i in item_rewards.size():
			var item := item_rewards[i]
			var qty := int(item_quantities[i]) if i < item_quantities.size() else 1
			if item and qty > 0:
				var left := inv.add_item(item, qty, false)
				if left < qty:
					parts.append("+%d %s" % [qty - left, item.display_name])
		var bus := get_node_or_null("/root/EventBus")
		if bus and bus.has_signal("on_inventory_updated"):
			bus.on_inventory_updated.emit()

	if not parts.is_empty():
		var ft := FLOATING_TEXT_SCENE.instantiate()
		ft.global_position = global_position + Vector2(0.0, -16.0)
		get_parent().add_child(ft)
		ft.setup(", ".join(parts), Color(1.0, 0.88, 0.36, 1.0), true)

	var sm := get_node_or_null("/root/SaveManager")
	if sm and sm.has_method("save_game"):
		sm.save_game()
