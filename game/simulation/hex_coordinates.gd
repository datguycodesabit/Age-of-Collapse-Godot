extends RefCounted
class_name HexCoordinates

## Axial hex helpers for the hexagonal preview board.
## Coordinates use x=q and y=r; positions assume pointy-top hexes on the XZ plane.

const BOARD_RADIUS: int = 6
const CENTER_PITCH: float = 1.82
const SQRT_THREE: float = 1.7320508075688772
const TILE_VERTEX_RADIUS: float = CENTER_PITCH / SQRT_THREE

const _DIRECTIONS: Array[Vector2i] = [
	Vector2i(1, 0),
	Vector2i(1, -1),
	Vector2i(0, -1),
	Vector2i(-1, 0),
	Vector2i(-1, 1),
	Vector2i(0, 1),
]


static func coordinates(radius: int = BOARD_RADIUS) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for q in range(-radius, radius + 1):
		var min_r: int = maxi(-radius, -q - radius)
		var max_r: int = mini(radius, -q + radius)
		for r in range(min_r, max_r + 1):
			result.append(Vector2i(q, r))
	return result


static func neighbors(coord: Vector2i) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	if not _is_on_board(coord):
		return result
	for direction: Vector2i in _DIRECTIONS:
		var candidate: Vector2i = coord + direction
		if _is_on_board(candidate):
			result.append(candidate)
	return result


static func world_position(coord: Vector2i) -> Vector3:
	var q: float = float(coord.x)
	var r: float = float(coord.y)
	var x: float = CENTER_PITCH * (q + r * 0.5)
	var z: float = CENTER_PITCH * (SQRT_THREE * 0.5 * r)
	return Vector3(x, 0.0, z)


static func _is_on_board(coord: Vector2i) -> bool:
	return maxi(maxi(absi(coord.x), absi(coord.y)), absi(coord.x + coord.y)) <= BOARD_RADIUS

## Round fractional axial coordinates via the cube axis with the largest error.
static func coordinate_at(world_xz: Vector2) -> Vector2i:
	var r := world_xz.y / (CENTER_PITCH * SQRT_THREE * 0.5)
	var q := world_xz.x / CENTER_PITCH - r * 0.5
	var s := -q - r
	var rounded := Vector2i(roundi(q), roundi(r))
	var rounded_s := roundi(s)
	var q_error := absf(rounded.x - q)
	var r_error := absf(rounded.y - r)
	var s_error := absf(rounded_s - s)
	if q_error > r_error and q_error > s_error:
		rounded.x = -rounded.y - rounded_s
	elif r_error > s_error:
		rounded.y = -rounded.x - rounded_s
	return rounded
