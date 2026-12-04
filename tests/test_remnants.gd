extends SceneTree

var _failures: int


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var wins := 0
	var losses := 0
	for seed: int in range(24):
		var map := MapGenerator.generate(seed)
		for count: int in range(2, 7):
			var session := GameSession.new(map, count)
			var sites: Dictionary = session.snapshot().remnants
			var outposts := 0
			var strongholds := 0
			for id: String in sites:
				_check(id not in session.eligible_starts(), "neutral site is excluded from founding")
				_check(session.snapshot().ownership[id] == RemnantSites.FACTION, "neutral faction owns each site")
				if sites[id].kind == &"outpost":
					outposts += 1
					_check(sites[id].anchor in session.eligible_starts(), "outpost has a valid nearby starting anchor")
				else:
					strongholds += 1
			_check(outposts == count and strongholds == count >> 1, "site counts scale from two through six")
		var result := _fight(map)
		wins += int(result == 1)
		losses += int(result == 0)
	_check(wins > 0 and losses > 0, "exercise captures and repelled attacks")

	var sandbox := preload("res://game/presentation/main.tscn").instantiate() as MapSandbox
	sandbox.square_tiles = false
	sandbox.expedition_mode = false
	root.add_child(sandbox)
	await process_frame
	var sites: Dictionary = sandbox._session.snapshot().remnants
	_check(sites.size() == 3, "default sandbox uses two outposts and one stronghold")
	for id: String in sites:
		_check(sandbox.pieces.has_node("Remnant_" + id), "visible model for every neutral site")
		sandbox._inspect_or_move(sandbox.board.tile_by_id(id))
		var details := sandbox.hud.get_node("%TileDetails") as Label
		_check(details.text.contains("Controlled by Remnants"), "inspector identifies neutral ownership")
	# Use the combat fixture where neutral sites may adjoin a founding tile.
	sandbox.surface_to_depth = false
	var attacked := false
	for seed: int in range(24):
		sandbox._generate(seed)
		if _check_sandbox_attack(sandbox):
			attacked = true
			break
	_check(attacked, "a generated sandbox supports the complete attack flow")
	await process_frame
	if _failures == 0:
		print("PASS: remnants")
	quit(int(_failures > 0))


func _check_sandbox_attack(sandbox: MapSandbox) -> bool:
	var session := sandbox._session
	var map := sandbox._map
	for start: String in session.eligible_starts():
		for coord: Vector2i in map.land_neighbors(_coord(map, start)):
			var target := map.tiles_by_coord[coord]
			if not session.snapshot().remnants.has(target.id):
				continue
			var home := sandbox.board.tile_by_id(start)
			sandbox._inspect_or_move(home)
			sandbox._found()
			sandbox._inspect_or_move(home)
			_check(sandbox.board.get_node_or_null("AttackDestinations") != null, "adjacent Remnants have an amber attack marker")
			sandbox._inspect_or_move(target)
			var hint := sandbox.hud.get_node("%RunHint") as Label
			_check(session.snapshot().actions == 1 and hint.text.contains("rolled"), "clicking a marked site attacks and displays rolls")
			return true
	return false


func _fight(map: MapData) -> int:
	var session := GameSession.new(map, 2)
	var sites: Dictionary = session.snapshot().remnants
	for start: String in session.eligible_starts():
		for coord: Vector2i in map.land_neighbors(_coord(map, start)):
			var target := map.tiles_by_coord[coord].id
			if not sites.has(target):
				continue
			_submit(session, &"found", start)
			var before := session.snapshot()
			var move := _submit(session, &"move", target)
			_check(not move.accepted and move.reason == &"requires_attack", "movement cannot bypass combat")
			_check(before == session.snapshot(), "rejected move preserves resources, actions and RNG")
			var replay := GameSession.new(map, 2)
			_submit(replay, &"found", start)
			var attack := _submit(session, &"attack", target)
			var repeated := _submit(replay, &"attack", target)
			_check(attack.accepted and attack.events == repeated.events, "combat is accepted and seeded")
			var event := attack.events[0]
			var after := session.snapshot()
			_check(after.actions == 1 and after.resources == before.resources, "attack spends one action")
			_check(event.won == (event.attacker_strength > event.defender_strength), "defender wins ties")
			if event.won:
				_check(after.ownership[target] == GameSession.PLAYER and after.army_tile == target
					and after.remnants[target].garrison == 0 and after.buildings.is_empty(), "capture grants territory without production")
			else:
				_check(after.ownership[target] == RemnantSites.FACTION and after.army_tile == start
					and after.army_size == 1, "repelled army stays and loses one soldier")
			_submit(session, &"end_turn", "")
			_check(session.snapshot().remnants == after.remnants, "neutral sites remain static between turns")
			return int(event.won)
	return -1


func _coord(map: MapData, id: String) -> Vector2i:
	for tile: MapTile in map.tiles:
		if tile.id == id:
			return tile.coord
	return Vector2i.ZERO


func _submit(session: GameSession, kind: StringName, tile: String) -> CommandResult:
	return session.submit({"kind": kind, "actor": GameSession.PLAYER, "tile": tile,
		"revision": session.snapshot().revision})


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures += 1
		printerr("FAIL: ", message)
