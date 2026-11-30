extends Area2D
## Player spell projectile colliding with World (Layer 1) or Enemies (Layer 3).

const AOE_FX_SCRIPT := preload("res://scenes/fx/aoe_burst_fx.gd")
const IMPACT_TEX := preload("res://Sprites/FX/Smoke/SmokeCircular/SpriteSheet.png")

@export var speed: float = 175.0
@export var damage: float = 14.0
@export var knockback_strength: float = 140.0
@export var max_lifetime: float = 1.6

var direction: Vector2 = Vector2.DOWN
var is_crit: bool = false
var attacker: Node = null
var _age: float = 0.0
var _hit_done: bool = false

@onready var anim_sprite: AnimatedSprite2D = $AnimSprite


func _ready() -> void:
	collision_layer = 0
	collision_mask = 5 # World (1) + Enemy (4)
	body_entered.connect(_on_body_entered)


func configure(tex: Texture2D, dir: Vector2, dmg: float, kb: float, spd: float, crit: bool, owner_node: Node, tint: Color = Color(1, 1, 1, 1)) -> void:
	direction = dir.normalized() if dir != Vector2.ZERO else Vector2.DOWN
	damage = dmg
	knockback_strength = kb
	speed = spd
	is_crit = crit
	attacker = owner_node
	rotation = direction.angle()
	if anim_sprite and tex:
		var sf := SpriteFrames.new()
		sf.set_animation_speed(&"default", 12.0)
		sf.set_animation_loop(&"default", true)
		var frames := maxi(1, int(tex.get_width() / 16))
		for i in frames:
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2(i * 16, 0, 16, 16)
			sf.add_frame(&"default", at)
		anim_sprite.sprite_frames = sf
		anim_sprite.modulate = tint
		anim_sprite.play(&"default")


func _physics_process(delta: float) -> void:
	if _hit_done:
		return
	position += direction * speed * delta
	_age += delta
	if _age >= max_lifetime:
		queue_free()


func _on_body_entered(body: Node2D) -> void:
	if _hit_done or body == attacker:
		return
	if body.is_in_group("enemies") and body.has_method("take_damage"):
		_hit_done = true
		body.take_damage(damage, direction * knockback_strength, is_crit, attacker)
		_spawn_impact()
		queue_free()
	elif body is TileMapLayer or body is StaticBody2D:
		_hit_done = true
		_spawn_impact()
		queue_free()


func _spawn_impact() -> void:
	var parent := get_parent()
	if parent == null:
		return
	var fx := AnimatedSprite2D.new()
	fx.set_script(AOE_FX_SCRIPT)
	fx.global_position = global_position
	parent.call_deferred("add_child", fx)
	fx.call_deferred("play_strip", IMPACT_TEX, Vector2i(16, 14), 18.0, 0.9, Color(1, 1, 1, 0.9))
