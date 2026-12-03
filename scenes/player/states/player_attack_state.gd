extends PlayerState
class_name PlayerStateAttack

const SLASH_FX_SCENE := preload("res://scenes/fx/slash_fx.tscn")

var weapon_rotations: Dictionary = {
	"down":180.0,
	"up":0,
	"left":-90,
	"right":90
}

func enter_state() -> void:
	player.clear_swing_hits()
	player.play_direction_anim("attack")
	position_weapon()
	_spawn_slash_fx()
	if not player.animated_sprite.animation_finished.is_connected(_on_animation_finished):
		player.animated_sprite.animation_finished.connect(_on_animation_finished)

func exit_state() -> void:
	player.enable_weapon_collision(false)
	player.weapon.hide()
	if player.animated_sprite.animation_finished.is_connected(_on_animation_finished):
		player.animated_sprite.animation_finished.disconnect(_on_animation_finished)

func process_state(_delta: float) -> void:
	if player and Input.is_action_just_pressed("dash") and player.try_dash():
		return
	player.check_overlapping_attack_targets()

func position_weapon() -> void:
	var direction_key: String = player.last_direction
	var marker: Marker2D = player.attack_positions[direction_key]
	player.weapon.global_position=marker.global_position
	player.weapon.rotation_degrees=weapon_rotations[direction_key]
	player.weapon.show()
	player.enable_weapon_collision(true)

func _spawn_slash_fx() -> void:
	var parent := player.get_parent()
	if parent == null:
		return
	var fx := SLASH_FX_SCENE.instantiate() as AnimatedSprite2D
	fx.global_position = player.weapon.global_position + player.get_direction_vector() * 6.0
	fx.rotation_degrees = float(weapon_rotations[player.last_direction])
	if player.has_method("get_weapon_slash_tint"):
		fx.modulate = player.get_weapon_slash_tint()
	parent.add_child(fx)

func _on_animation_finished()->void:
	player.enable_weapon_collision(false)
	player.weapon.hide()
	fsm.transition_to("Idle")
