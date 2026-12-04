class_name TerrainSurface
extends RefCounted

const SUBDIVISIONS: int = 4
const MOUNTAIN_HEIGHT: float = 0.84
const QUARRY_FLOOR: float = -0.55
const QUARRY_BENCH: float = -0.25
# Radius scales. Squaring the base scale gives the fraction of hex area it covers.
const MOUNTAIN_RINGS: Array[float] = [0.0, 0.39, 0.89442719, 0.94721360, 1.0]
const FLAT_RINGS: Array[float] = [0.0, 0.25, 0.5, 0.75, 1.0]
const QUARRY_RINGS: Array[float] = [0.0, 0.37, 0.49, 0.72, 1.0]
const FLAT_HEIGHTS: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0]
const MOUNTAIN_HEIGHTS: Array[float] = [MOUNTAIN_HEIGHT, MOUNTAIN_HEIGHT, 0.0, 0.0, 0.0]
const QUARRY_HEIGHTS: Array[float] = [QUARRY_FLOOR, QUARRY_FLOOR, QUARRY_BENCH, QUARRY_BENCH, 0.0]
const CORNERS: Array[Vector2i] = [
	Vector2i(4, 4), Vector2i(0, 8), Vector2i(-4, 4),
	Vector2i(-4, -4), Vector2i(0, -8), Vector2i(4, -4),
]
const EDGE_NEIGHBORS: Array[Vector2i] = [
	Vector2i(0, 1), Vector2i(-1, 1), Vector2i(-1, 0),
	Vector2i(0, -1), Vector2i(1, -1), Vector2i(1, 0),
]

const SQUARE_CORNERS: Array[Vector2i] = [Vector2i(4, 4), Vector2i(-4, 4), Vector2i(-4, -4), Vector2i(4, -4)]
const SQUARE_EDGES: Array[Vector2i] = [Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1), Vector2i(1, 0)]

var faces: PackedVector3Array
var edges: Array[PackedVector3Array] = []
var center_height: float


static func build(coord: Vector2i, terrain_id: StringName, joined_edges: int, map: MapData = null) -> TerrainSurface:
	var surface := TerrainSurface.new()
	var center := Vector2i(8 * coord.x + 4 * coord.y, 12 * coord.y)
	var square := map != null and map.dimensions != Vector2i.ZERO and map.square_tiles
	var corners := SQUARE_CORNERS if square else CORNERS
	var sector_count := corners.size()
	var translation := Vector3.ZERO
	if square:
		center = coord * 8
		translation = -Vector3(map.dimensions.x - 1, 0.0, map.dimensions.y - 1) * HexCoordinates.CENTER_PITCH * 0.5
	elif map != null and map.dimensions != Vector2i.ZERO:
		translation = -map.hex_origin()
	var radii := FLAT_RINGS
	var heights := FLAT_HEIGHTS
	match terrain_id:
		&"mountain":
			radii = MOUNTAIN_RINGS
			heights = MOUNTAIN_HEIGHTS
		&"mineral_deposit":
			radii = QUARRY_RINGS
			heights = QUARRY_HEIGHTS
	surface.center_height = heights[0]
	for sector: int in range(sector_count):
		var step_a := corners[sector] / SUBDIVISIONS
		var step_b := corners[(sector + 1) % sector_count] / SUBDIVISIONS
		var join_height := 0.0
		if (joined_edges & (1 << sector)) != 0:
			join_height = surface.center_height

		var rows: Array[PackedVector3Array] = []
		for i: int in range(SUBDIVISIONS + 1):
			var row := PackedVector3Array()
			for j: int in range(SUBDIVISIONS - i + 1):
				var ring := i + j
				var height := heights[ring]
				if join_height != 0.0 and ring >= 2:
					# The edge joins through its middle. An endpoint joins only
					# when the third tile at that corner is also the same terrain.
					var joins_a := i > 0 and (joined_edges & (1 << ((sector + sector_count - 1) % sector_count))) != 0
					var joins_b := j > 0 and (joined_edges & (1 << ((sector + 1) % sector_count))) != 0
					if (i > 0 and j > 0) or (not square and (joins_a or joins_b)):
						height = join_height
				row.append(_vertex(center, i * step_a + j * step_b, ring, radii, height, square) + translation)
			rows.append(row)

		var edge := PackedVector3Array()
		for i: int in range(SUBDIVISIONS + 1):
			edge.append(rows[SUBDIVISIONS - i][i])
		surface.edges.append(edge)
		for i: int in range(SUBDIVISIONS):
			for j: int in range(SUBDIVISIONS - i):
				var b := rows[i + 1][j]
				var c := rows[i][j + 1]
				surface.faces.append(rows[i][j])
				surface.faces.append(b)
				surface.faces.append(c)
				if i + j < SUBDIVISIONS - 1:
					surface.faces.append(b)
					surface.faces.append(rows[i + 1][j + 1])
					surface.faces.append(c)
	return surface


func height_at(world_xz: Vector2) -> float:
	for i: int in range(0, faces.size(), 3):
		var a := faces[i]
		var b := faces[i + 1]
		var c := faces[i + 2]
		var ab := Vector2(b.x - a.x, b.z - a.z)
		var ac := Vector2(c.x - a.x, c.z - a.z)
		var offset := world_xz - Vector2(a.x, a.z)
		var area := ab.cross(ac)
		var u := offset.cross(ac) / area
		var v := ab.cross(offset) / area
		if u >= -0.00001 and v >= -0.00001 and u + v <= 1.00001:
			return a.y + u * (b.y - a.y) + v * (c.y - a.y)
	return NAN


static func _vertex(center: Vector2i, offset: Vector2i, ring: int, radii: Array[float], height: float, square: bool) -> Vector3:
	var lattice := Vector2(center + offset)
	if ring > 0 and ring < SUBDIVISIONS:
		lattice = Vector2(center) + Vector2(offset) * (radii[ring] * SUBDIVISIONS / ring)
	var x := lattice.x * (HexCoordinates.CENTER_PITCH / 8.0)
	var z := lattice.y * (HexCoordinates.CENTER_PITCH / (8.0 if square else 8.0 * HexCoordinates.SQRT_THREE))
	return Vector3(x, height, z)


## Deform both sides of each seam with the same world-space field.
func carve_ravine(center: Vector3, segments: Array[Vector4]) -> void:
	var nearby: Array[Vector4] = []
	for segment: Vector4 in segments:
		var midpoint := Vector2(segment.x + segment.z, segment.y + segment.w) * 0.5
		if midpoint.distance_squared_to(Vector2(center.x, center.z)) < 4.84:
			nearby.append(segment)
	if nearby.is_empty():
		return
	var heights: Dictionary[Vector2, float] = {}
	for index: int in range(faces.size()):
		faces[index] = _ravine_vertex(faces[index], nearby, heights)
	for edge_index: int in range(edges.size()):
		var edge := edges[edge_index]
		for index: int in range(edge.size()):
			edge[index] = _ravine_vertex(edge[index], nearby, heights)
		edges[edge_index] = edge


static func _ravine_vertex(vertex: Vector3, segments: Array[Vector4],
		heights: Dictionary[Vector2, float]) -> Vector3:
	var point := Vector2(vertex.x, vertex.z)
	if not heights.has(point):
		var distance := 0.48
		for segment: Vector4 in segments:
			var nearest := Geometry2D.get_closest_point_to_segment(
				point, Vector2(segment.x, segment.y), Vector2(segment.z, segment.w))
			distance = minf(distance, point.distance_to(nearest))
		heights[point] = 1.8 * (1.0 - smoothstep(0.0, 0.48, distance))
	vertex.y -= heights[point]
	return vertex


func apply_depth(map: MapData, coord: Vector2i) -> void:
	var zone := map.depth_zone(coord)
	center_height += depth_offset(map, map.world_position(coord).z, zone)
	for index: int in range(faces.size()):
		faces[index].y += depth_offset(map, faces[index].z, zone)
	for edge_index: int in range(edges.size()):
		var edge := edges[edge_index]
		for index: int in range(edge.size()):
			edge[index].y += depth_offset(map, edge[index].z, zone)
		edges[edge_index] = edge


static func depth_offset(map: MapData, z: float, zone: MapData.DepthZone) -> float:
	if map.generator_version == ExpeditionRules.BOARD_VERSION:
		return 0.42 if zone == MapData.DepthZone.SURFACE else 0.0
	if zone == MapData.DepthZone.SURFACE:
		return 0.60
	return lerpf(0.12, -1.55, map.depth_at(z))
