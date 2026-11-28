extends CharacterBody2D
class_name Player

@export_group("Attributes")
@export var strength: int = 5
@export var dexterity: int = 5
@export var intelligence: int = 5

@export_group("Stats")
@export var max_health: float = 10.0
@export var max_mana: float = 10.0
@export var move_speed: float = 60.0
@export var damage: float = 5.0
@export var crit_chance: float = 0.0
@export var crit_damage: float = 0.0

@export_group("Exp")
@export var base_exp:float=100
@export var exp_multiplier: float=2


@onready var health_component: HealthComponent = $HealthComponent
@onready var inventory_component: InventoryComponent = get_node_or_null("InventoryComponent") as InventoryComponent
@onready var animated_sprite: AnimatedSprite2D = $AnimSprite
@onready var fsm: FSM = $FSM
@onready var enemy_area: Area2D = %EnemyAttackArea
@onready var weapon: Node2D = $Weapon

@onready var attack_positions: Dictionary = {
	"down": %Down,
	"up":%Up,
	"left":%Left,
	"right":%Right
}

var last_direction: String = "down"
var curr_mana: float
var curr_exp: float
var next_level_exp: float

var curr_level: int = 1
var curr_points: int = 0

var _base_captured := false
var _base_strength: int
var _base_dexterity: int
var _base_intelligence: int
var _base_max_health: float
var _base_max_mana: float
var _base_move_speed: float
var _base_damage: float
var _base_crit_chance: float
var _base_crit_damage: float


func _ready() -> void:
	add_to_group("player")
	_capture_base_stats()
	if health_component and not health_component.on_health_changed.is_connected(_on_health_changed):
		health_component.on_health_changed.connect(_on_health_changed)

func _process(delta: float) -> void:
	if fsm.curr_state: 
		fsm.curr_state.process_state(delta)
		
func is_moving() -> bool:
	var move_input = ["move_down","move_left","move_right","move_up"]
	for input in move_input:
		if Input.is_action_pressed(input):
			return true
	return false

func update_direction(input_vector: Vector2) -> void:
	if input_vector == Vector2.ZERO:
		return
		
	if(abs(input_vector.x) > abs(input_vector.y)):
		last_direction = "right" if input_vector.x > 0 else "left"
	else:
		last_direction = "down" if input_vector.y > 0 else "up"

func play_direction_anim(anim_name: String) -> void:
	animated_sprite.play("%s_%s" % [anim_name,last_direction])
	
func add_exp(value:float)->void:
	curr_exp+=value
	while curr_exp>=next_level_exp:
		level_up()
	
	EventBus.on_player_new_level.emit(curr_exp,next_level_exp)

func level_up()->void:
	curr_exp-=next_level_exp
	curr_level+=1
	curr_points+=4
	next_level_exp *= exp_multiplier
	EventBus.on_player_stats_updated.emit()

func setup()->void:
	_capture_base_stats()
	if inventory_component:
		inventory_component.setup(self)
	_recalculate_stats(true)
	reset_health()
	reset_mana()
	next_level_exp = base_exp
	EventBus.on_player_created.emit()
	EventBus.on_player_stats_updated.emit()


func refresh_equipment_stats() -> void:
	_recalculate_stats(false)
	EventBus.on_player_stats_updated.emit()


func allocate_attribute(attr: StringName) -> bool:
	if curr_points <= 0:
		return false
	match attr:
		&"strength":
			strength += 1
		&"dexterity":
			dexterity += 1
		&"intelligence":
			intelligence += 1
		_:
			return false
	curr_points -= 1
	_recalculate_stats(false)
	EventBus.on_player_stats_updated.emit()
	return true


func _capture_base_stats() -> void:
	if _base_captured:
		return
	_base_captured = true
	_base_strength = strength
	_base_dexterity = dexterity
	_base_intelligence = intelligence
	_base_max_health = max_health
	_base_max_mana = max_mana
	_base_move_speed = move_speed
	_base_damage = damage
	_base_crit_chance = crit_chance
	_base_crit_damage = crit_damage


func _recalculate_stats(initial: bool) -> void:
	var str_bonus := maxi(0, strength - _base_strength)
	var dex_bonus := maxi(0, dexterity - _base_dexterity)
	var int_bonus := maxi(0, intelligence - _base_intelligence)
	var gear := inventory_component.get_total_equipment_bonuses() if inventory_component else {}

	var prev_max_hp := max_health
	var prev_max_mp := max_mana

	max_health = _base_max_health + str_bonus * 2.0 + float(gear.get("health", 0.0))
	damage = _base_damage + str_bonus * 1.5 + float(gear.get("damage", 0.0))
	move_speed = _base_move_speed + dex_bonus * 5.0 + float(gear.get("speed", 0.0))
	crit_chance = _base_crit_chance + dex_bonus * 2.5 + float(gear.get("crit_chance", 0.0))
	max_mana = _base_max_mana + int_bonus * 2.0 + float(gear.get("mana", 0.0))
	crit_damage = _base_crit_damage + int_bonus * 10.0 + float(gear.get("crit_damage", 0.0))

	if not initial and health_component:
		var hp_gain := maxf(0.0, max_health - prev_max_hp)
		health_component.max_health = max_health
		health_component.curr_health = minf(max_health, health_component.curr_health + hp_gain)
		EventBus.on_player_health_updated.emit(health_component.curr_health, max_health)

		var mp_gain := maxf(0.0, max_mana - prev_max_mp)
		curr_mana = minf(max_mana, curr_mana + mp_gain)
		EventBus.on_player_mana_updated.emit(curr_mana, max_mana)

func reset_health()->void:
	health_component.setup(max_health)
	EventBus.on_player_health_updated.emit(max_health,max_health)


func _on_health_changed(curr_hp: float) -> void:
	EventBus.on_player_health_updated.emit(curr_hp, max_health)
	
func reset_mana()->void:
	curr_mana=max_mana
	EventBus.on_player_mana_updated.emit(max_mana,max_mana)
	
func use_mana(value: float)->void:
	curr_mana-=value
	curr_mana=max(curr_mana,0)
	EventBus.on_player_mana_updated.emit(curr_mana,max_mana)


func heal_health(value: float) -> bool:
	if health_component == null or value <= 0.0 or health_component.curr_health >= max_health:
		return false
	health_component.curr_health = minf(max_health, health_component.curr_health + value)
	EventBus.on_player_health_updated.emit(health_component.curr_health, max_health)
	return true


func restore_mana(value: float) -> bool:
	if value <= 0.0 or curr_mana >= max_mana:
		return false
	curr_mana = minf(max_mana, curr_mana + value)
	EventBus.on_player_mana_updated.emit(curr_mana, max_mana)
	return true
	
func enable_weapon_collision(value: bool)->void:
	enemy_area.monitoring=value
