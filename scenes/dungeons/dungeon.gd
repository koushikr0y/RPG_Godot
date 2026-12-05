extends Node2D

@export var dungeon_name: String = "Sandstone Cavern"
@export var biome_id: StringName = &"desert"
@export var map_width_tiles: int = 36
@export var map_height_tiles: int = 26


func _ready() -> void:
	var player := find_child("Player", true, false) as CharacterBody2D
	if player != null:
		if player.has_method(&"setup"):
			player.setup()
		var transition := get_node_or_null(^"/root/SceneTransition")
		if transition != null and transition.has_method(&"restore_player_if_cached"):
			transition.restore_player_if_cached(player, false)
		var cam := player.get_node_or_null(^"Camera2D") as Camera2D
		if cam != null:
			cam.limit_left = 0
			cam.limit_top = 0
			cam.limit_right = map_width_tiles * 16
			cam.limit_bottom = map_height_tiles * 16
	_emit_biome_deferred.call_deferred()
	var cg := get_node_or_null("/root/CrazyGamesManager")
	if cg and cg.has_method("gameplay_start"):
		cg.gameplay_start()


func _emit_biome_deferred() -> void:
	var event_bus := get_node_or_null(^"/root/EventBus")
	if event_bus != null:
		event_bus.on_biome_changed.emit(biome_id)
