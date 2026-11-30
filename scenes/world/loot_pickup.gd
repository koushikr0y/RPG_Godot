extends Area2D
class_name LootPickup
## Collectible world drop awarding Gold and/or an ItemData stack when the Player walks over it.

const FLOATING_TEXT_SCENE := preload("res://scenes/fx/floating_text.tscn")
const GOLD_ICON := preload("res://Sprites/Items/Treasure/GoldCoin.png")

@export var gold_amount: int = 0
@export var item_data: ItemData = null
@export var quantity: int = 1

@onready var icon_sprite: Sprite2D = $Sprite2D

var _pickup_ready: bool = false
var _collected: bool = false


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	monitoring = true
	body_entered.connect(_on_body_entered)
	_sync_icon()

	# Small hop-in animation before pickup activates
	var start_y := position.y
	var tw := create_tween()
	tw.tween_property(self, "position:y", start_y - 10.0, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "position:y", start_y, 0.14).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.tween_callback(_enable_pickup)


func configure(p_gold: int, p_item: ItemData = null, p_qty: int = 1) -> void:
	gold_amount = p_gold
	item_data = p_item
	quantity = p_qty
	_sync_icon()


func _sync_icon() -> void:
	if icon_sprite == null:
		icon_sprite = get_node_or_null("Sprite2D") as Sprite2D
	if icon_sprite == null:
		return
	if item_data and item_data.icon:
		icon_sprite.texture = item_data.icon
		icon_sprite.scale = Vector2(0.45, 0.45) if item_data.icon.get_width() >= 24 else Vector2(0.85, 0.85)
	else:
		icon_sprite.texture = GOLD_ICON
		icon_sprite.scale = Vector2(0.85, 0.85)


func _enable_pickup() -> void:
	_pickup_ready = true
	for body in get_overlapping_bodies():
		if body.is_in_group("player"):
			_collect(body)
			return


func _on_body_entered(body: Node2D) -> void:
	if _pickup_ready and not _collected and body.is_in_group("player"):
		_collect(body)


func _collect(player: Node) -> void:
	_collected = true
	var inv := player.get("inventory_component") as InventoryComponent
	var popup_parts: PackedStringArray = PackedStringArray()
	var popup_col := Color(1.0, 0.86, 0.35, 1.0)

	if inv:
		if gold_amount > 0:
			inv.gold += gold_amount
			popup_parts.append("+%d Gold" % gold_amount)
			var bus := get_node_or_null("/root/EventBus")
			if bus and bus.has_signal("on_inventory_updated"):
				bus.on_inventory_updated.emit()
		if item_data != null and quantity > 0:
			var leftover := inv.add_item(item_data, quantity)
			if leftover < quantity:
				popup_parts.append("+%d %s" % [quantity - leftover, item_data.display_name])
				popup_col = Color(0.62, 0.96, 0.68, 1.0)

	if not popup_parts.is_empty():
		var ft := FLOATING_TEXT_SCENE.instantiate()
		ft.global_position = global_position + Vector2(0.0, -8.0)
		get_parent().add_child(ft)
		ft.setup(", ".join(popup_parts), popup_col)

	queue_free()
