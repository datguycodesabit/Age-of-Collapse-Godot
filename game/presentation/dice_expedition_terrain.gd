extends RefCounted
## Decorative tile meshes. Surface heights and picking come from TerrainSurface.

const CAP: Array[Color] = [
	Color("5b7651"), Color("9b7556"), Color("456c70"), Color("625472"),
]
const STRATA: Array[Color] = [
	Color("62503e"), Color("684b42"), Color("344e59"), Color("453a56"),
]
const ACCENT: Array[Color] = [
	Color("8ba465"), Color("b89162"), Color("63978e"), Color("8d709a"),
]
const FARM_SOIL: Array[Color] = [
	Color("5b7651"), Color("786a45"), Color("526a53"), Color("74566a"),
]
const SQUARE := [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]
const CARDINALS := [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
const CAP_RADIUS := 0.91
const HALF_TILE := HexCoordinates.CENTER_PITCH * 0.5
const GROUT_DEPTH := -0.031

static var _material := _make_material()


static func build(tile: MapTile, map: MapData, board: DiceExpeditionBoard) -> ArrayMesh:
	var id := int(tile.id)
	var zone := map.depth_zone(tile.coord)
	var mark := board.mark(id)
	var stone := STRATA[zone]
	var accent := ACCENT[zone]
	var color := CAP[zone]
	if mark == "M":
		color = color.lerp(accent, 0.42)
	elif mark == "F":
		color = FARM_SOIL[zone]
	elif board.is_shop(id):
		color = color.lerp(Color("b69771") if zone < MapData.DepthZone.TWILIGHT else Color("929387"), 0.38)
	elif mark == "#":
		color = color.darkened(0.18)

	var rng := RandomNumberGenerator.new()
	rng.seed = id + 41363
	color = color.lightened(rng.randf_range(-0.045, 0.045))
	var center := map.world_position(tile.coord)
	var surface := tile.surface
	var cap := _sample_ring(surface, center, CAP_RADIUS, 0.0)
	var shoulder := _sample_ring(surface, center, 0.974, -0.08)
	var course := _sample_ring(surface, center, 0.974, -0.24)
	var bed := _sample_ring(surface, center, 0.925, -0.28)
	var shelf := _sample_ring(surface, center, 0.925, -0.46)
	var foot := _sample_ring(surface, center, 0.88, -0.67)

	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	tool.set_material(_material)
	if mark == "M":
		_build_quarry(tool, surface, center, cap, color, accent, rng)
	else:
		_build_pavers(tool, surface, center, color, accent, zone, mark, rng)
		_band(tool, _sample_ring(surface, center, CAP_RADIUS, GROUT_DEPTH), cap, color.darkened(0.34))
	_band(tool, cap, shoulder, color.darkened(0.16))
	_masonry(tool, shoulder, course, stone.lightened(0.11), rng, 4)
	_band(tool, course, bed, stone.darkened(0.42))
	_masonry(tool, bed, shelf, stone, rng, 3)
	_band(tool, shelf, foot, stone.darkened(0.24))
	_quad(tool, foot[0], foot[3], foot[2], foot[1], stone.darkened(0.45))

	for edge: int in range(CARDINALS.size()):
		if not map.tiles_by_coord.has(tile.coord + CARDINALS[edge]):
			_build_ledge(tool, shelf, foot, edge, stone, rng)
	tool.generate_normals()
	return tool.commit()


static func _build_quarry(tool: SurfaceTool, surface: TerrainSurface, center: Vector3,
		cap: PackedVector3Array, color: Color, accent: Color, rng: RandomNumberGenerator) -> void:
	# Match the existing collision surface at each terrace break.
	var rim := _sample_ring(surface, center, 0.835, 0.0)
	var bench_edge := _sample_ring(surface, center, TerrainSurface.QUARRY_RINGS[3], 0.0)
	var bench_inner := _sample_ring(surface, center, TerrainSurface.QUARRY_RINGS[2], 0.0)
	var floor_edge := _sample_ring(surface, center, TerrainSurface.QUARRY_RINGS[1], 0.0)
	_masonry(tool, rim, cap, color.lightened(0.14), rng, 4)
	_masonry(tool, bench_edge, rim, color.darkened(0.08), rng, 4)
	_band(tool, bench_inner, bench_edge, color.darkened(0.19))
	_masonry(tool, floor_edge, bench_inner, color.darkened(0.34), rng, 3)
	_quad(tool, floor_edge[0], floor_edge[1], floor_edge[2], floor_edge[3], color.darkened(0.49))
	var ore_offset := Vector2(center.x + 0.17, center.z + 0.14)
	_paver(tool, surface, ore_offset, ore_offset + Vector2(0.16, 0.12), accent, 0.016)
	ore_offset += Vector2(0.12, -0.16)
	_paver(tool, surface, ore_offset, ore_offset + Vector2(0.11, 0.16), accent.darkened(0.18), 0.014)


static func _build_pavers(tool: SurfaceTool, surface: TerrainSurface, center: Vector3,
		color: Color, accent: Color, zone: int, mark: String, rng: RandomNumberGenerator) -> void:
	var radius := HALF_TILE * CAP_RADIUS
	var top_left := Vector2(center.x - radius, center.z - radius)
	var span := radius * 2.0
	# The cave slope levels off partway through its last row. Clip the
	# grout to the actual surface so it cannot cross the tops of the pavers.
	tool.set_color(color.darkened(0.42))
	SurfaceOverlay.append(tool, surface, PackedVector2Array([
		top_left, top_left + Vector2(span, 0), top_left + Vector2(span, span),
		top_left + Vector2(0, span),
	]), GROUT_DEPTH)
	var rows := PackedFloat32Array([0.0, 0.27, 0.65, 1.0])
	if zone == MapData.DepthZone.SURFACE:
		rows = PackedFloat32Array([0.0, 0.30, 0.72, 1.0])
	elif zone >= MapData.DepthZone.TWILIGHT:
		rows = PackedFloat32Array([0.0, 0.42, 0.70, 1.0])
	for row: int in range(rows.size() - 1):
		var columns := PackedFloat32Array([0.0, 0.32, 0.71, 1.0])
		if (row + rng.randi_range(0, 1)) % 2 == 0:
			columns = PackedFloat32Array([0.0, 0.20, 0.55, 0.81, 1.0])
		for column: int in range(columns.size() - 1):
			var inset := Vector2(0.012, 0.012)
			var low := top_left + Vector2(columns[column], rows[row]) * span + inset
			var high := top_left + Vector2(columns[column + 1], rows[row + 1]) * span - inset
			var tint := color.lightened(rng.randf_range(-0.085, 0.075))
			if zone == MapData.DepthZone.SURFACE and row == 1:
				tint = tint.lerp(Color("a18f66"), 0.57)
			elif mark == "F" or (row != 1 and rng.randf() < 0.32):
				tint = tint.lerp(accent, 0.30)
			_paver(tool, surface, low, high, tint)
			# Tiny mineral, moss, and wear patches stay out of the center markers.
			if row != 1 and rng.randf() < 0.48:
				var patch := low + (high - low) * Vector2(0.15, 0.27)
				_rect(tool, surface, patch, patch + Vector2(0.065, 0.047), 0.003, tint.lerp(accent, 0.52))


static func _paver(tool: SurfaceTool, surface: TerrainSurface, low: Vector2, high: Vector2,
		color: Color, lift: float = 0.0) -> void:
	var bevel := Vector2(0.024, 0.024)
	var top := _patch(surface, low + bevel, high - bevel, lift)
	var bottom := _patch(surface, low, high, GROUT_DEPTH + lift)
	_quad(tool, top[0], top[1], top[2], top[3], color)
	for edge: int in range(4):
		var next := (edge + 1) % 4
		var shade := color.lightened(0.14) if edge in [0, 3] else color.darkened(0.26)
		_quad(tool, top[edge], bottom[edge], bottom[next], top[next], shade)


static func _rect(tool: SurfaceTool, surface: TerrainSurface, low: Vector2, high: Vector2,
		lift: float, color: Color) -> void:
	var patch := _patch(surface, low, high, lift)
	_quad(tool, patch[0], patch[1], patch[2], patch[3], color)


static func _patch(surface: TerrainSurface, low: Vector2, high: Vector2, lift: float) -> PackedVector3Array:
	var corners := PackedVector3Array()
	for xz: Vector2 in [low, Vector2(high.x, low.y), high, Vector2(low.x, high.y)]:
		corners.append(Vector3(xz.x, surface.height_at(xz) + lift, xz.y))
	return corners


static func _build_ledge(tool: SurfaceTool, shelf: PackedVector3Array, foot: PackedVector3Array,
		edge: int, color: Color, rng: RandomNumberGenerator) -> void:
	var next := (edge + 1) % 4
	var along := shelf[next] - shelf[edge]
	var outward := Vector3(along.z, 0, -along.x).normalized()
	for block: int in range(2):
		var start := 0.07 + block * 0.47 + rng.randf_range(0.0, 0.05)
		var end := start + rng.randf_range(0.28, 0.39)
		var a := shelf[edge].lerp(shelf[next], start).lerp(foot[edge].lerp(foot[next], start), 0.33)
		var b := shelf[edge].lerp(shelf[next], end).lerp(foot[edge].lerp(foot[next], end), 0.33)
		var reach := outward * rng.randf_range(0.15, 0.30)
		var top := PackedVector3Array([a - outward * 0.04, a + reach, b + reach, b - outward * 0.04])
		var lower := PackedVector3Array()
		for corner: Vector3 in top:
			lower.append(corner - Vector3.UP * 0.14)
		var tint := color.lightened(rng.randf_range(-0.03, 0.09))
		_quad(tool, top[0], top[1], top[2], top[3], tint)
		_band(tool, top, lower, tint.darkened(0.25))
		_quad(tool, lower[0], lower[3], lower[2], lower[1], tint.darkened(0.40))


static func _masonry(tool: SurfaceTool, inner: PackedVector3Array, outer: PackedVector3Array,
		color: Color, rng: RandomNumberGenerator, blocks: int) -> void:
	for edge: int in range(inner.size()):
		var next := (edge + 1) % inner.size()
		for block: int in range(blocks):
			var start := float(block) / blocks
			var seam := (block + 0.93) / blocks
			var finish := float(block + 1) / blocks
			var a := inner[edge].lerp(inner[next], start)
			var b := inner[edge].lerp(inner[next], seam)
			var c := outer[edge].lerp(outer[next], seam)
			var d := outer[edge].lerp(outer[next], start)
			_quad(tool, a, d, c, b, color.lightened(rng.randf_range(-0.10, 0.10)))
			_quad(tool, b, c, outer[edge].lerp(outer[next], finish), inner[edge].lerp(inner[next], finish),
				color.darkened(0.35))


static func _quad(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color) -> void:
	_face(tool, a, b, c, color)
	_face(tool, a, c, d, color)


static func _sample_ring(surface: TerrainSurface, center: Vector3, radius: float, lift: float) -> PackedVector3Array:
	var ring := PackedVector3Array()
	for point: Vector2 in SQUARE:
		var xz := Vector2(center.x, center.z) + point * (radius * HALF_TILE)
		ring.append(Vector3(xz.x, surface.height_at(xz) + lift, xz.y))
	return ring


static func _band(tool: SurfaceTool, inner: PackedVector3Array, outer: PackedVector3Array, color: Color) -> void:
	for edge: int in range(inner.size()):
		var next := (edge + 1) % inner.size()
		_quad(tool, inner[edge], outer[edge], outer[next], inner[next], color)


static func _face(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
	if a == b or b == c or a == c:
		return
	tool.set_color(color)
	tool.add_vertex(a)
	tool.add_vertex(b)
	tool.add_vertex(c)


static func _make_material() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 0.97
	return material
