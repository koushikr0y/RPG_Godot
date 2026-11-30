extends Node
class_name SkillManager
## Manages skill unlocks (Lv. 1-7 + Elemental Seals), 4-slot hotbar bindings,
## mana spending, cooldowns, passive bonuses, and spell execution.

const SkillDataRef := preload("res://resources/skills/skill_data.gd")
const PROJECTILE_SCENE := preload("res://scenes/fx/skill_projectile.tscn")
const AOE_FX_SCRIPT := preload("res://scenes/fx/aoe_burst_fx.gd")

const TEX_CIRCULAR_SLASH := preload("res://Sprites/FX/SlashFx/CircularSlash/SpriteSheet.png")
const TEX_FIREBALL := preload("res://Sprites/FX/Projectile/Fireball.png")
const TEX_ENERGY_BALL := preload("res://Sprites/FX/Projectile/EnergyBall.png")
const TEX_CIRCLE_ORANGE := preload("res://Sprites/FX/Magic/Circle/SpriteSheetOrange.png")
const TEX_CIRCLE_WHITE := preload("res://Sprites/FX/Magic/Circle/SpriteSheetWhite.png")
const TEX_CIRCLE_SPARK := preload("res://Sprites/FX/Magic/Circle/SpriteSheetSpark2.png")
const TEX_SHIELD_BLUE := preload("res://Sprites/FX/Magic/Shield/SpriteSheetBlue.png")

var unlocked_skills: Dictionary = {}
var hotbar_bindings: Array[StringName] = []
var cooldowns: Dictionary = {}
var weapon_buff_timer: float = 0.0

var _player: Node2D = null
var _next_assign_slot: int = 1


func _ready() -> void:
	_init_defaults()
	var bus := get_node_or_null("/root/EventBus")
	if bus:
		if bus.has_signal("on_player_stats_updated"):
			bus.on_player_stats_updated.connect(_check_unlocks)
		if bus.has_signal("on_quest_updated"):
			bus.on_quest_updated.connect(_on_quest_updated)


func _process(delta: float) -> void:
	for sid: StringName in cooldowns.keys():
		var rem: float = float(cooldowns[sid]) - delta
		if rem <= 0.0:
			cooldowns.erase(sid)
		else:
			cooldowns[sid] = rem

	if weapon_buff_timer > 0.0:
		weapon_buff_timer = maxf(0.0, weapon_buff_timer - delta)
		if weapon_buff_timer <= 0.0 and _player and _player.has_method("refresh_equipment_stats"):
			_player.refresh_equipment_stats()


func _unhandled_input(event: InputEvent) -> void:
	if _player == null or bool(_player.get("input_locked")) or bool(_player.get("is_dead")):
		return
	for i in 4:
		var action := StringName("skill_%d" % (i + 1))
		if event.is_action_pressed(action):
			get_viewport().set_input_as_handled()
			cast_hotbar_slot(i)
			return


func setup(player_node: Node2D) -> void:
	_player = player_node
	_init_defaults()
	_check_unlocks()


func _init_defaults() -> void:
	if hotbar_bindings.is_empty():
		for sid: StringName in SkillDataRef.DEFAULT_HOTBAR:
			hotbar_bindings.append(sid)


func _on_quest_updated(_qid: StringName) -> void:
	_check_unlocks()


func _check_unlocks() -> void:
	var owner_p := _get_player()
	if owner_p == null:
		return
	var lv := int(owner_p.get("curr_level"))
	var qm := get_node_or_null("/root/QuestManager")
	var newly_unlocked: Array[String] = []
	var passive_changed := false

	for entry: Dictionary in SkillDataRef.CATALOG:
		var sid: StringName = entry["id"]
		if bool(unlocked_skills.get(sid, false)):
			continue
		var by_level := lv >= int(entry["unlock_level"])
		var seal_id: StringName = entry.get("seal_unlock", &"")
		var by_seal: bool = (seal_id != &"" and qm != null and qm.has_method("is_seal_cleansed") and bool(qm.is_seal_cleansed(seal_id)))
		if by_level or by_seal:
			unlocked_skills[sid] = true
			newly_unlocked.append(str(entry["name"]))
			if str(entry.get("kind", "")) == "passive":
				passive_changed = true

	if passive_changed and owner_p.has_method("refresh_equipment_stats"):
		owner_p.call_deferred("refresh_equipment_stats")

	if not newly_unlocked.is_empty():
		if owner_p.has_method("spawn_floating_text") and lv > 1:
			owner_p.spawn_floating_text("Skill: %s!" % newly_unlocked[0], Color(0.55, 0.92, 1.0, 1.0), true)
		_emit_skills_updated()


func is_unlocked(skill_id: StringName) -> bool:
	return bool(unlocked_skills.get(skill_id, false))


func get_unlocked_count() -> int:
	var count := 0
	for entry: Dictionary in SkillDataRef.CATALOG:
		if is_unlocked(entry["id"]):
			count += 1
	return count


func get_cooldown_remaining(skill_id: StringName) -> float:
	return float(cooldowns.get(skill_id, 0.0))


func get_hotbar_skill_id(slot_idx: int) -> StringName:
	if slot_idx < 0 or slot_idx >= hotbar_bindings.size():
		return &""
	return hotbar_bindings[slot_idx]


func assign_to_hotbar(skill_id: StringName, slot_idx: int = -1) -> bool:
	var def := SkillDataRef.get_by_id(skill_id)
	if def.is_empty() or not is_unlocked(skill_id) or str(def.get("kind", "")) == "passive":
		return false
	var target_idx := slot_idx
	if target_idx < 0 or target_idx >= 4:
		var existing := hotbar_bindings.find(skill_id)
		if existing != -1:
			return true
		target_idx = _next_assign_slot
		_next_assign_slot = 1 + ((_next_assign_slot) % 3)
	hotbar_bindings[target_idx] = skill_id
	_emit_skills_updated()
	return true


func get_passive_bonuses() -> Dictionary:
	var dmg := 0.0
	var crit := 0.0
	if is_unlocked(&"battle_mastery"):
		dmg += 4.0
		crit += 15.0
	if weapon_buff_timer > 0.0:
		dmg += 6.0
	return { "damage": dmg, "crit_chance": crit }


func cast_hotbar_slot(slot_idx: int) -> bool:
	var p := _get_player()
	if p == null or bool(p.get("is_dead")) or bool(p.get("input_locked")):
		return false
	var sid := get_hotbar_skill_id(slot_idx)
	if sid == &"" or not is_unlocked(sid):
		return false
	var def := SkillDataRef.get_by_id(sid)
	if def.is_empty() or str(def.get("kind", "")) == "passive":
		return false

	if get_cooldown_remaining(sid) > 0.0:
		return false

	var cost := float(def.get("mana_cost", 0.0))
	if float(p.get("curr_mana")) < cost:
		if p.has_method("spawn_floating_text"):
			p.spawn_floating_text("Low Mana!", Color(0.55, 0.78, 1.0, 1.0), false)
		return false

	if cost > 0.0 and p.has_method("use_mana"):
		p.use_mana(cost)

	var cd := float(def.get("cooldown", 1.0))
	cooldowns[sid] = cd
	var bus := get_node_or_null("/root/EventBus")
	if bus and bus.has_signal("on_skill_cooldown_started"):
		bus.on_skill_cooldown_started.emit(slot_idx + 1, cd)

	_execute_skill(p, sid)
	return true


func _execute_skill(p: Node2D, sid: StringName) -> void:
	var dir: Vector2 = p.get_direction_vector() if p.has_method("get_direction_vector") else Vector2.DOWN
	var base_dmg := float(p.get("damage"))
	var intel := float(p.get("intelligence"))
	var str_val := float(p.get("strength"))

	match sid:
		&"quick_slash":
			_hit_enemies_in_cone(p, p.global_position + dir * 16.0, 26.0, base_dmg + 8.0, dir * 145.0)
			_spawn_fx(p.global_position + dir * 16.0, TEX_CIRCULAR_SLASH, Vector2i(32, 32), 18.0, 0.9, Color(0.9, 0.95, 1.0, 1.0))
		&"iron_counter":
			p.set("_invuln_timer", 0.9)
			_hit_enemies_in_cone(p, p.global_position, 36.0, base_dmg + 10.0, Vector2.ZERO, true)
			_spawn_fx(p.global_position + Vector2(0, -8), TEX_SHIELD_BLUE, Vector2i(36, 26), 14.0, 0.9, Color(0.8, 0.95, 1.0, 0.95))
		&"magic_weapon":
			weapon_buff_timer = 8.0
			if p.has_method("refresh_equipment_stats"):
				p.refresh_equipment_stats()
			if p.has_method("spawn_floating_text"):
				p.spawn_floating_text("+6 Weapon DMG!", Color(0.85, 0.65, 1.0, 1.0), true)
			_spawn_fx(p.global_position + Vector2(0, -8), TEX_CIRCLE_SPARK, Vector2i(32, 32), 16.0, 0.9, Color(0.85, 0.65, 1.0, 1.0))
		&"fireball":
			var dmg := 14.0 + intel * 0.8
			_fire_projectile(p, TEX_FIREBALL, dir, dmg, 130.0, 175.0, Color(1.0, 0.92, 0.82, 1.0))
		&"water_canon":
			var dmg := 12.0 + intel * 0.7
			_fire_projectile(p, TEX_ENERGY_BALL, dir, dmg, 230.0, 200.0, Color(0.65, 0.9, 1.0, 1.0))
		&"rock_spike":
			_hit_enemies_in_cone(p, p.global_position, 44.0, 16.0 + str_val * 0.6, Vector2.ZERO, true)
			_spawn_fx(p.global_position, TEX_CIRCLE_ORANGE, Vector2i(32, 32), 15.0, 1.2, Color(0.95, 0.78, 0.55, 1.0))
		&"renewal":
			var heal_amt := 12.0 + intel * 1.2
			if p.has_method("heal_health"):
				p.heal_health(heal_amt)
			if p.has_method("spawn_floating_text"):
				p.spawn_floating_text("+%d HP" % roundi(heal_amt), Color(0.45, 0.96, 0.58, 1.0), false)
			_spawn_fx(p.global_position + Vector2(0, -6), TEX_CIRCLE_WHITE, Vector2i(32, 32), 14.0, 0.95, Color(0.55, 1.0, 0.68, 1.0))
		&"arcane_explosion":
			_hit_enemies_in_cone(p, p.global_position, 56.0, 24.0 + intel * 1.2, Vector2.ZERO, true)
			_spawn_fx(p.global_position, TEX_CIRCLE_SPARK, Vector2i(32, 32), 16.0, 1.5, Color(0.75, 0.62, 1.0, 1.0))


func _hit_enemies_in_cone(p: Node2D, center: Vector2, radius: float, raw_dmg: float, fixed_kb: Vector2, radial_kb: bool = false) -> void:
	if get_tree() == null:
		return
	var crit_chance := float(p.get("crit_chance"))
	var crit_dmg := float(p.get("crit_damage"))
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(enemy) or not (enemy is Node2D):
			continue
		var en := enemy as Node2D
		if en.global_position.distance_to(center) <= radius and en.has_method("take_damage"):
			var is_crit := (randf() * 100.0) < crit_chance
			var dmg := roundf(raw_dmg * (1.5 + crit_dmg / 100.0 if is_crit else 1.0))
			var kb := (en.global_position - p.global_position).normalized() * 165.0 if radial_kb else fixed_kb
			en.take_damage(dmg, kb, is_crit, p)


func _fire_projectile(p: Node2D, tex: Texture2D, dir: Vector2, raw_dmg: float, kb: float, spd: float, tint: Color) -> void:
	var parent := p.get_parent()
	if parent == null:
		return
	var crit_chance := float(p.get("crit_chance"))
	var crit_dmg := float(p.get("crit_damage"))
	var is_crit := (randf() * 100.0) < crit_chance
	var dmg := roundf(raw_dmg * (1.5 + crit_dmg / 100.0 if is_crit else 1.0))
	var proj := PROJECTILE_SCENE.instantiate()
	proj.global_position = p.global_position + Vector2(0.0, -6.0) + dir * 10.0
	parent.add_child(proj)
	proj.configure(tex, dir, dmg, kb, spd, is_crit, p, tint)


func _spawn_fx(pos: Vector2, tex: Texture2D, fs: Vector2i, fps: float, sc: float, tint: Color) -> void:
	var parent := _player.get_parent() if _player else null
	if parent == null:
		return
	var fx := AnimatedSprite2D.new()
	fx.set_script(AOE_FX_SCRIPT)
	fx.global_position = pos
	parent.add_child(fx)
	fx.play_strip(tex, fs, fps, sc, tint)


func _get_player() -> Node2D:
	if is_instance_valid(_player):
		return _player
	if get_parent() is Node2D and get_parent().is_in_group("player"):
		_player = get_parent() as Node2D
		return _player
	return null


func _emit_skills_updated() -> void:
	var bus := get_node_or_null("/root/EventBus")
	if bus and bus.has_signal("on_skills_updated"):
		bus.on_skills_updated.emit()


func to_dict() -> Dictionary:
	var unlocked_list: Array[String] = []
	for sid: StringName in unlocked_skills:
		if bool(unlocked_skills[sid]):
			unlocked_list.append(String(sid))
	var bindings_list: Array[String] = []
	for bid: StringName in hotbar_bindings:
		bindings_list.append(String(bid))
	return {
		"unlocked": unlocked_list,
		"hotbar": bindings_list,
	}


func from_dict(data: Dictionary) -> void:
	unlocked_skills.clear()
	for s in (data.get("unlocked", []) as Array):
		unlocked_skills[StringName(str(s))] = true
	var hb: Array = data.get("hotbar", [])
	if hb.size() == 4:
		hotbar_bindings.clear()
		for s in hb:
			hotbar_bindings.append(StringName(str(s)))
	_check_unlocks()
	_emit_skills_updated()
