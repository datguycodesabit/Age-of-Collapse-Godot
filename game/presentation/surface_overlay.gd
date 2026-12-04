class_name SurfaceOverlay
extends RefCounted

## Clips an XZ polygon to each ground triangle and lifts the resulting pieces.
static func append(tool: SurfaceTool, surface: TerrainSurface, polygon: PackedVector2Array, lift: float) -> void:
	var bounds := Rect2(polygon[0], Vector2.ZERO)
	for point: Vector2 in polygon:
		bounds = bounds.expand(point)
	var faces := surface.faces
	for i: int in range(0, faces.size(), 3):
		var a := faces[i]
		var b := faces[i + 1]
		var c := faces[i + 2]
		var origin := Vector2(a.x, a.z)
		var ab := Vector2(b.x, b.z) - origin
		var ac := Vector2(c.x, c.z) - origin
		var triangle_bounds := Rect2(origin, Vector2.ZERO).expand(origin + ab).expand(origin + ac)
		if not bounds.intersects(triangle_bounds):
			continue
		var triangle := PackedVector2Array([origin, origin + ab, origin + ac])
		for piece: PackedVector2Array in Geometry2D.intersect_polygons(polygon, triangle):
			if Geometry2D.is_polygon_clockwise(piece):
				piece.reverse()
			var area := ab.cross(ac)
			for index: int in range(1, piece.size() - 1):
				if (piece[index] - piece[0]).cross(piece[index + 1] - piece[0]) < 0.0000001:
					continue
				for point: Vector2 in [piece[0], piece[index], piece[index + 1]]:
					var offset := point - origin
					var y := a.y + offset.cross(ac) / area * (b.y - a.y)
					y += ab.cross(offset) / area * (c.y - a.y)
					tool.add_vertex(Vector3(point.x, y + lift, point.y))
