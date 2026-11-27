extends CenterContainer
## Paper-doll equipment layout (Helmet, Sword, Portrait, Ring, Chest, Legs)
## populated with dummy RPG items for hover inspection.

signal item_hovered(slot: Control, item_data: Dictionary)
signal item_unhovered(slot: Control)

const ARMOR_SHEET := preload("res://Sprites/armor-sheet.png")
const SWORD_ICON := preload("res://Sprites/Items/Weapons/Sword/Sprite.png")
const RING_ICON := preload("res://Sprites/Ui/Skill Icon/Items & Weapon/Ring.png")

@onready var helmet_slot: PanelContainer = %HelmetSlot
@onready var sword_slot: PanelContainer = %SwordSlot
@onready var ring_slot: PanelContainer = %RingSlot
@onready var chest_slot: PanelContainer = %ChestSlot
@onready var legs_slot: PanelContainer = %LegsSlot


func _ready() -> void:
	_populate_dummy_items()
	for slot: PanelContainer in [helmet_slot, sword_slot, ring_slot, chest_slot, legs_slot]:
		if slot:
			slot.slot_hovered.connect(_on_slot_hovered)
			slot.slot_unhovered.connect(_on_slot_unhovered)


func _make_armor_region(x_px: int, y_px: int) -> AtlasTexture:
	var at := AtlasTexture.new()
	at.atlas = ARMOR_SHEET
	at.region = Rect2(x_px, y_px, 32, 32)
	return at


func _populate_dummy_items() -> void:
	var dummy_items := {
		helmet_slot: {
			"name": "Iron Vanguard Helm",
			"slot": "Helmet",
			"rarity": "Common",
			"rarity_color": Color(0.88, 0.91, 0.94, 1.0),
			"stats": ["+4 Max Health", "+5% Crit Resist"],
			"description": "Forged in Oakvale to turn aside glancing blows.",
			"icon": _make_armor_region(32, 0),
		},
		sword_slot: {
			"name": "Oakvale Steel Blade",
			"slot": "Sword",
			"rarity": "Uncommon",
			"rarity_color": Color(0.48, 0.92, 0.56, 1.0),
			"stats": ["+6 Damage", "+8% Crit Chance"],
			"description": "A balanced steel blade favored by town rangers.",
			"icon": SWORD_ICON,
		},
		chest_slot: {
			"name": "Knight's Iron Cuirass",
			"slot": "Chest",
			"rarity": "Uncommon",
			"rarity_color": Color(0.48, 0.92, 0.56, 1.0),
			"stats": ["+8 Max Health", "+2 Damage"],
			"description": "Riveted steel plates lined with boiled leather.",
			"icon": _make_armor_region(0, 0),
		},
		legs_slot: {
			"name": "Scout's Iron Greaves",
			"slot": "Legs",
			"rarity": "Common",
			"rarity_color": Color(0.88, 0.91, 0.94, 1.0),
			"stats": ["+15 Move Speed", "+3 Max Health"],
			"description": "Light articulated greaves built for long patrols.",
			"icon": _make_armor_region(96, 0),
		},
		ring_slot: {
			"name": "Sapphire Focus Ring",
			"slot": "Ring",
			"rarity": "Rare",
			"rarity_color": Color(0.45, 0.76, 1.0, 1.0),
			"stats": ["+10% Crit Chance", "+25% Crit Damage", "+5 Max Mana"],
			"description": "Hums softly with concentrated arcane clarity.",
			"icon": RING_ICON,
		},
	}

	for slot: PanelContainer in dummy_items:
		if slot and slot.has_method("set_item_data"):
			slot.set_item_data(dummy_items[slot])


func _on_slot_hovered(slot: Control, item_data: Dictionary) -> void:
	item_hovered.emit(slot, item_data)


func _on_slot_unhovered(slot: Control) -> void:
	item_unhovered.emit(slot)
