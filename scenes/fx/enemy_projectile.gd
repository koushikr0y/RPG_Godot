extends Area2D
## Boss/Enemy dark energy projectile that damages the Player on impact.

@export var speed: float = 95.0
@export var damage: float = 10.0
@export var max_lifetime: float = 2.4

var direction: Vector2 = Vector2.DOWN
var _age: float = 0.0


func _ready() -> void:
	collision_layer = 0
	collision_mask = 3 # World (1) + Player (2)
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	position += direction * speed * delta
	_age += delta
	if _age >= max_lifetime:
		queue_free()


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		if body.has_method("receive_damage"):
			body.receive_damage(damage, direction * 110.0)
		queue_free()
	elif body is TileMapLayer or body is StaticBody2D:
		queue_free()
