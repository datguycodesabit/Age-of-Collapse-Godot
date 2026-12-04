extends RefCounted
class_name MapData

enum DepthZone { SURFACE, ENTRANCE, TWILIGHT, DEEP }

var seed: int = 0
var generator_version: int = 0
var terrain_counts: Dictionary[StringName, int] = {}
var bounds: AABB
var dimensions: Vector2i
var square_tiles: bool = true
var radius: int = HexCoordinates.BOARD_RADIUS
var surface_to_depth: bool = false
var cave: CaveLayout
var gateways: Dictionary[Vector2i, Vector2i] = {}
var tiles_by_coord: Dictionary[Vector2i, MapTile] = {}
var tiles: Array[MapTile] = []


func _init(p_seed: int = 0, p_generator_version: int = 0) -> void:
	seed = p_seed
	generator_version = p_generator_version

## Returns NAN outside the board. On a shared edge either incident tile agrees.
func height_at(world_xz: Vector2) -> float:
	var coord := coordinate_at(world_xz)
	var tile := tiles_by_coord.get(coord) as MapTile
	if tile != null:
		var height := tile.surface.height_at(world_xz)
		if not is_nan(height):
			return height
	for offset: Vector2i in edge_offsets():
		tile = tiles_by_coord.get(coord + offset) as MapTile
		if tile != null:
			var height := tile.surface.height_at(world_xz)
			if not is_nan(height):
				return height
	return NAN

func land_neighbors(coord: Vector2i) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for neighbor: Vector2i in neighbors(coord):
		var tile := tiles_by_coord.get(neighbor) as MapTile
		if tile == null or not allows_passage(coord, neighbor):
			continue
		var definition := TerrainRegistry.get_definition(tile.terrain_id)
		if definition != null and definition.traversable:
			result.append(neighbor)
	return result

func allows_passage(from: Vector2i, to: Vector2i) -> bool:
	if cave != null and not cave.allows(from, to):
		return false
	if not surface_to_depth or depth_zone(from) == depth_zone(to):
		return true
	return gateways.get(from) == to or gateways.get(to) == from


## The northern edge is the surface; depth increases along the world Z axis.
func depth_at(z: float) -> float:
	var extent := radius * HexCoordinates.CENTER_PITCH * HexCoordinates.SQRT_THREE * 0.5
	if dimensions != Vector2i.ZERO:
		extent = maxf(1.0, dimensions.y - 1) * HexCoordinates.CENTER_PITCH * 0.5
		if not square_tiles:
			extent *= HexCoordinates.SQRT_THREE * 0.5
	return clampf((z / extent + 1.0) * 0.5, 0.0, 1.0) if surface_to_depth else 1.0


func depth_zone(coord: Vector2i) -> DepthZone:
	if not surface_to_depth:
		return DepthZone.DEEP
	var row := coord.y + radius if dimensions == Vector2i.ZERO else coord.y
	if row == 0:
		return DepthZone.SURFACE
	var cave_rows := radius * 2 if dimensions == Vector2i.ZERO else dimensions.y - 1
	var band := floori(3.0 * (row - 1) / cave_rows)
	return (DepthZone.ENTRANCE + band) as DepthZone


func edge_offsets() -> Array[Vector2i]:
	return TerrainSurface.EDGE_NEIGHBORS if dimensions == Vector2i.ZERO or not square_tiles else TerrainSurface.SQUARE_EDGES


func neighbors(coord: Vector2i) -> Array[Vector2i]:
	if dimensions == Vector2i.ZERO:
		return HexCoordinates.neighbors(coord)
	var result: Array[Vector2i] = []
	for offset: Vector2i in edge_offsets():
		var next := coord + offset
		if next.x >= 0 and next.x < dimensions.x and next.y >= 0 and next.y < dimensions.y:
			result.append(next)
	return result


func world_position(coord: Vector2i) -> Vector3:
	if dimensions == Vector2i.ZERO:
		return HexCoordinates.world_position(coord)
	if not square_tiles:
		return HexCoordinates.world_position(coord) - hex_origin()
	var point := (Vector2(coord) - Vector2(dimensions - Vector2i.ONE) * 0.5) * HexCoordinates.CENTER_PITCH
	return Vector3(point.x, 0.0, point.y)


func coordinate_at(point: Vector2) -> Vector2i:
	if dimensions == Vector2i.ZERO:
		return HexCoordinates.coordinate_at(point)
	if not square_tiles:
		var origin := hex_origin()
		return HexCoordinates.coordinate_at(point + Vector2(origin.x, origin.z))
	return Vector2i((point / HexCoordinates.CENTER_PITCH + Vector2(dimensions - Vector2i.ONE) * 0.5).round())

func hex_origin() -> Vector3:
	return HexCoordinates.world_position(dimensions - Vector2i.ONE) * 0.5
