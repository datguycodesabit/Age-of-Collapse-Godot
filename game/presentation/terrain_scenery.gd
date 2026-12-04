class_name TerrainScenery
extends RefCounted

const CAP_COLORS: Array[Color] = [Color("e19369"), Color("efbc79"), Color("c46e91")]
const CROP_COLOR := Color("a4ca84")
const RUIN_COLOR := Color("99827e")
const MARKER_COLOR := Color("8cd5c9")

static var _material_cache: Dictionary = {}


static func build_for_tile(tile: MapTile, seed: int, zone: MapData.DepthZone, center: Vector3) -> Node3D:
	var scenery := Node3D.new()
	scenery.name = "Scenery"
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	scenery.position = center
	var is_surface := zone == MapData.DepthZone.SURFACE
	match tile.terrain_id:
		&"farmland":
			_build_farmland(scenery, rng, tile.surface, center, is_surface)
			return scenery
		&"orchard":
			_build_orchard(scenery, rng, is_surface)
		&"mineral_deposit":
			_build_mineral_deposit(scenery, rng, not is_surface)
		&"research_site":
			_build_research_site(scenery, rng)
		&"ruins":
			_build_ruins(scenery, rng)
		&"mountain":
			_build_mountain(scenery, rng)
		&"lake":
			_build_lake(scenery, rng)
	for child: Node in scenery.get_children():
		var prop := child as MeshInstance3D
		var point := center + prop.position
		var ground := tile.surface.height_at(Vector2(point.x, point.z))
		prop.position.y += ground - (0.0 if tile.terrain_id == &"lake" else 0.045)
	return scenery


static func _build_farmland(parent: Node3D, rng: RandomNumberGenerator, surface: TerrainSurface,
		center: Vector3, surface_crops: bool) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	var angle := rng.randf_range(-0.2, 0.2)
	var origin := Vector2(center.x, center.z)
	for row: int in range(3):
		var offset := -0.24 + row * 0.24
		var polygon := PackedVector2Array()
		for corner: Vector2 in [Vector2(-0.36, -0.067), Vector2(0.34, -0.052),
			Vector2(0.36, 0.045), Vector2(-0.32, 0.068)]:
			polygon.append(origin + (corner + Vector2(0.0, offset)).rotated(angle))
		SurfaceOverlay.append(tool, surface, polygon, 0.026)
	tool.generate_normals()
	var material := _material(&"wheat", Color("e0bd64")) if surface_crops else _material(&"crop", CROP_COLOR)
	var crops := _add_mesh(parent, "GlowMossBeds", tool.commit(), material,
		-center, Vector3.ONE, Vector3.ZERO)
	crops.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func _build_orchard(parent: Node3D, rng: RandomNumberGenerator, surface_trees: bool) -> void:
	var stem_mesh := CylinderMesh.new()
	stem_mesh.top_radius = 0.045
	stem_mesh.bottom_radius = 0.065
	stem_mesh.height = 0.32
	stem_mesh.radial_segments = 6
	var cap_mesh := SphereMesh.new()
	cap_mesh.radius = 0.24
	cap_mesh.height = 0.45 if surface_trees else 0.22
	cap_mesh.radial_segments = 9
	cap_mesh.rings = 3
	var stem := _material(&"tree_bark", Color("886340")) if surface_trees else _material(&"fungus_stem", Color("e3c7a7"))
	var angle := rng.randf_range(0.0, TAU)
	for index: int in range(3):
		var point := Vector2.from_angle(angle + TAU * index / 3.0) * 0.35
		var height := rng.randf_range(0.24, 0.40)
		var cap_scale := rng.randf_range(0.76, 1.18)
		var color_index := rng.randi_range(0, CAP_COLORS.size() - 1)
		_add_mesh(parent, "MushroomStem%d" % index, stem_mesh, stem,
			Vector3(point.x, height * 0.5, point.y), Vector3(1.0, height / 0.32, 1.0), Vector3.ZERO)
		var cap := _material(&"tree_leaves", Color("648850")) if surface_trees else _material(&"fungus_cap_%d" % color_index, CAP_COLORS[color_index])
		_add_mesh(parent, "MushroomCap%d" % index, cap_mesh, cap,
			Vector3(point.x, height + 0.02, point.y), Vector3.ONE * cap_scale, Vector3.ZERO)


static func _build_mineral_deposit(parent: Node3D, rng: RandomNumberGenerator, crystal: bool) -> void:
	var rock_materials: Array[StandardMaterial3D] = [
		_material(&"ore_dark", Color("9872b9")),
		_material(&"ore_mid", Color("c396ea")),
		_material(&"ore_light", Color("7969c7")),
	]
	var rock_mesh := _faceted_peak(0.5, 6, crystal)
	var ore := _material(&"surface_ore", Color("a68b70"))
	for rock_index: int in range(3):
		var point := _random_point(rng, 0.23)
		var width: float = rng.randf_range(0.12, 0.19)
		var height: float = rng.randf_range(0.20, 0.38)
		_add_mesh(
			parent,
			"AmethystCrystal%d" % rock_index,
			rock_mesh,
			rock_materials[rock_index % rock_materials.size()] if crystal else ore,
			Vector3(point.x, height * 0.5, point.y),
			Vector3(width, height, width),
			Vector3(rng.randf_range(-0.18, 0.18), rng.randf_range(0.0, TAU), rng.randf_range(-0.18, 0.18))
		)


static func _build_lake(parent: Node3D, rng: RandomNumberGenerator) -> void:
	var ripple := TorusMesh.new()
	ripple.inner_radius = 0.17
	ripple.outer_radius = 0.19
	ripple.rings = 16
	ripple.ring_segments = 6
	var color := _material(&"pool_ripple", Color("67adad"))
	for index: int in range(2):
		var point := _random_point(rng, 0.35)
		var glint := _add_mesh(parent, "PoolRipple%d" % index, ripple, color,
			Vector3(point.x, 0.010, point.y), Vector3(1.0 - index * 0.38, 0.18, 1.0 - index * 0.38), Vector3.ZERO)
		glint.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func _build_research_site(parent: Node3D, rng: RandomNumberGenerator) -> void:
	var stone_material: StandardMaterial3D = _material(&"research_stone", Color("7d9c99"))
	var slab_mesh := BoxMesh.new()
	slab_mesh.size = Vector3(0.16, 0.32, 0.10)
	var site_angle := rng.randf_range(0.0, TAU)
	for stone_index: int in range(3):
		var angle := site_angle + TAU * stone_index / 3.0
		var point := Vector2.from_angle(angle) * rng.randf_range(0.32, 0.40)
		var height: float = rng.randf_range(0.22, 0.40)
		_add_mesh(
			parent,
			"SurveyPillar%d" % stone_index,
			slab_mesh,
			stone_material,
			Vector3(point.x, height * 0.5, point.y),
			Vector3(rng.randf_range(0.8, 1.15), height / 0.32, rng.randf_range(0.85, 1.1)),
			Vector3(0.0, -angle, 0.0)
		)
	var marker_mesh := CylinderMesh.new()
	marker_mesh.top_radius = 0.0
	marker_mesh.bottom_radius = 0.13
	marker_mesh.height = 0.34
	marker_mesh.radial_segments = 5
	_add_mesh(
		parent,
		"SurveyBeacon",
		marker_mesh,
		_material(&"research_marker", MARKER_COLOR),
		Vector3(0.0, 0.17, 0.0),
		Vector3.ONE,
		Vector3.ZERO
	)


static func _build_ruins(parent: Node3D, rng: RandomNumberGenerator) -> void:
	var stone_material: StandardMaterial3D = _material(&"ruin_stone", RUIN_COLOR)
	var column_mesh := CylinderMesh.new()
	column_mesh.top_radius = 0.075
	column_mesh.bottom_radius = 0.095
	column_mesh.height = 1.0
	column_mesh.radial_segments = 5
	for column_index: int in range(3):
		var point := _random_point(rng, 0.43)
		var height: float = rng.randf_range(0.18, 0.43)
		_add_mesh(
			parent,
			"BrokenColumn%d" % column_index,
			column_mesh,
			stone_material,
			Vector3(point.x, height * 0.5, point.y),
			Vector3(1.0, height, 1.0),
			Vector3(rng.randf_range(-0.08, 0.08), rng.randf_range(0.0, TAU), rng.randf_range(-0.08, 0.08))
		)
	for rubble_index: int in range(4):
		var point := _random_point(rng, 0.55)
		var size := Vector3(rng.randf_range(0.10, 0.19), 0.075, rng.randf_range(0.10, 0.18))
		var rubble_mesh := BoxMesh.new()
		rubble_mesh.size = size
		_add_mesh(
			parent,
			"Rubble%d" % rubble_index,
			rubble_mesh,
			stone_material,
			Vector3(point.x, 0.04, point.y),
			Vector3.ONE,
			Vector3(rng.randf_range(-0.2, 0.2), rng.randf_range(0.0, TAU), rng.randf_range(-0.2, 0.2))
		)


static func _build_mountain(parent: Node3D, rng: RandomNumberGenerator) -> void:
	var spire := _faceted_peak(0.5, 6)
	var stone := _material(&"limestone_spire", Color("968981"))
	for index: int in range(3):
		var point := _random_point(rng, 0.43)
		var height := rng.randf_range(0.21, 0.42)
		_add_mesh(parent, "Stalagmite%d" % index, spire, stone,
			Vector3(point.x, height * 0.5, point.y), Vector3(0.22, height, 0.22),
			Vector3(0.0, rng.randf_range(0.0, TAU), 0.0))


static func _faceted_peak(base_radius: float, sides: int, crystal: bool = false) -> ArrayMesh:
	var perimeter := PackedVector3Array()
	for index: int in range(sides):
		var radius := base_radius * (0.83 if index % 2 == 0 else 1.0)
		var edge := Vector2.from_angle(TAU * index / sides) * radius
		perimeter.append(Vector3(edge.x, -0.5, edge.y))

	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	var summit := Vector3(base_radius * 0.22, 0.5, -base_radius * 0.13)
	for index: int in range(sides):
		var start := perimeter[index]
		var end := perimeter[(index + 1) % sides]
		if crystal:
			var shoulder_start := Vector3(start.x, 0.22, start.z)
			var shoulder_end := Vector3(end.x, 0.22, end.z)
			for point: Vector3 in [start, end, shoulder_start, end, shoulder_end, shoulder_start,
					shoulder_start, shoulder_end, summit]:
				surface.add_vertex(point)
		else:
			surface.add_vertex(start)
			surface.add_vertex(end)
			surface.add_vertex(summit)
		surface.add_vertex(Vector3(0.0, -0.5, 0.0))
		surface.add_vertex(end)
		surface.add_vertex(start)
	surface.generate_normals()
	return surface.commit()


static func _add_mesh(
	parent: Node3D,
	node_name: String,
	mesh: Mesh,
	material: Material,
	position: Vector3,
	scale: Vector3,
	rotation: Vector3
) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = mesh
	instance.material_override = material
	instance.position = position
	instance.scale = scale
	instance.rotation = rotation
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(instance)
	return instance


static func _random_point(rng: RandomNumberGenerator, max_radius: float) -> Vector2:
	var angle: float = rng.randf_range(0.0, TAU)
	var radius: float = sqrt(rng.randf()) * max_radius
	return Vector2(cos(angle) * radius, sin(angle) * radius)


static func _material(material_key: StringName, color: Color) -> StandardMaterial3D:
	if not _material_cache.has(material_key):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.roughness = 0.96
		_material_cache[material_key] = material
	return _material_cache[material_key] as StandardMaterial3D
