extends "res://scenes/world/interactable.gd"
class_name CitadelBarrier
## Physical seal barrier guarding Demon Citadel entrances until all 3 Elemental Seals are cleansed.

const BARRIER_PORTRAIT := preload("res://Sprites/Actor/Boss/DemonCyclop/Faceset.png")

@export var barrier_size: Vector2 = Vector2(48.0, 16.0)

@onready var solid_shape: CollisionShape2D = $SolidBody/SolidCollision
@onready var interact_shape: CollisionShape2D = $CollisionShape2D
@onready var barrier_rect: ColorRect = $BarrierVisual


func _ready() -> void:
	super._ready()
	set_prompt_text("Inspect Seal Barrier")
	_apply_size()
	var bus := get_node_or_null("/root/EventBus")
	if bus and bus.has_signal("on_quest_updated"):
		bus.on_quest_updated.connect(_on_quest_updated)
	_sync_lock_state()


func _apply_size() -> void:
	if solid_shape and solid_shape.shape is RectangleShape2D:
		var rs := solid_shape.shape.duplicate() as RectangleShape2D
		rs.size = barrier_size
		solid_shape.shape = rs
	if interact_shape and interact_shape.shape is RectangleShape2D:
		var irs := interact_shape.shape.duplicate() as RectangleShape2D
		irs.size = barrier_size + Vector2(24.0, 24.0)
		interact_shape.shape = irs
	if barrier_rect:
		barrier_rect.position = -barrier_size * 0.5
		barrier_rect.size = barrier_size


func _on_quest_updated(_qid: StringName) -> void:
	_sync_lock_state()


func _sync_lock_state() -> void:
	var qm := get_node_or_null("/root/QuestManager")
	var unsealed := qm != null and qm.has_method("is_citadel_unsealed") and bool(qm.is_citadel_unsealed())
	visible = not unsealed
	monitoring = not unsealed
	if solid_shape:
		solid_shape.set_deferred("disabled", unsealed)
	if unsealed:
		_set_prompt_visible(false)


func interact(_player: Node) -> void:
	var qm := get_node_or_null("/root/QuestManager")
	var count: int = int(qm.get_cleansed_seal_count()) if qm and qm.has_method("get_cleansed_seal_count") else 0
	var bus := get_node_or_null("/root/EventBus")
	if bus and bus.has_signal("on_dialogue_requested"):
		bus.on_dialogue_requested.emit(
			"Demon Citadel Seal",
			BARRIER_PORTRAIT,
			[
				"An impenetrable demonic ward blocks the Citadel! (%d / 3 Elemental Seals cleansed)" % count,
				"Cleanse the Seal Shrines in Darkwood Ruins, Sunscorched Desert Keep, and Shadowfen Gauntlet to shatter it."
			],
			[]
		)
