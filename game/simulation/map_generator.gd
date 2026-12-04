extends RefCounted
class_name MapGenerator

const MIN_SEED: int = 0
const MAX_SEED: int = 2147483647
const GENERATOR_VERSION: int = 7
const DEPTH_GENERATOR_VERSION := 9
const MAX_TILES := 1024
const RECTANGLE_VERSION := 10
const GATEWAY_VERSION := 11
const MAP_RADII: Array[int] = [2, 3, 4, 5, 6]
const CAVE_GENERATOR_VERSION: int = 8
const MAX_SUITABILITY_HEIGHT: float = 2.5
const QUARRY_SITE_SIZES: Array[int] = [3, 3, 2]

# Proposed preview limits and relative allocation weights.
const TERRAIN_LIMITS: Dictionary[StringName, Vector3i] = {
	&"farmland": Vector3i(20, 34, 4),
	&"orchard": Vector3i(20, 34, 4),
	&"mineral_deposit": Vector3i(8, 8, 0),
	&"research_site": Vector3i(12, 24, 3),
	&"ruins": Vector3i(8, 18, 2),
	&"mountain": Vector3i(8, 14, 2),
	&"lake": Vector3i(6, 10, 2),
}


static func valid_dimensions(width: int, length: int) -> bool:
	return width > 0 and length > 0 and width <= MAX_TILES and length <= MAX_TILES and width * length <= MAX_TILES


static func generate_expedition(seed: int) -> MapData:
	if seed < MIN_SEED or seed > MAX_SEED:
		return null
	var map := MapData.new(seed, ExpeditionRules.BOARD_VERSION)
	var rows := ExpeditionRules.BOARD_ROWS
	map.dimensions = Vector2i(rows[0].length(), rows.size())
	map.surface_to_depth = true
	var terrain_ids := {"F": &"farmland", "O": &"orchard", "R": &"ruins",
		"L": &"lake", "S": &"research_site"}
	var layout: Dictionary[Vector2i, String] = {}
	for y: int in range(rows.size()):
		for x: int in range(rows[y].length()):
			layout[Vector2i(x, y)] = rows[y][x]
		if y == 1:
			for column: int in ExpeditionRules.ENTRANCE_COLUMNS:
				map.gateways[Vector2i(column, 0)] = Vector2i(column, 1)
		elif y > 1:
			var entry := Vector2i(ExpeditionRules.BOSS_ROUTE_COLUMN, y - 1)
			var exit := entry + Vector2i.DOWN
			if map.depth_zone(entry) != map.depth_zone(exit):
				map.gateways[entry] = exit
	layout = _shuffle_expedition_terrain(map, layout)
	for id: StringName in TERRAIN_LIMITS:
		map.terrain_counts[id] = 0
	for y: int in range(rows.size()):
		for x: int in range(rows[y].length()):
			var coord := Vector2i(x, y)
			var id: StringName = terrain_ids[layout[coord]]
			var tile := MapTile.new("tile_%d_%d" % [x, y], coord, id)
			tile.surface = TerrainSurface.build(coord, id, 0, map)
			tile.surface.apply_depth(map, coord)
			map.tiles.append(tile)
			map.tiles_by_coord[coord] = tile
			map.terrain_counts[id] += 1
			for vertex: Vector3 in tile.surface.faces:
				map.bounds = map.bounds.expand(vertex)
	return map


static func _shuffle_expedition_terrain(map: MapData, authored: Dictionary[Vector2i, String]) -> Dictionary[Vector2i, String]:
	var rng := RandomNumberGenerator.new()
	rng.seed = map.seed * 3 + 10
	var zones: Array[Array] = [[], [], [], []]
	for coord: Vector2i in authored:
		# Preserve the approach to both mouths, the first discovery, and the boss route.
		if coord.y >= 2 and coord.x != ExpeditionRules.BOSS_ROUTE_COLUMN:
			zones[map.depth_zone(coord)].append(coord)
	for attempt: int in range(12):
		var layout := authored.duplicate()
		for zone: Array in zones:
			_shuffle_zone(layout, zone, rng)
		if _all_expedition_tiles_reachable(map, layout):
			return layout

	# Keeping the original lake positions preserves the authored walking routes.
	var fallback := authored.duplicate()
	for zone: Array in zones:
		var dry := zone.filter(func(coord: Vector2i) -> bool: return authored[coord] != "L")
		_shuffle_zone(fallback, dry, rng)
	return fallback


static func _shuffle_zone(layout: Dictionary[Vector2i, String], zone: Array, rng: RandomNumberGenerator) -> void:
	for index: int in range(zone.size() - 1, 0, -1):
		var first: Vector2i = zone[index]
		var second: Vector2i = zone[rng.randi_range(0, index)]
		var terrain := layout[first]
		layout[first] = layout[second]
		layout[second] = terrain


static func _all_expedition_tiles_reachable(map: MapData, layout: Dictionary[Vector2i, String]) -> bool:
	var origin := Vector2i(ExpeditionRules.BOSS_ROUTE_COLUMN, 0)
	var route: Array[Vector2i] = [origin]
	var visited: Dictionary[Vector2i, bool] = {origin: true}
	var index := 0
	while index < route.size():
		var from := route[index]
		index += 1
		for to: Vector2i in map.neighbors(from):
			if not visited.has(to) and layout[to] != "L" and map.allows_passage(from, to):
				visited[to] = true
				route.append(to)
	return route.size() == layout.size() - layout.values().count("L")


static func generate(seed: int, underground: bool = false, cave_attempts: int = CaveLayout.ATTEMPTS,
		radius: int = HexCoordinates.BOARD_RADIUS, surface_to_depth: bool = false,
		dimensions: Vector2i = Vector2i.ZERO, square_tiles: bool = true) -> MapData:
	if seed < MIN_SEED or seed > MAX_SEED or radius not in MAP_RADII:
		return null
	if underground and (radius != HexCoordinates.BOARD_RADIUS or surface_to_depth):
		return null

	if dimensions != Vector2i.ZERO and (underground or not valid_dimensions(dimensions.x, dimensions.y)):
		return null
	var map := MapData.new(seed, CAVE_GENERATOR_VERSION if underground else GENERATOR_VERSION)
	map.radius = radius
	map.dimensions = dimensions
	map.square_tiles = square_tiles and dimensions != Vector2i.ZERO
	map.surface_to_depth = surface_to_depth
	if surface_to_depth:
		map.generator_version = DEPTH_GENERATOR_VERSION
	var reserved: Dictionary[Vector2i, bool] = {}
	if underground:
		map.cave = CaveLayout.generate(seed, cave_attempts)
		reserved = map.cave.reserved
	var coordinates := HexCoordinates.coordinates(radius)
	if dimensions != Vector2i.ZERO:
		map.generator_version = RECTANGLE_VERSION
		coordinates.clear()
		for x: int in range(dimensions.x):
			for y: int in range(dimensions.y):
				coordinates.append(Vector2i(x, y))
	if surface_to_depth:
		map.generator_version = GATEWAY_VERSION
		_reserve_gateway_route(map, coordinates, reserved)
	var allocation := RandomNumberGenerator.new()
	allocation.seed = seed * 3 + 1
	var narrow := dimensions != Vector2i.ZERO and mini(dimensions.x, dimensions.y) <= 2
	map.terrain_counts = _allocate_counts(coordinates.size(), allocation, narrow, surface_to_depth)
	var hills := _noise(seed * 3 + 2, 0.115)
	var ridge := _noise(seed * 3 + 2, 0.23)
	var mountain_scores: Dictionary[Vector2i, float] = {}
	var lake_scores: Dictionary[Vector2i, float] = {}
	for coord: Vector2i in coordinates:
		var point := map.world_position(coord)
		var regional_height := hills.get_noise_2d(point.x, point.z)
		mountain_scores[coord] = regional_height + 0.38 * ridge.get_noise_2d(point.x, point.z)
		var rim_distance := maxi(maxi(absi(coord.x), absi(coord.y)), absi(coord.x + coord.y))
		lake_scores[coord] = -regional_height - 0.08 * rim_distance
	var terrain: Dictionary[Vector2i, StringName] = {}
	if underground:
		terrain[map.cave.landmarks[0]] = &"farmland"
	var mountains := _place_regions(terrain, &"mountain",
		_split_in_two(map.terrain_counts[&"mountain"]), mountain_scores, reserved, map)
	_place_regions(terrain, &"lake", _split_in_two(map.terrain_counts[&"lake"]), lake_scores, reserved, map)
	var peaks: Array[Vector3] = []
	for coord: Vector2i in mountains:
		var position := map.world_position(coord)
		position.y = 1.35 + 0.8 * (ridge.get_noise_2d(position.x, position.z) * 0.5 + 0.5)
		peaks.append(position)

	var suitability := func(point: Vector2) -> float: return _regional_suitability(point, hills, peaks)
	var quarry_noise := _noise(seed * 3 + 3, 0.19)
	var quarry_scores: Dictionary[Vector2i, float] = {}
	for coord: Vector2i in coordinates:
		var point := map.world_position(coord)
		var height: float = suitability.call(Vector2(point.x, point.z))
		quarry_scores[coord] = quarry_noise.get_noise_2d(point.x, point.z) + height * 0.45
	var quarry_sizes := QUARRY_SITE_SIZES if not surface_to_depth and dimensions == Vector2i.ZERO and coordinates.size() == 127 else _split_in_two(map.terrain_counts[&"mineral_deposit"])
	_place_regions(terrain, &"mineral_deposit", quarry_sizes, quarry_scores, reserved, map)
	_assign_regions(coordinates, terrain, map.terrain_counts, allocation, suitability, map)
	if surface_to_depth:
		_style_starting_row(map, coordinates, terrain)
	for coord: Vector2i in coordinates:
		var tile := MapTile.new("tile_%d_%d" % [coord.x, coord.y], coord, terrain[coord])
		var joined_edges := 0
		if tile.terrain_id == &"mountain" or tile.terrain_id == &"mineral_deposit":
			for edge: int in range(map.edge_offsets().size()):
				if terrain.get(coord + map.edge_offsets()[edge]) == tile.terrain_id:
					joined_edges |= 1 << edge
		tile.surface = TerrainSurface.build(coord, tile.terrain_id, joined_edges, map)
		if surface_to_depth:
			tile.surface.apply_depth(map, coord)
		map.tiles.append(tile)
		map.tiles_by_coord[coord] = tile
	if underground:
		_carve_ravines(map)
	for tile: MapTile in map.tiles:
		for vertex: Vector3 in tile.surface.faces:
			map.bounds = map.bounds.expand(vertex)
	return map


static func _reserve_gateway_route(map: MapData, coordinates: Array[Vector2i],
		reserved: Dictionary[Vector2i, bool]) -> void:
	var first_row := -map.radius if map.dimensions == Vector2i.ZERO else 0
	var route := Vector2i(0, first_row)
	var best := INF
	for coord: Vector2i in coordinates:
		if coord.y == first_row:
			var score := absf(map.world_position(coord).x)
			if score < best:
				best = score
				route = coord
	reserved[route] = true
	while true:
		var next := route
		best = INF
		for coord: Vector2i in map.neighbors(route):
			if coord.y == route.y + 1 and coordinates.has(coord):
				var score := absf(map.world_position(coord).x)
				if score < best:
					best = score
					next = coord
		if next == route:
			return
		if map.depth_zone(route) != map.depth_zone(next):
			map.gateways[route] = next
		reserved[next] = true
		route = next


static func _style_starting_row(map: MapData, coordinates: Array[Vector2i],
		terrain: Dictionary[Vector2i, StringName]) -> void:
	var entrance: Array[Vector2i] = []
	var surface_row := -map.radius if map.dimensions == Vector2i.ZERO else 0
	for coord: Vector2i in coordinates:
		if coord.y == surface_row:
			if terrain[coord] not in [&"farmland", &"orchard"]:
				var food_tile := &"orchard" if posmod(coord.x + map.seed, 3) == 0 else &"farmland"
				map.terrain_counts[terrain[coord]] -= 1
				map.terrain_counts[food_tile] += 1
				terrain[coord] = food_tile
		elif coord.y == surface_row + 1:
			entrance.append(coord)
	for coord: Vector2i in entrance:
		if TerrainRegistry.get_definition(terrain[coord]).traversable:
			return
	if not entrance.is_empty():
		# Keep at least one route off the starting ledge.
		var coord := entrance[entrance.size() >> 1]
		map.terrain_counts[terrain[coord]] -= 1
		map.terrain_counts[&"farmland"] += 1
		terrain[coord] = &"farmland"


static func _allocate_counts(total: int, rng: RandomNumberGenerator, narrow: bool, gateways: bool) -> Dictionary[StringName, int]:
	var counts: Dictionary[StringName, int] = {}
	if total < 16:
		for id: StringName in TERRAIN_LIMITS:
			counts[id] = 0
		counts[&"farmland"] = maxi(1, ceili(total * 0.4))
		var terrain: Array[StringName] = [&"orchard", &"research_site", &"ruins"]
		if not gateways:
			terrain.insert(1, &"mineral_deposit")
		for index: int in range(total - counts[&"farmland"]):
			counts[terrain[index % terrain.size()]] += 1
		return counts
	var remaining := total
	for id: StringName in TERRAIN_LIMITS:
		var excluded := (narrow and id in [&"mountain", &"lake"]) or (gateways and id in [&"mountain", &"mineral_deposit"])
		counts[id] = 0 if excluded else maxi(2, roundi(TERRAIN_LIMITS[id].x * total / 127.0))
		remaining -= counts[id]
	for index: int in range(remaining):
		var total_weight := 0
		for id: StringName in TERRAIN_LIMITS:
			if counts[id] > 0 and (narrow or gateways or counts[id] < ceili(TERRAIN_LIMITS[id].y * total / 127.0)):
				total_weight += TERRAIN_LIMITS[id].z
		var ticket := rng.randi_range(1, total_weight)
		for id: StringName in TERRAIN_LIMITS:
			if counts[id] == 0 or (not narrow and not gateways and counts[id] >= ceili(TERRAIN_LIMITS[id].y * total / 127.0)):
				continue
			ticket -= TERRAIN_LIMITS[id].z
			if ticket <= 0:
				counts[id] += 1
				break
	return counts


static func _split_in_two(count: int) -> Array[int]:
	var smaller := count >> 1
	return [count - smaller, smaller]


## Grow connected patches. A one-tile buffer keeps patches of the same terrain distinct.
static func _place_regions(
	terrain: Dictionary[Vector2i, StringName], id: StringName, sizes: Array[int],
	scores: Dictionary[Vector2i, float], reserved: Dictionary[Vector2i, bool], map: MapData
) -> Array[Vector2i]:
	var placed: Array[Vector2i] = []
	var blocked := reserved.duplicate()
	for coord: Vector2i in terrain:
		blocked[coord] = true
	for region_count: int in sizes:
		if region_count == 0:
			continue
		var best := -INF
		var origin := Vector2i.ZERO
		for coord: Vector2i in scores:
			if blocked.has(coord):
				continue
			var score := scores[coord]
			if map.dimensions == Vector2i.ZERO and region_count >= 3 and _has_triangle(coord, blocked):
				score += 4.0
			if score > best and _has_room(coord, blocked, region_count, scores, map):
				best = score
				origin = coord
		if best == -INF and (map.dimensions != Vector2i.ZERO or map.surface_to_depth):
			# Thin boards may need to place a patch beside another of the same terrain.
			for coord: Vector2i in scores:
				if blocked.has(coord) and not reserved.has(coord) and not terrain.has(coord):
					blocked.erase(coord)
			for coord: Vector2i in scores:
				if not blocked.has(coord) and _has_room(coord, blocked, region_count, scores, map):
					origin = coord
					best = scores[coord]
					break
			if best == -INF:
				var remaining := region_count
				for coord: Vector2i in scores:
					if not blocked.has(coord):
						terrain[coord] = id
						blocked[coord] = true
						placed.append(coord)
						remaining -= 1
						if remaining == 0:
							break
				continue
		assert(best > -INF, "A regional allocation must fit in the unclaimed board")
		var frontier: Dictionary[Vector2i, bool] = {origin: true}
		var region: Dictionary[Vector2i, bool] = {}
		for index: int in range(region_count):
			var chosen := origin
			best = -INF
			for coord: Vector2i in frontier:
				var contacts := 0
				var closes_triangle := false
				for neighbor: Vector2i in map.neighbors(coord):
					if region.has(neighbor):
						contacts += 1
					if region.size() == 1 and frontier.has(neighbor):
						closes_triangle = true
				var delta := coord - origin
				var distance := maxi(maxi(absi(delta.x), absi(delta.y)), absi(delta.x + delta.y))
				var score := scores[coord] + 3.0 * contacts - 0.6 * distance
				if closes_triangle and region_count >= 3:
					score += 4.0
				if score > best:
					best = score
					chosen = coord
			terrain[chosen] = id
			blocked[chosen] = true
			frontier.erase(chosen)
			region[chosen] = true
			placed.append(chosen)
			for neighbor: Vector2i in map.neighbors(chosen):
				if scores.has(neighbor) and not blocked.has(neighbor):
					frontier[neighbor] = true
		for coord: Vector2i in region:
			for neighbor: Vector2i in map.neighbors(coord):
				blocked[neighbor] = true
	return placed


static func _has_triangle(origin: Vector2i, blocked: Dictionary[Vector2i, bool]) -> bool:
	var neighbors := HexCoordinates.neighbors(origin)
	for neighbor: Vector2i in neighbors:
		if blocked.has(neighbor):
			continue
		for other: Vector2i in HexCoordinates.neighbors(neighbor):
			if other in neighbors and not blocked.has(other):
				return true
	return false


static func _has_room(origin: Vector2i, blocked: Dictionary[Vector2i, bool], count: int,
		scores: Dictionary[Vector2i, float], map: MapData) -> bool:
	var visited: Dictionary[Vector2i, bool] = {origin: true}
	var queue: Array[Vector2i] = [origin]
	var index := 0
	while index < queue.size() and queue.size() < count:
		for neighbor: Vector2i in map.neighbors(queue[index]):
			if scores.has(neighbor) and not visited.has(neighbor) and not blocked.has(neighbor):
				visited[neighbor] = true
				queue.append(neighbor)
		index += 1
	return queue.size() >= count


static func _assign_regions(
	coordinates: Array[Vector2i], terrain: Dictionary[Vector2i, StringName],
	counts: Dictionary[StringName, int], rng: RandomNumberGenerator, suitability: Callable, map: MapData
) -> void:
	var scores: Dictionary[Vector2i, Dictionary] = {}
	var fields: Dictionary[StringName, FastNoiseLite] = {}
	for id: StringName in counts:
		if id != &"mountain" and id != &"lake" and id != &"mineral_deposit":
			var frequency := 0.14
			if id == &"ruins" or id == &"research_site":
				frequency = 0.29
			fields[id] = _noise(rng.randi(), frequency)
	for coord: Vector2i in coordinates:
		if terrain.has(coord):
			continue
		var point := map.world_position(coord)
		var height: float = suitability.call(Vector2(point.x, point.z))
		var tile_scores: Dictionary[StringName, float] = {}
		for id: StringName in fields:
			var score := fields[id].get_noise_2d(point.x, point.z)
			if id == &"farmland":
				score -= height * 0.8
			tile_scores[id] = score
		scores[coord] = tile_scores

	var remaining := counts.duplicate()
	for id: StringName in terrain.values():
		if fields.has(id):
			remaining[id] -= 1
	# Assign the strongest remaining match first, with axial iteration resolving ties.
	while terrain.size() < coordinates.size():
		var best := -INF
		var chosen := Vector2i.ZERO
		var chosen_id: StringName
		for coord: Vector2i in coordinates:
			if terrain.has(coord):
				continue
			for id: StringName in fields:
				if remaining[id] > 0 and scores[coord][id] > best:
					best = scores[coord][id]
					chosen = coord
					chosen_id = id
		terrain[chosen] = chosen_id
		remaining[chosen_id] -= 1


static func _regional_suitability(point: Vector2, hills: FastNoiseLite, peaks: Array[Vector3]) -> float:
	var ground := clampf(0.4 + 0.56 * hills.get_noise_2d(point.x, point.y), 0.0, 0.8)
	var uplift := 0.0
	for peak: Vector3 in peaks:
		var distance_sq := point.distance_squared_to(Vector2(peak.x, peak.z))
		if distance_sq < 13.0:
			var influence := 1.0 - smoothstep(0.0, 13.0, distance_sq)
			uplift = maxf(uplift, peak.y * influence)
	# Keep the previous regional preference field independent of the rendered surface.
	return ground + (MAX_SUITABILITY_HEIGHT - ground) * (uplift / 2.2)


static func _noise(seed: int, frequency: float) -> FastNoiseLite:
	var noise := FastNoiseLite.new()
	noise.seed = int(seed & 0x7fffffff)
	noise.frequency = frequency
	noise.fractal_type = FastNoiseLite.FRACTAL_NONE
	return noise

static func _carve_ravines(map: MapData) -> void:
	var segments: Array[Vector4] = []
	var ledge_ends := PackedVector2Array()
	for ledge: Vector4i in map.cave.ledges:
		var a := HexCoordinates.world_position(Vector2i(ledge.x, ledge.y))
		var b := HexCoordinates.world_position(Vector2i(ledge.z, ledge.w))
		var middle := Vector2(a.x + b.x, a.z + b.z) * 0.5
		var side := Vector2(b.z - a.z, a.x - b.x).normalized() * HexCoordinates.TILE_VERTEX_RADIUS * 0.5
		ledge_ends.append(middle + side)
		ledge_ends.append(middle - side)
	for tile: MapTile in map.tiles:
		for index: int in range(6):
			var next := tile.coord + TerrainSurface.EDGE_NEIGHBORS[index]
			var key := CaveLayout.edge_key(tile.coord, next)
			if Vector2i(key.x, key.y) != tile.coord or not map.cave.blocked.has(key):
				continue
			var edge := tile.surface.edges[index]
			var a := Vector2(edge[0].x, edge[0].z)
			var b := Vector2(edge[-1].x, edge[-1].z)
			var direction := (b - a).normalized()
			for ledge_end: Vector2 in ledge_ends:
				if a.is_equal_approx(ledge_end):
					a += direction * 0.26
				if b.is_equal_approx(ledge_end):
					b -= direction * 0.26
			segments.append(Vector4(a.x, a.y, b.x, b.y))
	for tile: MapTile in map.tiles:
		tile.surface.carve_ravine(HexCoordinates.world_position(tile.coord), segments)
