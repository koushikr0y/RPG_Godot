extends Node2D
## Lightweight pixel-art ambient particle pool (drifting leaves, magic spores,
## desert sparks, citadel ash, or chimney smoke) with zero GPU shader dependencies.

@export_enum("leaf", "spore", "spark", "ash", "smoke") var effect_kind: String = "leaf"
@export var area_size: Vector2 = Vector2(360.0, 240.0)
@export var particle_count: int = 16

const PRESETS := {
	"leaf": {
		"tex": "res://Sprites/FX/Particle/Leaf.png",
		"frames": 6,
		"fw": 12,
		"fh": 7,
		"vel": Vector2(10.0, 14.0),
		"tint": Color(0.86, 0.98, 0.72, 0.78),
		"scale": 0.85,
	},
	"spore": {
		"tex": "res://Sprites/FX/Particle/Spark.png",
		"frames": 7,
		"fw": 10,
		"fh": 8,
		"vel": Vector2(4.0, -7.0),
		"tint": Color(0.62, 0.96, 0.72, 0.72),
		"scale": 0.7,
	},
	"spark": {
		"tex": "res://Sprites/FX/Particle/Spark.png",
		"frames": 7,
		"fw": 10,
		"fh": 8,
		"vel": Vector2(14.0, -5.0),
		"tint": Color(1.0, 0.84, 0.42, 0.75),
		"scale": 0.72,
	},
	"ash": {
		"tex": "res://Sprites/FX/Particle/Fire.png",
		"frames": 8,
		"fw": 12,
		"fh": 12,
		"vel": Vector2(-5.0, -12.0),
		"tint": Color(0.95, 0.42, 0.35, 0.76),
		"scale": 0.7,
	},
	"smoke": {
		"tex": "res://Sprites/FX/Smoke/Smoke/SpriteSheet.png",
		"frames": 6,
		"fw": 32,
		"fh": 32,
		"vel": Vector2(3.0, -11.0),
		"tint": Color(0.92, 0.9, 0.88, 0.34),
		"scale": 0.42,
	},
}

var _particles: Array[Dictionary] = []
var _preset: Dictionary = {}
var _time: float = 0.0


func _ready() -> void:
	z_index = 12
	_preset = PRESETS.get(effect_kind, PRESETS["leaf"])
	var tex := load(str(_preset["tex"])) as Texture2D
	if tex == null:
		return
	var frames: int = int(_preset["frames"])
	var fw: int = int(_preset["fw"])
	var fh: int = int(_preset["fh"])
	var sc: float = float(_preset["scale"])

	for i in particle_count:
		var sp := Sprite2D.new()
		var at := AtlasTexture.new()
		at.atlas = tex
		at.region = Rect2((i % frames) * fw, 0, fw, fh)
		sp.texture = at
		sp.scale = Vector2(sc, sc)
		sp.modulate = _preset["tint"]
		add_child(sp)
		var life := randf_range(0.0, 4.0)
		_particles.append({
			"node": sp,
			"pos": _random_pos(),
			"phase": randf_range(0.0, TAU),
			"life": life,
			"max_life": randf_range(3.2, 5.8),
			"speed_mult": randf_range(0.75, 1.25),
		})


func _process(delta: float) -> void:
	if _particles.is_empty():
		return
	_time += delta
	var base_vel: Vector2 = _preset["vel"]
	var base_alpha: float = (_preset["tint"] as Color).a

	for p: Dictionary in _particles:
		var life := float(p["life"]) + delta
		var max_life := float(p["max_life"])
		if life >= max_life:
			life = 0.0
			p["pos"] = _random_pos()
		p["life"] = life

		var sway := Vector2(sin(_time * 2.1 + float(p["phase"])) * 7.0, 0.0)
		var pos: Vector2 = (p["pos"] as Vector2) + (base_vel * float(p["speed_mult"]) + sway) * delta
		p["pos"] = pos

		var sp := p["node"] as Sprite2D
		sp.position = pos
		var t := life / max_life
		var fade := sin(clampf(t, 0.0, 1.0) * PI)
		sp.modulate.a = base_alpha * fade


func _random_pos() -> Vector2:
	return Vector2(randf_range(-area_size.x * 0.5, area_size.x * 0.5), randf_range(-area_size.y * 0.5, area_size.y * 0.5))
