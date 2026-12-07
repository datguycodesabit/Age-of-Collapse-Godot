extends SceneTree

const Rules := preload("res://game/simulation/dice_expedition_rules.gd")
const Board := preload("res://game/simulation/dice_expedition_board.gd")

var _failures := 0


func _initialize() -> void:
	_test_settings()
	_test_shared_farm()
	_test_bot()
	_test_bot_lookahead()
	_test_bot_personalities()
	_test_study()
	_test_deck_aware_routes()
	if _failures == 0:
		print("PASS: dice expedition setup and bots")
	quit(int(_failures > 0))


func _test_settings() -> void:
	for names: Variant in [["x".repeat(21)], ["A\nB"], [1], "Ada", ["", "", "", "", "", ""]]:
		_check(DiceExpeditionSettings.create({"player_names": names}) == null, "invalid player names are rejected")
	var named_settings := DiceExpeditionSettings.create({"player_names": ["  Ada  ", "李明", ""], "humans": 2})
	var named := DiceExpeditionMatch.new(54, null, named_settings)
	_check(DiceExpeditionSettings.seat_name(named.settings_values(), 0) == "Ada"
		and DiceExpeditionSettings.seat_name(named.settings_values(), 1) == "李明"
		and DiceExpeditionSettings.seat_name(named.settings_values(), 2) == "Bot 3", "trimmed names, Unicode and blank defaults")
	var restored_names := DiceExpeditionMatch.restore(named.serialize())
	_check(restored_names != null and restored_names.settings_values().player_names == ["Ada", "李明", ""],
		"chosen names survive save replay")
	var baseline := DiceExpeditionMatch.new(54, null, DiceExpeditionSettings.create({"humans": 2}))
	_check(named.serialize().decks == baseline.serialize().decks and named.serialize().rng == baseline.serialize().rng,
		"names never affect gameplay randomness or deck order")
	_check(DiceExpeditionSettings.create({"seats": 1, "humans": 2}) == null, "too many human players are rejected")
	_check(DiceExpeditionSettings.create({"monsters_3": 45}) == null, "an overfull shared deck is rejected")
	_check(DiceExpeditionSettings.create({"treasure_min_2": 7}) == null, "reversed value ranges are rejected")
	_check(DiceExpeditionSettings.create({"round_limit": 3.5}) == null, "fractional rules are rejected")
	_check(DiceExpeditionSettings.create({"bot_lookahead": 0}) == null
		and DiceExpeditionSettings.create({"bot_lookahead": 5}) == null, "lookahead is bounded to one to four turns")
	_check(DiceExpeditionSettings.create({"enemy_profiles": [[[4, [1, 2]]]]}) == null,
		"malformed enemy profiles are rejected")
	var settings := DiceExpeditionSettings.create({
		"seats": 2, "humans": 1, "round_limit": 2, "boss_arrival": 0,
		"start_energy": 3, "energy_cap": 6, "refill": 1, "move_reach": 3,
		"farm_cost": 1, "monsters_1": 0, "treasures_1": 40, "treasure_min_1": 4, "treasure_max_1": 4,
	})
	var rows := Rules.ROWS.duplicate()
	rows[0] = "....S."
	var board := Board.create(rows, [4, 5, 0])
	var game := DiceExpeditionMatch.new(18, board, settings)
	_check(game.snapshot().players.size() == 2 and game.snapshot().human_count == 1, "lineup reaches match state")
	_check(game.snapshot().players[0].tile == 4 and game.snapshot().players[0].energy == 3, "custom exit and Energy reach setup")
	var old_snapshot := game.snapshot()
	var old_save := game.serialize()
	_check(not _act(game, {"kind": "mine"}).accepted and game.snapshot() == old_snapshot and game.serialize() == old_save,
		"invalid actions preserve custom state and RNG")
	for card: Dictionary in old_save.decks[1]:
		_check(card.kind == "Item" or (card.kind == "Treasure" and card.value == 4),
			"deck composition and Treasure range use tuned rules")
	_check(_act(game, {"kind": "move", "tile": 15}).accepted, "tuned movement reaches three squares")
	_act(game, {"kind": "end_turn"})
	_check(game.snapshot().round == 1 and game.snapshot().actor == 1, "one seat ending cannot advance the round")
	_act(game, {"kind": "end_turn"})
	_check(game.snapshot().round == 2 and game.snapshot().players[0].energy == 3, "tuned gain resolves once after all seats")
	var restored := DiceExpeditionMatch.restore(game.serialize())
	_check(restored != null and restored.snapshot() == game.snapshot() and restored.settings_values() == settings.values(),
		"custom map, rules, seats and activity survive a save")
	for seat: int in range(2):
		var result := _act(game, {"kind": "end_turn"})
		_check(not result.events.any(func(event: Dictionary) -> bool: return event.kind == "boss_roll"), "boss disabled")
	_check(game.snapshot().complete and game.snapshot().round == 2, "tuned deadline ends the match")
	var old_treasure := {"treasures_1": 12, "treasures_2": 24, "treasure_min_1": 2,
		"treasure_max_1": 4, "treasure_min_2": 2}
	var old_game := DiceExpeditionMatch.new(718, null, DiceExpeditionSettings.create(old_treasure.merged({"opposed_rolls": 0})))
	var old_rolled := old_game.serialize()
	restored = DiceExpeditionMatch.restore(old_rolled)
	old_rolled.version = 3
	old_rolled.settings.erase("opposed_rolls")
	restored = DiceExpeditionMatch.restore(old_rolled)
	_check(restored != null and restored.serialize().decks == old_rolled.decks
		and restored.settings_values().opposed_rolls == 0, "v3 saves preserve the previous rules and decks")
	old_treasure.merge({"rolled_enemies": 0, "player_duels": 0})
	var legacy := DiceExpeditionMatch.new(718, null, DiceExpeditionSettings.create(old_treasure)).serialize()
	var previous := legacy.duplicate(true)
	previous.version = 2
	for field: String in ["enemy_profiles", "rolled_enemies", "player_duels"]:
		previous.settings.erase(field)
	restored = DiceExpeditionMatch.restore(previous)
	_check(restored != null and restored.settings_values().rolled_enemies == 0, "v2 saves preserve fixed counters")
	legacy.erase("settings")
	legacy.version = 1
	restored = DiceExpeditionMatch.restore(legacy)
	_check(restored != null and restored.snapshot().human_count == 5 and restored.serialize().decks == legacy.decks,
		"v1 saves reconstruct the original five-human decks")


func _test_shared_farm() -> void:
	var settings := DiceExpeditionSettings.create({"seats": 2, "humans": 2, "farm_limit": 1})
	var game := DiceExpeditionMatch.new(81, null, settings)
	game._decks[1][0] = {"kind": "Treasure", "name": "Fixed", "value": 3}
	game._decks[1][1] = {"kind": "Nothing", "name": "Fixed"}
	_act(game, {"kind": "move", "tile": 12})
	_check(_act(game, {"kind": "mine"}).accepted, "first farm use resolves")
	_act(game, {"kind": "move", "tile": 0})
	_act(game, {"kind": "end_turn"})
	_act(game, {"kind": "move", "tile": 12})
	_check(not game.legal_actions(1).has({"kind": "mine"}), "shared farm quota applies to the other seat")
	_act(game, {"kind": "end_turn"})
	_act(game, {"kind": "end_turn"})
	_check(game.legal_actions(1).has({"kind": "mine"}), "round advancement reopens the farm quota")


func _test_bot() -> void:
	var game := DiceExpeditionMatch.new(17, null, DiceExpeditionSettings.create({"humans": 0}))
	var policy := DiceExpeditionBot.new(Board.create(Rules.ROWS, Rules.GATES))
	var values := game.settings_values()
	var mined := 0
	var completed := false
	for index: int in range(1000):
		var state := game.snapshot()
		if state.complete:
			completed = true
			break
		var action := policy.choose(game, state, values)
		_check(action == policy.choose(game, state, values), "bot choice is deterministic from the observation")
		if not _act(game, action).accepted:
			_check(false, "bot always submits a legal command")
			break
		mined += int(action.kind == "mine")
	_check(completed and mined >= Rules.PLAYER_COUNT and game.snapshot().players.any(func(player: Dictionary) -> bool: return player.bank > 0),
		"all bots complete a full game while mining and banking")


func _test_bot_lookahead() -> void:
	var settings := DiceExpeditionSettings.create({"bot_lookahead": 4, "rolled_enemies": 0})
	var game := DiceExpeditionMatch.new(17, null, settings)
	var saved := game.serialize()
	var restored := DiceExpeditionMatch.restore(saved)
	_check(restored != null and restored.settings_values().bot_lookahead == 4,
		"save and restore keep the selected difficulty")
	var policy := DiceExpeditionBot.new(Board.create(Rules.ROWS, Rules.GATES))
	var player: Dictionary = game.snapshot().players[0]
	var hand := game.private_snapshot(0)
	var values := settings.values()
	var personality := DiceExpeditionBot.Personality.new(DiceExpeditionBot.Style.BANKER,
		DiceExpeditionBot.Trait.EARLY_BANK)
	var short := policy._mine_line(Vector2i(3, 2), 2, 1, 1, 0.0, 3.0, 1, 2, 0,
		player, hand, values, personality)
	var longer := policy._mine_line(Vector2i(3, 2), 2, 1, 1, 0.0, 3.0, 2, 2, 0,
		player, hand, values, personality)
	_check(longer.y == 1 and longer.x > short.x, "a second turn sees a dig that the first turn can only approach")
	var clear := policy._mine_line(Vector2i(1, 1), 2, 1, 1, 0.0, 3.0, 1, 2, 0,
		player, hand, values, personality)
	var danger := policy._mine_line(Vector2i(1, 1), 2, 1, 1, 1.0, 3.0, 1, 2, 0,
		player, hand, values, personality)
	_check(clear.y == 0 and clear.x > danger.x, "the mining line values banking after a clear draw over a knockdown")
	_check(game.serialize() == saved, "search leaves the decks and simulation RNG untouched")


func _test_bot_personalities() -> void:
	var board := Board.create(Rules.ROWS, Rules.GATES)
	var settings := DiceExpeditionSettings.create({"humans": 1})
	var policy := DiceExpeditionBot.new(board)
	var variants: Dictionary[Vector2i, bool] = {}
	var lineups: Dictionary[String, bool] = {}
	var first_seed_by_style: Dictionary[String, int] = {}
	for seed_value: int in range(30):
		var game := DiceExpeditionMatch.new(seed_value, board, settings)
		var styles := PackedStringArray()
		for seat: int in range(5):
			var profile := policy._personality(game, seat)
			variants[Vector2i(profile.style, profile.secondary)] = true
			styles.append(policy.style_name(game, seat))
		_check(styles.size() == 5 and styles.count("Banker") == 1 and styles.count("Delver") == 1
			and styles.count("Prospector") == 1 and styles.count("Duelist") == 1 and styles.count("Boss Hunter") == 1,
			"each lineup assigns all five styles to distinct seats")
		lineups[",".join(styles)] = true
		first_seed_by_style.get_or_add(styles[1], seed_value)
	_check(variants.size() == 20, "seeded lineups exercise all 20 personalities")
	_check(lineups.size() >= 20, "consecutive seeds rotate styles through different seats")

	var saved_game := DiceExpeditionMatch.new(17, board, settings)
	_check(_act(saved_game, {"kind": "end_turn"}).accepted, "the human can hand off to the first bot")
	var saved := saved_game.serialize()
	var restored := DiceExpeditionMatch.restore(saved)
	_check(restored != null, "the mixed lineup restores")
	if restored != null:
		var restored_policy := DiceExpeditionBot.new(board)
		for seat: int in range(1, 5):
			var original := policy._personality(saved_game, seat)
			var reloaded := restored_policy._personality(restored, seat)
			_check(original.style == reloaded.style and original.secondary == reloaded.secondary,
				"restoring the match reproduces each bot's style and variant")
		_check(policy.choose(saved_game, saved_game.snapshot(), settings.values())
			== restored_policy.choose(restored, restored.snapshot(), settings.values()),
			"restoring the match reproduces the next bot decision")
		_check(saved_game.serialize() == saved, "evaluating bot choices leaves the match and RNG untouched")

	# Give both styles the same reachable farm, safe draw and carried gold.
	var choices: Dictionary[String, Dictionary] = {}
	for style: String in ["Banker", "Delver"]:
		var game := DiceExpeditionMatch.new(first_seed_by_style[style], board, settings)
		_act(game, {"kind": "end_turn"})
		_act(game, {"kind": "move", "tile": 12})
		game._players[1].carried.assign([4, 3])
		game._players[1].energy = 10
		var action := policy.choose(game, game.snapshot(), settings.values())
		_check(game.legal_actions(1).has(action), "personality choices are legal on the shared fixture")
		choices[style] = action
	_check(choices.Banker == {"kind": "move", "tile": 0} and choices.Delver != choices.Banker,
		"the Banker deposits while the Delver explores with the same Energy and gold")
	_test_bot_combat_preferences(board, policy, first_seed_by_style)


func _test_bot_combat_preferences(board: DiceExpeditionBoard, policy: DiceExpeditionBot,
		seeds: Dictionary[String, int]) -> void:
	# Personality comparisons need the original, favorable combat-risk fixture.
	var settings := DiceExpeditionSettings.create({"humans": 1, "boss_attack": 4, "boss_hp": 32,
		"enemy_profiles": DiceEnemyCombat.LEGACY_PROFILES.duplicate(true)})
	var values := settings.values()
	for style: String in ["Duelist", "Boss Hunter", "Prospector"]:
		var game := DiceExpeditionMatch.new(seeds[style], board, settings)
		_act(game, {"kind": "end_turn"})
		game._players[1].tile = 12
		game._players[1].energy = 10
		game._players[1].sword = 1
		game._players[2].tile = 13
		game._players[2].energy = 5
		game._decks[2].clear()
		game._decks[3].clear()
		var action := policy.choose(game, game.snapshot(), values)
		var expected := {"kind": "attack_player", "target": 2} if style == "Duelist" else {"kind": "mine"}
		_check(action == expected and game.legal_actions(1).has(action),
			"%s responds to a favorable duel on an active farm" % style)

	for style: String in ["Boss Hunter", "Prospector"]:
		var game := DiceExpeditionMatch.new(seeds[style], board, settings)
		_act(game, {"kind": "end_turn"})
		game._round = 10
		var player := game._players[1]
		player.tile = 49
		player.energy = 10
		player.sword = 3
		player.shield = 3
		player.boots = true
		for site: int in game.open_mining_sites(1):
			if site != player.tile:
				player.mined[site] = true
		var action := policy.choose(game, game.snapshot(), values)
		_check(action.kind == ("move" if style == "Boss Hunter" else "mine") and game.legal_actions(1).has(action),
			"%s chooses whether to leave the mine and set up a boss fight" % style)
	var hard_settings := DiceExpeditionSettings.create({"humans": 1})
	var hard_game := DiceExpeditionMatch.new(seeds["Boss Hunter"], board, hard_settings)
	_act(hard_game, {"kind": "end_turn"})
	hard_game._round = 12
	hard_game._players[1].tile = hard_game.snapshot().boss_tile
	hard_game._players[1].energy = 10
	hard_game._players[1].sword = 3
	hard_game._players[1].shield = 3
	var hard_action := policy.choose(hard_game, hard_game.snapshot(), hard_settings.values())
	_check(hard_action.kind != "attack_boss" and hard_game.legal_actions(1).has(hard_action),
		"Boss Hunter respects the win threshold against the harder default boss")


func _test_study() -> void:
	var board := Board.create(Rules.ROWS, Rules.GATES)
	var identical := DiceExpeditionStudy.new(board, DiceExpeditionSettings.create(), 25)
	_check(identical.run_pair(), "matched games run to completion")
	var report := identical.report()
	_check(report.pairs == 1 and report.baseline == report.candidate and report.baseline.cards > 0,
		"identical settings produce identical nonempty outcomes for the same seed")
	var fast := DiceExpeditionSettings.create({"round_limit": 1, "start_energy": 0, "refill": 0})
	var changed := DiceExpeditionStudy.new(board, fast, 25)
	_check(changed.run_pair() and changed.report().baseline == report.baseline and changed.report().candidate.cards == 0,
		"changed rules reuse the baseline seed and change the candidate results")


func _test_deck_aware_routes() -> void:
	var board := Board.create(Rules.ROWS, Rules.GATES)
	var rich := DiceExpeditionSettings.create({"treasure_min_2": 30, "treasure_max_2": 30})
	var rare := DiceExpeditionSettings.create({"treasure_min_2": 30, "treasure_max_2": 30, "treasures_2": 1})
	var rich_study := DiceExpeditionStudy.new(board, rich, 25)
	var rare_study := DiceExpeditionStudy.new(board, rare, 25)
	for trial: int in range(4):
		_check(rich_study.run_pair() and rare_study.run_pair(), "deck tuning comparison finishes")
	var rich_report := rich_study.report()
	var rare_report := rare_study.report()
	var rich_draws: Array = rich_report.candidate.cards_by_zone
	_check(rich_draws[1] > rich_report.baseline.cards_by_zone[1]
		and rich_draws[1] > rare_report.candidate.cards_by_zone[1]
		and rich_draws[1] > rich_draws[0] + rich_draws[2],
		"same-map bots favor Zone 2 when gold is high and treasure odds support it")


func _act(game: DiceExpeditionMatch, action: Dictionary) -> CommandResult:
	var state := game.snapshot()
	return game.submit({"actor": state.actor, "revision": state.revision, "action": action})


func _check(ok: bool, explanation: String) -> void:
	if not ok:
		_failures += 1
		push_error(explanation)
