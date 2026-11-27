extends VBoxContainer
## Live RPG character Stats Panel displaying Level, Stat Points, primary attributes
## (Strength, Dexterity, Intelligence with + buttons), and derived combat stats.

@onready var level_label: Label = %LevelLabel
@onready var points_label: Label = %PointsLabel
@onready var str_value_label: Label = %StrValueLabel
@onready var dex_value_label: Label = %DexValueLabel
@onready var int_value_label: Label = %IntValueLabel
@onready var str_plus_btn: Button = %StrPlusBtn
@onready var dex_plus_btn: Button = %DexPlusBtn
@onready var int_plus_btn: Button = %IntPlusBtn
@onready var hp_value_label: Label = %HpValueLabel
@onready var mp_value_label: Label = %MpValueLabel
@onready var dmg_value_label: Label = %DmgValueLabel
@onready var spd_value_label: Label = %SpdValueLabel
@onready var crit_value_label: Label = %CritValueLabel
@onready var cdmg_value_label: Label = %CdmgValueLabel

var _player: CharacterBody2D = null


func _ready() -> void:
	if str_plus_btn:
		str_plus_btn.pressed.connect(_on_plus_pressed.bind(str_plus_btn, &"strength"))
	if dex_plus_btn:
		dex_plus_btn.pressed.connect(_on_plus_pressed.bind(dex_plus_btn, &"dexterity"))
	if int_plus_btn:
		int_plus_btn.pressed.connect(_on_plus_pressed.bind(int_plus_btn, &"intelligence"))

	var bus := get_node_or_null("/root/EventBus")
	if bus:
		bus.on_player_created.connect(_refresh)
		bus.on_player_stats_updated.connect(_refresh)
		bus.on_player_health_updated.connect(_on_health_or_mana_updated)
		bus.on_player_mana_updated.connect(_on_health_or_mana_updated)
		bus.on_player_new_level.connect(_on_health_or_mana_updated)

	call_deferred("_refresh")


func _get_player() -> CharacterBody2D:
	if is_instance_valid(_player):
		return _player
	if get_tree():
		_player = get_tree().get_first_node_in_group("player") as CharacterBody2D
	return _player


func _on_health_or_mana_updated(_curr: float, _max_val: float) -> void:
	_refresh()


func _on_plus_pressed(btn: Button, attr: StringName) -> void:
	if btn:
		btn.release_focus()
	var p := _get_player()
	if p and p.allocate_attribute(attr):
		_refresh()


func _refresh() -> void:
	var p := _get_player()
	if p == null:
		return

	if level_label:
		level_label.text = "Lv. %d" % p.curr_level
	if points_label:
		points_label.text = "Points: %d" % p.curr_points
		var pcol := Color(1.0, 0.85, 0.35, 1.0) if p.curr_points > 0 else Color(0.82, 0.78, 0.72, 1.0)
		points_label.add_theme_color_override("font_color", pcol)

	if str_value_label:
		str_value_label.text = str(p.strength)
	if dex_value_label:
		dex_value_label.text = str(p.dexterity)
	if int_value_label:
		int_value_label.text = str(p.intelligence)

	var can_spend: bool = p.get("curr_points") > 0
	for btn: Button in [str_plus_btn, dex_plus_btn, int_plus_btn]:
		if btn:
			btn.disabled = not can_spend

	var hc: Node = p.get("health_component")
	var curr_hp: float = float(hc.get("curr_health")) if hc else float(p.get("max_health"))
	if hp_value_label:
		hp_value_label.text = "%d/%d" % [roundi(curr_hp), roundi(p.max_health)]
	if mp_value_label:
		mp_value_label.text = "%d/%d" % [roundi(p.curr_mana), roundi(p.max_mana)]
	if dmg_value_label:
		dmg_value_label.text = _fmt_num(p.damage)
	if spd_value_label:
		spd_value_label.text = _fmt_num(p.move_speed)
	if crit_value_label:
		crit_value_label.text = "%s%%" % _fmt_num(p.crit_chance)
	if cdmg_value_label:
		cdmg_value_label.text = "%s%%" % _fmt_num(p.crit_damage)


func _fmt_num(v: float) -> String:
	if is_equal_approx(v, roundf(v)):
		return str(int(roundf(v)))
	return "%.1f" % v
