extends CharacterBody2D
## Peaceful Oakvale town/farm ambient creature that gently wanders near its home tether.

@export var sprite_sheet: Texture2D
@export var move_speed: float = 16.0
@export var wander_radius: float = 32.0
@export var hop_amplitude: float = 1.6

@onready var anim_sprite: AnimatedSprite2D = $AnimSprite

var _home_pos: Vector2 = Vector2.ZERO
var _move_dir: Vector2 = Vector2.ZERO
var _state_timer: float = 1.0
var _moving: bool = false
var _hop_phase: float = 0.0


func _ready() -> void:
	_home_pos = position
	_build_sprite_frames()
	_pick_next_state(true)


func _build_sprite_frames() -> void:
	if anim_sprite == null or sprite_sheet == null:
		return
	var sf := SpriteFrames.new()
	sf.set_animation_speed(&"default", 3.5)
	sf.set_animation_loop(&"default", true)
	var cols := maxi(1, int(sprite_sheet.get_width()) / 16)
	var row_h := mini(16, int(sprite_sheet.get_height()))
	for i in cols:
		var at := AtlasTexture.new()
		at.atlas = sprite_sheet
		at.region = Rect2(i * 16, 0, 16, row_h)
		sf.add_frame(&"default", at)
	anim_sprite.sprite_frames = sf
	anim_sprite.play(&"default")


func _physics_process(delta: float) -> void:
	_state_timer -= delta
	if _state_timer <= 0.0:
		_pick_next_state(false)

	if _moving:
		if position.distance_to(_home_pos) > wander_radius:
			_move_dir = (_home_pos - position).normalized()
		velocity = _move_dir * move_speed
		move_and_slide()
		if absf(_move_dir.x) > 0.08 and anim_sprite:
			anim_sprite.flip_h = _move_dir.x < 0.0
		_hop_phase += delta * 10.0
		if anim_sprite:
			anim_sprite.position.y = -6.0 - absf(sin(_hop_phase)) * hop_amplitude
	else:
		velocity = Vector2.ZERO
		if anim_sprite:
			anim_sprite.position.y = -6.0


func _pick_next_state(initial: bool) -> void:
	_moving = false if initial else not _moving
	if _moving:
		var to_home := _home_pos - position
		if to_home.length() > wander_radius * 0.75:
			_move_dir = to_home.normalized()
		else:
			var ang := randf() * TAU
			_move_dir = Vector2(cos(ang), sin(ang))
		_state_timer = randf_range(0.8, 1.8)
		_hop_phase = 0.0
	else:
		_state_timer = randf_range(1.2, 3.0)
