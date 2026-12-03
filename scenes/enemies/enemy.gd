extends CharacterBody2D
class_name Enemy
## Data-driven RPG enemy/boss with FSM-style AI states (Idle, Chase, Attack, Hurt, Dead),
## overhead HP bar, loot/gold drops, QuestManager kill tracking, and optional respawn.

enum AIState { IDLE, CHASE, ATTACK, HURT, DEAD }

const EnemyDataRes := preload("res://resources/enemies/enemy_data.gd")
const FLOATING_TEXT_SCENE := preload("res://scenes/fx/floating_text.tscn")
const LOOT_PICKUP_SCENE := preload("res://scenes/world/loot_pickup.tscn")
const PROJECTILE_SCENE := preload("res://scenes/fx/enemy_projectile.tscn")

@export var enemy_data: EnemyDataRes

@onready var shadow: Sprite2D = $Shadow
@onready var anim_sprite: AnimatedSprite2D = $AnimSprite
@onready var body_shape: CollisionShape2D = $CollisionShape2D
@onready var health_component: HealthComponent = $HealthComponent
@onready var hp_bar: TextureProgressBar = $HpBar

var state: AIState = AIState.IDLE
var spawn_position: Vector2 = Vector2.ZERO
var _target_player: Node2D = null
var _attack_timer: float = 0.0
var _hurt_timer: float = 0.0
var _knockback_vel: Vector2 = Vector2.ZERO
var _wander_dir: Vector2 = Vector2.ZERO
var _wander_timer: float = 0.0
var _boss_started: bool = false
var _attack_count: int = 0
var _attack_winding: bool = false
var _last_dir: String = "down"
var _returning_home: bool = false
var _dir_lock_timer: float = 0.0
var _chase_stuck_timer: float = 0.0
var _prev_player_dist: float = INF
var defeated_once: bool = false


func _ready() -> void:
	collision_layer = 4 # Layer 3: Enemy
	collision_mask = 1  # Layer 1: World
	add_to_group("enemies")
	spawn_position = global_position

	if enemy_data == null:
		return

	_configure_visuals_and_shape()
	if health_component:
		health_component.setup(enemy_data.max_health)
		if not health_component.on_health_changed.is_connected(_on_health_changed):
			health_component.on_health_changed.connect(_on_health_changed)
		if not health_component.on_dead.is_connected(_on_dead):
			health_component.on_dead.connect(_on_dead)
	_sync_hp_bar(enemy_data.max_health, enemy_data.max_health)

	# Restore defeated state for unique bosses if already cleared
	var qm := get_node_or_null("/root/QuestManager")
	if enemy_data.respawn_delay <= 0.0 and qm and qm.has_method("is_boss_defeated"):
		if qm.is_boss_defeated(String(enemy_data.id)):
			queue_free()


func _physics_process(delta: float) -> void:
	if enemy_data == null or state == AIState.DEAD:
		return

	if _attack_timer > 0.0:
		_attack_timer = maxf(0.0, _attack_timer - delta)
	if _dir_lock_timer > 0.0:
		_dir_lock_timer = maxf(0.0, _dir_lock_timer - delta)

	match state:
		AIState.HURT:
			_hurt_timer -= delta
			velocity = _knockback_vel
			move_and_slide()
			_knockback_vel = _knockback_vel.move_toward(Vector2.ZERO, 520.0 * delta)
			if _hurt_timer <= 0.0:
				state = AIState.CHASE if _can_aggro() else AIState.IDLE
		AIState.IDLE:
			_process_idle(delta)
		AIState.CHASE:
			_process_chase(delta)
		AIState.ATTACK:
			velocity = Vector2.ZERO


func take_damage(amount: float, knockback: Vector2 = Vector2.ZERO, is_crit: bool = false, attacker: Node = null) -> void:
	if enemy_data == null or state == AIState.DEAD or health_component == null:
		return
	if attacker is Node2D:
		_target_player = attacker as Node2D
	_ensure_boss_started()

	health_component.take_damage(amount)
	_spawn_floating_text(
		("CRIT! %d" % roundi(amount)) if is_crit else str(roundi(amount)),
		Color(1.0, 0.86, 0.25, 1.0) if is_crit else Color(1.0, 0.96, 0.88, 1.0),
		is_crit
	)

	if health_component.curr_health > 0.0:
		_knockback_vel = knockback * (0.45 if enemy_data.is_boss else 1.0)
		if not _attack_winding:
			_hurt_timer = 0.16
			state = AIState.HURT
		_flash_hit()


func _process_idle(delta: float) -> void:
	var dist_home := global_position.distance_to(spawn_position)
	if _returning_home:
		if dist_home <= 6.0:
			_returning_home = false
			_wander_dir = Vector2.ZERO
			_wander_timer = randf_range(1.0, 2.0)
			velocity = Vector2.ZERO
			_play_dir_anim("idle", Vector2.ZERO)
			return
		var home_dir := (spawn_position - global_position) / maxf(dist_home, 0.001)
		velocity = home_dir * (enemy_data.move_speed * 0.65)
		_play_dir_anim("walk", home_dir)
		move_and_slide()
		if is_on_wall():
			_returning_home = false
			_wander_dir = Vector2.ZERO
			_wander_timer = 1.2
		return

	if _can_aggro():
		_ensure_boss_started()
		_chase_stuck_timer = 0.0
		_prev_player_dist = INF
		state = AIState.CHASE
		return

	if dist_home > 36.0:
		_returning_home = true
		return

	_wander_timer -= delta
	if _wander_timer <= 0.0:
		_wander_timer = randf_range(1.4, 2.8)
		if randf() < 0.55:
			_wander_dir = Vector2.ZERO
		else:
			var angle := randf() * TAU
			_wander_dir = Vector2.from_angle(angle)

	velocity = _wander_dir * (enemy_data.move_speed * 0.35)
	if velocity.length_squared() > 4.0:
		_play_dir_anim("walk", _wander_dir)
		move_and_slide()
		if is_on_wall():
			_wander_dir = Vector2.ZERO
			_wander_timer = randf_range(0.8, 1.6)
			velocity = Vector2.ZERO
	else:
		velocity = Vector2.ZERO
		_play_dir_anim("idle", Vector2.ZERO)


func _process_chase(delta: float) -> void:
	if not _is_player_valid():
		state = AIState.IDLE
		return

	if global_position.distance_to(spawn_position) > enemy_data.leash_range:
		_target_player = null
		_returning_home = true
		state = AIState.IDLE
		if health_component and not enemy_data.is_boss:
			health_component.setup(enemy_data.max_health)
			_sync_hp_bar(enemy_data.max_health, enemy_data.max_health)
		return

	var to_player := _target_player.global_position - global_position
	var dist := to_player.length()
	if dist <= enemy_data.attack_range:
		_chase_stuck_timer = 0.0
		_prev_player_dist = dist
		if _attack_timer <= 0.0 and not _attack_winding:
			_perform_attack()
		else:
			_play_dir_anim("idle", to_player)
		return

	var speed_mult := 1.2 if (enemy_data.is_boss and _is_enraged()) else 1.0
	var dir := to_player / maxf(dist, 0.001)
	velocity = dir * enemy_data.move_speed * speed_mult
	_play_dir_anim("walk", dir)
	move_and_slide()

	if is_on_wall() and dist >= _prev_player_dist - 0.5:
		_chase_stuck_timer += delta
		if _chase_stuck_timer >= 1.2:
			_target_player = null
			_returning_home = true
			_chase_stuck_timer = 0.0
			state = AIState.IDLE
	else:
		_chase_stuck_timer = 0.0
	_prev_player_dist = dist


func _perform_attack() -> void:
	state = AIState.ATTACK
	_attack_winding = true
	_attack_count += 1
	velocity = Vector2.ZERO

	if anim_sprite:
		anim_sprite.modulate = Color(2.0, 0.35, 0.35, 1.0)
	await get_tree().create_timer(0.32).timeout
	if not is_inside_tree() or state == AIState.DEAD:
		_attack_winding = false
		return
	if anim_sprite:
		anim_sprite.modulate = _base_tint()

	if _is_player_valid():
		var dist := global_position.distance_to(_target_player.global_position)
		if dist <= enemy_data.attack_range + 10.0 and _target_player.has_method("receive_damage"):
			var kb := (_target_player.global_position - global_position).normalized() * 125.0
			_target_player.receive_damage(enemy_data.damage, kb)

	# Boss Phase 2: radial 4-way energy orb burst every 2nd attack
	if enemy_data.is_boss and _is_enraged() and (_attack_count % 2 == 0):
		_fire_boss_orb_burst()

	_attack_timer = enemy_data.attack_cooldown * (0.8 if _is_enraged() else 1.0)
	_attack_winding = false
	state = AIState.CHASE if _can_aggro() else AIState.IDLE


func _fire_boss_orb_burst() -> void:
	var parent := get_parent()
	if parent == null:
		return
	var base_angle := 0.0 if (_attack_count % 4 == 0) else (PI * 0.25)
	for i in 4:
		var ang := base_angle + float(i) * (PI * 0.5)
		var proj := PROJECTILE_SCENE.instantiate()
		proj.global_position = global_position + Vector2(0.0, -8.0)
		proj.set("direction", Vector2.from_angle(ang))
		proj.set("damage", maxf(4.0, roundf(enemy_data.damage * 0.75)))
		parent.add_child(proj)


func _on_health_changed(curr_hp: float) -> void:
	_sync_hp_bar(curr_hp, enemy_data.max_health)
	if enemy_data.is_boss:
		if anim_sprite:
			anim_sprite.modulate = _base_tint()
		var bus := get_node_or_null("/root/EventBus")
		if bus and bus.has_signal("on_boss_health_updated"):
			bus.on_boss_health_updated.emit(curr_hp, enemy_data.max_health)


func _on_dead() -> void:
	if state == AIState.DEAD:
		return
	state = AIState.DEAD
	defeated_once = true
	_attack_winding = false
	velocity = Vector2.ZERO
	if body_shape:
		body_shape.set_deferred("disabled", true)
	if hp_bar:
		hp_bar.visible = false
	if anim_sprite:
		anim_sprite.visible = false
	if shadow:
		shadow.visible = false

	var player := _find_player()
	var streak_mult: float = player.register_kill() if (player and player.has_method("register_kill")) else 1.0
	if player and player.has_method("add_exp"):
		var xp_gain := roundf(enemy_data.exp_reward * streak_mult)
		player.add_exp(xp_gain)
		if player.has_method("spawn_floating_text"):
			var xp_text := "+%d XP" % roundi(xp_gain)
			if streak_mult > 1.0:
				xp_text += " (x%.1f)" % streak_mult
			player.spawn_floating_text(xp_text, Color(0.75, 0.88, 1.0, 1.0), false)

	call_deferred("_drop_loot", streak_mult)

	var qm := get_node_or_null("/root/QuestManager")
	if qm:
		qm.record_enemy_kill(enemy_data.id, enemy_data.is_boss)
		if enemy_data.id == &"dojo_slime" and qm.is_quest_active(&"dojo_trial"):
			qm.complete_quest(&"dojo_trial")
			if player and player.has_method("apply_dojo_mastery"):
				player.apply_dojo_mastery(2.0)

	var bus := get_node_or_null("/root/EventBus")
	if bus:
		if bus.has_signal("on_enemy_defeated"):
			bus.on_enemy_defeated.emit(enemy_data.id, enemy_data.is_boss)
		if enemy_data.is_boss and bus.has_signal("on_boss_defeated"):
			bus.on_boss_defeated.emit(enemy_data.display_name)

	if enemy_data.respawn_delay > 0.0:
		_schedule_respawn()


func _schedule_respawn() -> void:
	await get_tree().create_timer(enemy_data.respawn_delay).timeout
	while is_inside_tree():
		var p := _find_player()
		if p == null or p.global_position.distance_to(spawn_position) > 210.0:
			break
		await get_tree().create_timer(5.0).timeout
	if not is_inside_tree():
		return
	global_position = spawn_position
	state = AIState.IDLE
	_target_player = null
	_attack_timer = 0.0
	if health_component:
		health_component.setup(enemy_data.max_health)
	_sync_hp_bar(enemy_data.max_health, enemy_data.max_health)
	if body_shape:
		body_shape.set_deferred("disabled", false)
	if anim_sprite:
		anim_sprite.visible = true
		anim_sprite.modulate = _base_tint()
	if shadow:
		shadow.visible = true


func _drop_loot(streak_mult: float = 1.0) -> void:
	var parent := get_parent()
	if parent == null:
		return
	var base_gold := randi_range(enemy_data.gold_min, enemy_data.gold_max)
	var gold := roundi(float(base_gold) * streak_mult) if base_gold > 0 else 0
	if gold > 0:
		var coin := LOOT_PICKUP_SCENE.instantiate()
		coin.global_position = global_position + Vector2(randf_range(-8.0, 8.0), randf_range(-4.0, 4.0))
		parent.add_child(coin)
		coin.configure(gold, null, 1)

	for i in mini(enemy_data.loot_items.size(), enemy_data.loot_chances.size()):
		var item := enemy_data.loot_items[i]
		var chance := float(enemy_data.loot_chances[i])
		if item and randf() <= chance:
			var drop := LOOT_PICKUP_SCENE.instantiate()
			drop.global_position = global_position + Vector2(randf_range(-10.0, 10.0), randf_range(-6.0, 6.0))
			parent.add_child(drop)
			drop.configure(0, item, 1)


func _configure_visuals_and_shape() -> void:
	if body_shape and body_shape.shape is CircleShape2D:
		var cs := body_shape.shape.duplicate() as CircleShape2D
		cs.radius = 16.0 if enemy_data.is_boss else 7.0
		body_shape.shape = cs
		body_shape.position = Vector2(0.0, -14.0 if enemy_data.is_boss else -6.0)

	if shadow:
		shadow.scale = Vector2(2.6, 1.9) if enemy_data.is_boss else Vector2(1.3, 1.0)

	if hp_bar:
		hp_bar.position = Vector2(-18.0, -(float(enemy_data.frame_size.y) * 0.9 + 4.0)) if enemy_data.is_boss else Vector2(-9.0, -18.0)
		hp_bar.scale = Vector2(2.0, 1.4) if enemy_data.is_boss else Vector2(1.0, 1.0)

	if anim_sprite == null or enemy_data.sprite_sheet == null:
		return

	var sf := SpriteFrames.new()
	if enemy_data.is_boss:
		var idle_frames := maxi(1, int(enemy_data.sprite_sheet.get_width() / enemy_data.frame_size.x))
		_add_strip_anim(sf, &"idle_down", enemy_data.sprite_sheet, enemy_data.frame_size, idle_frames, 6.0)
		var walk_tex := enemy_data.boss_walk_sheet if enemy_data.boss_walk_sheet else enemy_data.sprite_sheet
		var walk_frames := maxi(1, int(walk_tex.get_width() / enemy_data.frame_size.x))
		_add_strip_anim(sf, &"walk_down", walk_tex, enemy_data.frame_size, walk_frames, 7.0)
		anim_sprite.position = Vector2(0.0, -float(enemy_data.frame_size.y) * 0.4)
	else:
		var fs := enemy_data.frame_size
		var dir_cols := { "down": 0, "up": 1, "left": 2, "right": 3 }
		var cols := maxi(1, int(enemy_data.sprite_sheet.get_width() / fs.x))
		var rows := maxi(1, int(enemy_data.sprite_sheet.get_height() / fs.y))
		for dname: String in dir_cols:
			var col := mini(int(dir_cols[dname]), cols - 1)
			var idle_name := StringName("idle_%s" % dname)
			var walk_name := StringName("walk_%s" % dname)
			sf.add_animation(idle_name)
			sf.set_animation_speed(idle_name, 3.0)
			sf.set_animation_loop(idle_name, true)
			var idle_at := AtlasTexture.new()
			idle_at.atlas = enemy_data.sprite_sheet
			idle_at.region = Rect2(col * fs.x, 0, fs.x, fs.y)
			sf.add_frame(idle_name, idle_at)

			sf.add_animation(walk_name)
			sf.set_animation_speed(walk_name, 6.0)
			sf.set_animation_loop(walk_name, true)
			for r in rows:
				var at := AtlasTexture.new()
				at.atlas = enemy_data.sprite_sheet
				at.region = Rect2(col * fs.x, r * fs.y, fs.x, fs.y)
				sf.add_frame(walk_name, at)
		anim_sprite.position = Vector2(0.0, -8.0)

	anim_sprite.sprite_frames = sf
	anim_sprite.play(&"idle_down")


func _add_strip_anim(sf: SpriteFrames, anim_name: StringName, tex: Texture2D, fs: Vector2i, frames: int, fps: float) -> void:
	sf.add_animation(anim_name)
	sf.set_animation_speed(anim_name, fps)
	sf.set_animation_loop(anim_name, true)
	for i in frames:
		var at := AtlasTexture.new()
		at.atlas = tex
		at.region = Rect2(i * fs.x, 0, fs.x, fs.y)
		sf.add_frame(anim_name, at)


func _play_dir_anim(prefix: String, dir: Vector2) -> void:
	if anim_sprite == null or anim_sprite.sprite_frames == null:
		return
	if enemy_data.is_boss:
		var b_anim := StringName("%s_down" % prefix)
		if anim_sprite.sprite_frames.has_animation(b_anim) and anim_sprite.animation != b_anim:
			anim_sprite.play(b_anim)
		return
	if dir.length_squared() > 0.01 and _dir_lock_timer <= 0.0:
		var ax := absf(dir.x)
		var ay := absf(dir.y)
		var new_dir := _last_dir
		if ax > ay * 1.25:
			new_dir = "right" if dir.x > 0.0 else "left"
		elif ay > ax * 1.25:
			new_dir = "down" if dir.y > 0.0 else "up"
		if new_dir != _last_dir:
			_last_dir = new_dir
			_dir_lock_timer = 0.14
	var anim_name := StringName("%s_%s" % [prefix, _last_dir])
	if anim_sprite.sprite_frames.has_animation(anim_name) and anim_sprite.animation != anim_name:
		anim_sprite.play(anim_name)


func _sync_hp_bar(curr_hp: float, max_hp: float) -> void:
	if hp_bar == null:
		return
	hp_bar.max_value = maxf(1.0, max_hp)
	hp_bar.value = clampf(curr_hp, 0.0, max_hp)
	hp_bar.visible = enemy_data.is_boss or curr_hp < max_hp


func _flash_hit() -> void:
	if anim_sprite == null:
		return
	anim_sprite.modulate = Color(1.6, 0.45, 0.45, 1.0)
	var tw := create_tween()
	tw.tween_property(anim_sprite, "modulate", _base_tint(), 0.16)


func _base_tint() -> Color:
	if enemy_data and enemy_data.is_boss and _is_enraged():
		return Color(1.15, 0.72, 0.72, 1.0)
	return Color(1.0, 1.0, 1.0, 1.0)


func _is_enraged() -> bool:
	return enemy_data != null and health_component != null and health_component.curr_health <= enemy_data.max_health * 0.5


func _ensure_boss_started() -> void:
	if enemy_data and enemy_data.is_boss and not _boss_started and health_component:
		_boss_started = true
		var bus := get_node_or_null("/root/EventBus")
		if bus and bus.has_signal("on_boss_encounter_started"):
			bus.on_boss_encounter_started.emit(enemy_data.display_name, health_component.curr_health, enemy_data.max_health)


func _can_aggro() -> bool:
	var p := _find_player()
	if p == null:
		return false
	_target_player = p
	return global_position.distance_to(p.global_position) <= enemy_data.aggro_range


func _is_player_valid() -> bool:
	return is_instance_valid(_target_player) and not bool(_target_player.get("is_dead")) and not bool(_target_player.get("input_locked"))


func _find_player() -> Node2D:
	if is_instance_valid(_target_player) and _is_player_valid():
		return _target_player
	if get_tree() == null:
		return null
	var p := get_tree().get_first_node_in_group("player") as Node2D
	if p and not bool(p.get("is_dead")) and not bool(p.get("input_locked")):
		return p
	return null


func _spawn_floating_text(text: String, color: Color, is_crit: bool) -> void:
	var parent := get_parent()
	if parent == null:
		return
	var ft := FLOATING_TEXT_SCENE.instantiate()
	ft.global_position = global_position + Vector2(0.0, -22.0 if enemy_data.is_boss else -14.0)
	parent.add_child(ft)
	ft.setup(text, color, is_crit)
