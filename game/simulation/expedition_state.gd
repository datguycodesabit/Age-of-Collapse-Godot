class_name ExpeditionState
extends RefCounted

var energy: int
var equipment := PackedStringArray()
var bought_at: Dictionary[String, bool] = {}
var visited_sites: Dictionary[String, bool] = {}
var entered_cave: bool
var extracted: bool
var character: Dictionary
var boss_row: int = -1
var boss_health: int
var outcome: StringName
var _character_seed: int

var _treasure: Array[Dictionary] = []
var _deck: Array[int] = []
var _treasure_deck: Array[int] = []
var _equipment_deck: Array[int] = []
var _loot_rng := RandomNumberGenerator.new()
var _rng := RandomNumberGenerator.new()


func _init(seed: int) -> void:
	_rng.seed = seed * 3 + 7
	_character_seed = seed * 3 + 8
	_loot_rng.seed = seed * 3 + 9
	_shuffle(_treasure_deck, ExpeditionRules.TREASURE_CARDS.size(), _loot_rng)
	_shuffle(_equipment_deck, ExpeditionRules.EQUIPMENT_CARDS.size(), _loot_rng)


func begin_round(round_number: int) -> void:
	if round_number == 1:
		var character_rng := RandomNumberGenerator.new()
		character_rng.seed = _character_seed
		character = ExpeditionRules.CHARACTERS[character_rng.randi_range(0, ExpeditionRules.CHARACTERS.size() - 1)].duplicate()
	var amount := ExpeditionRules.START_ENERGY if round_number == 1 else energy + ExpeditionRules.ENERGY_PER_ROUND
	energy = clampi(amount, 0, ExpeditionRules.MAX_ENERGY)


func move_cost(zone: MapData.DepthZone) -> int:
	if zone < MapData.DepthZone.TWILIGHT:
		return ExpeditionRules.MOVE_COST
	var discount := ExpeditionRules.FLASHLIGHT_DISCOUNT if String(ExpeditionRules.FLASHLIGHT) in equipment else 0
	return maxi(1, ExpeditionRules.DARK_MOVE_COST - discount - int(character.get("dark_discount", 0)))


func discover(tile_id: String) -> Dictionary:
	if visited_sites.has(tile_id):
		return {}
	visited_sites[tile_id] = true
	if _deck.is_empty():
		_shuffle(_deck, ExpeditionRules.DISCOVERY_CARDS.size(), _rng)
	if _deck.is_empty():
		return {"kind": &"site_discovered", "outcome": &"nothing", "tile": tile_id}
	var card := ExpeditionRules.DISCOVERY_CARDS[_deck.pop_back()]
	var event := {"kind": &"site_discovered", "outcome": card.kind, "tile": tile_id,
		"discovery_remaining": _deck.size()}
	match card.kind:
		&"treasure":
			if _treasure_deck.is_empty():
				_shuffle(_treasure_deck, ExpeditionRules.TREASURE_CARDS.size(), _loot_rng)
			if _treasure_deck.is_empty():
				event["outcome"] = &"nothing"
			else:
				var reward := ExpeditionRules.TREASURE_CARDS[_treasure_deck.pop_back()]
				_treasure.append({"kind": &"treasure", "name": reward.name,
					"value": _loot_rng.randi_range(int(reward.min), int(reward.max))})
				event["reward_remaining"] = _treasure_deck.size()
		&"equipment":
			if _equipment_deck.is_empty():
				event["outcome"] = &"nothing"
			else:
				event["equipment"] = _draw_equipment()
				event["reward_remaining"] = _equipment_deck.size()
		&"monster":
			var roll := _rng.randi_range(1, 6)
			var loss := mini(energy, ExpeditionRules.MONSTER_ENERGY_LOSS) if roll + int(character.get("escape_bonus", 0)) + _equipment_bonus("escape_bonus") < ExpeditionRules.MONSTER_ROLL_TO_ESCAPE else 0
			energy -= loss
			event["roll"] = roll
			event["energy_lost"] = loss
	return event


func shop_reason(tile: String) -> StringName:
	if bought_at.has(tile):
		return &"shop_used"
	if _equipment_deck.is_empty():
		return &"shop_empty"
	return &"needs_treasure" if _treasure.is_empty() else &""


func buy_equipment(tile: String) -> Dictionary:
	var cheapest := 0
	for index: int in range(1, _treasure.size()):
		if int(_treasure[index].value) < int(_treasure[cheapest].value):
			cheapest = index
	_treasure.remove_at(cheapest)
	bought_at[tile] = true
	var item := _draw_equipment()
	return {"kind": &"equipment_bought", "equipment": item, "reward_remaining": _equipment_deck.size()}


func _draw_equipment() -> String:
	var item := String(ExpeditionRules.EQUIPMENT_CARDS[_equipment_deck.pop_back()].name)
	equipment.append(item)
	return item


func _equipment_bonus(key: String) -> int:
	var bonus := 0
	for item: String in equipment:
		bonus += int(ExpeditionRules.equipment_card(item).get(key, 0))
	return bonus


func sweep(round_number: int, deepest_row: int) -> void:
	if round_number < ExpeditionRules.BOSS_ARRIVAL_ROUND:
		return
	if boss_row < 0:
		boss_health = ExpeditionRules.BOSS_HEALTH
	var turns := maxi(1, ExpeditionRules.DEADLINE_ROUND - ExpeditionRules.BOSS_ARRIVAL_ROUND)
	var elapsed := round_number - ExpeditionRules.BOSS_ARRIVAL_ROUND
	boss_row = maxi(0, deepest_row - floori(float(deepest_row * elapsed) / turns))


func attack_boss() -> Dictionary:
	energy -= ExpeditionRules.BOSS_ATTACK_COST
	var roll := _rng.randi_range(1, 6)
	var bonus := int(character.get("attack_bonus", 0)) + _equipment_bonus("attack_bonus")
	var hit := roll + bonus >= ExpeditionRules.BOSS_HIT_THRESHOLD
	boss_health -= int(hit)
	if boss_health == 0:
		_treasure.append({"kind": &"treasure", "name": "Boss hoard", "value": ExpeditionRules.BOSS_TREASURE})
		outcome = &"boss_defeated"
	return {"kind": &"boss_attacked", "roll": roll, "bonus": bonus, "hit": hit, "health": boss_health}


func treasure_cards() -> Array[Dictionary]:
	return _treasure.duplicate(true)


func private_snapshot() -> Dictionary:
	return {"treasure": treasure_cards(), "deck": _deck.duplicate(), "rng_state": _rng.state, "bought_at": bought_at.duplicate(),
		"treasure_deck": _treasure_deck.duplicate(), "equipment_deck": _equipment_deck.duplicate(),
		"loot_rng_state": _loot_rng.state}


func treasure_score() -> int:
	var score := 0
	for card: Dictionary in _treasure:
		score += int(card.value)
	return score


func _shuffle(deck: Array[int], size: int, rng: RandomNumberGenerator) -> void:
	for index: int in range(size):
		deck.append(index)
	for index: int in range(deck.size() - 1, 0, -1):
		var other := rng.randi_range(0, index)
		var card := deck[index]
		deck[index] = deck[other]
		deck[other] = card
