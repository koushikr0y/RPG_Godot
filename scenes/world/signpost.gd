extends "res://scenes/world/interactable.gd"
## Interactive wooden signpost that opens DialogueBox with directional lore & travel guidance.

@export var sign_title: String = "Wooden Signpost"
@export var sign_lines: PackedStringArray = []


func _ready() -> void:
	prompt_text = "Read"
	super._ready()


func interact(_player: Node) -> void:
	if sign_lines.is_empty():
		return
	var bus := get_node_or_null("/root/EventBus")
	if bus and bus.has_signal("on_dialogue_requested"):
		bus.on_dialogue_requested.emit(sign_title, null, Array(sign_lines), [])
