extends Node2D

const MAP_WIDTH_TILES := 128
const MAP_HEIGHT_TILES := 84
const TILE_SIZE := 16

@onready var player: Player = $WorldYSort/Player

var _current_biome: StringName = &"oakvale"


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
		var st := get_node_or_null("/root/SceneTransition")
		if st:
			if st.has_method("reset_fade"):
				st.call_deferred("reset_fade")
			if bool(st.get("load_save_on_town_enter")):
				st.set("load_save_on_town_enter", false)
				st.set("return_to_town_pos", Vector2.ZERO)
				if st.get("cached_player_state") is Dictionary:
					(st.get("cached_player_state") as Dictionary).clear()
				_load_saved_state_deferred.call_deferred()
			elif st.has_method("restore_player_if_cached"):
				st.restore_player_if_cached(player, true)
		_update_biome(true)
	var cg := get_node_or_null("/root/CrazyGamesManager")
	if cg and cg.has_method("gameplay_start"):
		cg.gameplay_start()


func _load_saved_state_deferred() -> void:
	var sm := get_node_or_null("/root/SaveManager")
	if sm and sm.has_method("load_game"):
		sm.load_game()
	if player:
		var cam := player.get_node_or_null("Camera2D") as Camera2D
		if cam:
			cam.reset_smoothing()
		_update_biome(true)
	var cg := get_node_or_null("/root/CrazyGamesManager")
	if cg and cg.has_method("gameplay_start"):
		cg.gameplay_start()


func _process(_delta: float) -> void:
	if player:
		_update_biome(false)


func _update_biome(force: bool) -> void:
	var tx := int(player.global_position.x / TILE_SIZE)
	var ty := int(player.global_position.y / TILE_SIZE)
	var next_biome: StringName = &"oakvale"
	if ty >= 52:
		next_biome = &"shadowfen"
	elif tx >= 84:
		next_biome = &"desert"
	elif tx >= 66:
		next_biome = &"darkwood"

	if force or next_biome != _current_biome:
		_current_biome = next_biome
		var bus := get_node_or_null("/root/EventBus")
		if bus and bus.has_signal("on_biome_changed"):
			bus.on_biome_changed.emit(_current_biome)
