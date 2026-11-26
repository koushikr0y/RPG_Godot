extends Node2D

const MAP_WIDTH_TILES := 128
const MAP_HEIGHT_TILES := 84
const TILE_SIZE := 16

@onready var player: Player = $WorldYSort/Player


func _ready() -> void:
	if player:
		if player.has_method("setup"):
			player.setup()
		var cam := player.get_node_or_null("Camera2D") as Camera2D
		if cam:
			cam.limit_left = 0
			cam.limit_top = 0
			cam.limit_right = MAP_WIDTH_TILES * TILE_SIZE
			cam.limit_bottom = MAP_HEIGHT_TILES * TILE_SIZE
			cam.position_smoothing_enabled = true
			cam.position_smoothing_speed = 8.0
