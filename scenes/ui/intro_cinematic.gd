extends Control
## 4-Panel Pixel-Art Comic / Visual-Novel Intro Cinematic for "The Three Seals of Oakvale".
## Uses crisp nearest-neighbor pixel-art dioramas, character Facesets, typewriter narration,
## audio stingers, Auto-advance, and Skip/Back/Next controls.

const TOWN_SCENE_PATH := "res://scenes/town/town.tscn"
const TITLE_SCENE_PATH := "res://scenes/ui/title_screen.tscn"
const CHARS_PER_SEC := 54.0

const SFX_IMPACT := "res://Audio/Sounds/Hit & Impact/Impact4.wav"
const SFX_SECRET := "res://Audio/Jingles/Secret2.wav"
const SFX_SWORD := "res://Audio/Sounds/Whoosh & Slash/Sword2.wav"
const SFX_ACCEPT := "res://Audio/Sounds/Menu/Accept2.wav"

const PANELS := [
	{
		"badge": "PANEL 1 / 4",
		"chapter": "I. The Quiet Valley",
		"speaker": "Elder Rowan",
		"portrait": "res://Sprites/Actor/Characters/OldMan/Faceset.png",
		"bgm": &"story",
		"stinger": "",
		"caption": "For generations, the Three Elemental Seals—Forest, Sun, and Spirit—kept Oakvale safe from the cursed depths beyond the river. Crops grew tall, and steel gathered dust above the hearth.",
	},
	{
		"badge": "PANEL 2 / 4",
		"chapter": "II. The Shattering",
		"speaker": "Demon Cyclops",
		"portrait": "res://Sprites/Actor/Boss/DemonCyclop/Faceset.png",
		"bgm": &"story",
		"stinger": SFX_IMPACT,
		"caption": "Until tonight. Beneath the Demon Citadel, a single burning eye opened—and with one thunderous roar, the Demon Cyclops shattered the valley's harmony and twisted the seals in dark magic.",
	},
	{
		"badge": "PANEL 3 / 4",
		"chapter": "III. Three Seals Corrupted",
		"speaker": "Elder Rowan",
		"portrait": "res://Sprites/Actor/Characters/OldMan/Faceset.png",
		"bgm": &"story",
		"stinger": SFX_SECRET,
		"caption": "A barrier of cursed runes now locks the Demon Citadel. Only by cleansing all three corrupted shrines—in Darkwood Ruins, Sunscorched Desert Keep, and Shadowfen Gauntlet—can the ward be broken.",
	},
	{
		"badge": "PANEL 4 / 4",
		"chapter": "IV. Call to Arms",
		"speaker": "Oakvale Ranger (You)",
		"portrait": "res://Sprites/Actor/Characters/Boy/Faceset.png",
		"bgm": &"title",
		"stinger": SFX_SWORD,
		"caption": "You are Oakvale's last sworn ranger. Speak with Elder Rowan at the Town Hall, hone your blade at the Dojo if you wish, and march east—every shrine restored brings Oakvale closer to dawn.",
	},
]

@onready var panel_badge: Label = %PanelBadge
@onready var chapter_label: Label = %ChapterTitleLabel
@onready var dots_row: HBoxContainer = %PanelDotsRow
@onready var auto_btn: Button = %AutoPlayBtn
@onready var skip_btn: Button = %SkipIntroBtn
@onready var stage_holder: Control = %ComicStageHolder
@onready var portrait_rect: TextureRect = %StoryPortrait
@onready var speaker_label: Label = %StorySpeakerLabel
@onready var caption_label: Label = %StoryCaptionLabel
@onready var back_btn: Button = %StoryBackBtn
@onready var next_btn: Button = %StoryNextBtn

var current_panel: int = 0
var _typing: bool = false
var _char_accum: float = 0.0
var _auto_play: bool = false
var _auto_wait: float = 0.0
var _finishing: bool = false
var _shake_timer: float = 0.0
var _stage_base_pos: Vector2 = Vector2.ZERO


func _ready() -> void:
	if auto_btn:
		auto_btn.pressed.connect(_on_auto_pressed)
	if skip_btn:
		skip_btn.pressed.connect(_finish_intro)
	if back_btn:
		back_btn.pressed.connect(_on_back_pressed)
	if next_btn:
		next_btn.pressed.connect(advance_story)
	if stage_holder:
		stage_holder.gui_input.connect(_on_stage_gui_input)

	_show_panel(0)
	if next_btn:
		next_btn.call_deferred("grab_focus")

	var cg := get_node_or_null("/root/CrazyGamesManager")
	if cg and cg.has_method("gameplay_stop"):
		cg.gameplay_stop()


func _process(delta: float) -> void:
	if _shake_timer > 0.0 and stage_holder:
		_shake_timer = maxf(0.0, _shake_timer - delta)
		if _shake_timer > 0.0:
			stage_holder.position = _stage_base_pos + Vector2(randf_range(-5.0, 5.0), randf_range(-3.0, 3.0))
		else:
			stage_holder.position = _stage_base_pos

	if _typing and caption_label:
		var total := caption_label.get_total_character_count()
		if total <= 0:
			_complete_typing()
			return
		_char_accum += delta * CHARS_PER_SEC
		caption_label.visible_characters = mini(total, int(_char_accum))
		if caption_label.visible_characters >= total:
			_complete_typing()
	elif _auto_play and not _finishing:
		_auto_wait -= delta
		if _auto_wait <= 0.0:
			advance_story()


func _unhandled_input(event: InputEvent) -> void:
	if _finishing:
		return
	if event.is_action_pressed("pause_menu"):
		get_viewport().set_input_as_handled()
		_finish_intro()
	elif event.is_action_pressed("attack") or event.is_action_pressed("interact") or event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		advance_story()
	elif event.is_action_pressed("ui_left"):
		get_viewport().set_input_as_handled()
		_on_back_pressed()
	elif event.is_action_pressed("ui_right"):
		get_viewport().set_input_as_handled()
		advance_story()


func advance_story() -> void:
	if _finishing:
		return
	if _typing:
		_complete_typing()
		return
	_play_sfx(SFX_ACCEPT)
	if current_panel < PANELS.size() - 1:
		_show_panel(current_panel + 1)
	else:
		_finish_intro()


func _on_back_pressed() -> void:
	if current_panel > 0 and not _finishing:
		_play_sfx(SFX_ACCEPT)
		_show_panel(current_panel - 1)


func _on_auto_pressed() -> void:
	_auto_play = not _auto_play
	if auto_btn:
		auto_btn.text = "Auto: On" if _auto_play else "Auto: Off"
	if _auto_play and not _typing:
		_auto_wait = 1.6


func _show_panel(idx: int) -> void:
	current_panel = clampi(idx, 0, PANELS.size() - 1)
	var def: Dictionary = PANELS[current_panel]

	if panel_badge:
		panel_badge.text = str(def["badge"])
	if chapter_label:
		chapter_label.text = str(def["chapter"])
	if speaker_label:
		speaker_label.text = str(def["speaker"])
	if portrait_rect:
		portrait_rect.texture = load(str(def["portrait"])) as Texture2D

	_update_dots()
	_sync_panel_stage()

	if back_btn:
		back_btn.disabled = (current_panel == 0)
	if next_btn:
		var is_last := (current_panel == PANELS.size() - 1)
		var st := get_node_or_null("/root/SceneTransition")
		var replay := st != null and bool(st.get("story_replay_only"))
		next_btn.text = ("Back to Title" if replay else "Enter Oakvale →") if is_last else "Continue →"

	if caption_label:
		caption_label.text = str(def["caption"])
		caption_label.visible_characters = 0
	_char_accum = 0.0
	_typing = true
	_auto_wait = 2.0

	var am := get_node_or_null("/root/AudioManager")
	if am:
		if am.has_method("play_biome_music"):
			am.play_biome_music(def["bgm"])
		var stinger := str(def.get("stinger", ""))
		if not stinger.is_empty() and am.has_method("play_sfx"):
			am.play_sfx(stinger)

	if current_panel == 1 and stage_holder and DisplayServer.get_name() != "headless":
		_stage_base_pos = stage_holder.position
		_shake_timer = 0.35


func _complete_typing() -> void:
	_typing = false
	if caption_label:
		caption_label.visible_characters = -1


func _on_stage_gui_input(event: InputEvent) -> void:
	if _finishing:
		return
	if event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
		advance_story()
	elif event is InputEventMouseButton and (event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		advance_story()
	_auto_wait = 2.2


func _sync_panel_stage() -> void:
	if stage_holder == null:
		return
	for i in stage_holder.get_child_count():
		var child := stage_holder.get_child(i) as Control
		if child:
			var active := (i == current_panel)
			child.visible = active
			for vp_node in child.find_children("*", "SubViewport", true, false):
				var vp := vp_node as SubViewport
				if vp:
					vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if active else SubViewport.UPDATE_DISABLED


func _update_dots() -> void:
	if dots_row == null:
		return
	for i in dots_row.get_child_count():
		var dot := dots_row.get_child(i) as ColorRect
		if dot:
			dot.color = Color(1.0, 0.84, 0.32, 1.0) if i == current_panel else Color(0.36, 0.22, 0.14, 1.0)


func _finish_intro() -> void:
	if _finishing:
		return
	_finishing = true
	var st := get_node_or_null("/root/SceneTransition")
	var replay := st != null and bool(st.get("story_replay_only"))
	var target := TITLE_SCENE_PATH if replay else TOWN_SCENE_PATH
	if st:
		st.set("story_replay_only", false)
		st.change_scene_to_file(target)
	elif get_tree():
		get_tree().change_scene_to_file(target)


func _play_sfx(path: String) -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am and am.has_method("play_sfx"):
		am.play_sfx(path)
