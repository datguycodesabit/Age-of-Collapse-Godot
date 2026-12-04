extends SceneTree

const HOME := "tile_0_0"
const FARM := "tile_0_1"
const QUARRY := "tile_1_0"
const RESEARCH := "tile_1_-1"
const RUINS := "tile_-1_1"
const LAKE := "tile_-1_0"
const MOUNTAIN := "tile_0_-1"

var _failures: int = 0


func _initialize() -> void:
	_test_production_and_construction()
	_test_growth_and_recruitment()
	if _failures == 0:
		print("PASS: economy rules")
	quit(0 if _failures == 0 else 1)


func _test_production_and_construction() -> void:
	var session := GameSession.new(_map())
	var replay := GameSession.new(_map())
	var founding := _command(session, &"found", HOME)
	var started := session.submit(founding)
	_expect(session.snapshot().resources == _resources(3, 3, 2), "founding includes Round 1 settlement income")
	_check_income(started, 1, _resources(1, 1, 1), 1)
	_reject(session, founding, &"stale_revision")
	replay.submit(founding)
	_reject_action(session, &"build", QUARRY, &"unowned_tile")
	for tile: String in [RUINS, LAKE, MOUNTAIN]:
		_reject_action(session, &"build", tile, &"unsupported_building")

	_replay_step(session, replay, &"build", HOME)
	var built := session.snapshot()
	_expect(built.buildings[HOME].id == &"orchard_facility" and built.settlement == HOME, "settlement and orchard facility share the tile")
	_expect(built.resources == _resources(3, 1, 2) and built.actions == 1, "build spends Materials and one action with no immediate output")
	_reject_action(session, &"build", HOME, &"building_exists")
	_replay_step(session, replay, &"move", QUARRY)
	_expect(session.snapshot().resources == built.resources, "claiming pays no resources")
	_reject_action(session, &"build", QUARRY, &"no_actions")
	_check_income(_replay_step(session, replay, &"end_turn"), 2, _resources(2, 1, 1), 2)
	_expect(session.snapshot().resources == _resources(5, 2, 3), "the orchard starts producing in Round 2")

	_replay_step(session, replay, &"move", FARM)
	_replay_step(session, replay, &"build", QUARRY)
	_expect(session.snapshot().buildings[QUARRY].id == &"quarry_works" and session.snapshot().army_tile == FARM,
		"quarry construction works while the army is elsewhere")
	_check_income(_replay_step(session, replay, &"end_turn"), 3, _resources(2, 2, 1), 3)
	_replay_step(session, replay, &"build", FARM)
	_expect(session.snapshot().buildings[FARM].id == &"farm", "farmland builds a farm")
	_replay_step(session, replay, &"move", HOME)
	_check_income(_replay_step(session, replay, &"end_turn"), 4, _resources(3, 2, 1), 4)
	_replay_step(session, replay, &"move", RESEARCH)
	_replay_step(session, replay, &"build", RESEARCH)
	_expect(session.snapshot().buildings[RESEARCH].id == &"research_post", "research site builds a research post")
	var round_five := _command(session, &"end_turn")
	_check_income(_replay_step(session, replay, &"end_turn"), 5, _resources(3, 2, 2), 5)
	_reject(session, round_five, &"stale_revision")

	var detached := session.snapshot()
	var authoritative := session.snapshot()
	detached.resources[&"food"] = 0
	detached.buildings[HOME].resource = &"knowledge"
	detached.production.sources[0].output[&"food"] = 99
	_expect(session.snapshot() == authoritative, "resources, building records, and income sources are isolated")
	for round_number: int in range(6, 16):
		_check_income(_replay_step(session, replay, &"end_turn"), round_number, _resources(3, 2, 2), 5)
	_expect(session.snapshot().production.totals == _resources(0, 0, 0), "Round 15 has no next-round income")
	var reserves: Dictionary = session.snapshot().resources
	var finish := _replay_step(session, replay, &"end_turn")
	_expect(finish.events.size() == 1 and finish.events[0].kind == &"run_finished"
		and session.snapshot().resources == reserves, "completion pays no Round 16 income")
	_reject_action(session, &"build", HOME, &"wrong_phase")


func _test_growth_and_recruitment() -> void:
	var session := GameSession.new(_map())
	_reject_action(session, &"grow_population", HOME, &"wrong_phase")
	session.submit(_command(session, &"found", HOME))
	_reject_action(session, &"grow_population", QUARRY, &"requires_settlement")
	_expect(session.submit(_command(session, &"grow_population", HOME)).accepted, "grow at settlement")
	_reject_action(session, &"grow_population", HOME, &"insufficient_food")
	_expect(session.submit(_command(session, &"recruit", HOME)).accepted, "recruit at settlement")
	var state := session.snapshot()
	_expect(state.population == 3 and state.army_size == 3 and state.actions == 0
		and state.resources == _resources(1, 1, 2), "Grow + Recruit share two actions and charge separate resources")
	_reject_action(session, &"recruit", HOME, &"army_full")
	_reject_action(session, &"build", HOME, &"no_actions")
	session.submit(_command(session, &"end_turn"))
	session.submit(_command(session, &"end_turn"))
	session.submit(_command(session, &"end_turn"))
	_expect(session.submit(_command(session, &"grow_population", HOME)).accepted, "growth can repeat")
	_expect(session.submit(_command(session, &"grow_population", HOME)).accepted
		and session.snapshot().population == 5, "repeated growth spends each action")
	var away := GameSession.new(_map())
	away.submit(_command(away, &"found", HOME))
	away.submit(_command(away, &"build", HOME))
	_reject_action(away, &"recruit", HOME, &"insufficient_materials")
	away.submit(_command(away, &"move", QUARRY))
	away.submit(_command(away, &"end_turn"))
	_reject_action(away, &"recruit", HOME, &"army_away")
	_expect(away.submit(_command(away, &"grow_population", HOME)).accepted, "growth works while the army is away")
	var reset := GameSession.new(_map()).snapshot()
	_expect(reset.resources == _resources(0, 0, 0) and reset.buildings.is_empty() and reset.population == 0
		and reset.army_size == 0, "fresh session clears economy state")


func _check_income(result: CommandResult, round_number: int, expected: Dictionary, sources: int) -> void:
	var payouts: Array[Dictionary] = []
	for event: Dictionary in result.events:
		if event.kind == &"production":
			payouts.append(event)
	_expect(result.accepted and payouts.size() == 1, "exactly one production event")
	if payouts.size() == 1:
		_expect(payouts[0].round == round_number and payouts[0].totals == expected
			and payouts[0].sources.size() == sources and payouts[0].sources[0].kind == &"settlement",
			"payout lists accurate totals and contributing sources")


func _replay_step(session: GameSession, replay: GameSession, kind: StringName, tile: String = "") -> CommandResult:
	var command := _command(session, kind, tile)
	var first := session.submit(command)
	var second := replay.submit(command)
	_expect(first.accepted and second.accepted and first.events == second.events
		and session.snapshot() == replay.snapshot(), "%s replays deterministically" % kind)
	return first


func _reject_action(session: GameSession, kind: StringName, tile: String, reason: StringName) -> void:
	_expect(session.economy_reason(kind, tile) == reason, "availability reports %s" % reason)
	_reject(session, _command(session, kind, tile), reason)


func _reject(session: GameSession, command: Dictionary, reason: StringName) -> void:
	var before := session.snapshot()
	var result := session.submit(command)
	_expect(not result.accepted and result.reason == reason and result.events.is_empty()
		and session.snapshot() == before, "rejection is atomic (%s)" % reason)


func _command(session: GameSession, kind: StringName, tile: String = "") -> Dictionary:
	return {"kind": kind, "actor": GameSession.PLAYER, "revision": session.snapshot().revision, "tile": tile}


func _resources(food: int, materials: int, knowledge: int) -> Dictionary:
	return {&"food": food, &"materials": materials, &"knowledge": knowledge}


func _map() -> MapData:
	var map := MapData.new()
	var terrain := {
		Vector2i(0, 0): &"orchard", Vector2i(0, 1): &"farmland", Vector2i(1, 0): &"mineral_deposit",
		Vector2i(1, -1): &"research_site", Vector2i(-1, 1): &"ruins", Vector2i(-1, 0): &"lake",
		Vector2i(0, -1): &"mountain",
	}
	for coord: Vector2i in terrain:
		var tile := MapTile.new("tile_%d_%d" % [coord.x, coord.y], coord, terrain[coord])
		map.tiles.append(tile)
		map.tiles_by_coord[coord] = tile
	return map


func _expect(ok: bool, description: String) -> void:
	if not ok:
		_failures += 1
		printerr("FAIL: " + description)
