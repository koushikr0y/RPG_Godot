extends PanelContainer
## Centered campaign overlay handling Pause/Save menu (Esc), Fallen in Battle banner,
## saved-game Continue prompt, and the Boss Victory Epilogue summary.

@onready var title_label: Label = %CampaignTitleLabel
@onready var body_label: Label = %CampaignBodyLabel
@onready var primary_btn: Button = %CampaignPrimaryBtn
@onready var secondary_btn: Button = %CampaignSecondaryBtn
@onready var tertiary_btn: Button = %CampaignTertiaryBtn

var _mode: StringName = &""


func _ready() -> void:
	visible = false
	if primary_btn:
		primary_btn.pressed.connect(_on_primary_pressed)
	if secondary_btn:
		secondary_btn.pressed.connect(_on_secondary_pressed)
	if tertiary_btn:
		tertiary_btn.pressed.connect(_on_tertiary_pressed)

	var bus := get_node_or_null("/root/EventBus")
	if bus:
		if bus.has_signal("on_player_died"):
			bus.on_player_died.connect(_on_player_died)
		if bus.has_signal("on_player_respawned"):
			bus.on_player_respawned.connect(_on_player_respawned)
		if bus.has_signal("on_campaign_completed"):
			bus.on_campaign_completed.connect(_on_campaign_completed)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause_menu"):
		if visible and _mode == &"pause":
			get_viewport().set_input_as_handled()
			_close()
		elif not visible and not _is_player_busy():
			get_viewport().set_input_as_handled()
			open_pause_menu()


func _check_saved_resume() -> void:
	var sm := get_node_or_null("/root/SaveManager")
	if sm and sm.has_method("has_save") and sm.has_save():
		open_resume_prompt()


func open_resume_prompt() -> void:
	_mode = &"resume"
	_set_player_locked(true)
	_set_cg_gameplay(false)
	if title_label:
		title_label.text = "Welcome Back to Oakvale"
	if body_label:
		body_label.text = "A saved adventure was found. Would you like to continue where you left off or begin a New Journey?"
	_configure_buttons("Continue Saved Run", "New Journey", "")
	visible = true


func open_pause_menu() -> void:
	_mode = &"pause"
	_set_player_locked(true)
	_set_cg_gameplay(false)
	if title_label:
		title_label.text = "Journey Paused"
	if body_label:
		body_label.text = "Save your progress at any time, or return to the Oakvale Title Screen."
	_configure_buttons("Resume", "Save Progress", "Title Screen")
	visible = true


func _on_player_died() -> void:
	_mode = &"death"
	_set_cg_gameplay(false)
	var cg := get_node_or_null("/root/CrazyGamesManager")
	var can_ad := cg != null and cg.has_method("is_ad_available") and bool(cg.is_ad_available())
	if title_label:
		title_label.text = "You Fell in Battle"
	if body_label:
		body_label.text = "Returning to your latest Oakvale / Shrine checkpoint with your gear and quests intact..."
	_configure_buttons("Respawn Now", "Revive Here +50g (Ad)" if can_ad else "", "")
	visible = true


func _on_player_respawned() -> void:
	if _mode == &"death":
		visible = false
		_mode = &""
		_set_cg_gameplay(true)


func _on_campaign_completed() -> void:
	_mode = &"victory"
	_set_player_locked(true)
	_set_cg_gameplay(false)
	var qm := get_node_or_null("/root/QuestManager")
	var secs := int(qm.get("playtime_seconds")) if qm else 0
	var mins := secs / 60
	var rem_s := secs % 60
	var done_q := int(qm.get_completed_quest_count()) if qm and qm.has_method("get_completed_quest_count") else 5
	var total_q := int(qm.get_total_quest_count()) if qm and qm.has_method("get_total_quest_count") else 8
	var kills := int(qm.get("enemies_defeated")) if qm else 0

	if title_label:
		title_label.text = "Victory! Oakvale Is Saved"
	if body_label:
		body_label.text = (
			"The Demon Cyclops has fallen and the Three Elemental Seals shine pure once more!\n\n"
			+ "Clear Time: %02d:%02d\n" % [mins, rem_s]
			+ "Quests Completed: %d / %d\n" % [done_q, total_q]
			+ "Seals Cleansed: 3 / 3\n"
			+ "Monsters Defeated: %d" % kills
		)
	_configure_buttons("Continue Exploring", "New Journey", "")
	visible = true


func _configure_buttons(b1: String, b2: String, b3: String) -> void:
	if primary_btn:
		primary_btn.text = b1
		primary_btn.visible = not b1.is_empty()
	if secondary_btn:
		secondary_btn.text = b2
		secondary_btn.visible = not b2.is_empty()
	if tertiary_btn:
		tertiary_btn.text = b3
		tertiary_btn.visible = not b3.is_empty()


func _on_primary_pressed() -> void:
	match _mode:
		&"resume":
			var sm := get_node_or_null("/root/SaveManager")
			if sm and sm.has_method("load_game"):
				sm.load_game()
			_close()
		&"pause", &"victory":
			_close()
		&"death":
			var cg := get_node_or_null("/root/CrazyGamesManager")
			if cg and cg.has_method("is_ad_available") and bool(cg.is_ad_available()):
				await cg.request_midgame_ad()
			var p := _get_player()
			if p and p.has_method("respawn_at_checkpoint"):
				p.respawn_at_checkpoint()


func _on_secondary_pressed() -> void:
	match _mode:
		&"resume", &"victory":
			_start_new_journey()
		&"pause":
			var sm := get_node_or_null("/root/SaveManager")
			if sm and sm.has_method("save_game"):
				sm.save_game()
			if body_label:
				body_label.text = "Progress saved!"
		&"death":
			var cg := get_node_or_null("/root/CrazyGamesManager")
			var p := _get_player()
			if cg and cg.has_method("request_rewarded_ad"):
				var rewarded: bool = await cg.request_rewarded_ad()
				if rewarded and p:
					var inv := p.get("inventory_component") as InventoryComponent
					if inv:
						inv.gold += 50
						var bus := get_node_or_null("/root/EventBus")
						if bus and bus.has_signal("on_inventory_updated"):
							bus.on_inventory_updated.emit()
					if p.has_method("respawn_at_checkpoint"):
						p.respawn_at_checkpoint(p.global_position)
					return
			if p and p.has_method("respawn_at_checkpoint"):
				p.respawn_at_checkpoint()


func _on_tertiary_pressed() -> void:
	if _mode != &"pause":
		return
	_close()
	var st := get_node_or_null("/root/SceneTransition")
	if st:
		st.set("load_save_on_town_enter", false)
		st.set("return_to_town_pos", Vector2.ZERO)
		if st.get("cached_player_state") is Dictionary:
			(st.get("cached_player_state") as Dictionary).clear()
	if st and st.has_method("change_scene_to_file"):
		st.change_scene_to_file("res://scenes/ui/title_screen.tscn")
	elif get_tree():
		get_tree().change_scene_to_file("res://scenes/ui/title_screen.tscn")


func _start_new_journey() -> void:
	var sm := get_node_or_null("/root/SaveManager")
	if sm and sm.has_method("clear_save"):
		sm.clear_save()
	var qm := get_node_or_null("/root/QuestManager")
	if qm and qm.has_method("reset_campaign"):
		qm.reset_campaign()
	_close()
	if get_tree():
		get_tree().reload_current_scene()


func _close() -> void:
	visible = false
	_mode = &""
	_set_player_locked(false)
	_set_cg_gameplay(true)


func _set_cg_gameplay(active: bool) -> void:
	var cg := get_node_or_null("/root/CrazyGamesManager")
	if cg == null:
		return
	if active and cg.has_method("gameplay_start"):
		cg.gameplay_start()
	elif not active and cg.has_method("gameplay_stop"):
		cg.gameplay_stop()


func _get_player() -> Node:
	return get_tree().get_first_node_in_group("player") if get_tree() else null


func _is_player_busy() -> bool:
	var p := _get_player()
	if p != null and (bool(p.get("input_locked")) or bool(p.get("is_dead"))):
		return true
	var hud := get_parent().get_parent().get_parent() if get_parent() and get_parent().get_parent() else null
	if hud:
		for nname: String in ["%WorldMapOverlay", "%DialogueBox", "%ShopPanel"]:
			var node := hud.get_node_or_null(nname) as Control
			if node and node.visible:
				return true
	return false


func _set_player_locked(locked: bool) -> void:
	var p := _get_player()
	if p and p.has_method("set_input_locked"):
		p.set_input_locked(locked)
