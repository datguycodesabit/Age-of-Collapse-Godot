class_name DiceExpeditionBot
extends RefCounted

const Board := preload("res://game/simulation/dice_expedition_board.gd")
const Rules := preload("res://game/simulation/dice_expedition_rules.gd")
const Enemy := preload("res://game/simulation/dice_enemy_combat.gd")
const UNREACHABLE := 1000
const PICK_RANK := {"Treasure": 30, "Item": 20, "Nothing": 10, "Monster": 0}
const CLOSE_SCORE_RATIO := 0.90
const CLOSE_CHOICE_CHANCE := 0.20
const STYLE_NAMES := ["Banker", "Delver", "Prospector", "Duelist", "Boss Hunter"]

enum Style { BANKER, DELVER, PROSPECTOR, DUELIST, BOSS_HUNTER }
enum Trait { EARLY_BANK, EXTENDED_TRIP, SHIELD_FIRST, BOOTS_FIRST }

class Personality:
	var style: Style
	var secondary: Trait
	var bank_offset := 0
	var risk_weight := 1.0
	var depth_bonus := 0.0
	var middle_bonus := 0.0
	var farm_bonus := 0.0
	var sword_bias := 0.0
	var duel_threshold := 0.90
	var holding_value := 0.68
	var patience := 0.86
	var scouting_value := 0.38

	func _init(family: Style, secondary_trait: Trait) -> void:
		style = family
		secondary = secondary_trait
		match style:
			Style.BANKER:
				bank_offset = -2
				risk_weight = 1.12
				depth_bonus = -0.15
				duel_threshold = 0.94
				holding_value = 0.48
				patience = 0.80
				scouting_value = 0.24
			Style.DELVER:
				bank_offset = 2
				depth_bonus = 0.65
				risk_weight = 0.35
				holding_value = 0.97
				patience = 0.99
				scouting_value = 0.82
			Style.PROSPECTOR:
				farm_bonus = 0.16
				middle_bonus = 0.80
				holding_value = 0.74
				scouting_value = 0.65
			Style.DUELIST:
				duel_threshold = 0.76
				sword_bias = 0.04
			Style.BOSS_HUNTER:
				sword_bias = 0.08
				depth_bonus = 0.19
				scouting_value = 0.65
		match secondary:
			Trait.EARLY_BANK:
				bank_offset -= 1
			Trait.EXTENDED_TRIP:
				bank_offset += 2
			Trait.SHIELD_FIRST:
				sword_bias -= 0.05

var _board: DiceExpeditionBoard
var _enemy := Enemy.new()
var _lineup_seed := 0
var _lineup: Array[Personality] = []


func _init(board: DiceExpeditionBoard) -> void:
	_board = board


func style_name(game: DiceExpeditionMatch, seat: int) -> String:
	return STYLE_NAMES[_personality(game, seat).style]


func _personality(game: DiceExpeditionMatch, seat: int) -> Personality:
	var seed_value := game.bot_policy_seed()
	if _lineup.is_empty() or _lineup_seed != seed_value:
		_lineup_seed = seed_value
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_value
		var styles: Array[Style] = [Style.BANKER, Style.DELVER, Style.PROSPECTOR, Style.DUELIST, Style.BOSS_HUNTER]
		for index: int in range(styles.size() - 1, 0, -1):
			var other := rng.randi_range(0, index)
			var style := styles[index]
			styles[index] = styles[other]
			styles[other] = style
		_lineup.clear()
		for style: Style in styles:
			_lineup.append(Personality.new(style, rng.randi_range(0, Trait.size() - 1) as Trait))
	return _lineup[seat]


## Estimate mining value from configured deck odds and public deck sizes.
func choose(game: DiceExpeditionMatch, state: Dictionary, settings: Dictionary) -> Dictionary:
	var actor: int = state.actor
	var actions := game.legal_actions(actor)
	if actions.is_empty():
		return {}
	var hand := game.private_snapshot(actor)
	var player: Dictionary = state.players[actor]
	if not hand.pick_options.is_empty():
		var best := -1
		var choice: Dictionary = actions[0]
		for action: Dictionary in actions:
			var card: Dictionary = hand.pick_options[action.pick]
			var rating := int(PICK_RANK[card.kind]) * 100
			if card.has("attack_faces"):
				var zone := Board.zone(player.tile)
				var cost: int = settings.farm_cost if _board.mark(player.tile) == "F" else settings.mine_cost
				rating += roundi(100.0 * _card_odds(card.value, maxi(0, player.energy - cost),
					player, hand, settings, card.attack_faces).x)
			else:
				rating += int(card.get("value", 0)) * (-1 if card.kind == "Monster" else 1)
			if rating > best or action == actions[0]:
				best = rating
				choice = action
		return choice

	var tile: int = player.tile
	var personality := _personality(game, actor)
	var choice_seed := hash([game.bot_policy_seed(), actor, state.revision])
	var zone := Board.zone(tile)
	var home := _board.exit_tile(0)
	var rocks: Dictionary[int, bool] = {}
	for rock: int in state.rocks:
		rocks[rock] = true
	var closed: int = state.first_closed_zone
	var home_paths := _board.routes(home, rocks, closed)
	var home_distance := _distance(tile, home_paths)
	var reach: int = settings.boots_reach if player.boots else settings.move_reach
	var carried := DiceExpeditionPlayer.total(hand.carried)
	var rounds_left: int = state.round_limit - state.round
	var refill: int = mini(settings.energy_cap, settings.refill + int(hand.items.has("Energy Canister")))
	# Keep one round in reserve against blocked landings and the boss.
	var return_energy := ceili(float(home_distance) / reach)
	var budget: int = player.energy + maxi(0, rounds_left - 1) * refill
	var boss_zone: int = state.boss_zone
	var retreat: bool = rounds_left <= 0 or return_energy + 1 > budget
	retreat = retreat or (boss_zone > 0 and zone >= boss_zone)
	if settings.rolled_enemies:
		var boss := _boss_action(actions, state, settings, player, hand, rocks, reach, refill, personality)
		if not boss.is_empty():
			return boss
	if tile == home and retreat and rounds_left <= 0:
		return {"kind": "end_turn"}

	var bank: bool = zone > 0 and carried >= 6 * zone + 1 + personality.bank_offset \
		and (zone == 1 or rounds_left <= 3 or personality.style == Style.BANKER)
	var purchases: Array[String] = ["Shield", "Sword", "Boots"]
	if not retreat and rounds_left >= 3:
		if settings.rolled_enemies:
			var depth := maxi(1, zone)
			var shield_next := player.duplicate()
			var sword_next := player.duplicate()
			shield_next.shield = mini(3, player.shield + 1)
			sword_next.sword = mini(3, player.sword + 1)
			var sword_odds := _monster_risk(depth, 2, sword_next, hand, settings).x
			var shield_odds := _monster_risk(depth, 2, shield_next, hand, settings).x
			if sword_odds + personality.sword_bias > shield_odds:
				purchases = ["Sword", "Shield", "Boots"]
		if personality.secondary == Trait.BOOTS_FIRST:
			purchases.erase("Boots")
			purchases.push_front("Boots")
		for item: String in purchases:
			var buy := {"kind": "buy", "item": item}
			if actions.has(buy):
				return buy

	if not retreat and not bank:
		if personality.style == Style.DUELIST and carried < 8 and player.energy > return_energy + 1:
			var early_duel := _best_duel(actions, state, settings, player, hand, personality.duel_threshold)
			if not early_duel.is_empty():
				return early_duel
		var paths := _board.routes(tile, rocks, closed)
		var sites := game.open_mining_sites(actor)
		var line := _select_site(sites, paths, home_paths, state, settings, reach, refill,
			carried, hand, personality, choice_seed)
		var goal := line.x
		if goal == tile and line.y == 0 and actions.has({"kind": "mine"}):
			var cost: int = settings.farm_cost if _board.mark(tile) == "F" else settings.mine_cost
			var counter := maxi(0, settings["attack_%d" % zone] - player.shield * settings.shield_block)
			var safe_draw: bool = settings["monsters_%d" % zone] == 0 or player.energy >= cost + counter
			if settings.rolled_enemies:
				safe_draw = _monster_risk(zone, player.energy - cost, player, hand, settings).x <= 0.35
			if carried == 0 or safe_draw or hand.grenade or actions.has({"kind": "use", "item": "Pickaxe"}):
				for item: String in ["Thief’s Tools", "Grenade", "Pickaxe", "Shovel"]:
					for action: Dictionary in actions:
						if action.get("item") == item:
							return action
				return {"kind": "mine"}
		if goal != home:
			var duel := _best_duel(actions, state, settings, player, hand, personality.duel_threshold)
			if not duel.is_empty():
				return duel
		if goal >= 0 and goal != tile:
			var route := home_paths if goal == home else _board.routes(goal, rocks, closed)
			var seed_value := -1 if goal == home else choice_seed ^ 0x6A09E667
			var progress := _progress(actions, route, tile, actor, goal == home, seed_value)
			if not progress.is_empty():
				return progress
		retreat = goal < 0 and carried > 0
	if retreat or bank:
		var escape := _progress(actions, home_paths, tile, actor, true)
		if not escape.is_empty():
			return escape
	for item: String in ["Energy Potion", "Energy Tonic", "Speed Potion"]:
		var use := {"kind": "use", "item": item}
		if actions.has(use):
			return use
	return {"kind": "end_turn"}


func _select_site(sites: Array[int], paths: Dictionary[int, int], home_paths: Dictionary[int, int],
		state: Dictionary, settings: Dictionary, reach: int, refill: int, carried: int, hand: Dictionary,
		personality: Personality, choice_seed: int) -> Vector2i:
	var player: Dictionary = state.players[state.actor]
	var rounds_left: int = state.round_limit - state.round
	var horizon := mini(settings.bot_lookahead, rounds_left + 1)
	var budget: int = player.energy + maxi(0, rounds_left - 1) * refill
	var best := -1
	var best_score := -1.0
	var scores: Dictionary[int, Vector2] = {}
	for tile: int in sites:
		var distance := _distance(tile, paths)
		var home_steps := _distance(tile, home_paths)
		var zone := Board.zone(tile)
		if distance == UNREACHABLE or home_steps == UNREACHABLE or (state.boss_zone > 0 and zone >= state.boss_zone):
			continue
		var zone_index := zone - 1
		var travel := Vector2i(ceili(float(distance) / reach), ceili(float(home_steps) / reach))
		var farm := _board.mark(tile) == "F"
		var cost: int = settings.farm_cost if farm else settings.mine_cost
		if budget < travel.x + travel.y + cost:
			continue
		var draws := mini(2 if farm else 1, state.deck_remaining[zone_index])
		var monsters: float = float(settings["monsters_%d" % zone]) / 50.0
		var treasure: float = float(settings["treasures_%d" % zone]) / 50.0
		var mean_value: float = (settings["treasure_min_%d" % zone] + settings["treasure_max_%d" % zone]) / 2.0
		var expected: float = draws * (treasure * mean_value + monsters * Rules.BOUNTY[zone_index] * 0.65)
		var preference := (
			1.0 + personality.depth_bonus * zone_index + personality.middle_bonus * int(zone == 2)
			+ personality.farm_bonus * int(farm)
		)
		var line := _mine_line(travel, cost, zone, draws, monsters, expected * preference,
			horizon, refill, carried, player, hand, settings, personality)
		scores[tile] = line
		if line.x > best_score:
			best_score = line.x
			best = tile
	var home := _board.exit_tile(0)
	var bank_minimum := 4 if personality.style == Style.BANKER else 7
	if player.tile != home and carried >= bank_minimum:
		var return_cost := ceili(float(_distance(player.tile, home_paths)) / reach)
		if return_cost <= player.energy + (horizon - 1) * refill:
			var bank_score := carried * (1.0 - personality.holding_value) / (1.0 + return_cost)
			if bank_score > best_score:
				return Vector2i(home, 0)
	if best < 0:
		return Vector2i(-1, 0)
	var alternatives: Array[int] = []
	if best_score > 0.0:
		for tile: int in scores:
			if tile != best and scores[tile].x >= best_score * CLOSE_SCORE_RATIO:
				alternatives.append(tile)
	var alternative := _close_choice(alternatives.size(), choice_seed)
	var goal := alternatives[alternative] if alternative >= 0 else best
	return Vector2i(goal, int(scores[goal].y))


## Search when to mine, branching into a clear draw, a fight, or a knockdown.
func _mine_line(travel: Vector2i, cost: int, zone: int, draws: int, monsters: float, reward: float,
		horizon: int, refill: int, carried: int, player: Dictionary, hand: Dictionary,
		settings: Dictionary, personality: Personality) -> Vector2:
	var remaining := travel.x
	var energy: int = player.energy
	var best := Vector2(-1.0, 0.0)
	var hit := maxi(0, settings["attack_%d" % zone] - player.shield * settings.shield_block)
	var clear := pow(1.0 - monsters, draws)
	var route_cost := cost + 0.27 * (travel.x + travel.y)
	for turn: int in range(horizon):
		var advance := mini(remaining, energy)
		remaining -= advance
		energy -= advance
		if remaining == 0 and energy >= cost:
			var after := energy - cost
			var odds := Vector2(float(hit > 0 and hit >= after), mini(after, hit))
			if settings.rolled_enemies:
				odds = _monster_risk(zone, after, player, hand, settings)
			var alive := pow(1.0 - monsters * odds.x, draws)
			var expected_loss := draws * monsters * odds.y
			var fought := maxf(0.0, alive - clear)
			var fight_loss := maxf(0.0, expected_loss - after * (1.0 - alive)) / fought if fought > 0.0 else 0.0
			var turns_left := horizon - turn - 1
			var value := (
				clear * _haul_value(after, travel.y, refill, turns_left, personality)
				+ fought * _haul_value(maxf(0.0, after - fight_loss), travel.y, refill, turns_left, personality)
			)
			var risk := expected_loss + 2.0 * (1.0 - alive)
			var score := reward * maxf(0.05, value) / (route_cost + risk * personality.risk_weight
				* (1.0 + carried / 12.0)) * pow(personality.patience, turn)
			if score > best.x:
				best = Vector2(score, turn)
		energy = mini(settings.energy_cap, energy + refill)
	if best.x >= 0.0:
		return best
	var progress := float(travel.x - remaining) / (travel.x + cost)
	return Vector2(reward / route_cost * personality.scouting_value * progress, horizon)


static func _haul_value(energy: float, inbound: int, refill: int, turns_left: int, personality: Personality) -> float:
	if energy >= inbound:
		return 1.0
	if refill > 0:
		var turns_home := ceili((inbound - energy) / refill)
		if turns_home <= turns_left:
			return personality.holding_value + (1.0 - personality.holding_value) * pow(personality.patience, turns_home)
	return personality.holding_value


func _card_odds(hp: int, energy: int, player: Dictionary, hand: Dictionary, settings: Dictionary,
		faces: Array, extra_grenade: int = 0) -> Vector2:
	var sword: int = player.sword + settings.sword_bonus if player.sword else 0
	var bow := Rules.BOW_DAMAGE if hand.items.has("Bow") else 0
	var grenade := Rules.GRENADE_DAMAGE if hand.grenade else extra_grenade
	var block := Enemy.blocked(settings, player.shield)
	if settings.opposed_rolls:
		return _enemy.opposed_odds(hp, energy, sword + bow, grenade, faces, block)
	return _enemy.odds(hp, energy, sword + bow, grenade, faces, block)


func _monster_risk(zone: int, energy: int, player: Dictionary, hand: Dictionary, settings: Dictionary) -> Vector2:
	var monsters: int = settings["monsters_%d" % zone]
	if monsters == 0:
		return Vector2.ZERO
	var risk := Vector2.ZERO
	for index: int in range(3):
		@warning_ignore("integer_division")
		var copies := monsters / 3 + int(index < monsters % 3)
		if copies == 0:
			continue
		var profile: Array = settings.enemy_profiles[zone - 1][index]
		var odds := _card_odds(profile[0], energy, player, hand, settings, profile[1])
		risk += Vector2(1.0 - odds.x, odds.y) * copies
	return risk / monsters


func _boss_action(actions: Array[Dictionary], state: Dictionary, settings: Dictionary, player: Dictionary,
		hand: Dictionary, rocks: Dictionary[int, bool], reach: int, refill: int, personality: Personality) -> Dictionary:
	var arrival: int = settings.boss_arrival
	if arrival <= 0 or arrival > state.round_limit or state.round < arrival - 2 or state.first_closed_zone == 1:
		return {}
	var boss_zone: int = state.first_closed_zone - 1
	var faces := Enemy.boss_faces(settings.boss_attack)
	var threshold: float = settings.boss_challenge / 100.0
	var grenade := Rules.GRENADE_DAMAGE if hand.items.has("Grenade") else 0
	var leader := 0
	for seat: int in range(state.players.size()):
		var other: Dictionary = state.players[seat]
		if seat != state.actor and not other.killed and Board.zone(other.tile) == 0:
			leader = maxi(leader, other.bank)
	if player.bank + settings.boss_hoard < leader:
		return {}
	var attack := {"kind": "attack_boss"}
	var odds := _card_odds(settings.boss_hp, maxi(0, player.energy - 1), player, hand, settings, faces)
	if actions.has(attack) and odds.x >= threshold:
		return attack
	# Any bot can take a good fight in range. Hunters also travel to set one up.
	var carried := DiceExpeditionPlayer.total(hand.carried)
	var prepared: bool = player.sword + player.shield + int(grenade > 0) >= 3
	if personality.style != Style.BOSS_HUNTER or not prepared or player.bank + carried > leader:
		return {}
	var gate := _board.entrance(boss_zone)
	var paths_from_gate := _board.routes(gate, rocks, state.first_closed_zone, 1)
	var paths_from_player := _board.routes(player.tile, rocks, state.first_closed_zone)
	var best := UNREACHABLE
	var destinations: Array[int] = []
	for point: int in paths_from_gate:
		if Board.zone(point) != boss_zone:
			continue
		var occupied := false
		for seat: int in range(state.players.size()):
			var other: Dictionary = state.players[seat]
			occupied = occupied or (seat != state.actor and not other.killed and other.tile == point)
		if occupied:
			continue
		destinations.append(point)
		best = mini(best, _distance(point, paths_from_player))
	if best == UNREACHABLE:
		return {}
	var wait := mini(2, state.round_limit - state.round)
	var projected := mini(settings.energy_cap, player.energy + wait * refill - ceili(float(best) / reach)) - 1
	if projected <= 0 or _card_odds(settings.boss_hp, projected, player, hand, settings, faces, grenade).x < threshold:
		return {}
	for item: String in ["Energy Tonic", "Energy Potion", "Grenade"]:
		var use := {"kind": "use", "item": item}
		if actions.has(use) and (item == "Grenade" or player.energy <= settings.energy_cap - 2):
			return use
	var advance: Dictionary = {}
	for point: int in destinations:
		var paths := _board.routes(point, rocks, state.first_closed_zone)
		var move := _progress(actions, paths, player.tile, state.actor, false)
		if not move.is_empty() and _distance(move.tile, paths) < best:
			advance = move
			best = _distance(move.tile, paths)
	if not advance.is_empty():
		return advance
	return {"kind": "end_turn"} if wait > 0 else {}


func _best_duel(actions: Array[Dictionary], state: Dictionary, settings: Dictionary, player: Dictionary,
		hand: Dictionary, threshold: float) -> Dictionary:
	var best: Dictionary = {}
	var best_odds := threshold
	for action: Dictionary in actions:
		if action.kind != "attack_player":
			continue
		var odds := _duel_chance(player, hand, state.players[action.target], settings)
		if odds >= best_odds and (best.is_empty() or odds > best_odds):
			best = action
			best_odds = odds
	return best


func _duel_chance(player: Dictionary, hand: Dictionary, other: Dictionary, settings: Dictionary) -> float:
	var bonus: int = player.sword + settings.sword_bonus if player.sword else 0
	if hand.items.has("Bow"):
		bonus += Rules.BOW_DAMAGE
	var response: int = other.sword + settings.sword_bonus if other.sword else 0
	var grenade := Rules.GRENADE_DAMAGE if hand.grenade else 0
	var own_shield := Enemy.blocked(settings, player.shield)
	var opposing_shield := Enemy.blocked(settings, other.shield)
	if settings.opposed_rolls:
		var faces: Array = []
		for die: int in range(1, 7):
			faces.append(die + response)
		return _enemy.opposed_odds(other.energy, player.energy - 1, bonus, grenade,
			faces, own_shield, opposing_shield).x
	return _duel_odds(player.energy - 1, other.energy, bonus - opposing_shield, response - own_shield, grenade, {})


func _duel_odds(energy: int, enemy_energy: int, bonus: int, response: int, grenade: int, cache: Dictionary) -> float:
	var key := Vector4i(energy, enemy_energy, bonus, response)
	if grenade == 0 and cache.has(key):
		return cache[key]
	var win := 0.0
	for face: int in range(1, 7):
		var left := enemy_energy - maxi(1, face + bonus + grenade)
		win += 1.0 if left <= 0 else 1.0 - _duel_odds(left, energy, response, bonus, 0, cache)
	win /= 6.0
	if grenade == 0:
		cache[key] = win
	return win


func _progress(actions: Array[Dictionary], paths: Dictionary[int, int], from: int, actor: int,
		can_teleport: bool, choice_seed: int = -1) -> Dictionary:
	var best := _distance(from, paths)
	var chosen: Dictionary = {}
	var alternatives: Array[Dictionary] = []
	for action: Dictionary in actions:
		if action.kind == "move" or (can_teleport and action.get("item") == "Teleport Potion" and action.get("target") == actor):
			var distance := _distance(action.tile, paths)
			if distance < best:
				best = distance
				chosen = action
				alternatives.clear()
			elif choice_seed >= 0 and distance == best and not chosen.is_empty():
				alternatives.append(action)
	var alternative := _close_choice(alternatives.size(), choice_seed)
	if alternative >= 0:
		return alternatives[alternative]
	return chosen


static func _close_choice(count: int, seed_value: int) -> int:
	if count == 0:
		return -1
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng.randi_range(0, count - 1) if rng.randf() < CLOSE_CHOICE_CHANCE else -1


static func _distance(tile: int, paths: Dictionary[int, int]) -> int:
	if not paths.has(tile):
		return UNREACHABLE
	var distance := 0
	while paths[tile] >= 0:
		distance += 1
		tile = paths[tile]
	return distance
