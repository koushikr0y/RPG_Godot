extends Node2D
## Smoothly pans the pixel-art diorama camera back and forth across Oakvale,
## Darkwood Ruins, Desert, and Demon Citadel on the Title Screen.

@export var min_x: float = 216.0
@export var max_x: float = 528.0
@export var center_y: float = 152.0
@export var pan_speed: float = 0.08

@onready var cam: Camera2D = $Camera2D

var _t: float = 0.0


func _ready() -> void:
	if cam:
		cam.position = Vector2(min_x, center_y)


func _process(delta: float) -> void:
	_t += delta * pan_speed
	var alpha := 0.5 - 0.5 * cos(_t * TAU)
	if cam:
		cam.position = Vector2(lerpf(min_x, max_x, alpha), center_y)
