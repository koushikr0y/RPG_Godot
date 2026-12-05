extends PanelContainer
## Oakvale Merchant Shop overlay supporting buying consumables/equipment
## (including Tier-2 stock unlocked by merchant_supply) and selling bag loot for Gold.

const BUY_CATALOG := [
	{ "path": "res://resources/items/catalog/life_potion.tres", "price": 25, "tier2": false },
	{ "path": "res://resources/items/catalog/mana_potion.tres", "price": 25, "tier2": false },
	{ "path": "res://resources/items/catalog/onigiri.tres", "price": 20, "tier2": false },
	{ "path": "res://resources/items/catalog/scouts_greaves.tres", "price": 65, "tier2": false },
	{ "path": "res://resources/items/catalog/iron_helm.tres", "price": 75, "tier2": false },
	{ "path": "res://resources/items/catalog/knights_cuirass.tres", "price": 110, "tier2": false },
	{ "path": "res://resources/items/catalog/sapphire_ring.tres", "price": 125, "tier2": false },
	{ "path": "res://resources/items/catalog/katana_blade.tres", "price": 160, "tier2": false },
	{ "path": "res://resources/items/catalog/fire_scroll.tres", "price": 60, "tier2": true },
	{ "path": "res://resources/items/catalog/sunfire_blade.tres", "price": 240, "tier2": true },
	{ "path": "res://resources/items/catalog/guardian_plate.tres", "price": 220, "tier2": true },
]

const SELL_VALUES := {
	&"iron_bar": 15,
	&"ruby_gem": 45,
	&"fire_scroll": 30,
	&"life_potion": 10,
	&"mana_potion": 10,
	&"onigiri": 8,
	&"oakvale_sword": 60,
	&"katana_blade": 75,
	&"sunfire_blade": 115,
	&"guardian_plate": 105,
	&"iron_helm": 35,
	&"knights_cuirass": 50,
	&"scouts_greaves": 35,
	&"sapphire_ring": 65,
	&"desert_mirage_boots": 120,
	&"tengu_demonblade": 160,
}

@onready var gold_label: Label = %ShopGoldLabel
@onready var stock_status_label: Label = %ShopStockLabel
@onready var buy_list: VBoxContainer = %ShopBuyList
@onready var sell_list: VBoxContainer = %ShopSellList
@onready var close_btn: Button = %ShopCloseBtn

var _rewarded_ad_btn: Button = null


func _ready() -> void:
	visible = false
	if close_btn:
		close_btn.pressed.connect(close_shop)
		var hdr := close_btn.get_parent()
		if hdr:
			_rewarded_ad_btn = Button.new()
			_rewarded_ad_btn.name = "ShopRewardedAdBtn"
			_rewarded_ad_btn.text = "+75g (Ad)"
			_rewarded_ad_btn.custom_minimum_size = Vector2(96, 28)
			_rewarded_ad_btn.visible = false
			_rewarded_ad_btn.pressed.connect(_on_shop_rewarded_ad_pressed)
			hdr.add_child(_rewarded_ad_btn)
			hdr.move_child(_rewarded_ad_btn, close_btn.get_index())
	var bus := get_node_or_null("/root/EventBus")
	if bus:
		if bus.has_signal("on_shop_requested"):
			bus.on_shop_requested.connect(_on_shop_requested)
		if bus.has_signal("on_inventory_updated"):
			bus.on_inventory_updated.connect(_on_inventory_changed)
		if bus.has_signal("on_quest_updated"):
			bus.on_quest_updated.connect(_on_quest_changed)


func _input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("pause_menu"):
		get_viewport().set_input_as_handled()
		close_shop()


func open_shop() -> void:
	visible = true
	_set_player_locked(true)
	refresh()


func close_shop() -> void:
	if not visible:
		return
	visible = false
	_set_player_locked(false)


func _on_shop_requested(_merchant_id: StringName) -> void:
	open_shop()


func _on_inventory_changed() -> void:
	if visible:
		refresh()


func _on_quest_changed(_qid: StringName) -> void:
	if visible:
		refresh()


func refresh() -> void:
	var inv := _get_inventory()
	var qm := get_node_or_null("/root/QuestManager")
	var tier2 := qm != null and qm.has_method("is_quest_completed") and bool(qm.is_quest_completed(&"merchant_supply"))
	var cg := get_node_or_null("/root/CrazyGamesManager")
	if _rewarded_ad_btn:
		_rewarded_ad_btn.visible = cg != null and cg.has_method("is_ad_available") and bool(cg.is_ad_available())

	if gold_label:
		gold_label.text = "Gold: %d" % (inv.gold if inv else 0)
	if stock_status_label:
		stock_status_label.text = "Tier-2 Caravan Stock Unlocked!" if tier2 else "Complete Caravan Supply for Tier-2 Gear"

	_populate_buy_list(inv, tier2)
	_populate_sell_list(inv)


func _populate_buy_list(inv: InventoryComponent, tier2_unlocked: bool) -> void:
	if buy_list == null:
		return
	for child in buy_list.get_children():
		child.queue_free()

	for entry: Dictionary in BUY_CATALOG:
		if bool(entry.get("tier2", false)) and not tier2_unlocked:
			continue
		var item := load(str(entry["path"])) as ItemData
		if item == null:
			continue
		var price := int(entry["price"])
		var row := _make_item_row(item, price, "Buy (%dg)" % price, inv != null and inv.gold >= price)
		var btn := row.get_child(row.get_child_count() - 1) as Button
		btn.pressed.connect(_on_buy_pressed.bind(item, price))
		buy_list.add_child(row)


func _populate_sell_list(inv: InventoryComponent) -> void:
	if sell_list == null:
		return
	for child in sell_list.get_children():
		child.queue_free()
	if inv == null:
		return

	for i in inv.slots.size():
		var slot: Dictionary = inv.slots[i]
		if slot.is_empty():
			continue
		var item := slot.get("item") as ItemData
		var qty := int(slot.get("quantity", 0))
		if item == null or qty <= 0:
			continue
		var price := int(SELL_VALUES.get(item.id, 10))
		var row := _make_item_row(item, price, "Sell (+%dg)" % price, true, qty)
		var btn := row.get_child(row.get_child_count() - 1) as Button
		btn.pressed.connect(_on_sell_pressed.bind(i, price))
		sell_list.add_child(row)


func _make_item_row(item: ItemData, _price: int, btn_text: String, enabled: bool, qty: int = 1) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)

	var icon_rect := TextureRect.new()
	icon_rect.texture = item.icon
	icon_rect.custom_minimum_size = Vector2(24, 24)
	icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(icon_rect)

	var name_lbl := Label.new()
	name_lbl.text = "%s x%d" % [item.display_name, qty] if qty > 1 else item.display_name
	name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_lbl.theme_type_variation = &"TooltipDesc"
	row.add_child(name_lbl)

	var btn := Button.new()
	btn.text = btn_text
	btn.disabled = not enabled
	btn.custom_minimum_size = Vector2(104, 28)
	row.add_child(btn)
	return row


func _on_buy_pressed(item: ItemData, price: int) -> void:
	var inv := _get_inventory()
	if inv == null or inv.gold < price:
		return
	var leftover := inv.add_item(item, 1, false)
	if leftover == 0:
		inv.gold -= price
		var bus := get_node_or_null("/root/EventBus")
		if bus and bus.has_signal("on_inventory_updated"):
			bus.on_inventory_updated.emit()
		var sm := get_node_or_null("/root/SaveManager")
		if sm and sm.has_method("save_game"):
			sm.save_game()
		refresh()


func _on_sell_pressed(slot_idx: int, price: int) -> void:
	var inv := _get_inventory()
	if inv == null:
		return
	if inv.remove_at(slot_idx, 1):
		inv.gold += price
		var bus := get_node_or_null("/root/EventBus")
		if bus and bus.has_signal("on_inventory_updated"):
			bus.on_inventory_updated.emit()
		var sm := get_node_or_null("/root/SaveManager")
		if sm and sm.has_method("save_game"):
			sm.save_game()
		refresh()


func _on_shop_rewarded_ad_pressed() -> void:
	var cg := get_node_or_null("/root/CrazyGamesManager")
	if cg == null or not cg.is_ad_available():
		return
	var inv := _get_inventory()
	if inv == null:
		return
	if _rewarded_ad_btn != null:
		_rewarded_ad_btn.disabled = true
	var rewarded: bool = await cg.request_rewarded_ad()
	if _rewarded_ad_btn != null:
		_rewarded_ad_btn.disabled = false
	if not rewarded:
		return
	inv = _get_inventory()
	if inv != null:
		inv.gold += 75
	var bus := get_node_or_null("/root/EventBus")
	if bus and bus.has_signal("on_inventory_updated"):
		bus.on_inventory_updated.emit()
	var sm := get_node_or_null("/root/SaveManager")
	if sm and sm.has_method("save_game"):
		sm.save_game()
	refresh()


func _get_inventory() -> InventoryComponent:
	if get_tree() == null:
		return null
	var p := get_tree().get_first_node_in_group("player")
	return p.get("inventory_component") as InventoryComponent if p else null


func _set_player_locked(locked: bool) -> void:
	if get_tree() == null:
		return
	var p := get_tree().get_first_node_in_group("player")
	if p and p.has_method("set_input_locked"):
		p.set_input_locked(locked)
