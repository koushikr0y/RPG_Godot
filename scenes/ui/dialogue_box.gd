extends PanelContainer
## Bottom-center Faceset Dialogue Box supporting multi-line speech,
## typewriter reveal, choice buttons, and player input locking.

signal dialogue_closed

const CHARS_PER_SEC := 55.0

@onready var portrait_rect: TextureRect = %DialoguePortrait
@onready var speaker_label: Label = %DialogueSpeaker
@onready var body_label: Label = %DialogueBody
@onready var hint_label: Label = %DialogueHint
@onready var choices_row: HBoxContainer = %DialogueChoices

var _lines: Array = []
var _choices: Array = []
var _line_index: int = 0
var _typing: bool = false
var _char_accum: float = 0.0


func _ready() -> void:
	visible = false
	var bus := get_node_or_null("/root/EventBus")
	if bus and bus.has_signal("on_dialogue_requested"):
		bus.on_dialogue_requested.connect(open_dialogue)


func _process(delta: float) -> void:
	if not visible or not _typing or body_label == null:
		return
	var total := body_label.get_total_character_count()
	if total <= 0:
		_finish_typing()
		return
	_char_accum += delta * CHARS_PER_SEC
	body_label.visible_characters = mini(total, int(_char_accum))
	if body_label.visible_characters >= total:
		_finish_typing()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("pause_menu"):
		get_viewport().set_input_as_handled()
		close_dialogue()
		return
	if event.is_action_pressed("interact") or event.is_action_pressed("attack"):
		get_viewport().set_input_as_handled()
		advance()


func _gui_input(event: InputEvent) -> void:
	if not visible:
		return
	var tap := false
	if event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
		tap = true
	elif event is InputEventMouseButton and (event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		tap = true
	if tap:
		accept_event()
		advance()


func open_dialogue(speaker_name: String, portrait: Texture2D, lines: Array, choices: Array = []) -> void:
	if lines.is_empty():
		return
	_lines = lines.duplicate()
	_choices = choices.duplicate()
	_line_index = 0

	if speaker_label:
		speaker_label.text = speaker_name
	if portrait_rect:
		portrait_rect.texture = portrait
		portrait_rect.visible = portrait != null

	_set_player_locked(true)
	visible = true
	_show_current_line()


func advance() -> void:
	if not visible:
		return
	if _typing and body_label:
		body_label.visible_characters = -1
		_finish_typing()
		return
	if _line_index < _lines.size() - 1:
		_line_index += 1
		_show_current_line()
		return
	if _choices.is_empty():
		close_dialogue()


func close_dialogue() -> void:
	if not visible:
		return
	visible = false
	_typing = false
	_clear_choices()
	_set_player_locked(false)
	dialogue_closed.emit()


func _show_current_line() -> void:
	_clear_choices()
	if body_label:
		body_label.text = str(_lines[_line_index])
		body_label.visible_characters = 0
	_char_accum = 0.0
	_typing = true
	_update_hint_and_choices()


func _finish_typing() -> void:
	_typing = false
	if body_label:
		body_label.visible_characters = -1
	_update_hint_and_choices()


func _update_hint_and_choices() -> void:
	var on_last := (_line_index >= _lines.size() - 1)
	if not _typing and on_last and not _choices.is_empty():
		if hint_label:
			hint_label.text = "Choose an option:"
		_populate_choices()
	else:
		if hint_label:
			var pm := get_node_or_null("/root/PlatformManager")
			var is_mob := pm != null and pm.has_method("is_mobile_controls_active") and bool(pm.is_mobile_controls_active())
			if is_mob:
				hint_label.text = "Tap to Continue" if not on_last or _typing else "Tap to Close"
			else:
				hint_label.text = "[E / Space] Continue" if not on_last or _typing else "[E / Space] Close"


func _populate_choices() -> void:
	if choices_row == null:
		return
	for i in _choices.size():
		var c: Dictionary = _choices[i]
		var btn := Button.new()
		btn.name = "DialogueChoice_%d" % i
		btn.text = str(c.get("label", "OK"))
		btn.custom_minimum_size = Vector2(110, 28)
		var cb: Variant = c.get("callback", Callable())
		btn.pressed.connect(_on_choice_pressed.bind(cb))
		choices_row.add_child(btn)
		if i == 0:
			btn.call_deferred("grab_focus")


func _on_choice_pressed(cb: Variant) -> void:
	close_dialogue()
	if cb is Callable and (cb as Callable).is_valid():
		(cb as Callable).call()


func _clear_choices() -> void:
	if choices_row == null:
		return
	for child in choices_row.get_children():
		child.queue_free()


func _set_player_locked(locked: bool) -> void:
	if get_tree() == null:
		return
	var player := get_tree().get_first_node_in_group("player")
	if player and player.has_method("set_input_locked"):
		player.set_input_locked(locked)
