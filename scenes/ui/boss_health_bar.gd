extends PanelContainer
## Top-center Boss Health Bar shown during the Demon Cyclops encounter.

@onready var boss_name_label: Label = %BossNameLabel
@onready var boss_hp_bar: ProgressBar = %BossHpBar
@onready var boss_hp_label: Label = %BossHpLabel


func _ready() -> void:
	visible = false
	var bus := get_node_or_null("/root/EventBus")
	if bus:
		if bus.has_signal("on_boss_encounter_started"):
			bus.on_boss_encounter_started.connect(_on_boss_started)
		if bus.has_signal("on_boss_health_updated"):
			bus.on_boss_health_updated.connect(_on_boss_health_updated)
		if bus.has_signal("on_boss_defeated"):
			bus.on_boss_defeated.connect(_on_boss_ended)
		if bus.has_signal("on_player_respawned"):
			bus.on_player_respawned.connect(_on_boss_ended_no_arg)


func _on_boss_started(boss_name: String, curr_hp: float, max_hp: float) -> void:
	if boss_name_label:
		boss_name_label.text = boss_name
	_apply_hp(curr_hp, max_hp)
	visible = true


func _on_boss_health_updated(curr_hp: float, max_hp: float) -> void:
	_apply_hp(curr_hp, max_hp)


func _on_boss_ended(_boss_name: String) -> void:
	visible = false


func _on_boss_ended_no_arg() -> void:
	visible = false


func _apply_hp(curr_hp: float, max_hp: float) -> void:
	var safe_max := maxf(1.0, max_hp)
	var safe_curr := clampf(curr_hp, 0.0, safe_max)
	if boss_hp_bar:
		boss_hp_bar.max_value = safe_max
		boss_hp_bar.value = safe_curr
	if boss_hp_label:
		boss_hp_label.text = "%d / %d" % [roundi(safe_curr), roundi(safe_max)]
