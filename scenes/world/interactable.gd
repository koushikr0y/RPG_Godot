extends Area2D
class_name Interactable
## Base proximity interactable detecting the Player (Layer 2) and displaying
## a floating [E] prompt when in range.

@export var prompt_text: String = "Talk"

@onready var prompt_box: Control = get_node_or_null("PromptAnchor/PromptBox") as Control
@onready var prompt_label: Label = find_child("PromptLabel", true, false) as Label

var _player_in_range: Node = null


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	monitoring = true
	monitorable = false
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	if prompt_label:
		prompt_label.text = prompt_text
	_set_prompt_visible(false)


func _unhandled_input(event: InputEvent) -> void:
	if _player_in_range == null:
		return
	if bool(_player_in_range.get("input_locked")):
		return
	if event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		interact(_player_in_range)


func interact(_player: Node) -> void:
	pass


func set_prompt_text(text: String) -> void:
	prompt_text = text
	if prompt_label:
		prompt_label.text = text


func _set_prompt_visible(is_visible: bool) -> void:
	if prompt_box:
		prompt_box.visible = is_visible
		if is_visible:
			prompt_box.reset_size()
			prompt_box.position = Vector2(-prompt_box.size.x * 0.5, -prompt_box.size.y)
	elif prompt_label:
		prompt_label.visible = is_visible


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		_player_in_range = body
		if not is_in_group("in_range_interactables"):
			add_to_group("in_range_interactables")
		_set_prompt_visible(true)
		_emit_interactable_state()


func _on_body_exited(body: Node2D) -> void:
	if body == _player_in_range:
		_player_in_range = null
		if is_in_group("in_range_interactables"):
			remove_from_group("in_range_interactables")
		_set_prompt_visible(false)
		_emit_interactable_state()


func _exit_tree() -> void:
	if is_in_group("in_range_interactables"):
		remove_from_group("in_range_interactables")
		_emit_interactable_state()


func _emit_interactable_state() -> void:
	var bus := get_node_or_null("/root/EventBus")
	if bus == null or not bus.has_signal("on_interactable_changed"):
		return
	var active := get_tree().get_nodes_in_group("in_range_interactables") if get_tree() else []
	if active.is_empty():
		bus.on_interactable_changed.emit(false, "")
	else:
		var top := active[-1]
		bus.on_interactable_changed.emit(true, str(top.get("prompt_text")))
