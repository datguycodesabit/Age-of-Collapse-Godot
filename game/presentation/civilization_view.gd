class_name CivilizationView
extends Node3D

signal move_finished

const SETTLEMENT_OFFSET := Vector2(-0.30, 0.0)
const SHARED_ARMY_OFFSET := Vector2(0.33, 0.0)
const SOLDIER_OFFSETS: Array[Vector2] = [Vector2(0.0, -0.18), Vector2(0.0, 0.18), Vector2(0.18, 0.0)]
const MOVE_SECONDS: float = 0.70
const IDLE_FACING: float = deg_to_rad(25.0)

var _board: HexBoard
var _map: MapData
var _tiles: Dictionary[String, MapTile] = {}
var _settlement: Node3D
var _army: Node3D
var _boss: Node3D
var _remnant_models: Dictionary[String, Node3D] = {}
var _buildings: Dictionary[String, Node3D] = {}
var _tween: Tween
var _move_from := Vector3.ZERO
var _move_to := Vector3.ZERO
var _flight_height: float
var _hops: bool
var _cave_crossing := false
var _crossing_center: Vector3
var _facing_start: float = IDLE_FACING
var _facing_target: float = IDLE_FACING

var _state: Dictionary = {}
var _blue := _material(Color("3475cd"))
var _navy := _material(Color("263b56"))
var _wood := _material(Color("d8c1a0"))
var _skin := _material(Color("e5b991"))
var _gold := _material(Color("edbf66"))
var _iron := _material(Color("b9c7d5"))
var _leather := _material(Color("3d2c29"))
var _cape := _material(Color("1455ac"))


func configure(board: HexBoard, map: MapData) -> void:
	reset()
	_board = board
	_map = map
	_tiles.clear()
	for tile: MapTile in map.tiles:
		_tiles[tile.id] = tile


func reset() -> void:
	_stop_tween()
	for child: Node in get_children():
		child.free()
	_settlement = null
	_boss = null
	_army = null
	_buildings.clear()
	_remnant_models.clear()
	_state = {}
	_facing_target = IDLE_FACING
	if is_instance_valid(_board):
		_board.set_piece_clearances({})


func is_moving() -> bool:
	return _tween != null and _tween.is_running()


func render(state: Dictionary, events: Array[Dictionary]) -> void:
	_state = state
	var settlement_id: String = state.settlement
	if settlement_id.is_empty():
		return
	if _settlement == null:
		_build_pieces()
		_settlement.position = _grounded(settlement_id, SETTLEMENT_OFFSET)
	_sync_buildings(state.buildings)
	_sync_soldiers(state.army_size)
	if state.get("outcome", &"") == &"cave_wins" and _tiles[state.army_tile].coord.y > int(state.boss_row):
		_army.hide()
	var footprints := _footprints(state.army_tile)
	for event: Dictionary in events:
		if event.kind == &"army_moved":
			# Keep the origin clear until the figures leave it.
			_add_army_footprints(footprints, event.from)
			_board.set_piece_clearances(footprints)
			_animate_move(event.from, event.to)
			return
	_board.set_piece_clearances(footprints)
	_snap_army()


func interrupt() -> void:
	if _tween == null:
		return
	_stop_tween()
	_snap_army()
	_board.set_piece_clearances(_footprints(_state.army_tile))
	move_finished.emit()


func _stop_tween() -> void:
	if _tween != null:
		_tween.kill()
		_tween = null


func _animate_move(from: String, to: String) -> void:
	_move_from = _army.position
	_move_to = _grounded(to, _army_offset(to))
	_cave_crossing = _map.cave != null and _map.cave.regions[_tiles[from].coord] != _map.cave.regions[_tiles[to].coord]
	if _cave_crossing:
		var origin := _map.world_position(_tiles[from].coord)
		_crossing_center = origin.lerp(_map.world_position(_tiles[to].coord), 0.5)
	var direction := _move_to - _move_from
	_facing_start = (_army.get_child(0) as Node3D).rotation.y
	_facing_target = atan2(direction.x, direction.z)
	_hops = _tiles[from].terrain_id == &"mineral_deposit" or _tiles[to].terrain_id == &"mineral_deposit"
	if _map.surface_to_depth:
		var from_surface := _map.depth_zone(_tiles[from].coord) == MapData.DepthZone.SURFACE
		var to_surface := _map.depth_zone(_tiles[to].coord) == MapData.DepthZone.SURFACE
		_hops = _hops or (from_surface != to_surface)
	if _hops:
		# The two tile meshes bound every point along this adjacent hop.
		_flight_height = maxf(_move_from.y, _move_to.y)
		for id: String in [from, to]:
			for vertex: Vector3 in _tiles[id].surface.faces:
				_flight_height = maxf(_flight_height, vertex.y)
		_flight_height += 0.25
	_tween = create_tween()
	_tween.tween_method(_move_pose, 0.0, 1.0, MOVE_SECONDS)
	_tween.finished.connect(_finish_move)


func _move_pose(progress: float) -> void:
	var travel := smoothstep(0.0, 1.0, progress)
	if _hops:
		travel = smoothstep(0.22, 0.78, progress)
	var point := _move_from.lerp(_move_to, travel)
	if _hops:
		if progress < 0.5:
			point.y = lerpf(_move_from.y, _flight_height, smoothstep(0.0, 0.22, progress))
		else:
			point.y = lerpf(_flight_height, _move_to.y, smoothstep(0.78, 1.0, progress))
	elif _map.cave != null or _map.surface_to_depth:
		if _cave_crossing:
			point = (_move_from.lerp(_crossing_center, travel * 2.0) if travel < 0.5
				else _crossing_center.lerp(_move_to, travel * 2.0 - 1.0))
		point.y = _map.height_at(Vector2(point.x, point.z))
	_army.position = point

	var turn := lerp_angle(_facing_start, _facing_target, smoothstep(0.0, 0.24, progress))
	var strength := sin(PI * progress)
	for index: int in range(_army.get_child_count()):
		var figure := _army.get_child(index) as Node3D
		figure.rotation.y = turn
		var stride := sin(TAU * (2.0 * progress + index * 0.15)) * strength
		if _hops:
			stride = sin(PI * progress) * (0.6 if index % 2 == 0 else -0.6)
		_pose_figure(figure, stride)


func _pose_figure(figure: Node3D, stride: float) -> void:
	figure.get_node("LeftLeg").rotation.x = stride * 0.48
	figure.get_node("RightLeg").rotation.x = -stride * 0.48
	figure.get_node("LeftArm").rotation.x = -stride * 0.23
	figure.get_node("RightArm").rotation.x = stride * 0.33


func _finish_move() -> void:
	_tween = null
	_snap_army()
	_board.set_piece_clearances(_footprints(_state.army_tile))
	move_finished.emit()


func _snap_army() -> void:
	var id: String = _state.army_tile
	var offset := _army_offset(id)
	_army.position = _grounded(id, offset)
	for index: int in range(_army.get_child_count()):
		var figure := _army.get_child(index) as Node3D
		figure.position.y = _grounded(id, offset + SOLDIER_OFFSETS[index]).y - _army.position.y
		figure.rotation.y = _facing_target
		_pose_figure(figure, 0.0)


func _army_offset(id: String) -> Vector2:
	if id == _state.settlement:
		return SHARED_ARMY_OFFSET
	return Vector2(0.10, 0.0) if _state.buildings.has(id) else Vector2.ZERO


func _grounded(id: String, offset: Vector2) -> Vector3:
	var position := _map.world_position(_tiles[id].coord)
	position.x += offset.x
	position.z += offset.y
	position.y = _map.height_at(Vector2(position.x, position.z))
	return position


func _footprints(army_id: String) -> Dictionary:
	var id: String = _state.settlement
	var center := Vector2(_settlement.position.x, _settlement.position.z)
	var footprints := {id: [Rect2(center - Vector2(0.27, 0.25), Vector2(0.54, 0.50))]}
	for tile_id: String in _buildings:
		var building := _buildings[tile_id]
		var point := Vector2(building.position.x, building.position.z)
		if not footprints.has(tile_id):
			footprints[tile_id] = []
		footprints[tile_id].append(Rect2(point - Vector2(0.15, 0.15), Vector2(0.30, 0.30)))
	_add_army_footprints(footprints, army_id)
	return footprints


func _add_army_footprints(footprints: Dictionary, id: String) -> void:
	var offset := _army_offset(id)
	var position := _grounded(id, offset)
	var center := Vector2(position.x, position.z)
	var rect := Rect2(center - Vector2(0.17, 0.31), Vector2(0.49, 0.62))
	if not footprints.has(id):
		footprints[id] = []
	footprints[id].append(rect)


func _build_pieces() -> void:
	_settlement = Node3D.new()
	_settlement.name = "Settlement"
	add_child(_settlement)
	_box(_settlement, Vector3(0.50, 0.07, 0.46), Vector3(0.0, 0.035, 0.0), _navy)
	_box(_settlement, Vector3(0.34, 0.25, 0.29), Vector3(0.0, 0.19, 0.0), _wood)
	_box(_settlement, Vector3(0.09, 0.14, 0.018), Vector3(0.0, 0.14, 0.15), _navy)
	_cylinder(_settlement, 0.26, 0.035, 0.18, 4, Vector3(0.0, 0.39, 0.0), _blue).rotation.y = PI * 0.25
	_box(_settlement, Vector3(0.018, 0.23, 0.018), Vector3(0.0, 0.55, 0.0), _navy)
	_box(_settlement, Vector3(0.15, 0.09, 0.02), Vector3(0.07, 0.62, 0.0), _blue)

	_army = Node3D.new()
	_army.name = "Army"
	add_child(_army)


func _sync_soldiers(count: int) -> void:
	_army.visible = count > 0
	for index: int in range(_army.get_child_count() - 1, count - 1, -1):
		_army.get_child(index).free()
	for index: int in range(_army.get_child_count(), count):
		var figure := Node3D.new()
		figure.name = "Soldier%d" % (index + 1)
		_army.add_child(figure)
		figure.position = Vector3(SOLDIER_OFFSETS[index].x, 0.0, SOLDIER_OFFSETS[index].y)
		_build_soldier(figure, index == 0)


func _build_soldier(figure: Node3D, captain: bool) -> void:
	figure.scale = Vector3.ONE * (1.18 if captain else 0.88)
	var uniform := _blue if captain else _navy
	for side: int in [-1, 1]:
		var left := side < 0
		var leg := _joint(figure, "LeftLeg" if left else "RightLeg", Vector3(0.050 * side, 0.216, 0.0))
		_box(leg, Vector3(0.071, 0.15, 0.072), Vector3(0.0, -0.065, 0.0), _navy)
		_box(leg, Vector3(0.079, 0.077, 0.107), Vector3(0.0, -0.176, 0.018), _leather)
		var arm := _joint(figure, "LeftArm" if left else "RightArm", Vector3(0.124 * side, 0.404, 0.0))
		_box(arm, Vector3(0.068, 0.09, 0.10), Vector3(0.0, -0.03, 0.0), _iron if captain else _blue)
		_box(arm, Vector3(0.052, 0.09, 0.06), Vector3(0.0, -0.106, 0.022), uniform)
		_box(arm, Vector3(0.047, 0.041, 0.048), Vector3(0.0, -0.16, 0.030), _skin)
		if left:
			var rim := _cylinder(arm, 0.091, 0.091, 0.026, 6, Vector3(0.008, -0.094, 0.077), _gold if captain else _iron)
			rim.rotation.x = PI * 0.5
			rim.scale.z = 1.15
			var field := _cylinder(arm, 0.075, 0.075, 0.020, 6, Vector3(0.008, -0.094, 0.092), _blue)
			field.rotation.x = PI * 0.5
			field.scale.z = 1.15
			if captain:
				var emblem := _box(arm, Vector3(0.045, 0.045, 0.009), Vector3(0.008, -0.094, 0.105), _gold)
				emblem.rotation.z = PI * 0.25

	_box(figure, Vector3(0.203, 0.20, 0.115), Vector3(0.0, 0.328, 0.0), uniform)
	_box(figure, Vector3(0.208, 0.038, 0.125), Vector3(0.0, 0.244, 0.0), _leather)
	_box(figure, Vector3(0.046, 0.033, 0.016), Vector3(0.0, 0.244, 0.066), _gold)
	_cylinder(figure, 0.069, 0.065, 0.104, 7, Vector3(0.0, 0.472, 0.014), _skin)
	_cylinder(figure, 0.083, 0.061, 0.079, 8, Vector3(0.0, 0.540, 0.009), _iron)
	_box(figure, Vector3(0.154, 0.022, 0.090), Vector3(0.0, 0.517, 0.052), _navy)
	for side: int in [-1, 1]:
		_box(figure, Vector3(0.016, 0.012, 0.008), Vector3(0.025 * side, 0.490, 0.079), _navy)
	if captain:
		var cloak := _box(figure, Vector3(0.204, 0.27, 0.029), Vector3(0.0, 0.295, -0.077), _cape)
		cloak.rotation.x = 0.15
		_box(figure, Vector3(0.025, 0.045, 0.12), Vector3(0.0, 0.583, 0.0), _gold)


func _joint(parent: Node3D, joint_name: String, position: Vector3) -> Node3D:
	var joint := Node3D.new()
	joint.name = joint_name
	joint.position = position
	parent.add_child(joint)
	return joint


func show_boss(tile: String, health: int) -> void:
	if tile.is_empty() or health <= 0:
		if is_instance_valid(_boss):
			_boss.hide()
		return
	if _boss == null:
		_boss = Node3D.new()
		_boss.name = "CaveBoss"
		add_child(_boss)
		var rock := _material(Color("532d3d"))
		var ember := _material(Color("f06c55"))
		_cylinder(_boss, 0.38, 0.26, 0.73, 5, Vector3.UP * 0.365, rock)
		_box(_boss, Vector3(0.44, 0.24, 0.28), Vector3.UP * 0.77, rock)
		for side: float in [-1.0, 1.0]:
			_box(_boss, Vector3(0.07, 0.07, 0.03), Vector3(side * 0.10, 0.78, 0.15), ember)
		var label := Label3D.new()
		label.name = "Health"
		label.position.y = 1.04
		label.modulate = Color("ffd0ae")
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_boss.add_child(label)
	_boss.position = _grounded(tile, Vector2(0.0, 0.28))
	(_boss.get_node("Health") as Label3D).text = "Boss · %d HP" % health
	_boss.show()


func show_remnants(sites: Dictionary) -> void:
	for id: String in sites:
		var site: Dictionary = sites[id]
		if not _remnant_models.has(id):
			var stronghold: bool = site.kind == &"stronghold"
			var root := Node3D.new()
			root.name = "Remnant_" + id
			root.position = _grounded(id, Vector2(0.0, -0.41))
			add_child(root)
			_remnant_models[id] = root
			var stone := _material(Color("827889"))
			var bronze := _material(Color("d38c4e"))
			var width := 0.52 if stronghold else 0.33
			var height := 0.44 if stronghold else 0.27
			_box(root, Vector3(width, height, 0.25), Vector3.UP * height * 0.5, stone)
			for side: float in [-1.0, 1.0]:
				_box(root, Vector3(0.10, 0.12, 0.24), Vector3(side * width * 0.37, height + 0.04, 0.0), stone)
			_box(root, Vector3(0.10, 0.17, 0.025), Vector3(0.0, height * 0.72, 0.136), bronze).name = "Standard"
			var badge := Label3D.new()
			badge.name = "Garrison"
			badge.position.y = height + 0.24
			badge.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			badge.modulate = Color("ffd38b")
			badge.font_size = 40
			badge.outline_size = 10
			root.add_child(badge)
		var badge := _remnant_models[id].get_node("Garrison") as Label3D
		badge.text = str(site.garrison)
		badge.visible = site.garrison > 0
		_remnant_models[id].get_node("Standard").visible = site.garrison > 0


func _sync_buildings(records: Dictionary) -> void:
	for id: String in records:
		if _buildings.has(id):
			continue
		var building := Node3D.new()
		building.name = "Production_" + id
		add_child(building)
		_buildings[id] = building
		var offset := Vector2(0.0, -0.49) if id == _state.settlement else Vector2(-0.19, 0.0)
		building.position = _grounded(id, offset)
		match records[id].id:
			&"farm":
				var straw := _material(Color("b08b4c"))
				_box(building, Vector3(0.25, 0.13, 0.23), Vector3(0.0, 0.065, 0.0), _wood)
				_box(building, Vector3(0.29, 0.04, 0.26), Vector3(0.0, 0.145, 0.0), straw).rotation.z = 0.16
				_box(building, Vector3(0.08, 0.10, 0.015), Vector3(0.0, 0.05, 0.12), _navy)
			&"orchard_facility":
				_box(building, Vector3(0.24, 0.17, 0.23), Vector3(0.0, 0.085, 0.0), _wood)
				var red := _material(Color("9a513f"))
				_cylinder(building, 0.19, 0.025, 0.10, 4, Vector3(0.0, 0.215, 0.0), red).rotation.y = PI * 0.25
				_box(building, Vector3(0.09, 0.08, 0.015), Vector3(0.0, 0.07, 0.12), _navy)
			&"quarry_works", &"research_post":
				# The terrain's crystal deposit or survey beacon remains the landmark.
				_box(building, Vector3(0.23, 0.15, 0.21), Vector3(0.0, 0.075, 0.0), _wood)
				_cylinder(building, 0.17, 0.045, 0.10, 4, Vector3(0.0, 0.195, 0.0), _blue).rotation.y = PI * 0.25
				_box(building, Vector3(0.065, 0.085, 0.013), Vector3(0.0, 0.045, 0.11), _navy)


static func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.85
	return material


static func _box(parent: Node3D, size: Vector3, position: Vector3, material: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _part(parent, mesh, position, material)


static func _cylinder(
	parent: Node3D, bottom: float, top: float, height: float, sides: int,
	position: Vector3, material: Material
) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = bottom
	mesh.top_radius = top
	mesh.height = height
	mesh.radial_segments = sides
	return _part(parent, mesh, position, material)


static func _part(parent: Node3D, mesh: Mesh, position: Vector3, material: Material) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = material
	part.position = position
	parent.add_child(part)
	return part
