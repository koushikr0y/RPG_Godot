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


func change_scene_to_file(scene_path: String, fade_duration: float = 0.25) -> void:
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

	if is_inside_tree() and get_tree():
		get_tree().change_scene_to_file(scene_path)
		await get_tree().process_frame

	var tw_out := create_tween()
	tw_out.tween_property(_fade_rect, "color:a", 0.0, fade_duration)
	await tw_out.finished
	if is_instance_valid(_fade_rect):
		_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_is_transitioning = false
