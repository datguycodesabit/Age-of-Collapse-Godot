extends SceneTree

var _failures: int


func _initialize() -> void:
	var layouts: Dictionary = {}
	var seeds := range(100)
	seeds.append(MapGenerator.MAX_SEED)
	for seed: int in seeds:
		var map := MapGenerator.generate(seed, true)
		var replay := MapGenerator.generate(seed, true)
		_check_map(map)
		if map.cave == null or replay.cave == null:
			continue
		_expect(map.cave.regions == replay.cave.regions and map.cave.blocked == replay.cave.blocked
			and map.cave.bridges == replay.cave.bridges and map.cave.ledges == replay.cave.ledges,
			"seed %d replays its boundaries and crossings" % seed)
		for tile: MapTile in map.tiles:
			var copy := replay.tiles_by_coord[tile.coord]
			_expect(tile.terrain_id == copy.terrain_id and tile.surface.faces == copy.surface.faces,
				"same seed reproduces terrain and ravine geometry")
		layouts[hash([map.cave.regions, map.cave.bridges, map.cave.ledges])] = true
	_expect(layouts.size() > 20, "seeds vary cave boundaries and crossing positions")
	var fallback_directions: Dictionary[Vector2i, bool] = {}
	for seed: int in range(100):
		var fallback := CaveLayout.generate(seed, 0)
		var entrance := fallback.landmarks[0]
		if not fallback_directions.has(entrance):
			fallback_directions[entrance] = true
			_check_map(MapGenerator.generate(seed, true, 0))
		if fallback_directions.size() == 6:
			break
	_expect(fallback_directions.size() == 6, "fallback works in every orientation")
	_check_commands(MapGenerator.generate(1, true))
	if _failures == 0:
		print("PASS: cave map")
	quit(0 if _failures == 0 else 1)


func _check_map(map: MapData) -> void:
	var cave := map.cave
	_expect(cave != null and map.generator_version == MapGenerator.CAVE_GENERATOR_VERSION
		and map.tiles.size() == 127, "cave has the versioned 127-tile board")
	if cave == null:
		return
	var open_edges: Array[Vector4i] = []
	for tile: MapTile in map.tiles:
		_expect(tile.id == "tile_%d_%d" % [tile.coord.x, tile.coord.y], "stable tile ID")
		for index: int in range(6):
			var coord := tile.coord + TerrainSurface.EDGE_NEIGHBORS[index]
			var neighbor := map.tiles_by_coord.get(coord) as MapTile
			if neighbor == null:
				continue
			var seam := tile.surface.edges[index]
			var opposite := neighbor.surface.edges[(index + 3) % 6]
			for vertex: int in range(seam.size()):
				_expect(seam[vertex].is_equal_approx(opposite[-1 - vertex]), "ravine mesh joins at shared edges")
			if cave.regions[tile.coord] < cave.regions[coord] and cave.allows(tile.coord, coord):
				open_edges.append(Vector4i(tile.coord.x, tile.coord.y, coord.x, coord.y))
	_expect(open_edges.size() == 4, "there are only two crossings per boundary")
	_check_regions(cave)
	for boundary: int in range(2):
		var bridge := cave.bridges[boundary]
		var ledge := cave.ledges[boundary]
		_expect(bridge in open_edges and ledge in open_edges, "bridge and ledge are open")
		var from := Vector2i(bridge.x, bridge.y)
		var to := Vector2i(bridge.z, bridge.w)
		_expect(map.land_neighbors(from).has(to), "direct crossing uses ordinary movement")
		var detour := cave.path(from, to, bridge, map)
		_expect(detour.size() >= 4, "ledge takes at least two more moves when the bridge is closed")
		_expect(detour.has(Vector2i(ledge.x, ledge.y)) and detour.has(Vector2i(ledge.z, ledge.w)),
			"detour uses the wall ledge")
	var starts := GameSession.new(map).eligible_starts()
	_expect(not starts.is_empty(), "cave always has an eligible entrance start")
	for tile: MapTile in map.tiles:
		if tile.id in starts:
			_expect(cave.regions[tile.coord] == 0
				and not cave.path(tile.coord, cave.landmarks[2], Vector4i.ZERO, map).is_empty(),
				"all eligible starts reach the depths")


func _check_regions(cave: CaveLayout) -> void:
	for region: int in range(3):
		var landmark := cave.landmarks[region]
		_expect(cave.regions[landmark] == region, "landmark belongs to its region")
		var connected: Dictionary[Vector2i, bool] = {landmark: true}
		var queue: Array[Vector2i] = [landmark]
		var index := 0
		while index < queue.size():
			for neighbor: Vector2i in HexCoordinates.neighbors(queue[index]):
				if cave.regions[neighbor] == region and not connected.has(neighbor):
					connected[neighbor] = true
					queue.append(neighbor)
			index += 1
		_expect(queue.size() == cave.regions.values().count(region), "cave region is contiguous")


func _check_commands(map: MapData) -> void:
	var cave := map.cave
	var session := GameSession.new(map)
	_expect(_submit(session, &"found", map.tiles_by_coord[cave.landmarks[0]].id).accepted, "found in the entrance")
	var bridge := cave.bridges[0]
	var from := Vector2i(bridge.x, bridge.y)
	var to := Vector2i(bridge.z, bridge.w)
	_march(session, map, cave.path(cave.landmarks[0], from, Vector4i.ZERO, map))
	_submit(session, &"end_turn")
	var target := map.tiles_by_coord[to].id
	_expect(target in session.legal_destinations(), "bridge appears as legal")
	_expect(_submit(session, &"move", target).accepted, "march across the bridge")
	_march(session, map, cave.path(to, from, bridge, map))
	_expect(session.snapshot().army_tile == map.tiles_by_coord[from].id, "return along the wall ledge")
	for key: Vector4i in cave.blocked:
		var a := Vector2i(key.x, key.y)
		var b := Vector2i(key.z, key.w)
		var route := cave.path(from, a, Vector4i.ZERO, map)
		if route.is_empty() or route.size() > 8 or not TerrainRegistry.get_definition(map.tiles_by_coord[b].terrain_id).traversable:
			continue
		_march(session, map, route)
		_submit(session, &"end_turn")
		var before := session.snapshot()
		var id := map.tiles_by_coord[b].id
		var result := _submit(session, &"move", id)
		_expect(id not in session.legal_destinations(), "ravine does not appear as legal")
		_expect(not result.accepted and result.reason == &"blocked_crossing"
			and before == session.snapshot(), "blocked crossing preserves the complete snapshot")
		return
	_expect(false, "seed 1 provides a reachable ravine rejection test")


func _march(session: GameSession, map: MapData, path: Array[Vector2i]) -> void:
	for index: int in range(1, path.size()):
		if session.snapshot().actions == 0:
			_submit(session, &"end_turn")
		_expect(_submit(session, &"move", map.tiles_by_coord[path[index]].id).accepted, "march along the cave route")


func _submit(session: GameSession, kind: StringName, tile: String = "") -> CommandResult:
	return session.submit({"kind": kind, "tile": tile, "actor": GameSession.PLAYER, "revision": session.snapshot().revision})


func _expect(condition: bool, description: String) -> void:
	if not condition:
		_failures += 1
		if _failures <= 20:
			printerr("FAIL: ", description)
