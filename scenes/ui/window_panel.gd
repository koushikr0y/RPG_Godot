@tool
extends PanelContainer
## Reusable dynamic RPG window panel for Equipment, Inventory, Stats, and Skills.

@export var panel_title: String = "Panel":
	set(value):
		panel_title = value
		_sync_header()

@export var panel_icon: Texture2D:
	set(value):
		panel_icon = value
		_sync_header()

@export var content_scene: PackedScene

@onready var title_icon: TextureRect = %TitleIcon
@onready var title_label: Label = %TitleLabel
@onready var body_container: VBoxContainer = %BodyContainer


func _ready() -> void:
	_sync_header()
	if content_scene and body_container and body_container.get_child_count() == 0:
		var content := content_scene.instantiate()
		body_container.add_child(content)


func _sync_header() -> void:
	if not is_node_ready():
		return
	if title_label:
		title_label.text = panel_title
	if title_icon:
		title_icon.texture = panel_icon
		title_icon.visible = panel_icon != null
