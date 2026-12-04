class_name HexBoard
extends Node3D

const TILE_PICKING_LAYER: int = 1 << 4
const SKIRT_BASE: float = -0.28
const HIGHLIGHT_LIFT: float = 0.018
const BORDER_LIFT: float = 0.006
const BORDER_BAND := Vector2(1.0, 0.971)

const TERRAIN_COLORS: Dictionary = {
	&"farmland": Color("5b6254"),
	&"orchard": Color("654e59"),
	&"mineral_deposit": Color("685770"),
	&"research_site": Color("526a6d"),
	&"ruins": Color("827165"),
	&"mountain": Color("67616b"),
	&"lake": Color("25596e"),
}

const SURFACE_COLORS: Dictionary = {
	&"farmland": Color("79a247"), &"orchard": Color("558939"),
	&"mineral_deposit": Color("9a8068"), &"research_site": Color("749472"),
	&"ruins": Color("a6956a"), &"mountain": Color("868974"), &"lake": Color("478cba"),
}

var _map: MapData
var _ground_material := StandardMaterial3D.new()
var _soil_material := StandardMaterial3D.new()
var _collapse_row: int = -1
var _territory_borders: MeshInstance3D
var _custom_tile_art := false

var _tiles_by_id: Dictionary[String, MapTile] = {}
var _tile_roots_by_id: Dictionary[String, Node3D] = {}
var _hovered_id: String = ""
var _selected_id: String = ""

var _start_ids: PackedStringArray
var _attack_ids: PackedStringArray
var _attack_markers: MeshInstance3D
var _destination_ids: PackedStringArray
var _owned: Dictionary
var _start_markers: MeshInstance3D
var _destination_markers: MeshInstance3D
var _ownership_marker: MeshInstance3D
var _covered_ids: PackedStringArray


func rebuild(map: MapData, scenery_filter: Callable = Callable(),
		gateway_art: Callable = Callable(), tile_art: Callable = Callable(),
		boundary_art: Callable = Callable()) -> void:
	_clear_board()
	_map = map
	_collapse_row = -1
	_custom_tile_art = tile_art.is_valid()
	if map == null:
		return

	_ground_material.vertex_color_use_as_albedo = true
	_ground_material.roughness = 0.96
	_soil_material.albedo_color = Color("433940")
	_soil_material.roughness = 0.96
	for tile: MapTile in map.tiles:
		var use_scenery: bool = not scenery_filter.is_valid() or scenery_filter.call(tile)
		var tile_root := _build_tile(tile, map, use_scenery, tile_art)
		add_child(tile_root)
		_tiles_by_id[tile.id] = tile
		_tile_roots_by_id[tile.id] = tile_root
	if not _custom_tile_art:
		_build_territory_borders(map)
	if not map.gateways.is_empty():
		_build_gateway_boundaries(map, gateway_art, boundary_art)
	if map.cave != null:
		_build_crossings(map)


func add_tile_decoration(id: String, decoration: Node3D) -> void:
	_tile_roots_by_id[id].add_child(decoration)


func _build_gateway_boundaries(map: MapData, gateway_art: Callable, boundary_art: Callable) -> void:
	var gateways := Node3D.new()
	gateways.name = "ProspectorGateways"
	add_child(gateways, false, Node.INTERNAL_MODE_BACK)
	var masonry := StandardMaterial3D.new()
	masonry.albedo_color = Color("786b64")
	var timber := StandardMaterial3D.new()
	timber.albedo_color = Color("875633")
	var canvas := StandardMaterial3D.new()
	canvas.albedo_color = Color("d9a15b")
	for tile: MapTile in map.tiles:
		var zone := map.depth_zone(tile.coord)
		for index: int in range(map.edge_offsets().size()):
			var next := tile.coord + map.edge_offsets()[index]
			if not map.tiles_by_coord.has(next) or map.depth_zone(next) <= zone:
				continue
			var edge := tile.surface.edges[index]
			var center := edge[edge.size() >> 1]
			var outward := (map.world_position(next) - map.world_position(tile.coord)).normalized()
			var frame := Node3D.new()
			frame.position = center - outward * 0.10
			frame.rotation.y = atan2(outward.x, outward.z)
			frame.set_meta("row", tile.coord.y)
			gateways.add_child(frame)
			if map.gateways.get(tile.coord) == next:
				if gateway_art.is_valid():
					gateway_art.call(frame, zone == MapData.DepthZone.SURFACE)
				elif map.generator_version == ExpeditionRules.BOARD_VERSION and zone == MapData.DepthZone.SURFACE:
					_add_cave_mouth(frame, masonry)
				else:
					_add_prospector_gateway(frame, timber, canvas)
			elif boundary_art.is_valid():
				boundary_art.call(frame, edge[0].distance_to(edge[-1]), zone)
			else:
				var span := edge[0].distance_to(edge[-1])
				_gateway_box(frame, Vector3(span, 0.17, 0.16), Vector3(0.0, 0.055, 0.0), masonry)


func _add_cave_mouth(frame: Node3D, masonry: Material) -> void:
	frame.name = "CaveEntrance"
	var rock := masonry.duplicate() as StandardMaterial3D
	rock.albedo_color = Color("504750")
	var fractured := masonry.duplicate() as StandardMaterial3D
	fractured.albedo_color = Color("6e6268")
	for side: float in [-1.0, 1.0]:
		_gateway_box(frame, Vector3(0.28, 0.57, 0.56),
			Vector3(side * 0.46, 0.25, 0.04), rock).rotation.z = side * 0.12
		_gateway_box(frame, Vector3(0.26, 0.32, 0.39),
			Vector3(side * 0.60, 0.13, -0.06), fractured).rotation.z = -side * 0.22
	for index: int in range(5):
		var angle := PI * index / 4.0
		var center := Vector3(cos(angle) * 0.43, 0.48 + sin(angle) * 0.34, 0.02)
		var material := rock if index % 2 == 0 else fractured
		_gateway_box(frame, Vector3(0.22, 0.30, 0.53), center, material).rotation.z = angle - PI * 0.5


func _add_prospector_gateway(frame: Node3D, timber: Material, canvas: Material) -> void:
	for side: float in [-1.0, 1.0]:
		_gateway_box(frame, Vector3(0.10, 0.68, 0.12), Vector3(side * 0.40, 0.31, 0.0), timber)
	_gateway_box(frame, Vector3(1.03, 0.09, 0.50), Vector3(0.0, 0.68, -0.10), canvas).rotation.x = -0.15
	_gateway_box(frame, Vector3(0.27, 0.30, 0.29), Vector3(0.49, 0.14, -0.20), timber)
	_gateway_box(frame, Vector3(0.32, 0.05, 0.36), Vector3(0.49, 0.32, -0.20), canvas)
	var sign := Label3D.new()
	sign.text = "PROSPECTOR"
	sign.position.y = 0.85
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sign.font_size = 29
	sign.modulate = Color("ffe2a5")
	frame.add_child(sign)


func _gateway_box(parent: Node3D, size: Vector3, offset: Vector3, material: Material) -> MeshInstance3D:
	var box := BoxMesh.new()
	box.size = size
	var instance := MeshInstance3D.new()
	instance.mesh = box
	instance.material_override = material
	instance.position = offset
	parent.add_child(instance)
	return instance


func queue_collapse(tween: Tween, last_intact_row: int, duration: float) -> void:
	var first := true
	for id: String in _tile_roots_by_id:
		var tile_root := _tile_roots_by_id[id]
		if tile_root.visible and _tiles_by_id[id].coord.y > last_intact_row:
			if not first:
				tween.parallel()
			tween.tween_property(tile_root, "position:y", -1.5, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			first = false


func show_collapse(last_intact_row: int) -> void:
	if _collapse_row == last_intact_row:
		return
	_collapse_row = last_intact_row
	if is_instance_valid(_territory_borders):
		_territory_borders.free()
	if not _custom_tile_art:
		_build_territory_borders(_map)
	for id: String in _tile_roots_by_id:
		var tile_root := _tile_roots_by_id[id]
		var intact := last_intact_row < 0 or _tiles_by_id[id].coord.y <= last_intact_row
		if tile_root.visible == intact:
			continue
		tile_root.visible = intact
		tile_root.position.y = 0.0
		var body := tile_root.get_node("PickBody") as StaticBody3D
		body.set_deferred("collision_layer", TILE_PICKING_LAYER if intact else 0)
	var gateways := get_node_or_null("ProspectorGateways")
	if gateways != null:
		for frame: Node3D in gateways.get_children():
			frame.visible = last_intact_row < 0 or int(frame.get_meta("row")) < last_intact_row


func _build_crossings(map: MapData) -> void:
	for boundary: int in range(map.cave.bridges.size()):
		_add_crossing(map, map.cave.bridges[boundary], 0.19, "RockBridge", Color("b7a18a"))
		_add_crossing(map, map.cave.ledges[boundary], 0.37, "WallLedge", Color("929da4"))


func _add_crossing(map: MapData, edge: Vector4i, width: float, route_name: String, color: Color) -> void:
	var a := Vector2i(edge.x, edge.y)
	var b := Vector2i(edge.z, edge.w)
	var start := _map.world_position(a)
	var finish := _map.world_position(b)
	var midpoint := Vector2(start.x + finish.x, start.z + finish.z) * 0.5
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for coord: Vector2i in [a, b]:
		var center := _map.world_position(coord)
		var inward := (Vector2(center.x, center.z) - midpoint).normalized()
		var side := inward.orthogonal() * width
		var approach := midpoint + inward * 0.55
		SurfaceOverlay.append(tool, map.tiles_by_coord[coord].surface, PackedVector2Array([
			midpoint - side, midpoint + side, approach + side * 1.3, approach - side * 1.3,
		]), 0.013)
	_add_overlay(route_name, tool.commit(), color)


func _build_territory_borders(map: MapData) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for tile: MapTile in map.tiles:
		if _collapse_row >= 0 and tile.coord.y > _collapse_row:
			continue
		# Each territory contributes half the width along a shared edge.
		_append_outline(tool, tile, BORDER_BAND, BORDER_LIFT)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(0.10, 0.12, 0.09, 0.38)
	_territory_borders = MeshInstance3D.new()
	_territory_borders.name = "TerritoryBorders"
	_territory_borders.mesh = tool.commit()
	_territory_borders.material_override = material
	_territory_borders.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_territory_borders, false, Node.INTERNAL_MODE_BACK)


func set_gameplay_markers(starts: PackedStringArray, destinations: PackedStringArray, owned: Dictionary, attacks: PackedStringArray = PackedStringArray()) -> void:
	if starts != _start_ids:
		_start_ids = starts
		_start_markers = _replace_markers(_start_markers, starts, "SettlementCandidates", Color("b5edce"))
	if destinations != _destination_ids:
		_destination_ids = destinations
		_destination_markers = _replace_markers(_destination_markers, destinations, "LegalDestinations", Color("63e6ff"))
	if attacks != _attack_ids:
		_attack_ids = attacks
		_attack_markers = _replace_markers(_attack_markers, attacks, "AttackDestinations", Color("ffad58"))
	if owned != _owned:
		_owned = owned
		if is_instance_valid(_ownership_marker):
			_ownership_marker.free()
		_ownership_marker = null
		if owned.is_empty():
			return
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		for id: String in owned:
			if owned[id] != GameSession.PLAYER:
				continue
			var tile := _tiles_by_id[id]
			for index: int in range(_map.edge_offsets().size()):
				var coord := tile.coord + _map.edge_offsets()[index]
				var neighbor_id := "tile_%d_%d" % [coord.x, coord.y]
				if owned.get(neighbor_id) != GameSession.PLAYER:
					_append_edge_band(tool, tile, tile.surface.edges[index], Vector2(1.0, 0.928), 0.012)
		var mesh := tool.commit()
		if mesh != null:
			_ownership_marker = _add_overlay("CivilizationBorder", mesh, Color("347de6"))


func _replace_markers(old: MeshInstance3D, ids: PackedStringArray, marker_name: String, color: Color) -> MeshInstance3D:
	if is_instance_valid(old):
		old.free()
	if ids.is_empty():
		return null
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var inked := _custom_tile_art and marker_name != "SettlementCandidates"
	var rings := PackedFloat32Array([1.0, 0.91, 0.76, 0.69]) if inked else PackedFloat32Array([1.0, 0.77])
	for id: String in ids:
		var tile := _tiles_by_id[id]
		if marker_name == "SettlementCandidates":
			_append_outline(tool, tile, Vector2(0.85, 0.81), 0.023)
			continue
		var center := _map.world_position(tile.coord)
		var origin := Vector2(center.x, center.z)
		var corners := [Vector2(0.0, -0.36), Vector2(0.31, 0.0), Vector2(0.0, 0.36), Vector2(-0.31, 0.0)]
		for index: int in range(corners.size()):
			var a: Vector2 = corners[index]
			var b: Vector2 = corners[(index + 1) % corners.size()]
			for ring: int in range(rings.size() - 1):
				if inked:
					tool.set_color(color if ring == 1 else Color("243743"))
				SurfaceOverlay.append(tool, tile.surface, PackedVector2Array([
					origin + a * rings[ring], origin + b * rings[ring],
					origin + b * rings[ring + 1], origin + a * rings[ring + 1],
				]), 0.026)
	return _add_overlay(marker_name, tool.commit(), Color.WHITE if inked else color, inked)


func _add_overlay(marker_name: String, mesh: ArrayMesh, color: Color, vertex_colors: bool = false) -> MeshInstance3D:
	var marker := MeshInstance3D.new()
	marker.name = marker_name
	marker.mesh = mesh
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	material.vertex_color_use_as_albedo = vertex_colors
	marker.material_override = material
	marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(marker, false, Node.INTERNAL_MODE_BACK)
	return marker


func set_piece_clearances(footprints: Dictionary) -> void:
	for id: String in _covered_ids:
		_cover_scenery(id, [])
	_covered_ids.clear()
	for id: String in footprints:
		_covered_ids.append(id)
		_cover_scenery(id, footprints[id])


func _cover_scenery(id: String, footprints: Array) -> void:
	var scenery := _tile_roots_by_id[id].get_node_or_null("Scenery")
	if scenery == null:
		return
	for prop: MeshInstance3D in scenery.get_children():
		prop.visible = true
		var bounds := prop.global_transform * prop.get_aabb()
		var rect := Rect2(Vector2(bounds.position.x, bounds.position.z), Vector2(bounds.size.x, bounds.size.z))
		for footprint: Rect2 in footprints:
			if rect.intersects(footprint):
				prop.hide()
				break


func tile_by_id(id: String) -> MapTile:
	return _tiles_by_id.get(id) as MapTile


func pick(camera: Camera3D, screen_position: Vector2) -> MapTile:
	if camera == null or not camera.is_inside_tree():
		return null

	var query := PhysicsRayQueryParameters3D.new()
	query.collision_mask = TILE_PICKING_LAYER
	query.collide_with_areas = false
	query.collide_with_bodies = true
	var space := camera.get_world_3d().direct_space_state
	# A ray through a triangle vertex can miss all incident faces at float precision.
	for offset: Vector2 in [Vector2.ZERO, Vector2(0.16, 0.12), Vector2(-0.16, -0.12)]:
		var point := screen_position + offset
		query.from = camera.project_ray_origin(point)
		query.to = query.from + camera.project_ray_normal(point) * 500.0
		var hit := space.intersect_ray(query)
		var collider := hit.get("collider") as CollisionObject3D
		if collider != null and collider.has_meta(&"tile_id"):
			var id := str(collider.get_meta(&"tile_id"))
			if _tile_roots_by_id[id].visible:
				return _tiles_by_id[id]
	return null


func set_highlights(hovered_id: String, selected_id: String) -> void:
	if hovered_id == selected_id:
		hovered_id = ""
	if hovered_id != _hovered_id:
		_set_marker(_hovered_id, "Hover", false)
		_set_marker(hovered_id, "Hover", true)
		_hovered_id = hovered_id
	if selected_id != _selected_id:
		_set_marker(_selected_id, "Selection", false)
		_set_marker(selected_id, "Selection", true)
		_selected_id = selected_id


func _set_marker(id: String, marker_name: String, active: bool) -> void:
	if not _tile_roots_by_id.has(id):
		return
	var highlights := _tile_roots_by_id[id].get_node("Highlights")
	var marker := highlights.get_node_or_null(marker_name) as MeshInstance3D
	if marker == null and active:
		var tile := _tiles_by_id[id]
		var selected := marker_name == "Selection"
		var bands := [Vector2(0.99, 0.945), Vector2(0.87, 0.84)] if selected else [Vector2(0.98, 0.94)]
		if _custom_tile_art:
			bands = [Vector2(0.75, 0.71), Vector2(0.665, 0.64)] if selected else [Vector2(0.75, 0.708)]
		marker = MeshInstance3D.new()
		marker.name = marker_name
		marker.mesh = _outline_mesh(tile, bands)
		marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.albedo_color = Color("fff1c7") if selected else Color("f6d987")
		marker.material_override = material
		highlights.add_child(marker)
	if marker != null:
		marker.visible = active


func _outline_mesh(tile: MapTile, bands: Array) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for band: Vector2 in bands:
		_append_outline(tool, tile, band, HIGHLIGHT_LIFT)
	return tool.commit()


func _append_outline(tool: SurfaceTool, tile: MapTile, band: Vector2, lift: float) -> void:
	for edge: PackedVector3Array in tile.surface.edges:
		_append_edge_band(tool, tile, edge, band, lift)


func _append_edge_band(tool: SurfaceTool, tile: MapTile, edge: PackedVector3Array, band: Vector2, lift: float) -> void:
	var center := _map.world_position(tile.coord)
	var origin := Vector2(center.x, center.z)
	var a := Vector2(edge[0].x, edge[0].z)
	var b := Vector2(edge[-1].x, edge[-1].z)
	SurfaceOverlay.append(tool, tile.surface, PackedVector2Array([
		origin.lerp(a, band.x), origin.lerp(b, band.x),
		origin.lerp(b, band.y), origin.lerp(a, band.y),
	]), lift)


func _build_tile(tile: MapTile, map: MapData, show_scenery: bool, tile_art: Callable) -> Node3D:
	var tile_root := Node3D.new()
	tile_root.name = "Tile_q%d_r%d" % [tile.coord.x, tile.coord.y]

	var ground := MeshInstance3D.new()
	ground.name = "TileMesh"
	ground.mesh = tile_art.call(tile, map) if _custom_tile_art else _terrain_mesh(tile, map)
	tile_root.add_child(ground)

	var pick_body := StaticBody3D.new()
	pick_body.name = "PickBody"
	pick_body.collision_layer = TILE_PICKING_LAYER
	pick_body.collision_mask = 0
	pick_body.set_meta(&"tile_id", tile.id)
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(tile.surface.faces)
	var collision := CollisionShape3D.new()
	collision.name = "PickShape"
	collision.shape = shape
	pick_body.add_child(collision)
	tile_root.add_child(pick_body)

	if show_scenery:
		var scenery_seed := _decoration_seed(0 if map.generator_version == ExpeditionRules.BOARD_VERSION else map.seed, tile.coord)
		tile_root.add_child(TerrainScenery.build_for_tile(tile, scenery_seed, map.depth_zone(tile.coord), map.world_position(tile.coord)))
	if map.generator_version == ExpeditionRules.BOARD_VERSION and tile.terrain_id == &"ruins":
		_add_discovery_site(tile_root, tile, map)
	var highlights := Node3D.new()
	highlights.name = "Highlights"
	tile_root.add_child(highlights)
	return tile_root


func _add_discovery_site(tile_root: Node3D, tile: MapTile, map: MapData) -> void:
	var site := Node3D.new()
	site.name = "DiscoverySite"
	var center := map.world_position(tile.coord) + Vector3(0.43, 0.0, -0.36)
	center.y = map.height_at(Vector2(center.x, center.z))
	site.position = center
	tile_root.add_child(site)
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color("63505c")
	var paper := StandardMaterial3D.new()
	paper.albedo_color = Color("dcb98b")
	var back := StandardMaterial3D.new()
	back.albedo_color = Color("684361")
	_gateway_box(site, Vector3(0.36, 0.16, 0.38), Vector3(0, 0.08, 0), stone)
	var deck := Node3D.new()
	deck.name = "Deck"
	site.add_child(deck)
	for index: int in range(4):
		var card := _gateway_box(deck, Vector3(0.21, 0.016, 0.30),
			Vector3(0.0, 0.167 + index * 0.018, 0.0), paper)
		card.rotation.y = index * 0.11
	_gateway_box(deck, Vector3(0.195, 0.006, 0.28), Vector3(0, 0.231, 0), back).rotation.y = 0.33
	var revealed := Node3D.new()
	revealed.name = "RevealedCard"
	revealed.position.y = 0.172
	revealed.hide()
	site.add_child(revealed)
	_gateway_box(revealed, Vector3(0.21, 0.016, 0.30), Vector3.ZERO, paper)
	_gateway_box(revealed, Vector3(0.15, 0.002, 0.23), Vector3(0, 0.009, 0), back)
	_gateway_box(revealed, Vector3(0.19, 0.002, 0.28), Vector3(0, -0.009, 0), back)
	var glyph := Label3D.new()
	glyph.name = "SiteMarker"
	glyph.position.y = 0.49
	glyph.text = "?"
	glyph.font_size = 42
	glyph.pixel_size = 0.007
	glyph.modulate = Color("f5c98d")
	glyph.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	site.add_child(glyph)


func show_discovery_sites(searched: Dictionary) -> void:
	for id: String in _tile_roots_by_id:
		var site := _tile_roots_by_id[id].get_node_or_null("DiscoverySite")
		if site == null:
			continue
		var open := not searched.has(id)
		(site.get_node("Deck") as Node3D).visible = open
		(site.get_node("SiteMarker") as Label3D).visible = open
		(site.get_node("RevealedCard") as Node3D).visible = not open


func play_discovery_flip(id: String) -> void:
	if not _tile_roots_by_id.has(id):
		return
	var face := _tile_roots_by_id[id].get_node_or_null("DiscoverySite/RevealedCard") as Node3D
	if face == null:
		return
	face.rotation.x = PI
	face.position.y = 0.23
	var flip := face.create_tween().set_trans(Tween.TRANS_SINE)
	flip.tween_property(face, "rotation:x", PI * 0.5, 0.16)
	flip.parallel().tween_property(face, "position:y", 0.42, 0.16)
	flip.tween_property(face, "rotation:x", 0.0, 0.22)
	flip.parallel().tween_property(face, "position:y", 0.172, 0.22)


func _terrain_mesh(tile: MapTile, map: MapData) -> ArrayMesh:
	var top := SurfaceTool.new()
	top.begin(Mesh.PRIMITIVE_TRIANGLES)
	top.set_smooth_group(-1)
	top.set_material(_ground_material)
	var color: Color = TERRAIN_COLORS[tile.terrain_id]
	var shore: Dictionary[Vector3, bool] = {}
	var mountain_neighbors: Array[bool] = []
	for edge_index: int in range(_map.edge_offsets().size()):
		var neighbor := map.tiles_by_coord.get(tile.coord + _map.edge_offsets()[edge_index]) as MapTile
		mountain_neighbors.append(neighbor != null and neighbor.terrain_id == &"mountain")
		if tile.terrain_id == &"lake" and (neighbor == null or neighbor.terrain_id != &"lake"):
			for point: Vector3 in tile.surface.edges[edge_index]:
				shore[point] = true

	var zone := map.depth_zone(tile.coord)
	var faces := tile.surface.faces
	for index: int in range(0, faces.size(), 3):
		var face_color := color
		var a := faces[index]
		var b := faces[index + 1]
		var c := faces[index + 2]
		var lowest := minf(_profile_height(a, map, zone), minf(_profile_height(b, map, zone), _profile_height(c, map, zone)))
		var highest := maxf(_profile_height(a, map, zone), maxf(_profile_height(b, map, zone), _profile_height(c, map, zone)))
		if tile.terrain_id == &"mountain":
			if lowest >= TerrainSurface.MOUNTAIN_HEIGHT - 0.0001:
				face_color = Color("827980")
			elif highest > 0.0:
				face_color = Color("756b73")
			else:
				@warning_ignore("integer_division")
				var sector := index / (3 * TerrainSurface.SUBDIVISIONS * TerrainSurface.SUBDIVISIONS)
				face_color = Color("6e6671") if mountain_neighbors[sector] else Color("605b64")
		elif tile.terrain_id == &"mineral_deposit":
			if highest < TerrainSurface.QUARRY_BENCH:
				face_color = Color("50415f")
			elif is_equal_approx(highest, lowest):
				face_color = Color("877590")
			else:
				face_color = Color("70617b")
		if tile.terrain_id != &"lake":
			var shade := sin(float(index) * 2.71 + float(tile.coord.x - tile.coord.y))
			face_color = face_color.darkened(0.055 * (shade + 1.0))
		if map.cave != null:
			face_color = face_color.lerp(CaveView.REGION_TINTS[map.cave.regions[tile.coord]], 0.42).darkened(0.12)
		for corner: int in range(3):
			var point := faces[index + corner]
			var vertex_color := Color("4b8d94") if shore.has(point) else face_color
			if map.cave != null:
				vertex_color = vertex_color.lerp(Color("24202c"), smoothstep(0.48, 1.78, -point.y))
			if map.surface_to_depth:
				match zone:
					MapData.DepthZone.SURFACE:
						vertex_color = vertex_color.lerp(SURFACE_COLORS[tile.terrain_id], 0.82)
					MapData.DepthZone.ENTRANCE:
						vertex_color = vertex_color.lerp(Color("998064"), 0.38)
					MapData.DepthZone.TWILIGHT:
						vertex_color = vertex_color.lerp(Color("647895"), 0.37)
					MapData.DepthZone.DEEP:
						vertex_color = vertex_color.lerp(Color("4c355d"), 0.32).darkened(0.21)
			top.set_color(vertex_color)
			top.add_vertex(point)
	top.generate_normals()
	var mesh := top.commit()

	var skirt := SurfaceTool.new()
	skirt.begin(Mesh.PRIMITIVE_TRIANGLES)
	skirt.set_smooth_group(-1)
	skirt.set_material(_soil_material)
	var base_height := -2.25 if map.cave != null or map.surface_to_depth else SKIRT_BASE
	var has_skirt := false
	for index: int in range(_map.edge_offsets().size()):
		var neighbor := map.tiles_by_coord.get(tile.coord + _map.edge_offsets()[index]) as MapTile
		var lower_edge := PackedVector3Array()
		if neighbor != null:
			if zone != MapData.DepthZone.SURFACE or map.depth_zone(neighbor.coord) == zone:
				continue
			var opposite := (index + (_map.edge_offsets().size() >> 1)) % _map.edge_offsets().size()
			lower_edge = neighbor.surface.edges[opposite]
		has_skirt = true
		var edge := tile.surface.edges[index]
		for segment: int in range(edge.size() - 1):
			var a := edge[segment]
			var b := edge[segment + 1]
			var base_a := Vector3(a.x, base_height, a.z)
			var base_b := Vector3(b.x, base_height, b.z)
			if not lower_edge.is_empty():
				base_a = lower_edge[-1 - segment]
				base_b = lower_edge[-2 - segment]
			for vertex: Vector3 in [base_a, b, a, base_a, base_b, b]:
				skirt.add_vertex(vertex)
	if has_skirt:
		skirt.generate_normals()
		skirt.commit(mesh)
	return mesh


func _profile_height(point: Vector3, map: MapData, zone: MapData.DepthZone) -> float:
	return point.y - TerrainSurface.depth_offset(map, point.z, zone) if map.surface_to_depth else point.y


func _clear_board() -> void:
	for marker: MeshInstance3D in [_territory_borders, _start_markers, _destination_markers, _attack_markers, _ownership_marker]:
		if is_instance_valid(marker):
			marker.free()
	_start_markers = null
	_territory_borders = null
	_destination_markers = null
	_ownership_marker = null
	_start_ids.clear()
	_destination_ids.clear()
	_attack_ids.clear()
	_attack_markers = null
	_owned = {}
	_covered_ids.clear()
	for child: Node in get_children(true):
		remove_child(child)
		child.free()
	_tiles_by_id.clear()
	_tile_roots_by_id.clear()
	_hovered_id = ""
	_selected_id = ""


func _decoration_seed(map_seed: int, coord: Vector2i) -> int:
	if _map.dimensions != Vector2i.ZERO:
		return map_seed * MapGenerator.MAX_TILES + coord.x * _map.dimensions.y + coord.y + 1
	var radius := HexCoordinates.BOARD_RADIUS
	var diameter := 2 * radius + 1
	var coordinate_slot := (coord.x + radius) * diameter + coord.y + radius
	return map_seed * diameter * diameter + coordinate_slot + 1
