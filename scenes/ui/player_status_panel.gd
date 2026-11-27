extends PanelContainer
## Top-left RPG player status HUD displaying character portrait, current level,
## and live Health, Mana, and EXP bars synchronized via Player & EventBus.

@onready var level_label: Label = %PlayerLevelLabel
@onready var hp_bar: ProgressBar = %HpBar
@onready var hp_value_label: Label = %HpBarLabel
@onready var mp_bar: ProgressBar = %MpBar
@onready var mp_value_label: Label = %MpBarLabel
@onready var exp_bar: ProgressBar = %ExpBar
@onready var exp_value_label: Label = %ExpBarLabel

var _player: CharacterBody2D = null


func _ready() -> void:
	var bus := get_node_or_null("/root/EventBus")
	if bus:
		bus.on_player_created.connect(_refresh_all)
		bus.on_player_stats_updated.connect(_refresh_all)
		bus.on_player_health_updated.connect(_on_health_updated)
		bus.on_player_mana_updated.connect(_on_mana_updated)
		bus.on_player_new_level.connect(_on_exp_updated)

	call_deferred("_refresh_all")


func _get_player() -> CharacterBody2D:
	if is_instance_valid(_player):
		return _player
	if get_tree():
		_player = get_tree().get_first_node_in_group("player") as CharacterBody2D
	return _player


func _refresh_all() -> void:
	var p := _get_player()
	if p == null:
		return

	if level_label:
		level_label.text = "Lv. %d" % int(p.get("curr_level"))

	var hc: Node = p.get("health_component")
	var max_hp := float(p.get("max_health"))
	var curr_hp := float(hc.get("curr_health")) if hc else max_hp
	_on_health_updated(curr_hp, max_hp)

	var curr_mp := float(p.get("curr_mana"))
	var max_mp := float(p.get("max_mana"))
	_on_mana_updated(curr_mp, max_mp)

	var curr_xp := float(p.get("curr_exp"))
	var next_xp := float(p.get("next_level_exp"))
	_on_exp_updated(curr_xp, next_xp)


func _on_health_updated(curr_hp: float, max_hp: float) -> void:
	_apply_bar(hp_bar, hp_value_label, "HP", curr_hp, max_hp)


func _on_mana_updated(curr_mp: float, max_mp: float) -> void:
	_apply_bar(mp_bar, mp_value_label, "MP", curr_mp, max_mp)


func _on_exp_updated(curr_xp: float, next_xp: float) -> void:
	var p := _get_player()
	if p and level_label:
		level_label.text = "Lv. %d" % int(p.get("curr_level"))
	_apply_bar(exp_bar, exp_value_label, "EXP", curr_xp, next_xp)


func _apply_bar(bar: ProgressBar, lbl: Label, prefix: String, curr_val: float, max_val: float) -> void:
	var safe_max := maxf(1.0, max_val)
	var safe_curr := clampf(curr_val, 0.0, safe_max)
	if bar:
		bar.max_value = safe_max
		bar.value = safe_curr
	if lbl:
		lbl.text = "%s  %d / %d" % [prefix, roundi(safe_curr), roundi(max_val)]
