class_name DiceExpeditionPlayer
extends RefCounted

var tile: int
var energy := DiceExpeditionRules.START_ENERGY
var sword := 0
var shield := 0
var boots := false
var killed := false
var carried: Array[int] = []
var banked: Array[int] = []
var items: Dictionary[String, int] = {}
var mined: Dictionary[int, bool] = {}
var haste := false
var grenade := false
var pick_pending := false
var found_tonic := false
var combat_rng := RandomNumberGenerator.new()
var item_rng := RandomNumberGenerator.new()


func _init(start: int, seed_value: int, seat: int) -> void:
	tile = start
	combat_rng.seed = seed_value + 93772619 + seat * 104729
	item_rng.seed = seed_value + seat * 104729


func has_item(item: String) -> bool:
	return items.get(item, 0) > 0


func give_item(item: String) -> void:
	items[item] = items.get(item, 0) + 1


func take_item(item: String) -> void:
	items[item] -= 1
	if items[item] == 0:
		items.erase(item)


static func total(cards: Array[int]) -> int:
	var gold := 0
	for value: int in cards:
		gold += value
	return gold
