class_name CaveLayout
extends RefCounted

const ATTEMPTS := 16

var regions: Dictionary[Vector2i, int] = {}
var bridges: Array[Vector4i] = []
var ledges: Array[Vector4i] = []
var blocked: Dictionary[Vector4i, bool] = {}
var reserved: Dictionary[Vector2i, bool] = {}
var landmarks: Array[Vector2i] = []


static func generate(seed: int, attempt_limit: int = ATTEMPTS) -> CaveLayout:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed * 3 + 4
	var direction := rng.randi_range(0, 5)
	for attempt: int in range(attempt_limit):
		var layout := _candidate(direction, rng)
		if layout != null:
			return layout
	return _candidate(direction, null)


static func edge_key(a: Vector2i, b: Vector2i) -> Vector4i:
	if a.x < b.x or (a.x == b.x and a.y < b.y):
		return Vector4i(a.x, a.y, b.x, b.y)
	return Vector4i(b.x, b.y, a.x, a.y)


func allows(a: Vector2i, b: Vector2i) -> bool:
	return not blocked.has(edge_key(a, b))


static func _candidate(direction: int, rng: RandomNumberGenerator) -> CaveLayout:
	var cave := CaveLayout.new()
	var coords := HexCoordinates.coordinates()
	var first := -2 if rng == null else rng.randi_range(-3, -1)
	var second := 2 if rng == null else rng.randi_range(1, 3)
	var bend := 0 if rng == null else rng.randi_range(-1, 1)
	for coord: Vector2i in coords:
		var local := _rotate(coord, (6 - direction) % 6)
		var offset := bend if local.y >= 1 else 0
		cave.regions[coord] = int(local.x >= first + offset) + int(local.x >= second + offset)

	for boundary: int in range(2):
		var middle: Array[Vector4i] = []
		var rim: Array[Vector4i] = []
		for coord: Vector2i in coords:
			if cave.regions[coord] != boundary:
				continue
			for neighbor: Vector2i in HexCoordinates.neighbors(coord):
				if cave.regions[neighbor] != boundary + 1:
					continue
				var edge := Vector4i(coord.x, coord.y, neighbor.x, neighbor.y)
				cave.blocked[edge_key(coord, neighbor)] = true
				var local := _rotate(coord, (6 - direction) % 6)
				var next := _rotate(neighbor, (6 - direction) % 6)
				if local.y == next.y and absi(local.y) <= 1:
					middle.append(edge)
				var radius := maxi(absi(local.x), maxi(absi(local.y), absi(local.x + local.y)))
				if local.y == next.y and absi(local.y) >= 3 and radius >= 5:
					rim.append(edge)
		if middle.is_empty() or rim.is_empty():
			return null
		var bridge := middle[0] if rng == null else middle[rng.randi_range(0, middle.size() - 1)]
		var ledge := rim[0] if rng == null else rim[rng.randi_range(0, rim.size() - 1)]
		cave.bridges.append(bridge)
		cave.ledges.append(ledge)
		for crossing: Vector4i in [bridge, ledge]:
			cave.blocked.erase(edge_key(Vector2i(crossing.x, crossing.y), Vector2i(crossing.z, crossing.w)))

		var start := Vector2i(bridge.x, bridge.y)
		var finish := Vector2i(bridge.z, bridge.w)
		var detour := cave.path(start, finish, bridge)
		if detour.size() < 4:
			return null
		for coord: Vector2i in detour:
			cave.reserved[coord] = true

	for local: Vector2i in [Vector2i(-5, 2), Vector2i(0, 0), Vector2i(5, -2)]:
		var landmark := _rotate(local, direction)
		cave.landmarks.append(landmark)
		cave.reserved[landmark] = true
	var spine := cave.path(cave.landmarks[0], cave.landmarks[2])
	if spine.is_empty():
		return null
	for coord: Vector2i in spine:
		cave.reserved[coord] = true
	# Guarantee a food tile with two usable neighbors at the entrance.
	for coord: Vector2i in HexCoordinates.neighbors(cave.landmarks[0]):
		if cave.regions[coord] == 0:
			cave.reserved[coord] = true
	return cave


func path(start: Vector2i, finish: Vector2i, omitted: Vector4i = Vector4i.ZERO,
		map: MapData = null) -> Array[Vector2i]:
	var previous := _search(start, finish, true, omitted, map)
	var result: Array[Vector2i] = []
	if previous.has(finish):
		var current := finish
		while current != start:
			result.append(current)
			current = previous[current]
		result.append(start)
		result.reverse()
	return result


func reachable_from(start: Vector2i, map: MapData) -> Dictionary[Vector2i, Vector2i]:
	return _search(start, start, false, Vector4i.ZERO, map)


func _search(start: Vector2i, finish: Vector2i, stop_at_finish: bool, omitted: Vector4i,
		map: MapData) -> Dictionary[Vector2i, Vector2i]:
	var skip := edge_key(Vector2i(omitted.x, omitted.y), Vector2i(omitted.z, omitted.w))
	var previous: Dictionary[Vector2i, Vector2i] = {start: start}
	var queue: Array[Vector2i] = [start]
	var index := 0
	while index < queue.size() and (not stop_at_finish or not previous.has(finish)):
		var from := queue[index]
		index += 1
		var neighbors := HexCoordinates.neighbors(from) if map == null else map.land_neighbors(from)
		for to: Vector2i in neighbors:
			if not previous.has(to) and (map != null or allows(from, to)) and edge_key(from, to) != skip:
				previous[to] = from
				queue.append(to)
	return previous


static func _rotate(coord: Vector2i, turns: int) -> Vector2i:
	for turn: int in range(turns):
		coord = Vector2i(-coord.y, coord.x + coord.y)
	return coord
