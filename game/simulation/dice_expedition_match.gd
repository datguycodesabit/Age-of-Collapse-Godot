class_name DiceExpeditionMatch
extends RefCounted

const Rules := preload("res://game/simulation/dice_expedition_rules.gd")
const Board := preload("res://game/simulation/dice_expedition_board.gd")
const Enemy := preload("res://game/simulation/dice_enemy_combat.gd")
const SAVE_VERSION := 4
const LEGACY_TREASURE_RULES := {
	"treasures_1": 12, "treasures_2": 24,
	"treasure_min_1": 2, "treasure_max_1": 4, "treasure_min_2": 2,
}

var _seed: int
var _bot_policy_seed: int
var _settings: DiceExpeditionSettings
var _farm_uses: Dictionary[int, int] = {}
var _board: DiceExpeditionBoard
var _rocks: Dictionary[int, bool]
var _players: Array[DiceExpeditionPlayer] = []
var _decks: Array[Array]
var _round := 1
var _active := 0
var _revision := 0
var _boss_zone := 0
# Four means all three underground zones are open.
var _first_closed_zone := 4
var _boss_rng := RandomNumberGenerator.new()
var _boss_combat_rng := RandomNumberGenerator.new()
var _duel_rng := RandomNumberGenerator.new()
var _boss_defeated_by := -1
var _forfeited: Dictionary[int, bool] = {}
var _journal: Array[Dictionary] = []


func _init(seed_value: int, board: DiceExpeditionBoard = null, settings: DiceExpeditionSettings = null) -> void:
	_seed = seed_value
	_bot_policy_seed = ("dice-expedition-bot:%d" % _seed).sha256_buffer().decode_s64(0)
	_settings = DiceExpeditionSettings.create(settings.values() if settings != null else {})
	_board = board if board != null else Board.create(Rules.ROWS, Rules.GATES)
	_rocks = _board.initial_rocks()
	_decks = Rules.deal(_seed, _settings)
	_boss_rng.seed = _seed + 700000003
	_boss_combat_rng.seed = _seed + 431154793
	_duel_rng.seed = _seed + 503663093
	for seat: int in range(_settings.value("seats")):
		var player := DiceExpeditionPlayer.new(_board.exit_tile(0), _seed, seat)
		player.energy = _settings.value("start_energy")
		_players.append(player)


func snapshot() -> Dictionary:
	var seats: Array[Dictionary] = []
	for player: DiceExpeditionPlayer in _players:
		seats.append({
			"tile": player.tile, "energy": player.energy, "sword": player.sword,
			"shield": player.shield, "boots": player.boots, "killed": player.killed,
			"bank": DiceExpeditionPlayer.total(player.banked),
		})
	var standings: Array[int] = []
	var winners: Array[int] = []
	if _active < 0:
		for seat: int in range(seats.size()):
			if not seats[seat].killed and (Board.zone(seats[seat].tile) == 0 or seat == _boss_defeated_by):
				standings.append(seat)
		standings.sort_custom(func(a: int, b: int) -> bool:
			return seats[a].bank > seats[b].bank if seats[a].bank != seats[b].bank else a < b
		)
		for seat: int in standings:
			if seats[seat].bank == seats[standings[0]].bank:
				winners.append(seat)
	var boss_tile := _boss_tile()
	return {
		"round": _round, "actor": _active, "revision": _revision, "players": seats,
		"complete": _active < 0, "boss_zone": Board.zone(boss_tile) if boss_tile >= 0 else _boss_zone,
		"boss_tile": boss_tile, "boss_defeated_by": _boss_defeated_by,
		"boss_threshold": _advance_threshold() if boss_tile >= 0 else 0,
		"first_closed_zone": _first_closed_zone,
		"rocks": _rocks.keys(), "deck_remaining": [_decks[1].size(), _decks[2].size(), _decks[3].size()],
		"standings": standings, "winners": winners,
		"human_count": _settings.value("humans"), "round_limit": _settings.value("round_limit"),
		"boss_arrival": _settings.value("boss_arrival"),
	}


func _boss_tile() -> int:
	var arrival := _settings.value("boss_arrival")
	if _settings.value("rolled_enemies") and _active >= 0 and arrival > 0 and _round >= arrival and _first_closed_zone > 1:
		return _board.entrance(_first_closed_zone - 1)
	return -1


func _advance_threshold() -> int:
	if _settings.value("rolled_enemies"):
		return maxi(2, 5 - (_round - _settings.value("boss_arrival")))
	return _settings.value("boss_advance")


func board_layout() -> Dictionary:
	return _board.layout()


func settings_values() -> Dictionary:
	return _settings.values()


func bot_policy_seed() -> int:
	return _bot_policy_seed


func private_snapshot(actor: int) -> Dictionary:
	if actor < 0 or actor >= _players.size():
		return {}
	var player := _players[actor]
	var picks: Array[Dictionary] = []
	if player.pick_pending:
		var pile := _decks[Board.zone(player.tile)]
		for index: int in range(mini(2, pile.size())):
			picks.append(pile[index].duplicate(true))
	return {
		"carried": player.carried.duplicate(), "banked": player.banked.duplicate(),
		"items": player.items.duplicate(), "pick_options": picks, "mined": player.mined.keys(),
		"haste": player.haste, "grenade": player.grenade,
	}


func shop_price(actor: int, item: String) -> int:
	var player := _players[actor]
	var price := _settings.value("upgrade_price")
	match item:
		"Boots":
			price = _settings.value("boots_price")
		"Sword":
			if player.sword == 0:
				price = _settings.value("starter_gear_price")
		"Shield":
			if player.shield == 0:
				price = _settings.value("starter_gear_price")
	return maxi(0, price - int(player.has_item("Coupon")))


func _can_land(tile: int, taken: Dictionary[int, bool]) -> bool:
	return tile == _board.exit_tile(0) or not taken.has(tile)


func _occupied(actor: int) -> Dictionary[int, bool]:
	var taken: Dictionary[int, bool] = {}
	for seat: int in range(_players.size()):
		if seat != actor and not _players[seat].killed:
			taken[_players[seat].tile] = true
	return taken


func _site_open(player: DiceExpeditionPlayer, tile: int, mark: String) -> bool:
	var depth := Board.zone(tile)
	if depth == 0 or depth >= _first_closed_zone or _decks[depth].is_empty() or player.mined.has(tile):
		return false
	var farm_limit := _settings.value("farm_limit")
	return mark == "M" or (mark == "F" and (farm_limit == 0 or _farm_uses.get(tile, 0) < farm_limit))


func open_mining_sites(actor: int) -> Array[int]:
	var result: Array[int] = []
	if actor != _active or actor < 0:
		return result
	var taken := _occupied(actor)
	for tile: int in range(Board.TILE_COUNT):
		var mark := _board.mark(tile)
		if mark in ["M", "F"] and not taken.has(tile) and _site_open(_players[actor], tile, mark):
			result.append(tile)
	return result


func legal_actions(actor: int) -> Array[Dictionary]:
	var actions: Array[Dictionary] = []
	if actor < 0 or actor != _active:
		return actions
	var player := _players[actor]
	var depth := Board.zone(player.tile)
	var pile := _decks[depth]
	if player.pick_pending:
		for index: int in range(mini(2, pile.size())):
			actions.append({"kind": "mine", "pick": index})
		return actions
	var taken := _occupied(actor)
	if player.energy > 1 and depth > 0:
		var boss := _boss_tile()
		if boss >= 0 and _touches_boss(player.tile, boss):
			actions.append({"kind": "attack_boss"})
		if _settings.value("player_duels"):
			for seat: int in range(_players.size()):
				var target := _players[seat]
				if seat != actor and not target.killed and target.energy > 0 and Board.zone(target.tile) == depth \
						and _distance_from(player.tile, target.tile) == 1:
					actions.append({"kind": "attack_player", "target": seat})
	if player.energy >= Rules.MOVE_COST:
		var reach := _settings.value("boots_reach") if player.boots else _settings.value("move_reach")
		var destinations := _board.routes(player.tile, _rocks, _first_closed_zone, reach * (2 if player.haste else 1))
		var tiles := destinations.keys()
		tiles.sort()
		for tile: int in tiles:
			if tile != player.tile and _can_land(tile, taken):
				actions.append({"kind": "move", "tile": tile})
	var mark := _board.mark(player.tile)
	if _site_open(player, player.tile, mark):
		var cost := _settings.value("farm_cost") if mark == "F" else _settings.value("mine_cost")
		if player.energy >= cost:
			actions.append({"kind": "mine"})
			if player.has_item("Pickaxe") and pile.size() >= 2:
				actions.append({"kind": "use", "item": "Pickaxe"})
		if player.energy >= Rules.SHOVEL_COST and player.has_item("Shovel"):
			actions.append({"kind": "use", "item": "Shovel"})
	if depth > 0 and player.energy >= _settings.value("mine_cost"):
		for offset: Vector2i in Board.STEPS:
			var tile := Board.tile_at(Board.coord(player.tile) + offset)
			if _rocks.has(tile) and Board.zone(tile) == depth:
				actions.append({"kind": "mine", "tile": tile})
	if _board.is_shop(player.tile):
		var funds := DiceExpeditionPlayer.total(player.carried) + DiceExpeditionPlayer.total(player.banked)
		for item: String in ["Sword", "Shield", "Boots"]:
			var available := false
			match item:
				"Sword":
					available = player.sword < maxi(1, depth)
				"Shield":
					available = player.shield < maxi(1, depth)
				"Boots":
					available = depth == 0 and not player.boots
			if available and funds >= shop_price(actor, item):
				actions.append({"kind": "buy", "item": item})
	_add_item_actions(actions, actor, depth)
	actions.append({"kind": "end_turn"})
	return actions


static func _touches_boss(tile: int, boss: int) -> bool:
	var delta := (Board.coord(tile) - Board.coord(boss)).abs()
	return maxi(delta.x, delta.y) <= 1


static func _distance_from(tile: int, target: int) -> int:
	var delta := (Board.coord(tile) - Board.coord(target)).abs()
	return delta.x + delta.y


func _add_item_actions(actions: Array[Dictionary], actor: int, depth: int) -> void:
	var player := _players[actor]
	if player.energy < _settings.value("energy_cap"):
		for item: String in ["Energy Potion", "Energy Tonic"]:
			if player.has_item(item):
				actions.append({"kind": "use", "item": item})
	if player.has_item("Speed Potion") and not player.haste:
		actions.append({"kind": "use", "item": "Speed Potion"})
	if player.has_item("Grenade") and not player.grenade:
		actions.append({"kind": "use", "item": "Grenade"})
	if depth == 0 or not (player.has_item("Teleport Potion") or player.has_item("Thief’s Tools")):
		return
	for seat: int in range(_players.size()):
		var target := _players[seat]
		if target.killed or Board.zone(target.tile) != depth:
			continue
		if seat != actor and player.has_item("Thief’s Tools") and not target.carried.is_empty():
			actions.append({"kind": "use", "item": "Thief’s Tools", "target": seat})
		if player.has_item("Teleport Potion"):
			var taken := _occupied(seat)
			for tile: int in range((3 * depth - 2) * Board.WIDTH, (3 * depth + 1) * Board.WIDTH):
				if tile != target.tile and not _rocks.has(tile) and _can_land(tile, taken):
					actions.append({"kind": "use", "item": "Teleport Potion", "target": seat, "tile": tile})


func submit(command: Dictionary) -> CommandResult:
	if command.size() != 3 or not command.get("action") is Dictionary:
		return CommandResult.new(false, &"invalid_command", [], _revision)
	if not command.get("revision") is int or command.revision != _revision:
		return CommandResult.new(false, &"stale_revision", [], _revision)
	if _active < 0:
		return CommandResult.new(false, &"match_complete", [], _revision)
	if not command.get("actor") is int or command.actor != _active:
		return CommandResult.new(false, &"wrong_actor", [], _revision)
	var action: Dictionary = command.action
	for key: Variant in action:
		if not key is String:
			return CommandResult.new(false, &"illegal_action", [], _revision)
		var expected := TYPE_STRING if key in ["kind", "item"] else TYPE_INT
		if typeof(action[key]) != expected:
			return CommandResult.new(false, &"illegal_action", [], _revision)
	if not legal_actions(_active).has(action):
		return CommandResult.new(false, &"illegal_action", [], _revision)

	var events: Array[Dictionary] = []
	var player := _players[_active]
	var end_turn := false
	match action.kind:
		"move":
			_move(player, action.tile, events)
		"mine":
			end_turn = _mine(player, action, events)
		"buy":
			_buy(player, action.item, events)
		"attack_boss":
			player.energy -= 1
			var boss_card := {"name": "Final Boss", "value": _settings.value("boss_hp"),
				"attack_faces": Enemy.boss_faces(_settings.value("boss_attack"))}
			end_turn = _fight(player, Board.zone(player.tile), boss_card, events, true)
		"attack_player":
			end_turn = _duel(action.target, events)
		"use":
			if action.item == "Shovel":
				end_turn = _mine(player, action, events)
			else:
				_use(player, action, events)
		"end_turn":
			end_turn = true
	_journal.append(command.duplicate(true))
	_revision += 1
	if end_turn:
		_advance(events)
	return CommandResult.new(true, &"ok", events, _revision)


func _move(player: DiceExpeditionPlayer, destination: int, events: Array[Dictionary]) -> void:
	var parents := _board.routes(player.tile, _rocks, _first_closed_zone)
	var path: Array[int] = []
	var step := destination
	while step != player.tile:
		path.push_front(step)
		step = parents[step]
	events.append({"kind": "move", "actor": _active, "path": path, "cost": Rules.MOVE_COST})
	player.energy -= Rules.MOVE_COST
	player.haste = false
	for tile: int in path:
		player.tile = tile
		if tile == _board.entrance(3) and not player.found_tonic:
			player.found_tonic = true
			player.give_item("Energy Tonic")
			events.append({"kind": "deep_tonic", "actor": _active})
		_bank(_active, events)


func _bank(actor: int, events: Array[Dictionary]) -> void:
	var player := _players[actor]
	if player.tile == _board.exit_tile(0) and not player.carried.is_empty():
		events.append({"kind": "bank", "actor": actor, "gold": DiceExpeditionPlayer.total(player.carried)})
		player.banked.append_array(player.carried)
		player.carried.clear()


func _mine(player: DiceExpeditionPlayer, action: Dictionary, events: Array[Dictionary]) -> bool:
	if action.has("tile"):
		player.energy -= _settings.value("mine_cost")
		_rocks.erase(action.tile)
		events.append({"kind": "rock_cleared", "actor": _active, "tile": action.tile})
		return false
	var farm := _board.mark(player.tile) == "F"
	var shovel: bool = action.get("item") == "Shovel"
	var pick := int(action.get("pick", -1))
	var cost := _settings.value("farm_cost") if farm else _settings.value("mine_cost")
	if shovel:
		cost = Rules.SHOVEL_COST
	var count := 1 if pick >= 0 else (2 if farm or shovel else 1)
	if shovel:
		player.take_item("Shovel")
	player.pick_pending = false
	player.energy -= cost
	player.mined[player.tile] = true
	if farm:
		_farm_uses[player.tile] = int(_farm_uses.get(player.tile, 0)) + 1
	var depth := Board.zone(player.tile)
	var pile := _decks[depth]
	for index: int in range(mini(count, pile.size())):
		var card: Dictionary = pile.pop_at(pick if pick >= 0 else 0)
		events.append({"kind": "card_drawn", "actor": _active, "card": card.duplicate()})
		match card.kind:
			"Treasure":
				player.carried.append(card.value)
			"Item":
				player.give_item(card.name)
			"Monster":
				if _fight(player, depth, card, events):
					return true
	return false


func _fight(player: DiceExpeditionPlayer, depth: int, card: Dictionary, events: Array[Dictionary], boss: bool = false) -> bool:
	var health: int = card.value
	var exchanges: Array[Dictionary]
	var bounty: int = _settings.value("boss_hoard") if boss else Rules.BOUNTY[depth - 1]
	var rng := _boss_combat_rng if boss else player.combat_rng
	var faces: Array = card.get("attack_faces", [])
	var lost := false
	if _settings.value("opposed_rolls") and not faces.is_empty():
		exchanges = _opposed_enemy(player, health, faces, rng)
		var last: Dictionary = exchanges[-1]
		lost = last.net < 0 and player.energy == 0
	else:
		exchanges = _legacy_enemy(player, health, depth, faces, rng)
		lost = exchanges[-1].hit > 0 and player.energy == 0
	events.append({"kind": "combat", "actor": _active, "monster": card.name,
		"health": card.value, "exchanges": exchanges, "lost": lost, "bounty": 0 if lost else bounty, "boss": boss})
	if lost:
		var dropped := DiceExpeditionPlayer.total(player.carried)
		player.carried.clear()
		_knockback(_active, dropped, events)
	elif boss:
		player.banked.append(bounty)
		_boss_defeated_by = _active
		_boss_zone = 0
		_active = -1
		events.append({"kind": "boss_defeated", "actor": _boss_defeated_by, "gold": bounty})
		events.append({"kind": "match_finished"})
	else:
		player.carried.append(bounty)
	return lost


func _opposed_enemy(player: DiceExpeditionPlayer, hp: int, faces: Array,
		rng: RandomNumberGenerator) -> Array[Dictionary]:
	var exchanges: Array[Dictionary] = []
	var block := _settings.shield_block(player.shield)
	while hp > 0:
		var left := _roll_player(player, rng)
		var die := rng.randi_range(1, 6)
		var right := {"die": die, "total": faces[die - 1]}
		var clash := Enemy.resolve_gap(left.total, right.total, block, 0)
		hp = maxi(0, hp - maxi(0, clash.x))
		player.energy = maxi(0, player.energy - maxi(0, -clash.x))
		exchanges.append({"left": left, "right": right, "net": clash.x, "blocked": clash.y,
			"left_remaining": player.energy, "right_remaining": hp})
		if clash.x < 0 and player.energy == 0:
			break
	return exchanges


func _roll_player(player: DiceExpeditionPlayer, rng: RandomNumberGenerator) -> Dictionary:
	var die := rng.randi_range(1, 6)
	var sword := player.sword + _settings.value("sword_bonus") if player.sword > 0 else 0
	var bow := Rules.BOW_DAMAGE if player.has_item("Bow") else 0
	var grenade := Rules.GRENADE_DAMAGE if player.grenade else 0
	player.grenade = false
	return {"die": die, "sword": sword, "bow": bow, "grenade": grenade,
		"total": die + sword + bow + grenade}


func _legacy_enemy(player: DiceExpeditionPlayer, health: int, depth: int, faces: Array,
		rng: RandomNumberGenerator) -> Array[Dictionary]:
	var exchanges: Array[Dictionary] = []
	var block := _settings.shield_block(player.shield)
	while health > 0:
		var die := rng.randi_range(1, 6)
		var sword := player.sword + _settings.value("sword_bonus") if player.sword > 0 else 0
		var bow := Rules.BOW_DAMAGE if player.has_item("Bow") else 0
		var grenade := Rules.GRENADE_DAMAGE if player.grenade else 0
		player.grenade = false
		var damage := die + sword + bow + grenade
		health = maxi(0, health - damage)
		var attack := _settings.in_zone("attack", depth) if health > 0 else 0
		var enemy_die := 0
		if health > 0 and not faces.is_empty():
			enemy_die = rng.randi_range(1, 6)
			attack = faces[enemy_die - 1]
		var blocked := mini(attack, block)
		var hit := attack - blocked
		var energy_lost := mini(hit, player.energy)
		player.energy = maxi(0, player.energy - hit)
		exchanges.append({"die": die, "sword": sword, "bow": bow, "grenade": grenade,
			"damage": damage, "health": health, "blocked": blocked, "hit": hit, "energy": player.energy})
		if not faces.is_empty():
			exchanges[-1].merge({"enemy_die": enemy_die, "raw_attack": attack, "energy_lost": energy_lost})
		if hit > 0 and player.energy == 0:
			break
	return exchanges


func _knockback(seat: int, gold: int, events: Array[Dictionary], duel: bool = false) -> void:
	var player := _players[seat]
	var depth := Board.zone(player.tile)
	player.tile = _landing(seat, _board.exit_tile(maxi(0, depth - Rules.KNOCKDOWN_ZONES)))
	events.append({"kind": "knockdown", "actor": seat, "tile": player.tile, "gold_lost": gold, "duel": duel})


func _duel(target: int, events: Array[Dictionary]) -> bool:
	var challenger := _active
	_players[challenger].energy -= 1
	var exchanges := _opposed_duel(challenger, target) if _settings.value("opposed_rolls") else _legacy_duel(challenger, target)
	var receiver := challenger if _players[challenger].energy == 0 else target
	var striker := target if receiver == challenger else challenger
	var gold := DiceExpeditionPlayer.total(_players[receiver].carried)
	_players[striker].carried.append_array(_players[receiver].carried)
	_players[receiver].carried.clear()
	if receiver != challenger:
		_forfeited[receiver] = true
	events.append({"kind": "duel", "actor": challenger, "target": target, "winner": striker,
		"loser": receiver, "gold": gold, "exchanges": exchanges})
	_knockback(receiver, gold, events, true)
	return receiver == challenger


func _opposed_duel(challenger: int, target: int) -> Array[Dictionary]:
	var left_player := _players[challenger]
	var right_player := _players[target]
	var left_block := _settings.shield_block(left_player.shield)
	var right_block := _settings.shield_block(right_player.shield)
	var exchanges: Array[Dictionary] = []
	while left_player.energy > 0 and right_player.energy > 0:
		var left := _roll_player(left_player, _duel_rng)
		var right := _roll_player(right_player, _duel_rng)
		var clash := Enemy.resolve_gap(left.total, right.total, left_block, right_block)
		left_player.energy = maxi(0, left_player.energy - maxi(0, -clash.x))
		right_player.energy = maxi(0, right_player.energy - maxi(0, clash.x))
		exchanges.append({"left": left, "right": right, "net": clash.x, "blocked": clash.y,
			"left_remaining": left_player.energy, "right_remaining": right_player.energy})
	return exchanges


func _legacy_duel(challenger: int, target: int) -> Array[Dictionary]:
	var striker := challenger
	var receiver := target
	var exchanges: Array[Dictionary] = []
	while true:
		var attacker := _players[striker]
		var defender := _players[receiver]
		var die := _duel_rng.randi_range(1, 6)
		var sword := attacker.sword + _settings.value("sword_bonus") if attacker.sword else 0
		var bow := Rules.BOW_DAMAGE if attacker.has_item("Bow") else 0
		var grenade := Rules.GRENADE_DAMAGE if attacker.grenade else 0
		attacker.grenade = false
		var raw := die + sword + bow + grenade
		var block := mini(raw - 1, _settings.shield_block(defender.shield))
		defender.energy = maxi(0, defender.energy - (raw - block))
		exchanges.append({"actor": striker, "target": receiver, "die": die, "raw_attack": raw,
			"sword": sword, "bow": bow, "grenade": grenade,
			"blocked": block, "hit": raw - block, "energy": defender.energy})
		if defender.energy == 0:
			break
		var next := receiver
		receiver = striker
		striker = next
	return exchanges


func _landing(actor: int, wanted: int) -> int:
	var taken := _occupied(actor)
	var origin := Board.coord(wanted)
	for depth: int in range(Board.zone(wanted), -1, -1):
		if depth >= _first_closed_zone:
			continue
		var best_tile := -1
		var best_distance := Board.TILE_COUNT
		# Python breaks equal-distance ties by column first, then row.
		for x: int in range(Board.WIDTH):
			for y: int in range(Board.HEIGHT):
				var tile := Board.tile_at(Vector2i(x, y))
				if Board.zone(tile) != depth or _rocks.has(tile) or not _can_land(tile, taken):
					continue
				var distance := absi(x - origin.x) + absi(y - origin.y)
				if distance < best_distance:
					best_tile = tile
					best_distance = distance
		if best_tile >= 0:
			return best_tile
	return _board.exit_tile(0)


func _buy(player: DiceExpeditionPlayer, item: String, events: Array[Dictionary]) -> void:
	var price := shop_price(_active, item)
	var carried_paid := _spend_gold(player.carried, price)
	_spend_gold(player.banked, price - carried_paid)
	match item:
		"Sword":
			player.sword += 1
		"Shield":
			player.shield += 1
		"Boots":
			player.boots = true
	events.append({"kind": "buy", "actor": _active, "item": item, "price": price})


static func _spend_gold(cards: Array[int], price: int) -> int:
	var paid := mini(price, DiceExpeditionPlayer.total(cards))
	var remaining := paid
	while remaining > 0:
		var largest := 0
		var covering := -1
		for value: int in cards:
			largest = maxi(largest, value)
			if value >= remaining and (covering < 0 or value < covering):
				covering = value
		var value := largest if covering < 0 else covering
		cards.erase(value)
		if value > remaining:
			cards.append(value - remaining)
		remaining -= mini(value, remaining)
	return paid


func _use(player: DiceExpeditionPlayer, action: Dictionary, events: Array[Dictionary]) -> void:
	var item: String = action.item
	player.take_item(item)
	var event := {"kind": "use", "actor": _active, "item": item}
	match item:
		"Pickaxe":
			player.pick_pending = true
		"Speed Potion":
			player.haste = true
		"Grenade":
			player.grenade = true
		"Energy Potion", "Energy Tonic":
			var gain := _settings.value("tonic_gain") if item == "Energy Tonic" else Rules.ENERGY_POTION_GAIN
			event["energy"] = mini(gain, _settings.value("energy_cap") - player.energy)
			player.energy += int(event.energy)
		"Teleport Potion":
			_players[action.target].tile = action.tile
			event["target"] = action.target
			event["tile"] = action.tile
		"Thief’s Tools":
			var target := _players[action.target]
			var value: int = target.carried.pop_at(player.item_rng.randi_range(0, target.carried.size() - 1))
			player.carried.append(value)
			event["target"] = action.target
			event["gold"] = value
	events.append(event)


func _advance(events: Array[Dictionary]) -> void:
	for seat: int in range(_active + 1, _players.size()):
		if not _players[seat].killed and not _forfeited.has(seat):
			_active = seat
			return
	var arrival := _settings.value("boss_arrival")
	if arrival > 0 and _round >= arrival and _first_closed_zone > 1:
		_boss_roll(events)
	_active = -1
	if _round < _settings.value("round_limit"):
		for seat: int in range(_players.size()):
			if not _players[seat].killed:
				_active = seat
				break
	if _active < 0:
		events.append({"kind": "match_finished"})
		return
	_round += 1
	_farm_uses.clear()
	_forfeited.clear()
	for player: DiceExpeditionPlayer in _players:
		if not player.killed:
			var extra := Rules.CANISTER_REFILL if player.has_item("Energy Canister") else 0
			player.energy = mini(_settings.value("energy_cap"), player.energy + _settings.value("refill") + extra)
			player.mined.clear()
	events.append({"kind": "round_started", "round": _round})


func _boss_roll(events: Array[Dictionary]) -> void:
	var threatened := _first_closed_zone - 1
	var die := _boss_rng.randi_range(1, 6)
	var threshold := _advance_threshold()
	var collapse := threatened if die >= threshold else 0
	if collapse > 0:
		_first_closed_zone = collapse
	_boss_zone = _first_closed_zone - 1
	events.append({"kind": "boss_roll", "round": _round, "die": die, "zone": threatened,
		"collapse": collapse, "threshold": threshold})
	for seat: int in range(_players.size()):
		var player := _players[seat]
		if player.killed:
			continue
		if collapse == 1 and Board.zone(player.tile) > 0:
			player.killed = true
			player.carried.clear()
			events.append({"kind": "boss_killed", "actor": seat})
		elif collapse > 1 and Board.zone(player.tile) >= collapse:
			player.tile = _landing(seat, _board.exit_tile(collapse - 1))
			player.energy = maxi(0, player.energy - _settings.value("boss_energy_loss"))
			var loss := 0
			while loss < _settings.value("boss_loot_loss") and not player.carried.is_empty():
				var smallest := int(player.carried.min())
				loss += smallest
				player.carried.erase(smallest)
			events.append({"kind": "boss_ejected", "actor": seat, "tile": player.tile, "gold_lost": loss})
		if not player.killed:
			_bank(seat, events)


func serialize() -> Dictionary:
	var streams: Array[Dictionary] = []
	for player: DiceExpeditionPlayer in _players:
		streams.append({"combat": str(player.combat_rng.state), "items": str(player.item_rng.state)})
	var rng := {"boss": str(_boss_rng.state), "players": streams}
	if _settings.value("rolled_enemies"):
		rng["boss_combat"] = str(_boss_combat_rng.state)
	if _settings.value("player_duels"):
		rng["duels"] = str(_duel_rng.state)
	return {
		"version": SAVE_VERSION, "seed": str(_seed), "layout": _board.layout(),
		"journal": _journal.duplicate(true), "decks": _decks.duplicate(true), "settings": _settings.values(),
		"rng": rng,
	}


static func restore(data: Dictionary) -> DiceExpeditionMatch:
	if not data.get("version") in [1, 2, 3, SAVE_VERSION] or not data.get("seed") is String or not data.seed.is_valid_int():
		return null
	if not data.get("layout") is Dictionary or not data.get("journal") is Array:
		return null
	if not data.layout.get("rows") is Array or not data.layout.get("gates") is Array:
		return null
	var board := Board.create(data.layout.rows, data.layout.gates)
	if board == null:
		return null
	var overrides: Variant = data.get("settings") if data.version > 1 else {}
	if not overrides is Dictionary:
		return null
	var saved_rules := LEGACY_TREASURE_RULES.duplicate()
	saved_rules["sword_bonus"] = 1 # Historical fallback; explicit saved settings take precedence.
	saved_rules["enemy_profiles"] = Enemy.LEGACY_PROFILES.duplicate(true)
	saved_rules["boss_attack"] = 4
	saved_rules["boss_hp"] = 32
	saved_rules.merge(overrides, true)
	if data.version < SAVE_VERSION:
		saved_rules["opposed_rolls"] = 0
	if data.version < 3:
		saved_rules["rolled_enemies"] = 0
		saved_rules["player_duels"] = 0
	var settings := DiceExpeditionSettings.create(saved_rules)
	if settings == null:
		return null
	var restored := DiceExpeditionMatch.new(int(data.seed), board, settings)
	for command: Variant in data.journal:
		if not command is Dictionary or not restored.submit(command).accepted:
			return null
	var replay := restored.serialize()
	return restored if replay.decks == data.get("decks") and replay.rng == data.get("rng") else null
