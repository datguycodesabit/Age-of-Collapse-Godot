extends SceneTree

const Match := preload("res://game/simulation/dice_expedition_match.gd")
const Rules := preload("res://game/simulation/dice_expedition_rules.gd")
const Board := preload("res://game/simulation/dice_expedition_board.gd")
const Enemy := preload("res://game/simulation/dice_enemy_combat.gd")

var _failures := 0


func _initialize() -> void:
	_test_generated_boards()
	_test_deal()
	_test_moves_and_rounds()
	_test_mining_and_combat()
	_test_shops_and_items()
	_test_boss_and_scoring()
	_test_rolled_combat()
	_test_opposed_combat()
	_test_sword_energy_balance()
	_test_duels()
	_test_fightable_boss()
	_test_boss_angles_and_theft()
	_test_boss_front_and_healing()
	_test_save()
	if _failures == 0:
		print("PASS: dice expedition rules")
	quit(int(_failures > 0))


func _test_generated_boards() -> void:
	var layouts := {}
	var observed_counts := [{}, {}, {}]
	for seed_value: int in range(-50, 50):
		var board := Board.generate(seed_value)
		_check(board != null, "generated boards pass connectivity and gate validation")
		if board == null:
			continue
		var layout := board.layout()
		_check(layout == Board.generate(seed_value).layout() and layout.gates == Rules.GATES,
			"same seed generates the same layout with the preset gate columns")
		layouts["".join(layout.rows)] = true
		_check(board.exit_tile(0) == 0 and board.is_shop(0), "the Surface keeps the Exit shop")
		for depth: int in range(1, 4):
			var counts := {"M": 0, "F": 0, "S": 0}
			var nearby := board.routes(board.exit_tile(0) if depth == 1 else board.entrance(depth),
				board.initial_rocks(), 4, 2 if depth == 1 else 4)
			var reachable_farm := false
			for tile: int in range(Board.WIDTH, Board.TILE_COUNT):
				if Board.zone(tile) != depth:
					continue
				var mark := board.mark(tile)
				if counts.has(mark):
					counts[mark] += 1
				if mark == "F" and nearby.has(tile):
					reachable_farm = true
			_check(counts.M in [2, 3, 4] and counts.F in [1, 2] and counts.S == 1 and reachable_farm,
				"site counts stay in range with a nearby farm in zone %d" % depth)
			_check(board.mark(board.entrance(depth)) == "." and
				(depth == 3 or board.mark(board.exit_tile(depth)) == "."), "gate tiles are reserved")
			observed_counts[depth - 1][Vector2i(counts.M, counts.F)] = true
	_check(layouts.size() == 100 and observed_counts.all(func(counts: Dictionary) -> bool:
		return counts.size() == 6), "seed sample produces varied layouts and every count combination")
	var game := Match.new(37, Board.generate(37))
	var fixed := Match.new(37)
	var data := game.serialize()
	_check(data.decks == fixed.serialize().decks and data.rng == fixed.serialize().rng,
		"generating a board leaves the gameplay streams and deck order intact")
	var action: Dictionary = game.legal_actions(0)[0]
	_check(game.submit({"actor": 0, "revision": 0, "action": action}).accepted,
		"a generated layout supports normal commands")
	var restored := Match.restore(game.serialize())
	_check(restored != null and restored.serialize() == game.serialize(),
		"generated board and command replay survive save and load")


func _test_deal() -> void:
	var match_state := Match.new(20261117)
	var decks: Array = match_state.serialize().decks
	_check(decks == Match.new(20261117).serialize().decks, "deal is deterministic")
	var nothing := [15, 4, 0]
	for depth: int in range(1, 4):
		var counts := {"Monster": 0, "Treasure": 0, "Nothing": 0, "Item": 0}
		var items: Array[String] = []
		var types := {"Balanced": 0, "Striker": 0, "Tank": 0}
		for card: Dictionary in decks[depth]:
			counts[card.kind] += 1
			if card.kind == "Item":
				items.append(card.name)
			elif card.kind == "Monster":
				types[card.archetype] += 1
				var profile: Array = Enemy.PROFILES[depth - 1][Enemy.ARCHETYPES.find(card.archetype)]
				_check(card.value == profile[0] and card.attack_faces == profile[1], "dealt monster uses its profile")
			elif card.kind == "Treasure":
				var limits: Vector2i = Rules.TREASURE_VALUE[depth - 1]
				_check(card.value >= limits.x and card.value <= limits.y, "seeded card value is in range")
		var expected_items: Array = Rules.ITEMS[depth - 1].duplicate()
		expected_items.sort()
		items.sort()
		_check(counts == {"Monster": Rules.MONSTERS[depth - 1], "Treasure": Rules.TREASURES[depth - 1],
			"Nothing": nothing[depth - 1], "Item": expected_items.size()} and items == expected_items,
			"zone has the correct finite deck and item copies")
		_check(types.Tank <= types.Striker and types.Striker <= types.Balanced
			and types.Balanced - types.Tank <= 1, "monster slots split evenly with deterministic extras")
	var routes := match_state._board.routes(0, match_state._rocks, 4)
	for pair: Vector2i in [Vector2i(12, 2), Vector2i(29, 9), Vector2i(59, 24)]:
		var cursor := pair.x
		var steps := 0
		while cursor > 0:
			cursor = routes[cursor]
			steps += 1
		_check(steps == pair.y, "preset farm distance matches Python")


func _test_moves_and_rounds() -> void:
	for destination: int in [6, 12]:
		var choice := Match.new(15)
		choice._players[0].energy = 1
		_check(choice.legal_actions(0).has({"kind": "move", "tile": 6})
			and choice.legal_actions(0).has({"kind": "move", "tile": 12}),
			"one remaining Energy offers both one-space and two-space destinations")
		var step := _act(choice, {"kind": "move", "tile": destination})
		_check(step.accepted and step.events[0].path.size() == destination / 6
			and step.events[0].cost == 1 and choice.snapshot().players[0].energy == 0,
			"choosing either movement distance spends exactly one Energy")
		var exhausted := choice.serialize()
		_check(not _act(choice, {"kind": "move", "tile": 0}).accepted and choice.serialize() == exhausted,
			"neither movement distance is available without Energy and rejection is atomic")
	var game := Match.new(15)
	var frozen := game.serialize()
	_check(not game.submit({"actor": 1, "revision": 0, "action": {"kind": "end_turn"}}).accepted,
		"out-of-turn command is rejected")
	_check(not game.submit({"actor": 0, "revision": 1, "action": {"kind": "end_turn"}}).accepted,
		"stale command is rejected")
	_check(not _act(game, {"kind": "move", "tile": 18}).accepted, "range prevents a third step")
	_check(not _act(game, {"kind": "move", "tile": 7.0}).accepted, "invalid payload type is rejected")
	_check(game.serialize() == frozen and game.snapshot().players[0].energy == 4, "rejections preserve RNG and state")
	_check(_act(game, {"kind": "move", "tile": 6}).accepted, "player may reach the cave from the exit")
	_act(game, {"kind": "end_turn"})
	_check(not _act(game, {"kind": "move", "tile": 6}).accepted, "occupied destination is rejected")
	var moved := _act(game, {"kind": "move", "tile": 12})
	_check(moved.accepted and moved.events[0].path == [6, 12] and game.snapshot().players[1].energy == 3,
		"one Energy buys two steps through another pawn")
	_check(game.snapshot().deck_remaining == [50, 50, 50], "movement draws no cards")
	for seat: int in range(1, 5):
		_act(game, {"kind": "end_turn"})
	_check(game.snapshot().round == 2 and game.snapshot().actor == 0 and game.snapshot().players[0].energy == 5
		and game.snapshot().players[4].energy == 6, "refill happens once after the fifth turn")
	game._players[0].tile = 24
	_check(not _act(game, {"kind": "move", "tile": 18}).accepted, "cannot cross a boundary outside its gate")
	game._players[0].tile = 36
	_check(_act(game, {"kind": "move", "tile": 48}).accepted and game.private_snapshot(0).items.has("Energy Tonic"),
		"first move through the Deep entrance grants the tonic even if it ends beyond it")
	_act(game, {"kind": "move", "tile": 36})
	_act(game, {"kind": "move", "tile": 42})
	_check(game.private_snapshot(0).items["Energy Tonic"] == 1 and game.private_snapshot(0).carried.is_empty(),
		"tonic is once per player and the cache is absent")
	var rows := Rules.ROWS.duplicate()
	rows[1] = ".#...."
	var rock_game := Match.new(19, Board.create(rows, Rules.GATES))
	_act(rock_game, {"kind": "move", "tile": 6})
	_check(not _act(rock_game, {"kind": "move", "tile": 7}).accepted, "rock blocks the destination")
	_check(_act(rock_game, {"kind": "mine", "tile": 7}).accepted and rock_game.snapshot().rocks.is_empty()
		and rock_game.snapshot().deck_remaining == [50, 50, 50], "adjacent rock clearing spends Energy without drawing")
	_check(not _act(rock_game, {"kind": "mine", "tile": 7}).accepted, "cleared rock cannot be mined again")


func _test_mining_and_combat() -> void:
	var game := Match.new(29)
	var player := game._players[0]
	var pile: Array = game._decks[1]
	player.tile = 12
	pile[0] = {"kind": "Treasure", "name": "A", "value": 3}
	pile[1] = {"kind": "Monster", "name": "B", "value": 1}
	var mined := _act(game, {"kind": "mine"})
	_check(mined.accepted and player.energy == 2 and player.carried == [3, 1]
		and game.snapshot().deck_remaining[0] == 48 and mined.events[-1].exchanges[0].hit == 0,
		"farm draws two and a killing blow prevents retaliation")
	_check(not _act(game, {"kind": "mine"}).accepted, "site may only be activated once per personal turn")
	_act(game, {"kind": "move", "tile": 0})
	_check(game.snapshot().players[0].bank == 4 and game.snapshot().actor == 0
		and game.private_snapshot(0).carried.is_empty(), "arrival banks the hand and play continues")
	for seat: int in range(5):
		_act(game, {"kind": "end_turn"})
	_act(game, {"kind": "move", "tile": 12})
	_check(game.legal_actions(0).has({"kind": "mine"}), "refill resets personal site uses")
	_act(game, {"kind": "mine"})
	game._players[1].tile = 12
	player.tile = 0
	_act(game, {"kind": "end_turn"})
	_check(game.legal_actions(1).has({"kind": "mine"}), "same round does not block another player at that farm")

	var loss := Match.new(9)
	var delver := loss._players[0]
	delver.tile = 59
	delver.energy = 4
	delver.carried.assign([8, 12])
	loss._decks[3][0] = {"kind": "Monster", "name": "Deep monster", "value": 11}
	var fight := _act(loss, {"kind": "mine"})
	_check(fight.accepted and fight.events[-1].kind == "knockdown" and delver.tile == 36
		and delver.carried.is_empty() and delver.energy == 0 and loss.snapshot().actor == 1
		and loss.snapshot().deck_remaining[2] == 49, "knockdown drops the hand, interrupts the batch, and ends the turn")

	var last := Match.new(9)
	last._players[0].tile = 15
	last._decks[1].resize(1)
	last._decks[1][0] = {"kind": "Nothing", "name": "Last"}
	_check(_act(last, {"kind": "mine"}).accepted and last.snapshot().deck_remaining[0] == 0,
		"regular mine draws exactly one card")
	for seat: int in range(5):
		_act(last, {"kind": "end_turn"})
	_check(not last.legal_actions(0).has({"kind": "mine"}), "empty deck does not refill")


func _test_shops_and_items() -> void:
	var game := Match.new(1)
	var player := game._players[0]
	player.banked.assign([5])
	_check(_act(game, {"kind": "buy", "item": "Boots"}).accepted and player.banked == [3],
		"Boots cost exact gold and keep change on the card")
	player.give_item("Speed Potion")
	_act(game, {"kind": "use", "item": "Speed Potion"})
	_check(game.legal_actions(0).has({"kind": "move", "tile": 23}), "speed doubles Boots range")
	_act(game, {"kind": "move", "tile": 6})
	_check(not game.private_snapshot(0).haste and not game.legal_actions(0).has({"kind": "move", "tile": 29}),
		"short move consumes the speed boost")
	player.tile = 36
	player.carried.assign([1])
	_check(_act(game, {"kind": "buy", "item": "Sword"}).accepted and player.carried.is_empty() and player.banked == [3],
		"field shop sells first sword from carried gold before the bank")
	_check(_act(game, {"kind": "buy", "item": "Sword"}).accepted and player.sword == 2 and player.banked == [1],
		"Zone 2 blacksmith sells one level per purchase for two gold")
	player.give_item("Coupon")
	_check(_act(game, {"kind": "buy", "item": "Shield"}).accepted and player.banked == [1],
		"permanent coupon can make a starter purchase free")
	_check(not _act(game, {"kind": "buy", "item": "Sword"}).accepted, "blacksmith caps gear at its zone level")

	player.tile = 15
	player.energy = 2
	player.give_item("Pickaxe")
	game._decks[1][0] = {"kind": "Treasure", "name": "First", "value": 4}
	game._decks[1][1] = {"kind": "Treasure", "name": "Second", "value": 3}
	_act(game, {"kind": "use", "item": "Pickaxe"})
	var peek := game.private_snapshot(0)
	_check(peek.pick_options.size() == 2 and game.private_snapshot(1).pick_options.is_empty()
		and not _act(game, {"kind": "end_turn"}).accepted, "pick is private and must resolve before the turn can proceed")
	_check(_act(game, {"kind": "mine", "pick": 1}).accepted and player.carried == [3]
		and game.serialize().decks[1][0].name == "First", "pick leaves the unchosen card on top")
	player.tile = 18
	player.energy = 3
	player.give_item("Shovel")
	game._decks[1][1] = {"kind": "Nothing", "name": "Blank"}
	var opened: int = game.snapshot().deck_remaining[0]
	_check(_act(game, {"kind": "use", "item": "Shovel"}).accepted and game.snapshot().deck_remaining[0] == opened - 2,
		"Shovel draws two at a regular mine")

	var items := Match.new(3)
	var first := items._players[0]
	var other := items._players[1]
	first.tile = 21
	other.tile = 22
	other.carried.assign([6])
	first.give_item("Teleport Potion")
	first.give_item("Thief’s Tools")
	first.give_item("Energy Potion")
	first.give_item("Energy Tonic")
	first.give_item("Energy Canister")
	first.energy = 6
	_check(not _act(items, {"kind": "use", "item": "Teleport Potion", "target": 1, "tile": 21}).accepted
		and not _act(items, {"kind": "use", "item": "Teleport Potion", "target": 1, "tile": 24}).accepted,
		"teleport rejects occupied and cross-zone landings")
	_check(_act(items, {"kind": "use", "item": "Teleport Potion", "target": 1, "tile": 23}).accepted
		and other.tile == 23, "teleport moves another player within the zone")
	_check(_act(items, {"kind": "use", "item": "Thief’s Tools", "target": 1}).accepted
		and first.carried == [6] and other.carried.is_empty(), "theft transfers one carried treasure")
	_act(items, {"kind": "use", "item": "Energy Potion"})
	_act(items, {"kind": "use", "item": "Energy Tonic"})
	_check(first.energy == 10, "energy consumables respect the cap")
	first.energy = 3
	for seat: int in range(5):
		_act(items, {"kind": "end_turn"})
	_check(first.energy == 6, "Canister grants one additional Energy on refill")

	var equipped := Match.new(5, null, DiceExpeditionSettings.create({"rolled_enemies": 0, "sword_bonus": 1}))
	var fighter := equipped._players[0]
	fighter.tile = 59
	fighter.energy = 7
	fighter.sword = 1
	fighter.shield = 3
	fighter.give_item("Bow")
	fighter.give_item("Grenade")
	_act(equipped, {"kind": "use", "item": "Grenade"})
	equipped._decks[3][0] = {"kind": "Monster", "name": "First", "value": 11}
	equipped._decks[3][1] = {"kind": "Monster", "name": "Second", "value": 11}
	var fights := _act(equipped, {"kind": "mine"})
	_check(fights.events[1].exchanges[0].grenade == 4 and fights.events[1].exchanges[0].bow == 1
		and fights.events[1].exchanges[0].sword == 2 and fights.events[3].exchanges[0].grenade == 0
		and fighter.energy == 5 and fighter.carried == [3, 3],
		"grenade is one exchange, Bow and sword modify damage, Shield blocks counterattacks")


func _test_boss_and_scoring() -> void:
	var game := Match.new(5, null, DiceExpeditionSettings.create({"rolled_enemies": 0, "player_duels": 0}))
	# Choose a deterministic RNG setup that advances three times in succession.
	var seed_value := 0
	while true:
		game._boss_rng.seed = seed_value
		if game._boss_rng.randi_range(1, 6) >= 4 and game._boss_rng.randi_range(1, 6) >= 4 and game._boss_rng.randi_range(1, 6) >= 4:
			break
		seed_value += 1
	game._boss_rng.seed = seed_value
	for turn: int in range(55):
		_act(game, {"kind": "end_turn"})
	_check(game.snapshot().round == 12 and game.snapshot().boss_zone == 0, "boss waits for the full twelfth round")
	game._players[0].tile = 59
	game._players[0].carried.assign([1, 2, 8])
	game._players[1].tile = 36
	game._players[2].banked.assign([4])
	game._players[3].banked.assign([4])
	game._players[4].banked.assign([2])
	for seat: int in range(4):
		_check(_act(game, {"kind": "end_turn"}).events.is_empty(), "earlier seats do not roll the shared boss")
	var transition := _act(game, {"kind": "end_turn"})
	_check(transition.events[0].collapse == 3 and game.snapshot().first_closed_zone == 3
		and game._players[0].tile != 36 and Board.zone(game._players[0].tile) == 2
		and game._players[0].carried == [8], "collapse ejects to an open landing and discards whole lowest cards")
	for turn: int in range(10):
		_act(game, {"kind": "end_turn"})
	_check(game.snapshot().round == 15 and game.snapshot().first_closed_zone == 1
		and game.snapshot().players[0].killed and game.snapshot().players[1].killed and game.snapshot().actor == 2,
		"third advance seals the entrance and killed seats are skipped")
	for seat: int in range(3):
		_act(game, {"kind": "end_turn"})
	_check(game.snapshot().complete and game.snapshot().winners == [2, 3]
		and game.snapshot().standings == [2, 3, 4], "deadline ranks Surface survivors and shares ties")
	_check(not _act(game, {"kind": "end_turn"}).accepted, "completed match rejects further play")
	var no_winner := Match.new(8)
	no_winner._round = 15
	for player: DiceExpeditionPlayer in no_winner._players:
		player.tile = 6
		player.banked.assign([8])
	for seat: int in range(5):
		_act(no_winner, {"kind": "end_turn"})
	_check(no_winner.snapshot().winners.is_empty(), "underground gold does not qualify at the deadline")


func _test_rolled_combat() -> void:
	var model := Enemy.new()
	for depth: int in range(1, 4):
		var profile: Array = Enemy.LEGACY_PROFILES[depth - 1][1]
		var rates := Vector3(model.odds(profile[0], 2, 0, 0, profile[1], 0).x,
			model.odds(profile[0], 2, depth + 1, 0, profile[1], 0).x,
			model.odds(profile[0], 2, 0, 0, profile[1], Enemy.SHIELD_BLOCK[depth]).x)
		var reference: Vector3 = [Vector3(0.1944, 0.5463, 0.7487), Vector3(0.1766, 0.5556, 0.7085),
			Vector3(0.1522, 0.5556, 0.6972)][depth - 1]
		_check(rates.distance_to(reference) < 0.001, "historical native odds match the Python benchmark")
	var game := Match.new(29, null, DiceExpeditionSettings.create({"opposed_rolls": 0}))
	var player := game._players[0]
	player.tile = 15
	player.energy = 1
	player.shield = 2
	game._decks[1][0] = {"kind": "Monster", "name": "Tank", "value": 7, "attack_faces": [3, 3, 3, 3, 3, 3]}
	var probe := RandomNumberGenerator.new()
	probe.state = player.combat_rng.state
	var hit := probe.randi_range(1, 6)
	var counter := probe.randi_range(1, 6)
	var result := _act(game, {"kind": "mine"})
	var exchanges: Array = result.events[1].exchanges
	_check(exchanges[0].die == hit and exchanges[0].enemy_die == counter and exchanges[0].blocked == 3
		and exchanges[-1].enemy_die == 0 and not result.events[1].lost, "rolled counters respect Shield and skip retaliation on the killing blow")
	for exchange: Dictionary in exchanges:
		if exchange != exchanges[0]:
			probe.randi_range(1, 6)
			if exchange.enemy_die > 0:
				probe.randi_range(1, 6)
	_check(player.combat_rng.state == probe.state, "only surviving enemies spend a counterattack roll")


func _test_opposed_combat() -> void:
	var game := Match.new(29)
	var player := game._players[0]
	player.tile = 15
	player.energy = 3
	game._decks[1][0] = {"kind": "Monster", "name": "Tank", "value": 7, "attack_faces": [3, 3, 3, 3, 3, 3]}
	var probe := RandomNumberGenerator.new()
	for seed: int in range(1000):
		probe.seed = seed
		var first := probe.randi_range(1, 6)
		probe.randi_range(1, 6)
		if first == 3 and probe.randi_range(1, 6) == 1:
			player.combat_rng.seed = seed
			probe.randi_range(1, 6)
			break
	var result := _act(game, {"kind": "mine"})
	var rolls: Array = result.events[1].exchanges
	_check(rolls.size() == 2 and rolls[0].net == 0 and rolls[0].left_remaining == 2
		and rolls[1].net == -2 and rolls[1].right_remaining == 7 and rolls[1].left_remaining == 0,
		"a tie deals no damage and a monster win hits only the prospector")
	_check(player.combat_rng.state == probe.state, "each opposed exchange spends two dice")
	var model := Enemy.new()
	_check(is_equal_approx(model.opposed_odds(1, 1, 0, 0, [1, 2, 3, 4, 5, 6], 5, 5).x, 0.5),
		"ties and identical shields preserve symmetric odds without stalling")
	_check(Enemy.resolve_gap(8, 5, 0, 0).x == 3 and Enemy.resolve_gap(5, 8, 0, 0).x == -3,
		"the higher total deals the signed gap")


func _test_duels() -> void:
	var game := Match.new(71)
	game._players[0].tile = 12
	game._players[0].sword = 1
	game._players[0].give_item("Bow")
	game._players[0].grenade = true
	game._players[1].tile = 13
	game._players[1].energy = 1
	game._players[1].shield = 3
	game._players[1].carried.assign([0, 3, 8])
	game._players[1].banked.assign([4])
	var result := _act(game, {"kind": "attack_player", "target": 1})
	_check(result.accepted and result.events[0].exchanges[0].net >= 1
		and game._players[0].carried == [0, 3, 8] and game._players[1].banked == [4],
		"duel uses rolled gear, deals at least one damage, and transfers only carried treasure")
	var strike: Dictionary = result.events[0].exchanges[0]
	_check(strike.left.sword == 1 and strike.left.bow == 1 and strike.left.grenade == 4
		and strike.left.total == strike.left.die + strike.left.sword + strike.left.bow + strike.left.grenade
		and strike.net == strike.left.total - strike.right.total - strike.blocked,
		"duel events account for both dice, gear and the losing Shield")
	_act(game, {"kind": "end_turn"})
	_check(game.snapshot().actor == 2, "a defender knocked down before acting forfeits their turn")


func _test_fightable_boss() -> void:
	var settings := DiceExpeditionSettings.create({"boss_arrival": 1, "boss_hp": 1})
	var game := Match.new(38, null, settings)
	var before := game.serialize()
	_check(game.snapshot().boss_tile == 42 and game.snapshot().boss_threshold == 5
		and not _act(game, {"kind": "attack_boss"}).accepted and game.serialize() == before,
		"the boss appears at the gate and a distant challenge preserves all streams")
	game._players[0].tile = 42
	game._players[0].sword = 3
	game._players[0].energy = 10
	game._players[0].carried.assign([12])
	game._players[1].banked.assign([35])
	game._players[2].banked.assign([100])
	game._players[2].tile = 6
	var result := _act(game, {"kind": "attack_boss"})
	var state := game.snapshot()
	_check(result.accepted and state.complete and state.boss_defeated_by == 0 and state.winners == [0, 1],
		"boss victory ends the match immediately and ranks the killer with Surface survivors")
	_check(state.players[0].bank == 35 and game._players[0].carried == [12]
		and not result.events.any(func(event: Dictionary) -> bool: return event.kind == "boss_roll")
		and game.serialize().rng.boss == before.rng.boss, "the hoard banks without resolving a collapse or banking other carried gold")
	var rows: Array = []
	rows.resize(Board.HEIGHT)
	rows.fill("......")
	var straight := Board.create(rows, [0, 0, 0])
	var journal_game := Match.new(38, straight, DiceExpeditionSettings.create({
		"boss_arrival": 1, "boss_hp": 1, "start_energy": 10,
	}))
	for tile: int in [12, 24, 36, 42]:
		_check(_act(journal_game, {"kind": "move", "tile": tile}).accepted, "the boss gate remains passable")
	_check(_act(journal_game, {"kind": "attack_boss"}).accepted, "journal has a legal boss challenge")
	var restored := Match.restore(journal_game.serialize())
	_check(restored != null and restored.snapshot() == journal_game.snapshot(),
		"boss victory and the separate combat stream replay from saved commands")


func _test_save() -> void:
	var game := Match.new(842)
	_act(game, {"kind": "move", "tile": 12})
	_act(game, {"kind": "mine"})
	var saved := game.serialize()
	var restored := Match.restore(saved)
	_check(restored != null and restored.snapshot() == game.snapshot() and restored.serialize() == saved,
		"restore replays the journal and reconstructs private streams and deck order")
	var path := "/tmp/aoc-dice-save-%d.json" % OS.get_process_id()
	_check(DiceExpeditionMatchFile.write(path, game) == OK, "native save writes successfully")
	var loaded := DiceExpeditionMatchFile.read(path)
	_check(loaded != null and loaded.serialize() == saved, "save file preserves command and RNG types")
	_check(DiceExpeditionMatchFile.write(path, game) == OK, "native save can replace an existing save")
	DirAccess.remove_absolute(path)
	if loaded != null:
		var next_action := {"kind": "end_turn"}
		_check(_act(loaded, next_action).events == _act(game, next_action).events and loaded.snapshot() == game.snapshot(),
			"loaded match continues identically")
	saved.decks[1].reverse()
	_check(Match.restore(saved) == null, "altered remaining deck is rejected")


func _test_boss_front_and_healing() -> void:
	var game := Match.new(45, null, DiceExpeditionSettings.create({
		"seats": 2, "humans": 2, "boss_arrival": 1, "start_energy": 2,
	}))
	game._players[0].tile = 42
	game._players[1].tile = 43
	var probe := RandomNumberGenerator.new()
	for seed_value: int in range(100):
		probe.seed = seed_value
		if probe.randi_range(1, 6) >= 5 and probe.randi_range(1, 6) >= 4:
			game._boss_rng.seed = seed_value
			break
	var first := _act(game, {"kind": "attack_boss"})
	var second := _act(game, {"kind": "attack_boss"})
	_check(first.accepted and second.accepted and first.events[0].lost and second.events[0].lost
		and first.events[0].health == game.settings_values().boss_hp
		and second.events[0].health == game.settings_values().boss_hp,
		"the boss starts each challenge with full health and a defeat hands off the turn")
	var after := game.snapshot()
	_check(after.round == 2 and after.boss_tile == game._board.entrance(2) and after.boss_threshold == 4,
		"one shared roll closes one zone, moves the marker, and increases the next advance chance")
	_act(game, {"kind": "end_turn"})
	_act(game, {"kind": "end_turn"})
	after = game.snapshot()
	_check(after.boss_tile == game._board.entrance(1) and after.boss_threshold == 3,
		"the boss moves to the next gate toward Surface")


func _act(game: DiceExpeditionMatch, action: Dictionary) -> CommandResult:
	var state := game.snapshot()
	return game.submit({"actor": state.actor, "revision": state.revision, "action": action})


func _check(ok: bool, explanation: String) -> void:
	if not ok:
		_failures += 1
		push_error(explanation)


func _test_boss_angles_and_theft() -> void:
	var rows: Array = []
	rows.resize(Board.HEIGHT)
	rows.fill("......")
	var board := Board.create(rows, [2, 2, 2])
	for dy: int in range(-1, 2):
		for dx: int in range(-1, 2):
			var game := Match.new(38, board, DiceExpeditionSettings.create({"boss_arrival": 1, "boss_hp": 1}))
			game._players[0].tile = Board.tile_at(Board.coord(game.snapshot().boss_tile) + Vector2i(dx, dy))
			game._players[0].sword = 3
			_check(_act(game, {"kind": "attack_boss"}).accepted, "boss attack works from every surrounding angle and its own tile")
	var game := Match.new(38, board, DiceExpeditionSettings.create({"boss_arrival": 1}))
	game._players[0].tile = 52
	var before := game.serialize()
	_check(not _act(game, {"kind": "attack_boss"}).accepted and game.serialize() == before, "out-of-range boss attack is atomic")
	game._players[0].tile = 15
	game._players[0].give_item("Thief’s Tools")
	game._players[1].tile = 16
	game._players[2].tile = 17
	game._players[1].carried.assign([3, 8])
	game._players[1].banked.assign([12])
	before = game.serialize()
	_check(not _act(game, {"kind": "use", "item": "Thief’s Tools", "target": 2}).accepted and game.serialize() == before, "empty-hand theft spends no card or RNG")
	var result := _act(game, {"kind": "use", "item": "Thief’s Tools", "target": 1})
	_check(result.accepted and game._players[0].carried.size() == 1 and game._players[1].carried.size() == 1
		and game._players[1].banked == [12] and not game._players[0].has_item("Thief’s Tools"), "theft transfers exactly one carried Treasure and consumes one tool")

	var replay_game := Match.new(38, board, DiceExpeditionSettings.create({"boss_arrival": 1, "boss_hp": 1, "start_energy": 10}))
	for tile: int in [14, 26, 38, 50, 51]:
		_check(_act(replay_game, {"kind": "move", "tile": tile}).accepted, "diagonal boss fixture follows legal movement")
	_check(_act(replay_game, {"kind": "attack_boss"}).accepted, "diagonal boss challenge enters the command journal")
	var restored := Match.restore(replay_game.serialize())
	_check(restored != null and restored.serialize() == replay_game.serialize(), "expanded boss range replays with identical state and RNG")


func _test_sword_energy_balance() -> void:
	var model := Enemy.new()
	for level: int in range(1, 4):
		var game := Match.new(29)
		var player := game._players[0]
		player.tile = 15
		player.sword = level
		game._decks[1][0] = {"kind": "Monster", "name": "Sword check", "value": 1,
			"attack_faces": [0, 0, 0, 0, 0, 0]}
		var result := _act(game, {"kind": "mine"})
		var strike: Dictionary = result.events[1].exchanges[0].left
		_check(result.accepted and strike.sword == level and strike.total == strike.die + level,
			"default Sword adds its level to committed opposed rolls")
		for profile: Array in Enemy.LEGACY_PROFILES[level - 1]:
			var old := model.opposed_odds(profile[0], 2, level + 1, 0, profile[1], 0).x
			var low := model.opposed_odds(profile[0], 2, level, 0, profile[1], 0).x
			var saved := model.opposed_odds(profile[0], 4, level, 0, profile[1], 0).x
			_check(old - low > 0.05 and saved - low > 0.08,
				"Sword nerf and two saved Energy materially change each same-zone fight")
	var striker: Array = Enemy.LEGACY_PROFILES[2][1]
	_check(absf(model.opposed_odds(striker[0], 2, 3, 0, striker[1], 0).x - 0.7301) < 0.001,
		"historical Zone 3 Sword-only benchmark is about 73 percent at two Energy")
	for extra: int in [0, 1]:
		var game := Match.new(842, null, DiceExpeditionSettings.create({
			"sword_bonus": extra, "starter_gear_price": 0,
		}))
		_check(_act(game, {"kind": "buy", "item": "Sword"}).accepted, "journal equips a Sword")
		_act(game, {"kind": "move", "tile": 12})
		_act(game, {"kind": "mine"})
		var restored := Match.restore(game.serialize())
		_check(restored != null and restored.settings_values().sword_bonus == extra
			and restored.serialize() == game.serialize(), "new and historical Sword settings replay exactly")
		if restored != null:
			_check(_act(restored, {"kind": "end_turn"}).events == _act(game, {"kind": "end_turn"}).events,
				"both Sword settings continue deterministically")
	var historical := Match.new(1, null, DiceExpeditionSettings.create({"sword_bonus": 1})).serialize()
	historical.settings.erase("sword_bonus")
	var restored := Match.restore(historical)
	_check(restored != null and restored.settings_values().sword_bonus == 1,
		"a missing historical Sword setting retains the old bonus")
