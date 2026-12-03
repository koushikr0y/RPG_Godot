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
var _streak: int = 0
var _streak_mult: float = 1.0


func _ready() -> void:
	var bus := get_node_or_null("/root/EventBus")
	if bus:
		bus.on_player_created.connect(_refresh_all)
		bus.on_player_stats_updated.connect(_refresh_all)
		bus.on_player_health_updated.connect(_on_health_updated)
		bus.on_player_mana_updated.connect(_on_mana_updated)
		bus.on_player_new_level.connect(_on_exp_updated)
		if bus.has_signal("on_kill_streak_changed"):
			bus.on_kill_streak_changed.connect(_on_kill_streak_changed)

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

	_refresh_level_badge(p)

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
	if p:
		_refresh_level_badge(p)
	_apply_bar(exp_bar, exp_value_label, "EXP", curr_xp, next_xp)


func _on_kill_streak_changed(streak: int, multiplier: float) -> void:
	_streak = streak
	_streak_mult = multiplier
	var p := _get_player()
	if p:
		_refresh_level_badge(p)


func _refresh_level_badge(p: CharacterBody2D) -> void:
	if level_label == null:
		return
	var lv_text := "Lv. %d" % int(p.get("curr_level"))
	if _streak >= 2:
		level_label.text = "%s  •  x%.1f" % [lv_text, _streak_mult]
		level_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35, 1.0))
	else:
		level_label.text = lv_text
		level_label.remove_theme_color_override("font_color")


func _apply_bar(bar: ProgressBar, lbl: Label, prefix: String, curr_val: float, max_val: float) -> void:
	var safe_max := maxf(1.0, max_val)
	var safe_curr := clampf(curr_val, 0.0, safe_max)
	if bar:
		bar.max_value = safe_max
		bar.value = safe_curr
	if lbl:
		lbl.text = "%s  %d / %d" % [prefix, roundi(safe_curr), roundi(max_val)]
