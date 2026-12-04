class_name DiceExpeditionRules
extends RefCounted

const Enemy := preload("res://game/simulation/dice_enemy_combat.gd")

## The Python balance viewer's five-seat no-cache preset.
const WIDTH := 6
const HEIGHT := 10
const PLAYER_COUNT := 5
const ROUND_LIMIT := 15
const START_ENERGY := 4
const REFILL := 2
const ENERGY_CAP := 10
const MOVE_COST := 1
const MOVE_REACH := 2
const BOOTS_REACH := 4
const MINE_COST := 1
const FARM_COST := 2
const SHOVEL_COST := 2
const TONIC_GAIN := 3
const ENERGY_POTION_GAIN := 3
const CANISTER_REFILL := 1
const STARTER_GEAR_PRICE := 1
const UPGRADE_PRICE := 2
const BOOTS_PRICE := 2
const SWORD_BONUS := 1
const SHIELD_BLOCK := 1
const BOW_DAMAGE := 1
const GRENADE_DAMAGE := 4
const KNOCKDOWN_ZONES := 1
const BOSS_ARRIVAL := 12
const BOSS_ADVANCE := 4
const BOSS_LOOT_LOSS := 2
const BOSS_ENERGY_LOSS := 2

const ROWS := [
	"S.....", "......", "F..M..", "M....S", "....MF",
	".....M", "S.....", "S.....", ".M..M.", ".....F",
]
const GATES := [0, 5, 0]
const MONSTERS := [10, 13, 17]
const TREASURES := [15, 23, 28]
const MONSTER_HP := [Vector2i(1, 3), Vector2i(4, 6), Vector2i(7, 11)]
const TREASURE_VALUE := [Vector2i(4, 5), Vector2i(3, 6), Vector2i(8, 12)]
const ATTACK := [1, 2, 3]
const BOUNTY := [1, 2, 3]
const ITEMS := [
	["Pickaxe", "Pickaxe", "Bow", "Speed Potion", "Energy Potion", "Energy Potion",
		"Grenade", "Shovel", "Shovel", "Coupon"],
	["Pickaxe", "Bow", "Speed Potion", "Energy Potion", "Energy Canister", "Grenade",
		"Shovel", "Teleport Potion", "Thief’s Tools", "Coupon"],
	["Energy Potion", "Energy Canister", "Grenade", "Teleport Potion", "Thief’s Tools"],
]


static func deal(seed_value: int, settings: DiceExpeditionSettings = null) -> Array[Array]:
	if settings == null:
		settings = DiceExpeditionSettings.create()
	var shuffle_rng := RandomNumberGenerator.new()
	shuffle_rng.seed = seed_value + 365249069
	var value_rng := RandomNumberGenerator.new()
	value_rng.seed = seed_value + 803158657
	var decks: Array[Array] = [[]]
	for index: int in range(3):
		var pile: Array[Dictionary] = []
		var monsters := settings.in_zone("monsters", index + 1)
		var treasures := settings.in_zone("treasures", index + 1)
		_add_cards(pile, "Monster", index + 1, monsters)
		if settings.value("rolled_enemies"):
			for card_index: int in range(monsters):
				var archetype := card_index % Enemy.ARCHETYPES.size()
				var name: String = Enemy.ARCHETYPES[archetype]
				var profile := settings.monster_profile(index + 1, archetype)
				pile[card_index].merge({
					"name": "Z%d %s %d" % [index + 1, name, card_index + 1],
					"archetype": name, "value": profile[0], "attack_faces": profile[1],
				}, true)
		_add_cards(pile, "Treasure", index + 1, treasures)
		_add_cards(pile, "Nothing", index + 1, 50 - monsters - treasures - ITEMS[index].size())
		for item: String in ITEMS[index]:
			pile.append({"kind": "Item", "name": item})
		for last: int in range(pile.size() - 1, 0, -1):
			var index_to_swap := shuffle_rng.randi_range(0, last)
			var card := pile[last]
			pile[last] = pile[index_to_swap]
			pile[index_to_swap] = card
		for card: Dictionary in pile:
			match card.kind:
				"Monster":
					var rolled_hp := value_rng.randi_range(MONSTER_HP[index].x, MONSTER_HP[index].y)
					if not card.has("value"):
						card["value"] = rolled_hp
				"Treasure":
					card["value"] = value_rng.randi_range(
						settings.in_zone("treasure_min", index + 1), settings.in_zone("treasure_max", index + 1))
		decks.append(pile)
	return decks


static func _add_cards(pile: Array[Dictionary], kind: String, zone: int, count: int) -> void:
	for index: int in range(1, count + 1):
		pile.append({"kind": kind, "name": "Z%d %s %d" % [zone, kind, index]})
