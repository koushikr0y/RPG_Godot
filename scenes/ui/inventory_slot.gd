@tool
extends PanelContainer
## Single inventory slot placeholder cell. Call set_item() / clear_slot() when wiring items later.

@onready var item_icon: TextureRect = %ItemIcon
@onready var count_label: Label = %CountLabel


func clear_slot() -> void:
	if item_icon:
		item_icon.texture = null
		item_icon.visible = false
	if count_label:
		count_label.text = ""
		count_label.visible = false


func set_item(icon: Texture2D, amount: int = 1) -> void:
	if item_icon:
		item_icon.texture = icon
		item_icon.visible = icon != null
	if count_label:
		count_label.text = str(amount) if amount > 1 else ""
		count_label.visible = amount > 1
