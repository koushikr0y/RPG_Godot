extends PanelContainer
## Bottom-left 4-slot skill hotbar showing active skills bound to keys 1-4
## (chosen from the 9-skill pool). Placeholder UI only; no skill casting yet.

signal skill_hovered(slot: Control, tooltip_data: Dictionary)
signal skill_unhovered(slot: Control)

const HOTBAR_SLOTS := [
	{
		"hotkey": 1,
		"key_icon": "res://Sprites/Ui/Input/Keyboard/Key1.png",
		"name": "Quick Slash",
		"icon": "res://Sprites/Ui/Skill Icon/Spell/Cut.png",
		"cost": "2 Mana",
		"power": "+8 Damage",
		"description": "A swift arc strike that cleaves enemies in front.",
	},
	{
		"hotkey": 2,
		"key_icon": "res://Sprites/Ui/Input/Keyboard/Key2.png",
		"name": "Fireball",
		"icon": "res://Sprites/Ui/Skill Icon/Spell/Fireball.png",
		"cost": "5 Mana",
		"power": "14 Fire DMG",
		"description": "Hurls a blazing orb that scorches foes.",
	},
	{
		"hotkey": 3,
		"key_icon": "res://Sprites/Ui/Input/Keyboard/Key3.png",
		"name": "Water Canon",
		"icon": "res://Sprites/Ui/Skill Icon/Spell/WaterCanon.png",
		"cost": "5 Mana",
		"power": "12 Water DMG + Knockback",
		"description": "Blasts targets back with a pressurized jet.",
	},
	{
		"hotkey": 4,
		"key_icon": "res://Sprites/Ui/Input/Keyboard/Key4.png",
		"name": "Renewal",
		"icon": "res://Sprites/Ui/Skill Icon/Spell/Heal.png",
		"cost": "6 Mana",
		"power": "+10 Health",
		"description": "Channels restorative light to mend wounds.",
	},
]

@onready var hotbar_row: HBoxContainer = %HotbarRow


func _ready() -> void:
	_populate_hotbar()


func _populate_hotbar() -> void:
	if hotbar_row == null:
		return
	var count := mini(HOTBAR_SLOTS.size(), hotbar_row.get_child_count())
	for i in count:
		var slot := hotbar_row.get_child(i)
		var def: Dictionary = HOTBAR_SLOTS[i]
		var slot_payload := {
			"hotkey": int(def["hotkey"]),
			"key_icon": load(str(def["key_icon"])),
			"name": str(def["name"]),
			"icon": load(str(def["icon"])),
			"cost": str(def["cost"]),
			"power": str(def["power"]),
			"description": str(def["description"]),
		}
		if slot.has_method("set_slot_data"):
			slot.set_slot_data(slot_payload)
		if slot.has_signal("slot_hovered") and not slot.slot_hovered.is_connected(_on_slot_hovered):
			slot.slot_hovered.connect(_on_slot_hovered)
		if slot.has_signal("slot_unhovered") and not slot.slot_unhovered.is_connected(_on_slot_unhovered):
			slot.slot_unhovered.connect(_on_slot_unhovered)


func _on_slot_hovered(slot: Control, skill_data: Dictionary) -> void:
	var hk := int(skill_data.get("hotkey", 1))
	var tooltip_data := {
		"name": str(skill_data.get("name", "Skill")),
		"rarity": "Hotkey [%d]" % hk,
		"rarity_color": Color(0.55, 0.9, 1.0, 1.0),
		"slot": "Active Skill (4 / 9 Equipped)",
		"stats": [
			"Cost: %s" % str(skill_data.get("cost", "-")),
			"Effect: %s" % str(skill_data.get("power", "-")),
		],
		"description": str(skill_data.get("description", "")),
	}
	skill_hovered.emit(slot, tooltip_data)


func _on_slot_unhovered(slot: Control) -> void:
	skill_unhovered.emit(slot)
