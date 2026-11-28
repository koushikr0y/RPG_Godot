@tool
class_name ItemData
extends Resource
## Data-driven RPG item template supporting consumables, equippable gear,
## crafting materials, and stat modifiers.

enum Category {
	CONSUMABLE,
	EQUIPMENT,
	MATERIAL,
}

enum EquipSlot {
	NONE,
	HELMET,
	SWORD,
	CHEST,
	LEGS,
	RING,
}

const EQUIP_SLOT_NAMES := {
	EquipSlot.NONE: "Material",
	EquipSlot.HELMET: "Helmet",
	EquipSlot.SWORD: "Sword",
	EquipSlot.CHEST: "Chest",
	EquipSlot.LEGS: "Legs",
	EquipSlot.RING: "Ring",
}

@export var id: StringName = &""
@export var display_name: String = "Item"
@export var category: Category = Category.MATERIAL
@export var equip_slot: EquipSlot = EquipSlot.NONE
@export var rarity: String = "Common"
@export var rarity_color: Color = Color(0.88, 0.91, 0.94, 1.0)
@export var icon: Texture2D
@export var stackable: bool = true
@export var max_stack: int = 99
@export var heal_hp: float = 0.0
@export var restore_mp: float = 0.0
@export var bonus_health: float = 0.0
@export var bonus_mana: float = 0.0
@export var bonus_damage: float = 0.0
@export var bonus_speed: float = 0.0
@export var bonus_crit_chance: float = 0.0
@export var bonus_crit_damage: float = 0.0
@export_multiline var description: String = ""


func get_slot_label() -> String:
	if category == Category.EQUIPMENT and EQUIP_SLOT_NAMES.has(equip_slot):
		return str(EQUIP_SLOT_NAMES[equip_slot])
	if category == Category.CONSUMABLE:
		return "Consumable"
	return "Material"


func get_stat_lines() -> Array[String]:
	var lines: Array[String] = []
	if heal_hp > 0.0:
		lines.append("Restores +%s HP" % _fmt_num(heal_hp))
	if restore_mp > 0.0:
		lines.append("Restores +%s MP" % _fmt_num(restore_mp))
	if bonus_damage != 0.0:
		lines.append("+%s Damage" % _fmt_num(bonus_damage))
	if bonus_health != 0.0:
		lines.append("+%s Max Health" % _fmt_num(bonus_health))
	if bonus_mana != 0.0:
		lines.append("+%s Max Mana" % _fmt_num(bonus_mana))
	if bonus_speed != 0.0:
		lines.append("+%s Move Speed" % _fmt_num(bonus_speed))
	if bonus_crit_chance != 0.0:
		lines.append("+%s%% Crit Chance" % _fmt_num(bonus_crit_chance))
	if bonus_crit_damage != 0.0:
		lines.append("+%s%% Crit Damage" % _fmt_num(bonus_crit_damage))
	return lines


func to_tooltip_dict(quantity: int = 1, action_hint: String = "") -> Dictionary:
	var stats := get_stat_lines()
	if quantity > 1:
		stats.append("Quantity: %d / %d" % [quantity, max_stack])
	var desc_text := description
	if not action_hint.is_empty():
		desc_text = "%s\n%s" % [desc_text, action_hint] if not desc_text.is_empty() else action_hint
	return {
		"name": display_name,
		"slot": get_slot_label(),
		"rarity": rarity,
		"rarity_color": rarity_color,
		"stats": stats,
		"description": desc_text,
		"icon": icon,
	}


func _fmt_num(val: float) -> String:
	if is_equal_approx(val, roundf(val)):
		return str(roundi(val))
	return "%.1f" % val
