extends Control
## Main Title Screen for "The Three Seals of Oakvale" with bespoke key-art backdrop,
## subtle parallax drift, ambient valley fireflies, tactile menu focus/hover FX,
## Story Prologue trigger, Audio Settings, and Continue/New Journey boot flow.

const TOWN_SCENE_PATH := "res://scenes/town/town.tscn"
const INTRO_SCENE_PATH := "res://scenes/ui/intro_cinematic.tscn"
const SFX_MOVE := "res://Audio/Sounds/Menu/Move1.wav"
const SFX_ACCEPT := "res://Audio/Sounds/Menu/Accept2.wav"

@onready var title_box: Control = %TitleHeaderBox
@onready var menu_panel: PanelContainer = %MenuPanel
@onready var continue_btn: Button = %ContinueBtn
@onready var new_journey_btn: Button = %NewJourneyBtn
@onready var replay_story_btn: Button = %ReplayStoryBtn
@onready var settings_btn: Button = %SettingsBtn
@onready var quit_btn: Button = %QuitBtn
@onready var settings_panel: PanelContainer = %SettingsPanel
@onready var close_settings_btn: Button = %CloseSettingsBtn
@onready var bgm_slider: HSlider = %BgmSlider
@onready var bgm_val_label: Label = %BgmValueLabel
@onready var sfx_slider: HSlider = %SfxSlider
@onready var sfx_val_label: Label = %SfxValueLabel
@onready var controls_mode_btn: Button = get_node_or_null("%ControlsModeBtn") as Button
@onready var footer_hint: Label = get_node_or_null("%FooterHint") as Label

func _ready() -> void:
	var sm := get_node_or_null("/root/SaveManager")
	var has_save := sm != null and sm.has_method("has_save") and bool(sm.has_save())

	if continue_btn:
		continue_btn.disabled = not has_save
		continue_btn.pressed.connect(_on_continue_pressed)
	if new_journey_btn:
		new_journey_btn.pressed.connect(_on_new_journey_pressed)
	if replay_story_btn:
		replay_story_btn.pressed.connect(_on_replay_story_pressed)
	if settings_btn:
		settings_btn.pressed.connect(_on_settings_pressed)
	if quit_btn:
		quit_btn.pressed.connect(_on_quit_pressed)
	if close_settings_btn:
		close_settings_btn.pressed.connect(_on_close_settings_pressed)
	if quit_btn and OS.has_feature("web"):
		quit_btn.visible = false
	if controls_mode_btn:
		controls_mode_btn.pressed.connect(_on_controls_mode_pressed)
	var pm := get_node_or_null("/root/PlatformManager")
	if pm and pm.has_signal("mobile_mode_changed"):
		pm.mobile_mode_changed.connect(func(_active: bool) -> void: _sync_controls_ui())
	_sync_controls_ui()

	if settings_panel:
		settings_panel.visible = false

	_wire_menu_polish()
	_sync_audio_sliders()
	_play_entrance_anim()

	var am := get_node_or_null("/root/AudioManager")
	if am and am.has_method("play_biome_music"):
		am.play_biome_music(&"title")

	var cg := get_node_or_null("/root/CrazyGamesManager")
	if cg and cg.has_method("gameplay_stop"):
		cg.gameplay_stop()

	var initial_focus := continue_btn if (continue_btn and not continue_btn.disabled) else new_journey_btn
	if initial_focus:
		initial_focus.call_deferred("grab_focus")


func _unhandled_input(event: InputEvent) -> void:
	if settings_panel and settings_panel.visible and event.is_action_pressed("pause_menu"):
		get_viewport().set_input_as_handled()
		_on_close_settings_pressed()


func _wire_menu_polish() -> void:
	var btns: Array[Button] = []
	for b: Button in [continue_btn, new_journey_btn, replay_story_btn, settings_btn, quit_btn]:
		if b != null:
			btns.append(b)
	for i in btns.size():
		var b := btns[i]
		var prev_b := btns[(i - 1 + btns.size()) % btns.size()]
		var next_b := btns[(i + 1) % btns.size()]
		b.focus_neighbor_left = b.get_path_to(prev_b)
		b.focus_neighbor_right = b.get_path_to(next_b)
		b.pivot_offset = b.custom_minimum_size * 0.5
		b.mouse_entered.connect(_on_btn_highlighted.bind(b, true))
		b.mouse_exited.connect(_on_btn_highlighted.bind(b, false))
		b.focus_entered.connect(_on_btn_highlighted.bind(b, true))
		b.focus_exited.connect(_on_btn_highlighted.bind(b, false))


func _on_btn_highlighted(btn: Button, active: bool) -> void:
	if btn.disabled:
		return
	if active:
		_play_ui_sfx(SFX_MOVE)
	var tw := create_tween()
	tw.tween_property(btn, "scale", Vector2(1.04, 1.04) if active else Vector2.ONE, 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _play_entrance_anim() -> void:
	if DisplayServer.get_name() == "headless":
		return
	if title_box:
		title_box.modulate.a = 0.0
		var tw1 := create_tween()
		tw1.tween_property(title_box, "modulate:a", 1.0, 0.65).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if menu_panel:
		menu_panel.modulate.a = 0.0
		var tw2 := create_tween()
		tw2.tween_property(menu_panel, "modulate:a", 1.0, 0.55).set_delay(0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _sync_audio_sliders() -> void:
	var am := get_node_or_null("/root/AudioManager")
	var bgm_v := float(am.get("bgm_volume_pct")) if am else 80.0
	var sfx_v := float(am.get("sfx_volume_pct")) if am else 90.0
	if bgm_slider:
		bgm_slider.value = bgm_v
		bgm_slider.value_changed.connect(_on_bgm_changed)
	if sfx_slider:
		sfx_slider.value = sfx_v
		sfx_slider.value_changed.connect(_on_sfx_changed)
	if bgm_val_label:
		bgm_val_label.text = "%d%%" % roundi(bgm_v)
	if sfx_val_label:
		sfx_val_label.text = "%d%%" % roundi(sfx_v)


func _on_bgm_changed(val: float) -> void:
	if bgm_val_label:
		bgm_val_label.text = "%d%%" % roundi(val)
	var am := get_node_or_null("/root/AudioManager")
	if am and am.has_method("set_bgm_volume"):
		am.set_bgm_volume(val)


func _on_sfx_changed(val: float) -> void:
	if sfx_val_label:
		sfx_val_label.text = "%d%%" % roundi(val)
	var am := get_node_or_null("/root/AudioManager")
	if am and am.has_method("set_sfx_volume"):
		am.set_sfx_volume(val)


func _on_continue_pressed() -> void:
	_play_ui_sfx(SFX_ACCEPT)
	var st := get_node_or_null("/root/SceneTransition")
	if st:
		st.set("load_save_on_town_enter", true)
		st.set("story_replay_only", false)
		st.change_scene_to_file(TOWN_SCENE_PATH)
	elif get_tree():
		get_tree().change_scene_to_file(TOWN_SCENE_PATH)


func _on_new_journey_pressed() -> void:
	_play_ui_sfx(SFX_ACCEPT)
	var sm := get_node_or_null("/root/SaveManager")
	if sm and sm.has_method("clear_save"):
		sm.clear_save()
	var qm := get_node_or_null("/root/QuestManager")
	if qm and qm.has_method("reset_campaign"):
		qm.reset_campaign()
	var st := get_node_or_null("/root/SceneTransition")
	if st:
		st.set("load_save_on_town_enter", false)
		st.set("story_replay_only", false)
	var target := INTRO_SCENE_PATH if ResourceLoader.exists(INTRO_SCENE_PATH) else TOWN_SCENE_PATH
	if st:
		st.change_scene_to_file(target)
	elif get_tree():
		get_tree().change_scene_to_file(target)


func _on_replay_story_pressed() -> void:
	_play_ui_sfx(SFX_ACCEPT)
	var st := get_node_or_null("/root/SceneTransition")
	if st:
		st.set("story_replay_only", true)
	var target := INTRO_SCENE_PATH if ResourceLoader.exists(INTRO_SCENE_PATH) else TOWN_SCENE_PATH
	if st:
		st.change_scene_to_file(target)
	elif get_tree():
		get_tree().change_scene_to_file(target)


func _on_settings_pressed() -> void:
	_play_ui_sfx(SFX_ACCEPT)
	if settings_panel:
		settings_panel.visible = true


func _on_close_settings_pressed() -> void:
	_play_ui_sfx(SFX_ACCEPT)
	if settings_panel:
		settings_panel.visible = false
	if settings_btn:
		settings_btn.grab_focus()


func _on_quit_pressed() -> void:
	if get_tree():
		get_tree().quit()


func _play_ui_sfx(path: String) -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am and am.has_method("play_sfx"):
		am.play_sfx(path)


func _on_controls_mode_pressed() -> void:
	_play_ui_sfx(SFX_ACCEPT)
	var pm := get_node_or_null("/root/PlatformManager")
	if pm and pm.has_method("cycle_controls_mode"):
		pm.cycle_controls_mode()
	_sync_controls_ui()


func _sync_controls_ui() -> void:
	var pm := get_node_or_null("/root/PlatformManager")
	var mobile_active := pm != null and pm.has_method("is_mobile_controls_active") and bool(pm.is_mobile_controls_active())
	if controls_mode_btn and pm and pm.has_method("get_controls_mode_label"):
		controls_mode_btn.text = pm.get_controls_mode_label()
	if footer_hint:
		footer_hint.text = (
			"Touch Controls Active   •   Tap any menu button to begin"
			if mobile_active else
			"WASD: Move   •   Space: Attack   •   Shift: Dash   •   1-4: Skills   •   E: Interact   •   M: Map   •   Esc: Pause"
		)
