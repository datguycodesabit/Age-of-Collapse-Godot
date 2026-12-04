extends SceneTree

const START := "tile_0_0"
const QUARRY := "tile_1_0"
const FIELD := "tile_0_1"
const LAKE := "tile_-1_0"
const MOUNTAIN := "tile_0_-1"
const DISTANT := "tile_2_0"

var _failures: int = 0


func _initialize() -> void:
	_test_start_regions()
	_test_commands()
	_test_replay()
	if _failures == 0:
		print("PASS: solo civilization rules")
	quit(0 if _failures == 0 else 1)


func _test_start_regions() -> void:
	var map := MapData.new()
	_tile(map, Vector2i(-5, 0), &"orchard")
	_tile(map, Vector2i(-4, 0), &"ruins")
	_tile(map, Vector2i(-5, 1), &"ruins")
	_tile(map, Vector2i(4, 0), &"farmland")
	_tile(map, Vector2i(5, 0), &"ruins")
	_tile(map, Vector2i(4, 1), &"ruins")
	var session := GameSession.new(map)
	_check(session.eligible_starts() == PackedStringArray(["tile_-5_0"]), "stable tile ID resolves a region tie")
	_tile(map, Vector2i(5, 1), &"ruins")
	session = GameSession.new(map)
	_check(session.eligible_starts() == PackedStringArray(["tile_4_0"]), "only the largest land region qualifies")
	var blocked := MapData.new()
	_tile(blocked, Vector2i.ZERO, &"orchard")
	_tile(blocked, Vector2i(1, 0), &"lake")
	_tile(blocked, Vector2i(0, 1), &"ruins")
	session = GameSession.new(blocked)
	_check(session.eligible_starts().is_empty(), "a start needs two traversable neighbors")


func _test_commands() -> void:
	var session := GameSession.new(_fixture())
	_reject(session, {}, &"malformed")
	_reject(session, _command(session, &"move", QUARRY), &"wrong_phase")
	_reject(session, _command(session, &"end_turn"), &"wrong_phase")
	_reject(session, _command(session, &"found", LAKE), &"ineligible_start")
	_reject(session, _command(session, &"found", DISTANT), &"ineligible_start")
	var founding := _command(session, &"found", START)
	var result := session.submit(founding)
	_check(result.accepted and _event_kinds(result) == [&"settlement_founded", &"army_created", &"tile_claimed", &"round_started", &"production"],
		"founding emits ordered setup events")
	var state := session.snapshot()
	_check(state.phase == GameSession.Phase.ACTIVE and state.round == 1 and state.actions == 2, "founding starts Round 1 with two actions")
	_check(state.population == 2 and state.army_size == 2 and state.army_tile == START and state.settlement == START, "founding creates one civilization and army")
	_check(state.ownership.size() == 1 and state.ownership[START] == GameSession.PLAYER, "founding claims only the settlement")
	state.ownership.clear()
	state.actions = 100
	_check(session.snapshot().ownership.size() == 1 and session.snapshot().actions == 2, "snapshot is a copy")
	_reject(session, founding, &"stale_revision")
	_reject(session, _command(session, &"found", START), &"wrong_phase")
	var foreign := _command(session, &"move", QUARRY)
	foreign.actor = &"red"
	_reject(session, foreign, &"wrong_owner")
	var malformed := _command(session, &"move")
	malformed.tile = 5
	_reject(session, malformed, &"malformed")
	_reject(session, _command(session, &"move", MOUNTAIN), &"blocked_terrain")
	_reject(session, _command(session, &"move", LAKE), &"blocked_terrain")
	_reject(session, _command(session, &"move", DISTANT), &"not_adjacent")
	_reject(session, _command(session, &"move", "tile_99_99"), &"unknown_tile")
	_check(session.legal_destinations().has(QUARRY) and not session.legal_destinations().has(LAKE), "quarry is a legal neighbor and lake is not")
	result = session.submit(_command(session, &"move", QUARRY))
	_check(result.accepted and _event_kinds(result) == [&"army_moved", &"tile_claimed"], "move into quarry claims territory")
	_check(session.snapshot().army_tile == QUARRY and session.snapshot().actions == 1, "move commits and spends one action")
	result = session.submit(_command(session, &"move", START))
	_check(result.accepted and _event_kinds(result) == [&"army_moved"], "return to owned tile does not claim twice")
	_check(session.snapshot().ownership.size() == 2 and session.snapshot().ownership.has(QUARRY), "claim persists after departure")
	_check(session.snapshot().actions == 0 and session.legal_destinations().is_empty(), "two actions exhaust movement")
	_reject(session, _command(session, &"move", FIELD), &"no_actions")
	var end := _command(session, &"end_turn")
	_check(session.submit(end).accepted and session.snapshot().round == 2 and session.snapshot().actions == 2, "End Turn refreshes actions")
	_reject(session, end, &"stale_revision")
	_check(session.submit(_command(session, &"end_turn")).accepted and session.snapshot().round == 3 and session.snapshot().actions == 2,
		"early End Turn forfeits unspent actions")
	for round_number: int in range(3, 15):
		_check(session.snapshot().round == round_number, "round advances exactly once")
		_check(session.submit(_command(session, &"end_turn")).accepted, "round can end")
	result = session.submit(_command(session, &"end_turn"))
	state = session.snapshot()
	_check(result.accepted and _event_kinds(result) == [&"run_finished"] and state.phase == GameSession.Phase.FINISHED and state.round == 15 and state.actions == 0,
		"Round 15 ends in completion")
	_reject(session, _command(session, &"end_turn"), &"wrong_phase")
	_reject(session, _command(session, &"move", FIELD), &"wrong_phase")


func _test_replay() -> void:
	var first := GameSession.new(_fixture())
	var second := GameSession.new(_fixture())
	for command: Dictionary in [_command(first, &"found", START), {"kind": &"move", "actor": GameSession.PLAYER, "revision": 1, "tile": QUARRY},
		{"kind": &"end_turn", "actor": GameSession.PLAYER, "revision": 2}]:
		var a := first.submit(command)
		var b := second.submit(command)
		_check(a.accepted and b.accepted and a.events == b.events and first.snapshot() == second.snapshot(), "commands replay deterministically")


func _fixture() -> MapData:
	var map := MapData.new()
	_tile(map, Vector2i.ZERO, &"orchard")
	_tile(map, Vector2i(1, 0), &"mineral_deposit")
	_tile(map, Vector2i(0, 1), &"farmland")
	_tile(map, Vector2i(-1, 0), &"lake")
	_tile(map, Vector2i(0, -1), &"mountain")
	_tile(map, Vector2i(2, 0), &"orchard")
	return map


func _tile(map: MapData, coord: Vector2i, terrain: StringName) -> void:
	var tile := MapTile.new("tile_%d_%d" % [coord.x, coord.y], coord, terrain)
	map.tiles.append(tile)
	map.tiles_by_coord[coord] = tile


func _command(session: GameSession, kind: StringName, tile: String = "") -> Dictionary:
	return {"kind": kind, "actor": GameSession.PLAYER, "revision": session.snapshot().revision, "tile": tile}


func _event_kinds(result: CommandResult) -> Array[StringName]:
	var kinds: Array[StringName] = []
	for event: Dictionary in result.events:
		kinds.append(event.kind)
	return kinds


func _reject(session: GameSession, command: Dictionary, reason: StringName) -> void:
	var before := session.snapshot()
	var result := session.submit(command)
	_check(not result.accepted and result.reason == reason and result.events.is_empty(), "rejects %s" % reason)
	_check(session.snapshot() == before and result.revision == before.revision, "rejection preserves full snapshot and revision")


func _check(ok: bool, description: String) -> void:
	if not ok:
		_failures += 1
		printerr("FAIL: " + description)
