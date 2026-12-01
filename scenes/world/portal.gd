extends "res://scenes/world/interactable.gd"
class_name ScenePortal
## Interactive doorway/portal transitioning seamlessly between Overworld and Cave Dungeons.

@export_file("*.tscn") var target_scene_path: String = "res://scenes/town/town.tscn"
@export var portal_label: String = "Enter Cavern"
@export var return_pos_in_town: Vector2 = Vector2.ZERO


func _ready() -> void:
	super._ready()
	set_prompt_text(portal_label)


func interact(player: Node) -> void:
	if target_scene_path.is_empty():
		return
	var st := get_node_or_null("/root/SceneTransition")
	if st and st.has_method("travel_to_scene"):
		st.travel_to_scene(target_scene_path, player, return_pos_in_town)
