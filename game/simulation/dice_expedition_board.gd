class_name DiceExpeditionBoard
extends RefCounted

const WIDTH := DiceExpeditionRules.WIDTH
const HEIGHT := DiceExpeditionRules.HEIGHT
const TILE_COUNT := WIDTH * HEIGHT
# Match the Python path tie-break order. Occupancy does not block intermediate steps.
const STEPS := [Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.DOWN]

var _rows: PackedStringArray
var _gates: PackedInt32Array


static func generate(seed_value: int) -> DiceExpeditionBoard:
	var rng := RandomNumberGenerator.new()
	rng.seed = ("dice-expedition-layout:%d" % seed_value).sha256_buffer().decode_s64(0)
	var topology := create(DiceExpeditionRules.ROWS, DiceExpeditionRules.GATES)
	var rows: Array = ["S....."]
	for row: int in range(1, HEIGHT):
		rows.append(".".repeat(WIDTH))
	for depth: int in range(1, 4):
		var candidates: Array[int] = []
		var nearby: Array[int] = []
		var entrance_tile := topology.entrance(depth)
		var routes_from_entrance := topology.routes(entrance_tile, {}, 4, 1 if depth == 1 else 4)
		var zone_start := (3 * depth - 2) * WIDTH
		for tile: int in range(zone_start, zone_start + WIDTH * 3):
			if tile == entrance_tile or (depth < 3 and tile == topology.exit_tile(depth)):
				continue
			candidates.append(tile)
			if routes_from_entrance.has(tile):
				nearby.append(tile)
		var first_farm := nearby[rng.randi_range(0, nearby.size() - 1)]
		_place_site(rows, first_farm, "F")
		candidates.erase(first_farm)
		var mine_roll := rng.randi_range(1, 100)
		var mine_count := 2 if mine_roll <= 50 else (3 if mine_roll <= 85 else 4)
		var sites := "S" + "M".repeat(mine_count)
		if rng.randi_range(1, 100) > 75:
			sites += "F"
		for mark: String in sites:
			var tile: int = candidates.pop_at(rng.randi_range(0, candidates.size() - 1))
			_place_site(rows, tile, mark)
	return create(rows, DiceExpeditionRules.GATES)


static func _place_site(rows: Array, tile: int, mark: String) -> void:
	var point := coord(tile)
	var row: String = rows[point.y]
	rows[point.y] = row.substr(0, point.x) + mark + row.substr(point.x + 1)


static func create(rows: Array, gates: Array) -> DiceExpeditionBoard:
	if rows.size() != HEIGHT or gates.size() != 3:
		return null
	for gate: Variant in gates:
		if not gate is int or gate < 0 or gate >= WIDTH:
			return null
	for y: int in range(HEIGHT):
		if not rows[y] is String or rows[y].length() != WIDTH:
			return null
		for symbol: String in rows[y]:
			if not symbol in ".#FSM" or (y == 0 and symbol in "FM"):
				return null
	var board := DiceExpeditionBoard.new()
	board._rows = PackedStringArray(rows)
	board._gates = PackedInt32Array(gates)
	for depth: int in range(1, 4):
		if board.mark(board.entrance(depth)) == "#" or board.mark(board.exit_tile(depth - 1)) == "#":
			return null
	var rocks := board.initial_rocks()
	var reachable := board.routes(board.exit_tile(0), rocks, 4)
	return board if reachable.size() == TILE_COUNT - rocks.size() else null


static func coord(tile: int) -> Vector2i:
	@warning_ignore("integer_division")
	return Vector2i(tile % WIDTH, tile / WIDTH)


static func tile_at(point: Vector2i) -> int:
	if point.x < 0 or point.x >= WIDTH or point.y < 0 or point.y >= HEIGHT:
		return -1
	return point.y * WIDTH + point.x


static func zone(tile: int) -> int:
	var row := coord(tile).y
	@warning_ignore("integer_division")
	return 0 if row == 0 else 1 + (row - 1) / 3


func entrance(depth: int) -> int:
	return _gates[depth - 1] + (3 * depth - 2) * WIDTH


func exit_tile(depth: int) -> int:
	return entrance(depth + 1) - WIDTH


func mark(tile: int) -> String:
	var point := coord(tile)
	return _rows[point.y][point.x]


func is_shop(tile: int) -> bool:
	if tile == exit_tile(0) or mark(tile) == "S":
		return true
	var depth := zone(tile)
	if depth < 2 or tile != entrance(depth):
		return false
	# Python layouts without an explicit shop in a deeper zone use the entrance.
	for candidate: int in range((depth * 3 - 2) * WIDTH, (depth * 3 + 1) * WIDTH):
		if mark(candidate) == "S":
			return false
	return true


func initial_rocks() -> Dictionary[int, bool]:
	var rocks: Dictionary[int, bool] = {}
	for tile: int in range(TILE_COUNT):
		if mark(tile) == "#":
			rocks[tile] = true
	return rocks


func layout() -> Dictionary:
	return {"rows": Array(_rows), "gates": Array(_gates)}


func routes(start: int, rocks: Dictionary[int, bool], first_closed_zone: int, reach: int = TILE_COUNT) -> Dictionary[int, int]:
	var parents: Dictionary[int, int] = {start: -1}
	var frontier: Array[int] = [start]
	var index := 0
	for step: int in range(reach):
		var layer_end := frontier.size()
		if index == layer_end:
			break
		while index < layer_end:
			var tile := frontier[index]
			index += 1
			for offset: Vector2i in STEPS:
				var other := tile_at(coord(tile) + offset)
				if other < 0 or parents.has(other) or rocks.has(other) or zone(other) >= first_closed_zone:
					continue
				if zone(tile) != zone(other) and mini(tile, other) != exit_tile(mini(zone(tile), zone(other))):
					continue
				parents[other] = tile
				frontier.append(other)
	return parents
