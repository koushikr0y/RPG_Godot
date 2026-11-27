extends VBoxContainer
## Placeholder 9-skill (3x3) RPG Skills Panel. All skills start locked by default
## with lock icons and hover tooltip previews.

signal skill_hovered(slot: Control, tooltip_data: Dictionary)
signal skill_unhovered(slot: Control)

const SKILL_DEFS := [
	{
		"name": "Quick Slash",
		"icon": "res://Sprites/Ui/Skill Icon/Spell/Cut.png",
		"disabled_icon": "res://Sprites/Ui/Skill Icon/Spell/CutDisabled.png",
		"unlock_level": 2,
		"cost": "2 Mana",
		"power": "+8 Damage",
		"description": "A swift arc strike that cleaves enemies in front.",
	},
	{
		"name": "Iron Counter",
		"icon": "res://Sprites/Ui/Skill Icon/Spell/Counter.png",
		"disabled_icon": "res://Sprites/Ui/Skill Icon/Spell/CounterDisabled.png",
		"unlock_level": 3,
		"cost": "3 Mana",
		"power": "Parry +10 DMG",
		"description": "Brace your weapon and retaliate on impact.",
	},
	{
		"name": "Magic Weapon",
		"icon": "res://Sprites/Ui/Skill Icon/Spell/MagicWeapon.png",
		"disabled_icon": "res://Sprites/Ui/Skill Icon/Spell/MagicWeaponDisabled.png",
		"unlock_level": 4,
		"cost": "4 Mana",
		"power": "+5 Weapon DMG",
		"description": "Imbues your blade with arcane energy.",
	},
	{
		"name": "Fireball",
		"icon": "res://Sprites/Ui/Skill Icon/Spell/Fireball.png",
		"disabled_icon": "res://Sprites/Ui/Skill Icon/Spell/FireballDisabled.png",
		"unlock_level": 5,
		"cost": "5 Mana",
		"power": "14 Fire DMG",
		"description": "Hurls a blazing orb that scorches foes.",
	},
	{
		"name": "Water Canon",
		"icon": "res://Sprites/Ui/Skill Icon/Spell/WaterCanon.png",
		"disabled_icon": "res://Sprites/Ui/Skill Icon/Spell/WaterCanonDisabled.png",
		"unlock_level": 6,
		"cost": "5 Mana",
		"power": "12 Water DMG + Knockback",
		"description": "Blasts targets back with a pressurized jet.",
	},
	{
		"name": "Rock Spike",
		"icon": "res://Sprites/Ui/Skill Icon/Spell/RockSpike.png",
		"disabled_icon": "res://Sprites/Ui/Skill Icon/Spell/RockSpikeDisabled.png",
		"unlock_level": 7,
		"cost": "6 Mana",
		"power": "16 Earth DMG",
		"description": "Shatters the earth beneath nearby enemies.",
	},
	{
		"name": "Renewal",
		"icon": "res://Sprites/Ui/Skill Icon/Spell/Heal.png",
		"disabled_icon": "res://Sprites/Ui/Skill Icon/Spell/HealDisabled.png",
		"unlock_level": 8,
		"cost": "6 Mana",
		"power": "+10 Health",
		"description": "Channels restorative light to mend wounds.",
	},
	{
		"name": "Arcane Explosion",
		"icon": "res://Sprites/Ui/Skill Icon/Spell/Explosion.png",
		"disabled_icon": "res://Sprites/Ui/Skill Icon/Spell/ExplosionDisabled.png",
		"unlock_level": 10,
		"cost": "9 Mana",
		"power": "24 AoE DMG",
		"description": "Detonates a shockwave of pure mana around you.",
	},
	{
		"name": "Battle Mastery",
		"icon": "res://Sprites/Ui/Skill Icon/Spell/AttackUpgrade.png",
		"disabled_icon": "res://Sprites/Ui/Skill Icon/Spell/AttackUpgradeDisabled.png",
		"unlock_level": 12,
		"cost": "Passive",
		"power": "+15% Crit & DMG",
		"description": "Mastery of combat technique and lethal precision.",
	},
]

@onready var unlocked_label: Label = %UnlockedLabel
@onready var total_skills_label: Label = %TotalSkillsLabel
@onready var skill_grid: GridContainer = %SkillGrid


func _ready() -> void:
	_populate_skills()
	_sync_totals()


func _populate_skills() -> void:
	if skill_grid == null:
		return
	var slots := skill_grid.get_children()
	for i in mini(slots.size(), SKILL_DEFS.size()):
		var slot := slots[i] as PanelContainer
		var def: Dictionary = SKILL_DEFS[i]
		var data := {
			"name": def["name"],
			"locked": true,
			"unlock_level": def["unlock_level"],
			"cost": def["cost"],
			"power": def["power"],
			"description": def["description"],
			"icon": load(def["icon"]),
			"disabled_icon": load(def["disabled_icon"]),
		}
		if slot and slot.has_method("set_skill_data"):
			slot.set_skill_data(data)
		if slot and slot.has_signal("slot_hovered"):
			slot.slot_hovered.connect(_on_slot_hovered)
			slot.slot_unhovered.connect(_on_slot_unhovered)


func _sync_totals() -> void:
	var total := SKILL_DEFS.size()
	var unlocked := 0
	if skill_grid:
		total = skill_grid.get_child_count()
		for child in skill_grid.get_children():
			if child is PanelContainer and not bool(child.get("locked")):
				unlocked += 1
	if unlocked_label:
		unlocked_label.text = "Unlocked: %d / %d" % [unlocked, total]
	if total_skills_label:
		total_skills_label.text = "Total: %d" % total


func _on_slot_hovered(slot: Control, raw_data: Dictionary) -> void:
	var is_locked := bool(raw_data.get("locked", true))
	var unlock_lv := int(raw_data.get("unlock_level", 1))
	var tooltip_data := {
		"name": raw_data.get("name", "Skill"),
		"rarity": "Locked" if is_locked else "Unlocked",
		"slot": "Unlock Lv. %d" % unlock_lv if is_locked else str(raw_data.get("cost", "Skill")),
		"rarity_color": Color(0.78, 0.82, 0.88, 1.0) if is_locked else Color(1.0, 0.86, 0.42, 1.0),
		"stats": [str(raw_data.get("cost", "")), str(raw_data.get("power", ""))],
		"description": "%s\n%s" % [raw_data.get("description", ""), "Locked — reaches Lv. %d to unlock." % unlock_lv if is_locked else "Ready to use."],
	}
	skill_hovered.emit(slot, tooltip_data)


func _on_slot_unhovered(slot: Control) -> void:
	skill_unhovered.emit(slot)
