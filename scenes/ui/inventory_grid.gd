@tool
extends CenterContainer
## Placeholder 25-slot (5x5) inventory grid container.

@export var slot_count: int = 25
@export var columns_count: int = 5
@export var slot_scene: PackedScene

@onready var slot_grid: GridContainer = %SlotGrid


func _ready() -> void:
	if slot_grid:
		slot_grid.columns = columns_count
		# Populate dynamically at runtime if empty, or keep baked placeholder slots from the scene.
		if slot_grid.get_child_count() == 0 and slot_scene != null:
			for i in slot_count:
				var slot := slot_scene.instantiate()
				slot.name = "Slot_%02d" % (i + 1)
				slot_grid.add_child(slot)
