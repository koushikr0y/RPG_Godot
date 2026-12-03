extends CharacterBody2D
class_name Player

const FLOATING_TEXT_SCENE := preload("res://scenes/fx/floating_text.tscn")
const UNARMED_WEAPON_TEX := preload("res://Sprites/Items/Weapons/Stick/Sprite.png")
const DASH_COOLDOWN := 0.65
const KILL_STREAK_WINDOW := 7.0

const DIR_VECTORS := {
	"down": Vector2.DOWN,
	"up": Vector2.UP,
	"left": Vector2.LEFT,
	"right": Vector2.RIGHT,
}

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
@onready var skill_manager: Node = get_node_or_null("SkillManager")
@onready var animated_sprite: AnimatedSprite2D = $AnimSprite
@onready var fsm: FSM = $FSM
@onready var enemy_area: Area2D = %EnemyAttackArea
@onready var weapon: Node2D = $Weapon
@onready var weapon_icon: Sprite2D = get_node_or_null("Weapon/Icon") as Sprite2D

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
var input_locked: bool = false
var is_dead: bool = false

var _hit_targets: Array[Node] = []
var _invuln_timer: float = 0.0
var _dash_cooldown_timer: float = 0.0
var _knockback_vel: Vector2 = Vector2.ZERO
var _death_seq: int = 0
var kill_streak: int = 0
var _kill_streak_timer: float = 0.0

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
	if health_component:
		if not health_component.on_health_changed.is_connected(_on_health_changed):
			health_component.on_health_changed.connect(_on_health_changed)
		if not health_component.on_dead.is_connected(_on_player_dead):
			health_component.on_dead.connect(_on_player_dead)
	if enemy_area:
		if not enemy_area.body_entered.is_connected(_on_enemy_area_entered):
			enemy_area.body_entered.connect(_on_enemy_area_entered)
		if not enemy_area.area_entered.is_connected(_on_enemy_area_entered):
			enemy_area.area_entered.connect(_on_enemy_area_entered)
	var bus := get_node_or_null("/root/EventBus")
	if bus and bus.has_signal("on_equipment_updated"):
		if not bus.on_equipment_updated.is_connected(_refresh_weapon_visual):
			bus.on_equipment_updated.connect(_refresh_weapon_visual)
	_refresh_weapon_visual()

func _process(delta: float) -> void:
	if _invuln_timer > 0.0:
		_invuln_timer = maxf(0.0, _invuln_timer - delta)
	if _dash_cooldown_timer > 0.0:
		_dash_cooldown_timer = maxf(0.0, _dash_cooldown_timer - delta)
	if _kill_streak_timer > 0.0:
		_kill_streak_timer = maxf(0.0, _kill_streak_timer - delta)
		if _kill_streak_timer == 0.0 and kill_streak > 0:
			kill_streak = 0
			var bus := get_node_or_null("/root/EventBus")
			if bus and bus.has_signal("on_kill_streak_changed"):
				bus.on_kill_streak_changed.emit(0, 1.0)
	if is_dead:
		return
	if fsm.curr_state:
		fsm.curr_state.process_state(delta)


func _physics_process(delta: float) -> void:
	if _knockback_vel.length_squared() > 4.0:
		velocity = _knockback_vel
		move_and_slide()
		_knockback_vel = _knockback_vel.move_toward(Vector2.ZERO, 600.0 * delta)
		
func get_move_input_vector() -> Vector2:
	var kb := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if kb != Vector2.ZERO:
		return kb
	var pm := get_node_or_null("/root/PlatformManager")
	if pm:
		var v: Variant = pm.get("virtual_move_vector")
		if v is Vector2 and (v as Vector2).length_squared() > 0.001:
			return v as Vector2
	return Vector2.ZERO


func is_moving() -> bool:
	return get_move_input_vector() != Vector2.ZERO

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
	next_level_exp = roundf(next_level_exp * (exp_multiplier if curr_level == 2 else 1.45))
	reset_health()
	reset_mana()
	spawn_floating_text("LEVEL UP!", Color(1.0, 0.88, 0.35, 1.0), true)
	EventBus.on_player_stats_updated.emit()

func setup()->void:
	_capture_base_stats()
	if inventory_component:
		inventory_component.setup(self)
	if skill_manager and skill_manager.has_method("setup"):
		skill_manager.setup(self)
	_recalculate_stats(true)
	_refresh_weapon_visual()
	reset_health()
	reset_mana()
	next_level_exp = base_exp
	EventBus.on_player_created.emit()
	EventBus.on_player_stats_updated.emit()


func refresh_equipment_stats() -> void:
	_recalculate_stats(false)
	_refresh_weapon_visual()
	EventBus.on_player_stats_updated.emit()


func _refresh_weapon_visual() -> void:
	if weapon_icon == null:
		return
	var sword_item: ItemData = null
	if inventory_component:
		sword_item = inventory_component.equipped.get(ItemData.EquipSlot.SWORD, null) as ItemData
	if sword_item and sword_item.icon:
		weapon_icon.texture = sword_item.icon
	else:
		weapon_icon.texture = UNARMED_WEAPON_TEX


func get_weapon_slash_tint() -> Color:
	var sword_item: ItemData = null
	if inventory_component:
		sword_item = inventory_component.equipped.get(ItemData.EquipSlot.SWORD, null) as ItemData
	if sword_item == null:
		return Color(0.88, 0.82, 0.72, 1.0)
	match sword_item.id:
		&"tengu_demonblade":
			return Color(0.96, 0.36, 0.56, 1.0)
		&"sunfire_blade":
			return Color(1.0, 0.72, 0.28, 1.0)
		&"katana_blade":
			return Color(0.58, 0.9, 1.0, 1.0)
		_:
			return Color(1.0, 1.0, 1.0, 1.0)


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
	var skill_bonus: Dictionary = skill_manager.get_passive_bonuses() if skill_manager and skill_manager.has_method("get_passive_bonuses") else {}

	var prev_max_hp := max_health
	var prev_max_mp := max_mana

	max_health = _base_max_health + str_bonus * 2.0 + float(gear.get("health", 0.0))
	damage = _base_damage + str_bonus * 1.5 + float(gear.get("damage", 0.0)) + float(skill_bonus.get("damage", 0.0))
	move_speed = _base_move_speed + dex_bonus * 5.0 + float(gear.get("speed", 0.0))
	crit_chance = _base_crit_chance + dex_bonus * 2.5 + float(gear.get("crit_chance", 0.0)) + float(skill_bonus.get("crit_chance", 0.0))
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


func grant_invulnerability(duration: float) -> void:
	_invuln_timer = maxf(_invuln_timer, duration)


func can_dash() -> bool:
	return not is_dead and not input_locked and _dash_cooldown_timer <= 0.0 and fsm != null and fsm.has_node("Dash")


func try_dash() -> bool:
	if not can_dash():
		return false
	_dash_cooldown_timer = DASH_COOLDOWN
	fsm.transition_to("Dash")
	return true


func register_kill() -> float:
	kill_streak += 1
	_kill_streak_timer = KILL_STREAK_WINDOW
	var mult := get_kill_streak_multiplier()
	var bus := get_node_or_null("/root/EventBus")
	if bus and bus.has_signal("on_kill_streak_changed"):
		bus.on_kill_streak_changed.emit(kill_streak, mult)
	if kill_streak >= 2:
		spawn_floating_text("%d HIT STREAK! (+%d%%)" % [kill_streak, roundi((mult - 1.0) * 100.0)], Color(1.0, 0.85, 0.3, 1.0), true)
	return mult


func get_kill_streak_multiplier() -> float:
	if kill_streak < 2:
		return 1.0
	return minf(1.5, 1.0 + float(kill_streak - 1) * 0.1)
	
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


func set_input_locked(locked: bool) -> void:
	input_locked = locked
	if locked:
		velocity = Vector2.ZERO
		if fsm and fsm.curr_state and fsm.curr_state.name == "Walk":
			fsm.transition_to("Idle")


func apply_shrine_blessing(hp_bonus: float, mp_bonus: float) -> void:
	_capture_base_stats()
	_base_max_health += hp_bonus
	_base_max_mana += mp_bonus
	_recalculate_stats(false)
	EventBus.on_player_stats_updated.emit()


func apply_dojo_mastery(dmg_bonus: float) -> void:
	_capture_base_stats()
	_base_damage += dmg_bonus
	_recalculate_stats(false)
	spawn_floating_text("+%d Base DMG!" % roundi(dmg_bonus), Color(1.0, 0.85, 0.35, 1.0), true)
	EventBus.on_player_stats_updated.emit()


func get_direction_vector() -> Vector2:
	return DIR_VECTORS.get(last_direction, Vector2.DOWN) as Vector2


func clear_swing_hits() -> void:
	_hit_targets.clear()


func check_overlapping_attack_targets() -> void:
	if enemy_area == null or not enemy_area.monitoring:
		return
	for body in enemy_area.get_overlapping_bodies():
		_on_enemy_area_entered(body)


func compute_attack_damage(multiplier: float = 1.0) -> Dictionary:
	var is_crit := (randf() * 100.0) < crit_chance
	var crit_mult := 1.5 + (crit_damage / 100.0) if is_crit else 1.0
	return {
		"amount": maxf(1.0, roundf(damage * multiplier * crit_mult)),
		"is_crit": is_crit,
	}


func receive_damage(amount: float, knockback: Vector2 = Vector2.ZERO) -> bool:
	if is_dead or _invuln_timer > 0.0 or health_component == null or health_component.curr_health <= 0.0:
		return false
	_invuln_timer = 0.55
	_knockback_vel = knockback
	health_component.take_damage(amount)
	spawn_floating_text("-%d" % roundi(amount), Color(1.0, 0.35, 0.35, 1.0), false)
	if animated_sprite:
		animated_sprite.modulate = Color(1.0, 0.35, 0.35, 1.0)
		var tw := create_tween()
		tw.tween_property(animated_sprite, "modulate", Color(1.0, 1.0, 1.0, 1.0), 0.22)
	return true


func respawn_at_checkpoint(target_pos: Vector2 = Vector2.ZERO) -> void:
	_death_seq += 1
	is_dead = false
	_invuln_timer = 1.0
	_knockback_vel = Vector2.ZERO
	var dest := target_pos
	if dest == Vector2.ZERO:
		var qm := get_node_or_null("/root/QuestManager")
		dest = qm.respawn_position if qm else Vector2(35.0 * 16.0 + 8.0, 29.0 * 16.0 + 8.0)
	global_position = dest
	reset_health()
	reset_mana()
	set_input_locked(false)
	if animated_sprite:
		animated_sprite.modulate = Color(1.0, 1.0, 1.0, 1.0)
	if fsm:
		fsm.transition_to("Idle")
	EventBus.on_player_respawned.emit()

	var cur_scene := get_tree().current_scene if get_tree() else null
	if cur_scene and cur_scene.scene_file_path != "" and cur_scene.scene_file_path != "res://scenes/town/town.tscn":
		var st := get_node_or_null("/root/SceneTransition")
		if st and st.has_method("travel_to_scene"):
			st.travel_to_scene("res://scenes/town/town.tscn", self, dest)


func spawn_floating_text(text: String, color: Color = Color(1.0, 0.96, 0.88, 1.0), is_crit: bool = false) -> void:
	var parent := get_parent()
	if parent == null:
		return
	var ft := FLOATING_TEXT_SCENE.instantiate()
	ft.global_position = global_position + Vector2(0.0, -18.0)
	parent.add_child(ft)
	ft.setup(text, color, is_crit)


func _on_enemy_area_entered(target: Node) -> void:
	if target == null or target == self or target in _hit_targets:
		return
	if not target.has_method("take_damage"):
		return
	_hit_targets.append(target)
	var hit := compute_attack_damage(1.0)
	var kb := get_direction_vector() * 135.0
	target.take_damage(float(hit["amount"]), kb, bool(hit["is_crit"]), self)


func _on_player_dead() -> void:
	if is_dead:
		return
	is_dead = true
	_death_seq += 1
	var my_seq := _death_seq
	set_input_locked(true)
	enable_weapon_collision(false)
	EventBus.on_player_died.emit()
	await get_tree().create_timer(1.5).timeout
	if is_inside_tree() and is_dead and my_seq == _death_seq:
		respawn_at_checkpoint()
