extends Node
## Handles smooth screen fades, scene transitions, and transient player/spawn state
## across Title Screen, Intro Cinematic, Town overworld, and Dungeon interiors.

const FADE_LAYER_INDEX := 100

var load_save_on_town_enter: bool = false
var story_replay_only: bool = false
var return_to_town_pos: Vector2 = Vector2.ZERO
var cached_player_state: Dictionary = {}

var _fade_layer: CanvasLayer = null
var _fade_rect: ColorRect = null
var _is_transitioning: bool = false


func _ready() -> void:
	_fade_layer = CanvasLayer.new()
	_fade_layer.layer = FADE_LAYER_INDEX
	add_child(_fade_layer)

	_fade_rect = ColorRect.new()
	_fade_rect.color = Color(0.05, 0.03, 0.02, 0.0)
	_fade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_layer.add_child(_fade_rect)


func reset_fade() -> void:
	_is_transitioning = false
	if is_instance_valid(_fade_rect):
		_fade_rect.color.a = 0.0
		_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE


func change_scene_to_file(scene_path: String, fade_duration: float = 0.18) -> void:
	if _is_transitioning or get_tree() == null:
		return
	if DisplayServer.get_name() == "headless" or fade_duration <= 0.0 or _fade_rect == null:
		get_tree().change_scene_to_file(scene_path)
		return

	_is_transitioning = true
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	var tw_in := create_tween()
	tw_in.tween_property(_fade_rect, "color:a", 1.0, fade_duration)
	await tw_in.finished

	var change_err := OK
	if is_inside_tree() and get_tree():
		change_err = get_tree().change_scene_to_file(scene_path)
		await get_tree().process_frame
	if is_instance_valid(_fade_rect):
		_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if change_err != OK:
		reset_fade()
		push_error("SceneTransition failed to load: %s (err %d)" % [scene_path, change_err])
		return

	var tw_out := create_tween()
	tw_out.tween_property(_fade_rect, "color:a", 0.0, fade_duration)
	await tw_out.finished
	_is_transitioning = false


func travel_to_scene(scene_path: String, player: Node, next_town_return_pos: Vector2 = Vector2.ZERO) -> void:
	if _is_transitioning or scene_path.is_empty():
		return
	var save_mgr := get_node_or_null("/root/SaveManager")
	if player and save_mgr and save_mgr.has_method("export_player_snapshot"):
		cached_player_state = save_mgr.export_player_snapshot(player)
	if next_town_return_pos != Vector2.ZERO:
		return_to_town_pos = next_town_return_pos
	await change_scene_to_file(scene_path, 0.25)


func restore_player_if_cached(player: Node, consume_town_return_pos: bool = false) -> bool:
	if player == null or cached_player_state.is_empty():
		return false
	var save_mgr := get_node_or_null("/root/SaveManager")
	if save_mgr == null or not save_mgr.has_method("apply_player_snapshot"):
		return false
	var snapshot := cached_player_state.duplicate(true)
	cached_player_state.clear()
	save_mgr.apply_player_snapshot(player, snapshot, false)
	if consume_town_return_pos and return_to_town_pos != Vector2.ZERO:
		player.global_position = return_to_town_pos
		return_to_town_pos = Vector2.ZERO
	return true
