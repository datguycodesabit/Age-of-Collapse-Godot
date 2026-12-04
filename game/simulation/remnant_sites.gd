class_name RemnantSites
extends RefCounted

const FACTION: StringName = &"remnants"


static func place(map: MapData, starts: PackedStringArray, count: int) -> Dictionary[String, Dictionary]:
	var sites: Dictionary[String, Dictionary] = {}
	if count < 2 or count > 6 or starts.is_empty():
		return sites

	var by_id: Dictionary[String, MapTile] = {}
	for tile: MapTile in map.tiles:
		by_id[tile.id] = tile
	var distances := _distances(map, by_id[starts[0]].coord)
	var gateway_exits := map.gateways.values()
	var open: Array[MapTile] = []
	for tile: MapTile in map.tiles:
		if (distances.has(tile.coord) and not map.gateways.has(tile.coord) and tile.coord not in gateway_exits
				and (not map.surface_to_depth or map.depth_zone(tile.coord) != MapData.DepthZone.SURFACE)):
			open.append(tile)

	# Choose spaced starting areas, then leave their anchor hexes available for founding.
	var anchors: Array[MapTile] = []
	var reserved: Dictionary[String, bool] = {}
	for index: int in range(count):
		var angle := TAU * index / count + float(map.seed % 360) * PI / 180.0
		var target := Vector2.from_angle(angle) * HexCoordinates.CENTER_PITCH * 3.5
		var best: MapTile
		var score := INF
		for id: String in starts:
			if reserved.has(id):
				continue
			var tile := by_id[id]
			var point := map.world_position(tile.coord)
			var distance := target.distance_squared_to(Vector2(point.x, point.z))
			if distance < score:
				best = tile
				score = distance
		if best != null:
			anchors.append(best)
			reserved[best.id] = true

	for anchor: MapTile in anchors:
		var nearby := _distances(map, anchor.coord)
		var best: MapTile
		var score := INF
		for tile: MapTile in open:
			if reserved.has(tile.id) or not nearby.has(tile.coord):
				continue
			var distance := absf(float(nearby[tile.coord]) - 2.0)
			if distance < score:
				best = tile
				score = distance
		if best != null:
			sites[best.id] = {"kind": &"outpost", "garrison": 1, "anchor": anchor.id}
			reserved[best.id] = true

	for index: int in range(count >> 1):
		var best: MapTile
		var score := INF
		for tile: MapTile in open:
			if reserved.has(tile.id):
				continue
			var distance := map.world_position(tile.coord).length_squared()
			if distance < score:
				best = tile
				score = distance
		if best != null:
			sites[best.id] = {"kind": &"stronghold", "garrison": 2, "anchor": ""}
			reserved[best.id] = true
	return sites


static func _distances(map: MapData, origin: Vector2i) -> Dictionary[Vector2i, int]:
	var distances: Dictionary[Vector2i, int] = {origin: 0}
	var queue: Array[Vector2i] = [origin]
	var index := 0
	while index < queue.size():
		var current := queue[index]
		index += 1
		for neighbor: Vector2i in map.land_neighbors(current):
			if not distances.has(neighbor):
				distances[neighbor] = distances[current] + 1
				queue.append(neighbor)
	return distances
