class_name CaveView
extends Node3D

const REGION_TINTS: Array[Color] = [Color("a3876b"), Color("657c81"), Color("74668e")]
const SECTION_COUNT := 24
const ROCK_SIDES := 9
const FADE_SPEED := 5.5
const SHELL_MARGIN := 0.8

var _chamber_scale: float = 1.0
var _dungeon_floor: float
var _shell: Array[MeshInstance3D] = []
var _sight_targets: PackedVector3Array
var _cutaway_dirty := true
var _cutaway_camera := Transform3D()
var _cutaway_projection := Projection()
var _cutaway_viewport := Rect2()
var _cutaway_focus := Vector3.INF
var _cutaway_transform := Transform3D()
var _occluded := PackedByteArray()
var _fading := false


func rebuild(map: MapData, dungeon: bool = false) -> void:
	for child: Node in get_children():
		child.free()
	_shell.clear()
	_cutaway_dirty = true
	_occluded.clear()
	_chamber_scale = maxf(1.0, Vector2(map.bounds.size.x, map.bounds.size.z).length() / 32.0)
	_sight_targets.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = 5 if map.generator_version == ExpeditionRules.BOARD_VERSION else map.seed * 3 + 5
	if dungeon:
		_chamber_scale = 0.78
		# Recessed mines and the exposed masonry under the edge tiles both need clearance.
		_dungeon_floor = map.bounds.position.y - 0.85
	_build_chamber(rng, map.surface_to_depth and not dungeon, dungeon)
	_build_formations(rng, map.surface_to_depth and not dungeon, dungeon, map.bounds)
	if dungeon:
		_build_dungeon_masonry(map.bounds)

	for tile: MapTile in map.tiles:
		var point := map.world_position(tile.coord)
		point.y = tile.surface.center_height + 0.30
		_sight_targets.append(point)
	if map.cave != null:
		_add_landmarks(map)


func add_sight_target(point: Vector3) -> void:
	_sight_targets.append(point)
	_cutaway_dirty = true


func update_cutaway(camera: Camera3D, focus: Vector3, delta: float) -> void:
	if _shell.is_empty():
		return
	var camera_transform := camera.get_camera_transform()
	var projection := camera.get_camera_projection()
	var viewport := camera.get_viewport().get_visible_rect()
	if _cutaway_dirty or camera_transform != _cutaway_camera or projection != _cutaway_projection \
			or viewport != _cutaway_viewport or focus != _cutaway_focus or global_transform != _cutaway_transform:
		_cutaway_camera = camera_transform
		_cutaway_projection = projection
		_cutaway_viewport = viewport
		_cutaway_focus = focus
		_cutaway_transform = global_transform
		_cutaway_dirty = false
		_fading = true
		var eye := camera_transform.origin
		var visible_targets := PackedVector3Array([focus])
		for point: Vector3 in _sight_targets:
			if not camera.is_position_behind(point) and viewport.has_point(camera.unproject_position(point)):
				visible_targets.append(point)
		_occluded.resize(_shell.size())
		for index: int in range(_shell.size()):
			var section := _shell[index]
			var bounds := (section.global_transform * section.get_aabb()).grow(SHELL_MARGIN)
			var occludes := bounds.has_point(eye)
			if not occludes:
				for point: Vector3 in visible_targets:
					if bounds.intersects_segment(eye, point) != null:
						occludes = true
						break
			_occluded[index] = int(occludes)
	if not _fading:
		return
	_fading = false
	for index: int in range(_shell.size()):
		var section := _shell[index]
		var material := section.material_override as StandardMaterial3D
		var color := material.albedo_color
		var target := 0.0 if _occluded[index] else 1.0
		if color.a == target:
			continue
		color.a = move_toward(color.a, target, delta * FADE_SPEED)
		_fading = _fading or color.a != target
		section.visible = color.a > 0.0
		material.transparency = (BaseMaterial3D.TRANSPARENCY_ALPHA
			if color.a < 1.0 else BaseMaterial3D.TRANSPARENCY_DISABLED)
		material.albedo_color = color


func _add_section(vertices: Array[Vector3], color: Color, fades: bool = true,
		rng: RandomNumberGenerator = null) -> MeshInstance3D:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	var face_color := Color.WHITE
	for index: int in range(vertices.size()):
		if rng != null and index % 3 == 0:
			var shade := rng.randf_range(0.75, 1.0)
			face_color = Color(shade, shade, shade)
		tool.set_color(face_color)
		tool.add_vertex(vertices[index] * Vector3(_chamber_scale, 1.0, _chamber_scale))
	tool.generate_normals()
	var section := MeshInstance3D.new()
	section.mesh = tool.commit()
	var material := _rock_material(color)
	material.vertex_color_use_as_albedo = rng != null
	section.material_override = material
	section.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(section)
	if fades:
		_shell.append(section)
	return section


func _build_chamber(rng: RandomNumberGenerator, open_surface: bool, dungeon: bool) -> void:
	# The camera's orbit lives inside this larger chamber. The distant walls
	# provide a continuous backdrop behind the formations in the cutaway.
	var floor_y := _dungeon_floor if dungeon else -2.3
	var rings: Array[PackedVector3Array] = []
	for level: Vector2 in [Vector2(43, floor_y), Vector2(38, 10), Vector2(43, 23),
			Vector2(33, 35), Vector2(18, 42)]:
		var ring := PackedVector3Array()
		for index: int in range(SECTION_COUNT):
			var angle := TAU * index / SECTION_COUNT
			var radius := level.x + rng.randf_range(-3.0, 3.0)
			var height := level.y
			if height > 0.0:
				height += rng.randf_range(-2.5, 2.5)
			ring.append(Vector3(cos(angle) * radius, height, sin(angle) * radius))
		rings.append(ring)

	var floor_vertices: Array[Vector3] = []
	var shelf := PackedVector3Array()
	for index: int in range(SECTION_COUNT):
		var edge := rings[0][index]
		var point := edge * rng.randf_range(0.37, 0.70)
		point.y = floor_y + rng.randf_range(-0.55, 0.0) if dungeon else rng.randf_range(-2.6, -1.1)
		shelf.append(point)
	for index: int in range(SECTION_COUNT):
		var next := (index + 1) % SECTION_COUNT
		floor_vertices.append_array([Vector3.UP * floor_y, shelf[index], shelf[next],
			shelf[index], rings[0][index], shelf[next], shelf[next], rings[0][index], rings[0][next]])
		if open_surface and shelf[index].z < -4.0 and shelf[next].z < -4.0:
			continue
		for level: int in range(rings.size() - 1):
			var color := (Color("292230") if dungeon else Color("35313c")).lightened(rng.randf_range(0.0, 0.09))
			_add_section([rings[level][index], rings[level + 1][index], rings[level][next],
				rings[level][next], rings[level + 1][index], rings[level + 1][next]], color)
		_add_section([rings[-1][index], Vector3(2.0, 46.0, -1.0), rings[-1][next]], Color("37313a"))
	var floor_mesh := _add_section(floor_vertices, Color("26202a") if dungeon else Color("373238"), false, rng)
	floor_mesh.name = &"ChamberFloor"


func _build_formations(rng: RandomNumberGenerator, open_surface: bool, dungeon: bool, bounds: AABB) -> void:
	for index: int in range(16):
		var angle := TAU * index / 16.0 + rng.randf_range(-0.12, 0.12)
		var axis := Vector3(cos(angle), 0.0, sin(angle))
		if open_surface and axis.z < -0.25:
			continue
		var distance := rng.randf_range(18.0, 32.0)
		var tone := Color("534941").lerp(Color("424552"), rng.randf())
		var height := rng.randf_range(4.0, 10.5)
		var radius := rng.randf_range(1.5, 3.7)
		var floor_y := -2.4
		if dungeon:
			# Keep the widest part of the rock outside the board and side walkways.
			var corner := bounds.get_support(axis)
			var clearance := axis.dot(corner) + 4.7 + (radius * 1.3 + 2.0) * _chamber_scale
			distance = maxf(distance, clearance / _chamber_scale)
			floor_y = _dungeon_floor - 0.45
		_add_formation(rng, axis * distance + Vector3.UP * floor_y, Vector3.UP, height, radius, tone)

		# Hanging rock reaches into the orbit and zoom path, above the pieces.
		var hanging := axis * rng.randf_range(10.0, 26.0) + Vector3.UP * 47.0
		_add_formation(rng, hanging, Vector3.DOWN,
			rng.randf_range(30.0, 40.5), rng.randf_range(3.8, 6.7), tone.darkened(0.12))
		if index % 3 == 0:
			_add_formation(rng, hanging + axis.cross(Vector3.UP) * 2.3, Vector3.DOWN,
				rng.randf_range(29.0, 35.0), rng.randf_range(2.0, 3.8), tone)


func _add_formation(rng: RandomNumberGenerator, root: Vector3, direction: Vector3,
		height: float, radius: float, color: Color) -> void:
	var rings: Array[PackedVector3Array] = []
	var profile := [1.0, 0.89, 0.76, 0.56, 0.32, 0.12]
	var lean := Vector3(rng.randf_range(-2.0, 2.0), 0.0, rng.randf_range(-2.0, 2.0))
	for level: int in range(profile.size()):
		var fraction := float(level) / profile.size()
		var center := root + direction * height * fraction + lean * fraction
		var ring := PackedVector3Array()
		for side: int in range(ROCK_SIDES):
			var angle := TAU * (side + 0.22 * (level % 2)) / ROCK_SIDES
			var width: float = radius * profile[level] * rng.randf_range(0.67, 1.30)
			ring.append(center + Vector3(cos(angle) * width,
				rng.randf_range(-0.28, 0.28), sin(angle) * width))
		rings.append(ring)

	var vertices: Array[Vector3] = []
	for side: int in range(ROCK_SIDES):
		var next := (side + 1) % ROCK_SIDES
		for level: int in range(rings.size() - 1):
			vertices.append_array([rings[level][side], rings[level][next], rings[level + 1][side],
				rings[level][next], rings[level + 1][next], rings[level + 1][side]])
		vertices.append_array([rings[-1][side], rings[-1][next], root + direction * height + lean])
	_add_section(vertices, color, true, rng)


func _build_dungeon_masonry(bounds: AABB) -> void:
	for side: float in [-1.0, 1.0]:
		var x := (bounds.position.x - 2.4) if side < 0.0 else (bounds.end.x + 3.45)
		_add_dungeon_walkway(x, bounds)
		for column: int in range(3):
			var z := bounds.position.z + bounds.size.z * (0.15 + column * 0.36)
			var foot := Vector3(x, _dungeon_floor + 0.14, z)
			_add_arch(foot)
			var lamp_height := foot + Vector3(-side * 0.43, 3.25, 1.12)
			_masonry(lamp_height, Vector3(0.25, 0.42, 0.27), Color("d93816"), Color("ffb25c"))
			var lamp := OmniLight3D.new()
			lamp.position = lamp_height + Vector3(-side * 0.36, 0.0, 0.0)
			lamp.light_color = Color("ffb474")
			lamp.light_energy = 1.35
			lamp.omni_range = 5.7
			add_child(lamp)


func _add_dungeon_walkway(x: float, bounds: AABB) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	for course: int in range(26):
		for width: int in range(3):
			var z := bounds.position.z - 1.5 + course * 0.72 + (width % 2) * 0.36
			var p := Vector3(x + (width - 1) * 0.72, _dungeon_floor + 0.14, z)
			var a := p + Vector3(-0.35, 0, -0.35)
			var b := p + Vector3(0.35, 0, -0.35)
			var c := p + Vector3(-0.35, 0, 0.35)
			var d := p + Vector3(0.35, 0, 0.35)
			surface.set_color(Color("473b48").lightened(0.027 * ((course + width * 3) % 5)))
			for vertex: Vector3 in [a, c, b, c, d, b]:
				surface.add_vertex(vertex)
	surface.generate_normals()
	var paving := MeshInstance3D.new()
	paving.mesh = surface.commit()
	var stone := _rock_material(Color.WHITE)
	stone.vertex_color_use_as_albedo = true
	paving.material_override = stone
	add_child(paving)


func _add_arch(foot: Vector3) -> void:
	for side: float in [-1.0, 1.0]:
		for course: int in range(5):
			_masonry(foot + Vector3(0, 0.34 + course * 0.60, side * 1.18),
				Vector3(0.76, 0.58, 0.55), Color("554450").lightened(course * 0.026))
	for segment: int in range(9):
		var turn := PI * (segment + 0.5) / 9.0
		var wedge := _masonry(foot + Vector3(0, 2.94 + sin(turn) * 1.18, cos(turn) * 1.18),
			Vector3(0.79, 0.49, 0.44), Color("6b545a") if segment != 4 else Color("947361"))
		wedge.rotation.x = turn - PI * 0.5


func _masonry(at: Vector3, dimensions: Vector3, tone: Color,
		glow: Color = Color.BLACK) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	piece.mesh = mesh
	piece.position = at
	var material := _rock_material(tone)
	if glow != Color.BLACK:
		material.emission_enabled = true
		material.emission = glow
	piece.material_override = material
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(piece)
	_shell.append(piece)
	return piece


func _add_landmarks(map: MapData) -> void:
	for region: int in range(map.cave.landmarks.size()):
		var origin := map.world_position(map.cave.landmarks[region])
		for index: int in range(region + 2):
			var point := origin + Vector3(cos(index * 1.5), 0.0, sin(index * 1.5)) * 0.7
			var rock := CylinderMesh.new()
			rock.radial_segments = 5 + region
			rock.rings = 0
			rock.bottom_radius = 0.17 if region == 0 else 0.14
			rock.top_radius = 0.02 if region != 1 else 0.10
			rock.height = 0.38 + region * 0.26 + index * 0.12
			var landmark := MeshInstance3D.new()
			landmark.mesh = rock
			landmark.position = Vector3(point.x, map.height_at(Vector2(point.x, point.z)) + rock.height * 0.5, point.z)
			landmark.rotation.z = 0.13 * (index - 1)
			landmark.material_override = _rock_material(REGION_TINTS[region].lightened(0.18))
			add_child(landmark)


func _rock_material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.roughness = 1.0
	return material
