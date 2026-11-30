class_name EnemyData
extends Resource
## Data-driven enemy/boss configuration for stats, AI ranges, rewards, and sprite sheets.

@export var id: StringName = &"slime"
@export var display_name: String = "Slime"
@export var max_health: float = 20.0
@export var damage: float = 3.0
@export var move_speed: float = 34.0
@export var aggro_range: float = 96.0
@export var attack_range: float = 18.0
@export var leash_range: float = 180.0
@export var attack_cooldown: float = 1.25
@export var exp_reward: float = 25.0
@export var gold_min: int = 8
@export var gold_max: int = 15
@export var loot_items: Array[ItemData] = []
@export var loot_chances: Array[float] = []
@export var sprite_sheet: Texture2D
@export var boss_walk_sheet: Texture2D
@export var boss_hit_sheet: Texture2D
@export var frame_size: Vector2i = Vector2i(16, 16)
@export var is_boss: bool = false
@export var respawn_delay: float = 35.0
