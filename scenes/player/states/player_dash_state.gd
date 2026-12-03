extends PlayerState
class_name PlayerStateDash
## Active dodge-dash state triggered by Shift ("dash"). Grants brief i-frames,
## a burst of movement speed, and fading afterimage ghosts.

const DASH_DURATION := 0.18
const DASH_IFRAMES := 0.22
const MIN_DASH_SPEED := 210.0

var _dash_timer: float = 0.0
var _ghost_timer: float = 0.0
var _dash_dir: Vector2 = Vector2.DOWN


func enter_state() -> void:
	var input_vec := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if input_vec != Vector2.ZERO:
		_dash_dir = input_vec.normalized()
		player.update_direction(_dash_dir)
	else:
		_dash_dir = player.get_direction_vector().normalized()

	_dash_timer = DASH_DURATION
	_ghost_timer = 0.0

	if player.has_method("grant_invulnerability"):
		player.grant_invulnerability(DASH_IFRAMES)
	player.play_direction_anim("walk")
	_spawn_ghost()


func exit_state() -> void:
	if player:
		player.velocity = Vector2.ZERO


func process_state(delta: float) -> void:
	if player == null or player.input_locked or player.is_dead:
		fsm.transition_to("Idle")
		return

	_dash_timer -= delta
	_ghost_timer += delta
	if _ghost_timer >= 0.06:
		_ghost_timer = 0.0
		_spawn_ghost()

	var burst_speed := maxf(MIN_DASH_SPEED, player.move_speed * 2.9)
	player.velocity = _dash_dir * burst_speed
	player.move_and_slide()

	if _dash_timer <= 0.0:
		fsm.transition_to("Walk" if player.is_moving() else "Idle")


func _spawn_ghost() -> void:
	if player == null or player.animated_sprite == null or player.get_parent() == null:
		return
	var sf := player.animated_sprite.sprite_frames
	if sf == null:
		return
	var anim_name := player.animated_sprite.animation
	if not sf.has_animation(anim_name):
		return
	var frame_idx := player.animated_sprite.frame
	var tex := sf.get_frame_texture(anim_name, frame_idx)
	if tex == null:
		return

	var ghost := Sprite2D.new()
	ghost.texture = tex
	ghost.global_position = player.animated_sprite.global_position
	ghost.z_index = player.z_index - 1
	ghost.modulate = Color(0.7, 0.9, 1.0, 0.55)
	player.get_parent().add_child(ghost)
	var tw := ghost.create_tween()
	tw.tween_property(ghost, "modulate:a", 0.0, 0.18)
	tw.tween_callback(ghost.queue_free)
