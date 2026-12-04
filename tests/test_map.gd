extends SceneTree

const HexCoordinatesType = preload("res://game/simulation/hex_coordinates.gd")
const MapGeneratorType = preload("res://game/simulation/map_generator.gd")
const TerrainRegistryType = preload("res://game/simulation/terrain_registry.gd")

const EXPECTED_LIMITS: Dictionary[StringName, Vector2i] = {
	&"farmland": Vector2i(20, 34),
	&"orchard": Vector2i(20, 34),
	&"mineral_deposit": Vector2i(8, 8),
	&"research_site": Vector2i(12, 24),
	&"ruins": Vector2i(8, 18),
	&"mountain": Vector2i(8, 14),
	&"lake": Vector2i(6, 10),
}


var _failures: int = 0


func _initialize() -> void:
	_check_sized_depth_maps()
	_check_rectangles()
	_check_custom_dimensions()
	_test_hex_geometry()
	_test_seeded_maps()
	if _failures == 0:
		print("PASS: map generation")
		quit(0)
	else:
		printerr("FAIL: map generation (%d failures)" % _failures)
		quit(1)


func _test_hex_geometry() -> void:
	var coordinates: Array[Vector2i] = HexCoordinatesType.coordinates()
	_check(coordinates.size() == 127, "radius-six board has 127 coordinates")
	var seen: Dictionary = {}
	var degree_counts: Dictionary = {}
	for coord: Vector2i in coordinates:
		_check(not seen.has(coord), "coordinate list contains no duplicates")
		seen[coord] = true
		var neighbors: Array[Vector2i] = HexCoordinatesType.neighbors(coord)
		degree_counts[neighbors.size()] = int(degree_counts.get(neighbors.size(), 0)) + 1
		_check(not neighbors.has(coord), "a tile is not its own neighbor")
		for neighbor: Vector2i in neighbors:
			_check(seen.has(neighbor) or coordinates.has(neighbor), "neighbor is an on-board coordinate")
			_check(
				HexCoordinatesType.neighbors(neighbor).has(coord),
				"neighbor relation is symmetric"
			)
	_check(coordinates.has(Vector2i.ZERO), "board contains the center")
	_check(HexCoordinatesType.neighbors(Vector2i.ZERO).size() == 6, "center has six neighbors")
	_check(int(degree_counts.get(3, 0)) == 6, "board has six corner tiles with three neighbors")
	_check(int(degree_counts.get(4, 0)) == 30, "board has 30 edge tiles with four neighbors")
	_check(int(degree_counts.get(6, 0)) == 91, "board has 91 inner tiles with six neighbors")
	_check(
		HexCoordinatesType.neighbors(Vector2i(7, 0)).is_empty(),
		"off-board coordinates have no neighbors"
	)

	var expected_neighbor_distance: float = HexCoordinatesType.CENTER_PITCH
	for coord: Vector2i in coordinates:
		var position: Vector3 = HexCoordinatesType.world_position(coord)
		_check(is_equal_approx(position.y, 0.0), "map positions share a flat height")
		for neighbor: Vector2i in HexCoordinatesType.neighbors(coord):
			var neighbor_position: Vector3 = HexCoordinatesType.world_position(neighbor)
			_check(
				is_equal_approx(position.distance_to(neighbor_position), expected_neighbor_distance),
				"adjacent centers use the same fixed pitch"
			)
	_check(
		is_equal_approx(HexCoordinatesType.CENTER_PITCH, sqrt(3.0) * HexCoordinatesType.TILE_VERTEX_RADIUS),
		"hex footprints meet at the fixed center pitch"
	)


func _test_seeded_maps() -> void:
	_check(MapGeneratorType.MIN_SEED == 0, "minimum map seed is zero")
	_check(MapGeneratorType.MAX_SEED == 2147483647, "maximum map seed is signed 32-bit")
	_check(MapGeneratorType.generate(MapGeneratorType.MIN_SEED - 1) == null, "negative seed is rejected")
	_check(
		MapGeneratorType.generate(MapGeneratorType.MAX_SEED + 1) == null,
		"seed above signed 32-bit range is rejected"
	)

	var seed_zero: MapData = MapGeneratorType.generate(0)
	var seed_zero_repeat: MapData = MapGeneratorType.generate(0)
	var seed_one: MapData = MapGeneratorType.generate(1)
	_check(seed_zero != null, "zero is a valid seed")
	_check(seed_zero_repeat != null, "repeated zero seed is valid")
	_check(seed_one != null, "one is a valid seed")
	if seed_zero == null or seed_zero_repeat == null or seed_one == null:
		return
	_check(_signature(seed_zero) == _signature(seed_zero_repeat), "same seed reproduces the same map")
	_check(_signature(seed_zero) != _signature(seed_one), "different seeds change terrain arrangement")
	_check(seed_zero.seed == 0, "generated map stores its seed")
	_check(seed_zero.generator_version == MapGeneratorType.GENERATOR_VERSION, "map stores generator version")

	var inventories: Dictionary = {}
	var expected_coordinates: Array[Vector2i] = HexCoordinatesType.coordinates()
	var seeds := range(100)
	seeds.append(MapGeneratorType.MAX_SEED)
	for seed: int in seeds:
		var map_data: MapData = MapGeneratorType.generate(seed)
		_check(map_data != null, "seed %d generates a map" % seed)
		if map_data == null:
			continue
		_check_generated_map(map_data, seed, expected_coordinates)
		inventories[str(map_data.terrain_counts)] = true
		var replay := MapGeneratorType.generate(seed)
		_check(replay != null and _signature(map_data) == _signature(replay),
			"seed %d replays the ordered terrain assignment" % seed)
		for index: int in range(map_data.tiles.size()):
			_check(map_data.tiles[index].surface.faces == replay.tiles[index].surface.faces,
				"seed %d replays exact surface vertices" % seed)
	_check(inventories.size() > 1, "seed changes terrain allocations")
	_check(is_nan(seed_one.height_at(Vector2(100, 100))), "off-board height is undefined")

	_test_terrain_definitions()


func _check_generated_map(
	map_data: MapData,
	expected_seed: int,
	expected_coordinates: Array[Vector2i]
) -> void:
	_check(map_data.seed == expected_seed, "seed %d is stored on map" % expected_seed)
	_check(map_data.generator_version == MapGeneratorType.GENERATOR_VERSION, "generator version is stored")
	_check(map_data.tiles.size() == expected_coordinates.size(), "seed %d creates 127 tiles" % expected_seed)
	var seen_ids: Dictionary = {}
	var seen_coords: Dictionary = {}
	var terrain_counts: Dictionary = {}
	for index: int in range(map_data.tiles.size()):
		var tile: MapTile = map_data.tiles[index]
		_check(not seen_ids.has(tile.id), "seed %d has unique tile IDs" % expected_seed)
		_check(not seen_coords.has(tile.coord), "seed %d has unique coordinates" % expected_seed)
		seen_ids[tile.id] = true
		seen_coords[tile.coord] = true
		_check(tile.id == _tile_id(tile.coord), "seed %d uses coordinate-based tile IDs" % expected_seed)
		if index < expected_coordinates.size():
			_check(
				tile.coord == expected_coordinates[index],
				"seed %d keeps stable coordinate ordering" % expected_seed
			)
		terrain_counts[tile.terrain_id] = int(terrain_counts.get(tile.terrain_id, 0)) + 1
		var definition: TerrainDefinition = TerrainRegistryType.get_definition(tile.terrain_id)
		_check(definition != null, "seed %d uses registered terrain IDs" % expected_seed)
		_check_surface(map_data, tile)
	_check(terrain_counts == map_data.terrain_counts, "reported terrain counts match tile records")
	for id: StringName in EXPECTED_LIMITS:
		var limits: Vector2i = EXPECTED_LIMITS[id]
		var count: int = terrain_counts.get(id, 0)
		_check(count >= limits.x and count <= limits.y, "%s is within its allocated bounds" % id)
	_check_connected_groups(map_data, &"mountain", 2, Vector2i(4, 7))
	_check_connected_groups(map_data, &"lake", 2, Vector2i(3, 5))
	_check_connected_groups(map_data, &"mineral_deposit", 3, Vector2i(2, 3))


func _check_surface(map: MapData, tile: MapTile) -> void:
	var surface := tile.surface
	var mountain := tile.terrain_id == &"mountain"
	var quarry := tile.terrain_id == &"mineral_deposit"
	var min_height := TerrainSurface.QUARRY_FLOOR if quarry else 0.0
	var max_height := TerrainSurface.MOUNTAIN_HEIGHT if mountain else 0.0
	var world := HexCoordinates.world_position(tile.coord)
	var center := Vector2(world.x, world.z)
	var exposed_edge := Vector2.ZERO
	_check(surface.center_height == min_height + max_height,
		"mountains rise, quarries recess, and other surfaces stay level")
	_check(surface.faces.size() == 96 * 3, "six sectors each contain sixteen triangles")
	for index: int in range(0, surface.faces.size(), 3):
		var a := surface.faces[index]
		var b := surface.faces[index + 1]
		var c := surface.faces[index + 2]
		if (b - a).cross(c - a).y >= -0.00001 or a.y < min_height - 0.00001 or a.y > max_height + 0.00001:
			_check(false, "surface winding, area, and elevation are valid")
			break
	for edge_index: int in range(6):
		var neighbor := map.tiles_by_coord.get(tile.coord + TerrainSurface.EDGE_NEIGHBORS[edge_index]) as MapTile
		var edge := surface.edges[edge_index]
		_check(edge.size() == 5, "four subdivisions per edge")
		var joined := (mountain or quarry) and neighbor != null and neighbor.terrain_id == tile.terrain_id
		var join_height := surface.center_height
		for index: int in range(edge.size()):
			var use_join := joined
			if joined and (index == 0 or index == edge.size() - 1):
				var adjacent_edge := (edge_index + (5 if index == 0 else 1)) % 6
				var third := map.tiles_by_coord.get(tile.coord + TerrainSurface.EDGE_NEIGHBORS[adjacent_edge]) as MapTile
				use_join = third != null and third.terrain_id == tile.terrain_id
			var expected_height := join_height if use_join else 0.0
			_check(is_equal_approx(edge[index].y, expected_height), "joins raise ridges or connect quarry floors")
		var edge_midpoint := Vector2(edge[2].x, edge[2].z)
		if joined:
			for fraction: float in [0.25, 0.5, 0.75, 1.0]:
				_check(is_equal_approx(map.height_at(center.lerp(edge_midpoint, fraction)), join_height),
					"joined summit or quarry floor stays level from the center through the edge")
		else:
			exposed_edge = edge_midpoint - center
		if neighbor != null:
			var opposite := neighbor.surface.edges[(edge_index + 3) % 6]
			for index: int in range(edge.size()):
				_check(edge[index] == opposite[4 - index], "shared XYZ samples match exactly")
	var midpoint := (surface.faces[0] + surface.faces[1] + surface.faces[2]) / 3.0
	var sampled := map.height_at(Vector2(midpoint.x, midpoint.z))
	_check(absf(sampled - midpoint.y) < 0.0001, "height interpolates the actual triangle")
	if mountain:
		_check(is_equal_approx(map.height_at(center + exposed_edge * 0.3), surface.center_height),
			"mountain summit has a flat platform")
		if exposed_edge != Vector2.ZERO:
			_check(map.height_at(center + exposed_edge * 0.88) > 0.0
				and is_zero_approx(map.height_at(center + exposed_edge * 0.90)),
				"exposed mountain sides keep the inset footprint")

	if quarry:
		_check(absf(map.height_at(center + exposed_edge * 0.25) - TerrainSurface.QUARRY_FLOOR) < 0.0001,
			"quarry has a recessed floor")
		_check(absf(map.height_at(center + exposed_edge * 0.60) - TerrainSurface.QUARRY_BENCH) < 0.0001,
			"quarry has a flat intermediate bench")


func _check_connected_groups(map: MapData, terrain_id: StringName, expected_groups: int, limits: Vector2i) -> void:
	var seen: Dictionary[Vector2i, bool] = {}
	var groups := 0
	for tile: MapTile in map.tiles:
		if tile.terrain_id != terrain_id or seen.has(tile.coord):
			continue
		groups += 1
		var frontier: Array[Vector2i] = [tile.coord]
		seen[tile.coord] = true
		var size := 0
		var contacts := 0
		while not frontier.is_empty():
			var current: Vector2i = frontier.pop_back()
			size += 1
			for neighbor: Vector2i in HexCoordinates.neighbors(current):
				if map.tiles_by_coord[neighbor].terrain_id == terrain_id:
					contacts += 1
					if not seen.has(neighbor):
						frontier.append(neighbor)
						seen[neighbor] = true
		_check(size >= limits.x and size <= limits.y, "%s group has the expected size" % terrain_id)
		if terrain_id == &"mountain":
			_check(contacts >= 2 * size, "mountain range contains a compact core")
	_check(groups == expected_groups, "%s forms the expected number of separated groups" % terrain_id)
	_check(seen.size() == map.terrain_counts[terrain_id], "groups cover all %s tiles" % terrain_id)


func _test_terrain_definitions() -> void:
	_check(TerrainRegistryType.all_ids().size() == EXPECTED_LIMITS.size(), "registry has seven terrain definitions")
	for terrain_id: StringName in TerrainRegistryType.all_ids():
		var definition: TerrainDefinition = TerrainRegistryType.get_definition(terrain_id)
		_check(definition != null, "registry resolves %s" % String(terrain_id))
		if definition == null:
			continue
		_check(not definition.display_name.is_empty(), "%s has a display name" % String(terrain_id))
		_check(not definition.resource_category.is_empty(), "%s has a resource category" % String(terrain_id))
		var expected_category: String = "None"
		match terrain_id:
			&"farmland", &"orchard":
				expected_category = "Food"
			&"mineral_deposit":
				expected_category = "Materials"
			&"research_site":
				expected_category = "Knowledge"
		_check(
			definition.resource_category == expected_category,
			"%s has the expected resource category" % String(terrain_id)
		)
		_check(
			definition.traversable == (terrain_id != &"mountain" and terrain_id != &"lake"),
			"%s has expected traversability" % String(terrain_id)
		)
	_check(TerrainRegistryType.get_definition(&"unknown") == null, "unknown terrain IDs do not resolve")


func _signature(map_data: MapData) -> String:
	var parts: PackedStringArray = []
	for tile: MapTile in map_data.tiles:
		parts.append("%s=%s" % [tile.id, String(tile.terrain_id)])
	return ";".join(parts)


func _tile_id(coord: Vector2i) -> String:
	return "tile_%d_%d" % [coord.x, coord.y]


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures += 1
		printerr("FAIL: " + message)

func _check_sized_depth_maps() -> void:
	for radius: int in MapGenerator.MAP_RADII:
		for seed: int in range(12):
			var map := MapGenerator.generate(seed, false, CaveLayout.ATTEMPTS, radius, true)
			_check(map.tiles.size() == 1 + 3 * radius * (radius + 1), "selected radius gives exact tile count")
			var surface := HexCoordinates.world_position(Vector2i(0, -radius))
			var deep := HexCoordinates.world_position(Vector2i(0, radius))
			_check_gateways(map)
			_check(map.depth_at(surface.z) == 0.0 and map.depth_at(deep.z) == 1.0, "depth spans the board")
			for tile: MapTile in map.tiles:
				for index: int in range(6):
					var neighbor := map.tiles_by_coord.get(tile.coord + TerrainSurface.EDGE_NEIGHBORS[index]) as MapTile
					if neighbor == null:
						continue
					var edge := tile.surface.edges[index]
					var opposite := neighbor.surface.edges[(index + 3) % 6]
					_check_depth_edge(map, tile, neighbor, edge[2], opposite[2])

func _check_rectangles() -> void:
	for dimensions: Vector2i in [Vector2i(4, 4), Vector2i(4, 12), Vector2i(12, 4), Vector2i(12, 12)]:
		for seed: int in range(8):
			var map := MapGenerator.generate(seed, false, CaveLayout.ATTEMPTS, 6, true, dimensions)
			_check(map.tiles.size() == dimensions.x * dimensions.y, "rectangular dimensions are exact")
			_check_gateways(map)
			_check(not GameSession.new(map, 2).eligible_starts().is_empty(), "rectangle has a founding site")
			for tile: MapTile in map.tiles:
				var center := map.world_position(tile.coord)
				_check(is_equal_approx(map.height_at(Vector2(center.x, center.z)), tile.surface.center_height),
					"square surface is grounded at the tile center")
				for index: int in range(4):
					var neighbor := map.tiles_by_coord.get(tile.coord + map.edge_offsets()[index]) as MapTile
					if neighbor != null:
						var edge := tile.surface.edges[index]
						var opposite := neighbor.surface.edges[(index + 2) % 4]
						for vertex: int in range(edge.size()):
							_check_depth_edge(map, tile, neighbor, edge[vertex], opposite[-1 - vertex])

func _check_custom_dimensions() -> void:
	_check(not MapGenerator.valid_dimensions(33, 33), "board limit is based on total tiles")
	for square: bool in [true, false]:
		for dimensions: Vector2i in [Vector2i(1, 1), Vector2i(1, 19), Vector2i(19, 2), Vector2i(13, 17)]:
			var map := MapGenerator.generate(1, false, CaveLayout.ATTEMPTS, 6, true, dimensions, square)
			_check(map.tiles.size() == dimensions.x * dimensions.y, "custom dimensions generate all tiles")
			_check(not GameSession.new(map, 2).eligible_starts().is_empty(), "custom board has a founding site")
			for tile: MapTile in map.tiles:
				var position := map.world_position(tile.coord)
				var point := Vector2(position.x, position.z)
				_check(map.coordinate_at(point) == tile.coord, "custom grid coordinate round trips")
				_check(is_equal_approx(map.height_at(point), tile.surface.center_height), "custom grid height matches mesh")

func _check_depth_edge(map: MapData, tile: MapTile, neighbor: MapTile, a: Vector3, b: Vector3) -> void:
	var surface := map.depth_zone(tile.coord) == MapData.DepthZone.SURFACE
	var neighbor_surface := map.depth_zone(neighbor.coord) == MapData.DepthZone.SURFACE
	if surface != neighbor_surface:
		_check(is_equal_approx(a.x, b.x) and is_equal_approx(a.z, b.z), "cliff edges meet in plan")
		_check((a.y - b.y if surface else b.y - a.y) > 0.4, "grass shelf rises above the entrance")
	else:
		_check(a.is_equal_approx(b), "other depth seams meet continuously")

func _check_gateways(map: MapData) -> void:
	_check(map.terrain_counts[&"mountain"] == 0 and map.terrain_counts[&"mineral_deposit"] == 0,
		"gateway boards contain neither mountains nor quarries")
	_check(map.gateways.size() == 3, "each zone boundary has a gateway")
	for tile: MapTile in map.tiles:
		for next: Vector2i in map.neighbors(tile.coord):
			if map.depth_zone(tile.coord) >= map.depth_zone(next):
				continue
			var gate: bool = map.gateways.get(tile.coord) == next
			_check(map.allows_passage(tile.coord, next) == gate and map.allows_passage(next, tile.coord) == gate,
				"only the gateway edge crosses a zone boundary")
			if gate:
				_check(next in map.land_neighbors(tile.coord) and tile.coord in map.land_neighbors(next),
					"each gateway is traversable in both directions")
