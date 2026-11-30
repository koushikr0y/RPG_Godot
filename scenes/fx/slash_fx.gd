extends AnimatedSprite2D
## One-shot melee slash effect that cleans itself up after finishing.


func _ready() -> void:
	animation_finished.connect(queue_free)
	play("default")
