extends "res://scenes/world/interactable.gd"
class_name TownNPC
## Story NPC with directional idle sprite, optional quest emote badge,
## faceset dialogue, and quest/shop interactions.

const EMOTE_QUEST := preload("res://Sprites/Ui/Emote/emote1.png")
const EMOTE_TURNIN := preload("res://Sprites/Ui/Emote/emote2.png")

@export var npc_id: StringName = &"elder_rowan"
@export var display_name: String = "Elder Rowan"
@export var idle_texture: Texture2D
@export var portrait_texture: Texture2D

@onready var body_sprite: Sprite2D = get_node_or_null("BodySprite") as Sprite2D
@onready var emote_sprite: Sprite2D = get_node_or_null("EmoteSprite") as Sprite2D


func _ready() -> void:
	super._ready()
	set_prompt_text(display_name)
	_apply_sprite()
	var bus := get_node_or_null("/root/EventBus")
	if bus:
		if bus.has_signal("on_quest_updated"):
			bus.on_quest_updated.connect(_on_quest_updated)
		if bus.has_signal("on_inventory_updated"):
			bus.on_inventory_updated.connect(_refresh_emote)
	_refresh_emote()


func _apply_sprite() -> void:
	if body_sprite and idle_texture:
		body_sprite.texture = idle_texture
		body_sprite.region_enabled = true
		body_sprite.region_rect = Rect2(0, 0, 16, 16)


func _face_player(player: Node) -> void:
	if body_sprite == null or not (player is Node2D):
		return
	var delta := (player as Node2D).global_position - global_position
	var x_off := 0
	if absf(delta.x) > absf(delta.y):
		x_off = 48 if delta.x > 0.0 else 32
	else:
		x_off = 0 if delta.y >= 0.0 else 16
	body_sprite.region_rect = Rect2(x_off, 0, 16, 16)


func _on_quest_updated(_quest_id: StringName) -> void:
	_refresh_emote()


func _refresh_emote() -> void:
	if emote_sprite == null:
		return
	var qm := get_node_or_null("/root/QuestManager")
	if qm == null:
		emote_sprite.visible = false
		return

	var tex: Texture2D = null
	match npc_id:
		&"elder_rowan":
			if qm.is_quest_active(&"main_seals"):
				tex = EMOTE_QUEST
		&"master_kaito":
			if not qm.is_quest_completed(&"dojo_trial"):
				tex = EMOTE_QUEST
		&"merchant_mira":
			if not qm.is_quest_completed(&"merchant_supply"):
				tex = EMOTE_TURNIN if _player_has_item(&"iron_bar", 3) else EMOTE_QUEST
		&"priestess_lyra":
			if not qm.is_quest_completed(&"shrine_blessing"):
				tex = EMOTE_QUEST
	emote_sprite.texture = tex
	emote_sprite.visible = tex != null


func interact(player: Node) -> void:
	_face_player(player)
	match npc_id:
		&"elder_rowan":
			_talk_elder(player)
		&"master_kaito":
			_talk_master(player)
		&"merchant_mira":
			_talk_merchant(player)
		&"priestess_lyra":
			_talk_priestess(player)
		&"captain_vance":
			_talk_captain()
		_:
			_emit_dialogue([ "Safe travels, adventurer." ], [])


func _talk_elder(player: Node) -> void:
	var qm := get_node_or_null("/root/QuestManager")
	if qm == null:
		return

	if bool(qm.get("campaign_victory")):
		_emit_dialogue([
			"Oakvale breathes free once more! The Demon Citadel's curse is broken.",
			"Your name will be remembered across every hearth from here to the Sunscorched Sands."
		], [])
		return

	if qm.is_quest_active(&"main_seals"):
		var lines := [
			"Thank the light you're here, young ranger! A tremor from the south just shattered our valley's peace.",
			"The Demon Cyclops has awakened inside the Demon Citadel and corrupted the Three Elemental Seals: Darkwood Ruins to the east, Sunscorched Desert to the northeast, and Shadowfen to the south.",
			"Take these supplies—cleanse all three Seal Shrines to break the Citadel barrier!"
		]
		var choices := [{
			"label": "Accept Quest (The Three Seals)",
			"callback": _on_accept_main_seals.bind(player),
		}]
		_emit_dialogue(lines, choices)
		return

	var seals: int = qm.get_cleansed_seal_count()
	if seals < 3:
		_emit_dialogue([
			"You have cleansed %d of 3 Elemental Seals so far." % seals,
			"Look east for Darkwood Ruins, northeast for the Sunscorched Desert Keep, and south for the Shadowfen Gauntlet."
		], [])
	else:
		_emit_dialogue([
			"All Three Seals shine pure again—the Demon Citadel barrier has shattered!",
			"Strike down the Demon Cyclops in the southeast Citadel arena and save Oakvale!"
		], [])


func _grant_elder_aid(player: Node) -> void:
	var inv := player.get("inventory_component") as InventoryComponent
	if inv:
		inv.gold += 50
		var pot := load("res://resources/items/catalog/life_potion.tres") as ItemData
		if pot:
			inv.add_item(pot, 2, false)
		var bus := get_node_or_null("/root/EventBus")
		if bus and bus.has_signal("on_inventory_updated"):
			bus.on_inventory_updated.emit()
	if player.has_method("add_exp"):
		player.add_exp(30.0)


func _talk_master(_player: Node) -> void:
	var qm := get_node_or_null("/root/QuestManager")
	if qm == null:
		return
	if qm.is_quest_completed(&"dojo_trial"):
		_emit_dialogue([
			"Your stance is sharp! Keep weaving Quick Slash between strikes."
		], [])
		return
	if qm.is_quest_active(&"dojo_trial"):
		_emit_dialogue([
			"The Dojo Sparring Slime is waiting right here in the eastern courtyard!",
			"Press [Space] to strike it down and earn your Blade Mastery bonus."
		], [])
		return

	var choices := [
		{
			"label": "Accept Dojo Trial",
			"callback": _on_accept_dojo,
		},
		{
			"label": "Maybe Later",
			"callback": Callable(),
		}
	]
	_emit_dialogue([
		"Welcome to the Oakvale Dojo! Before facing the beasts of Darkwood, sharpen your reflexes.",
		"Will you take on my Way of the Blade trial?"
	], choices)


func _talk_merchant(player: Node) -> void:
	var qm := get_node_or_null("/root/QuestManager")
	var inv := player.get("inventory_component") as InventoryComponent
	var choices: Array = []

	choices.append({
		"label": "Open Shop",
		"callback": _on_open_merchant_shop,
	})

	if qm and not qm.is_quest_completed(&"merchant_supply"):
		if qm.is_quest_active(&"merchant_supply") and _player_has_item(&"iron_bar", 3):
			choices.append({
				"label": "Deliver 3 Iron Ingots (+120g, 2 Mana Vials)",
				"callback": _on_deliver_ingots.bind(inv),
			})
		elif not qm.is_quest_active(&"merchant_supply"):
			choices.append({
				"label": "Accept Caravan Supply Quest",
				"callback": _on_accept_merchant_quest,
			})

	choices.append({
		"label": "Leave",
		"callback": Callable(),
	})

	_emit_dialogue([
		"Welcome to Oakvale Outfitters! Our trade road to the Desert Bazaar has been cut off by monsters.",
		"If you can spare 3 Refined Iron Ingots, I'll pay well and stock up on vials for your journey!"
	], choices)


func _talk_priestess(player: Node) -> void:
	if player.has_method("reset_health"):
		player.reset_health()
	if player.has_method("reset_mana"):
		player.reset_mana()

	var qm := get_node_or_null("/root/QuestManager")
	if qm and not qm.is_quest_completed(&"shrine_blessing"):
		var choices := [{
			"label": "Receive Shrine Blessing (+10 HP/MP, 100 XP)",
			"callback": _on_accept_shrine_blessing.bind(player),
		}]
		_emit_dialogue([
			"Peace upon you, traveler. The river waters here still hold Oakvale's ancient serenity.",
			"I have mended your wounds and spirit. Kneel and accept the River Shrine's blessing."
		], choices)
		return

	_emit_dialogue([
		"Your health and mana are restored. May the river's light guide you through Shadowfen."
	], [])


func _on_accept_main_seals(player: Node) -> void:
	var qm := get_node_or_null("/root/QuestManager")
	_grant_elder_aid(player)
	if qm:
		qm.complete_quest(&"main_seals")
	_autosave()


func _on_accept_dojo() -> void:
	var qm := get_node_or_null("/root/QuestManager")
	if qm:
		qm.start_quest(&"dojo_trial")
	_autosave()


func _on_open_merchant_shop() -> void:
	var bus := get_node_or_null("/root/EventBus")
	if bus and bus.has_signal("on_shop_requested"):
		bus.on_shop_requested.emit(&"oakvale_merchant")


func _on_accept_merchant_quest() -> void:
	var qm := get_node_or_null("/root/QuestManager")
	if qm:
		qm.start_quest(&"merchant_supply")
	_autosave()


func _on_deliver_ingots(inv: InventoryComponent) -> void:
	var qm := get_node_or_null("/root/QuestManager")
	if _consume_item_by_id(inv, &"iron_bar", 3):
		inv.gold += 120
		var mp := load("res://resources/items/catalog/mana_potion.tres") as ItemData
		if mp:
			inv.add_item(mp, 2, false)
		var bus := get_node_or_null("/root/EventBus")
		if bus and bus.has_signal("on_inventory_updated"):
			bus.on_inventory_updated.emit()
		if qm:
			qm.complete_quest(&"merchant_supply")
		_autosave()


func _on_accept_shrine_blessing(player: Node) -> void:
	var qm := get_node_or_null("/root/QuestManager")
	if qm and not qm.is_quest_active(&"shrine_blessing"):
		qm.start_quest(&"shrine_blessing")
	if player.has_method("apply_shrine_blessing"):
		player.apply_shrine_blessing(10.0, 10.0)
	if player.has_method("add_exp"):
		player.add_exp(100.0)
	if qm:
		qm.complete_quest(&"shrine_blessing")
	_autosave()


func _talk_captain() -> void:
	_emit_dialogue([
		"Hold fast, ranger! Beyond this East Gate lie the Darkwood Abandoned Ruins.",
		"Slimes, Cyclopes, and worse lurk among the mossy stones. Keep potions ready in your bag!"
	], [])


func _emit_dialogue(lines: Array, choices: Array) -> void:
	var bus := get_node_or_null("/root/EventBus")
	if bus and bus.has_signal("on_dialogue_requested"):
		bus.on_dialogue_requested.emit(display_name, portrait_texture, lines, choices)


func _player_has_item(item_id: StringName, needed: int) -> bool:
	var player := get_tree().get_first_node_in_group("player") if get_tree() else null
	var inv := player.get("inventory_component") as InventoryComponent if player else null
	if inv == null:
		return false
	var total := 0
	for slot: Dictionary in inv.slots:
		if not slot.is_empty():
			var item := slot.get("item") as ItemData
			if item and item.id == item_id:
				total += int(slot.get("quantity", 0))
	return total >= needed


func _consume_item_by_id(inv: InventoryComponent, item_id: StringName, needed: int) -> bool:
	if inv == null or needed <= 0:
		return false
	var remaining := needed
	for i in inv.slots.size():
		if remaining <= 0:
			break
		var slot: Dictionary = inv.slots[i]
		if slot.is_empty():
			continue
		var item := slot.get("item") as ItemData
		if item and item.id == item_id:
			var take := mini(remaining, int(slot.get("quantity", 0)))
			inv.remove_at(i, take)
			remaining -= take
	return remaining == 0


func _autosave() -> void:
	var sm := get_node_or_null("/root/SaveManager")
	if sm and sm.has_method("save_game"):
		sm.save_game()
