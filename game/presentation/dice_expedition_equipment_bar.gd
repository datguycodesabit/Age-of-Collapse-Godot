class_name DiceExpeditionEquipmentBar
extends ScrollContainer
## Owned equipment is always represented. Only legal commands enable use.
signal item_pressed(item: String)
const Style := preload("res://game/presentation/dice_expedition_style.gd")
const Rules := preload("res://game/simulation/dice_expedition_rules.gd")
const ORDER := ["Sword", "Shield", "Boots", "Bow", "Energy Canister", "Coupon", "Pickaxe", "Shovel",
	"Energy Potion", "Energy Tonic", "Speed Potion", "Grenade", "Teleport Potion", "Thief’s Tools"]
var cards := HBoxContainer.new()

func _ready() -> void:
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	follow_focus = true
	custom_minimum_size.y = 76
	cards.add_theme_constant_override("separation", 6)
	add_child(cards)
	hide()

func show_inventory(player: Dictionary, hand: Dictionary, settings: Dictionary,
		actions: Array[Dictionary], can_use: bool) -> void:
	for child: Node in cards.get_children():
		cards.remove_child(child)
		child.queue_free()
	for item: String in ORDER:
		var quantity := int(hand.items.get(item, 0))
		var status := ""
		var detail := ""
		match item:
			"Sword":
				quantity = int(player.sword)
				status = "Equipped · Lv %d" % quantity
				detail = "+%d attack" % (quantity + int(settings.sword_bonus))
			"Shield":
				quantity = int(player.shield)
				status = "Equipped · Lv %d" % quantity
				detail = "Blocks up to %d damage" % DiceEnemyCombat.blocked(settings, quantity)
			"Boots":
				quantity = int(player.boots)
				status = "Equipped"
				detail = "Move up to %d squares for 1 Energy" % int(settings.boots_reach)
			"Bow":
				status = "Active"
				detail = "+%d attack" % Rules.BOW_DAMAGE
			"Energy Canister":
				status = "Active"
				detail = "+%d Energy at the start of each round" % Rules.CANISTER_REFILL
			"Coupon":
				status = "Active"
				detail = "Shop purchases cost 1 less gold"
			"Speed Potion":
				if hand.haste:
					status = "Active"
					detail = "Doubled movement range"
			"Grenade":
				if hand.grenade:
					status = "Armed"
					detail = "+%d attack in the opening combat exchange" % Rules.GRENADE_DAMAGE
		if quantity == 0 and status not in ["Active", "Armed"]:
			continue
		# Passive inventory items still require an owned copy.
		if quantity == 0 and item in ["Bow", "Energy Canister", "Coupon"]:
			continue
		var allowed := false
		for action: Dictionary in actions:
			if action.get("kind") == "use" and action.get("item") == item:
				allowed = true
		if status.is_empty():
			if not can_use:
				status = "Your turn to use"
			elif allowed:
				status = "Choose target" if item in ["Teleport Potion", "Thief’s Tools"] else "Use"
				if item == "Shovel":
					status += " · %d EN" % Rules.SHOVEL_COST
			else:
				status = "Unavailable"
				detail = _requirements(item, player, hand, settings)
		var button := Button.new()
		button.set_meta("item", item)
		button.set_meta("usable", allowed and can_use and item not in ["Bow", "Energy Canister", "Coupon"])
		var title := item
		if quantity > 1 and item not in ["Sword", "Shield"]:
			title += " ×%d" % quantity
		button.text = title + "\n" + status
		button.icon = Style.icon(Style.item_icon(item))
		button.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		button.theme_type_variation = &"ExpeditionGear"
		button.custom_minimum_size = Vector2(132, 54)
		button.add_theme_font_size_override("font_size", 13)
		button.add_theme_color_override("font_disabled_color", Style.MUTED)
		button.tooltip_text = title + " · " + (detail if not detail.is_empty() else status)
		button.accessibility_name = button.tooltip_text
		button.disabled = not bool(button.get_meta("usable"))
		button.pressed.connect(func() -> void: item_pressed.emit(item))
		cards.add_child(button)
	visible = cards.get_child_count() > 0

func set_input_blocked(blocked: bool) -> void:
	for card: Button in cards.get_children():
		card.disabled = blocked or not bool(card.get_meta("usable"))

func _requirements(item: String, player: Dictionary, hand: Dictionary, settings: Dictionary) -> String:
	if not hand.pick_options.is_empty():
		return "Choose your Pickaxe card first"
	match item:
		"Energy Potion", "Energy Tonic":
			return "Energy is full" if int(player.energy) >= int(settings.energy_cap) else "Restore Energy on your turn"
		"Pickaxe":
			return "Requires an unused mine or farm, enough Energy, and two remaining cards"
		"Shovel":
			return "Requires an unused mine or farm and %d Energy" % Rules.SHOVEL_COST
		"Thief’s Tools":
			return "Requires another living player in your underground zone with carried Treasure; banked gold cannot be stolen"
		"Teleport Potion":
			return "Requires a living player and an open destination in your underground zone"
	return "Unavailable during the current action"
