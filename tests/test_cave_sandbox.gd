extends SceneTree

const SANDBOX := preload("res://game/presentation/main.tscn")

var _failures: int
var _sandbox: MapSandbox
var _viewport: Viewport
var _capture_dir := OS.get_environment("AOC_CAVE_CAPTURE_DIR")


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_viewport = root
	if not _capture_dir.is_empty() and DisplayServer.get_name() != "headless":
		root.size = Vector2i(160, 90)
		var capture := SubViewport.new()
		capture.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		capture.size_2d_override_stretch = true
		root.add_child(capture)
		_viewport = capture
	_sandbox = SANDBOX.instantiate() as MapSandbox
	_sandbox.square_tiles = false
	_sandbox.expedition_mode = false
	_viewport.add_child(_sandbox)
	_check_random_board()
	for size: Vector2i in [Vector2i(1152, 720), Vector2i(1920, 1080)]:
		if _viewport is SubViewport:
			_viewport.size = size
			_viewport.size_2d_override = Vector2i(roundi(720.0 * size.x / size.y), 720)
		else:
			root.size = size
		await _settle()
		await _check_view(size)

	var first_terrain := _sandbox._map.tiles.map(func(tile: MapTile) -> StringName: return tile.terrain_id)
	var old_gateways := _sandbox.board.get_node("ProspectorGateways")
	_sandbox._generate(2)
	_expect(not is_instance_valid(old_gateways), "regenerating clears old gateways and boundary walls")
	_check_random_board()
	var second_terrain := _sandbox._map.tiles.map(func(tile: MapTile) -> StringName: return tile.terrain_id)
	_expect(first_terrain != second_terrain, "a different seed changes the terrain inside the cave")
	var tile_count := _sandbox.hud.get_node("%TileCount") as OptionButton
	tile_count.select(tile_count.get_item_index(2))
	var generate := _sandbox.hud.get_node("%GenerateButton") as Button
	generate.pressed.emit()
	await _settle()
	_expect(_sandbox._map.tiles.size() == 19, "Generate applies the selected count with the same seed")
	_expect(not _sandbox._session.eligible_starts().is_empty(), "19-tile board has a valid settlement site")
	await _capture("19-tiles")

	var square := _sandbox.hud.get_node("%SquareTiles") as CheckButton
	square.button_pressed = true
	var width := _sandbox.hud.get_node("%Width") as LineEdit
	var length := _sandbox.hud.get_node("%Length") as LineEdit
	width.text = "5"
	length.text = "8"
	generate.pressed.emit()
	await _settle()
	var rectangle := _sandbox._map
	_expect(rectangle.dimensions == Vector2i(5, 8) and rectangle.tiles.size() == 40,
		"width and length generate a 5 by 8 board")
	var starts := _sandbox._session.eligible_starts()
	for candidate: MapTile in rectangle.tiles:
		_expect((rectangle.depth_zone(candidate.coord) == MapData.DepthZone.SURFACE) == (candidate.coord.y == 0),
			"exactly the first row is Surface on the 8-row board")
		_expect((candidate.id in starts) == (candidate.coord.y == 0), "founding stays on the grassy shelf")
		if candidate.coord.y == 0:
			_expect(candidate.terrain_id in [&"farmland", &"orchard"], "grass shelf uses surface food terrain")
	var coord := Vector2i(2, 3)
	_expect(rectangle.neighbors(coord).size() == 4 and Vector2i(3, 4) not in rectangle.neighbors(coord),
		"square tiles use edge adjacency")
	var tile := rectangle.tiles_by_coord[coord]
	var point := rectangle.world_position(coord)
	point.y = tile.surface.center_height
	var camera := _sandbox.rig.camera
	_expect(_sandbox.board.pick(camera, camera.unproject_position(point)) == tile, "square tiles can be selected")
	await _capture("5-by-8")

	square.button_pressed = false
	width.text = "15"
	length.text = "4"
	generate.pressed.emit()
	await _settle()
	var hex_map := _sandbox._map
	_expect(not hex_map.square_tiles and hex_map.dimensions == Vector2i(15, 4)
		and hex_map.tiles.size() == 60, "typed dimensions also generate hex boards")
	_expect(hex_map.neighbors(Vector2i(2, 2)).size() == 6, "custom hexes use six shared edges")
	var hex_tile := hex_map.tiles_by_coord[Vector2i(2, 2)]
	var hex_point := hex_map.world_position(hex_tile.coord)
	hex_point.y = hex_tile.surface.center_height
	_expect(_sandbox.board.pick(camera, camera.unproject_position(hex_point)) == hex_tile,
		"custom hex tiles can be selected")
	var zone_names := ["Surface", "Entrance Zone", "Twilight Zone", "Deep Zone"]
	for row: int in range(4):
		var zone_coord := Vector2i(2, row)
		_expect(hex_map.depth_zone(zone_coord) == row, "custom hex rows run from surface through all four depth bands")
		_sandbox._inspect_or_move(hex_map.tiles_by_coord[zone_coord])
		var details := _sandbox.hud.get_node("%TileDetails") as Label
		_expect(details.text.contains("Zone: " + zone_names[row]), "tile inspector names the selected depth band")
	await _capture("15-by-4-hex")
	width.text = "999999999999999999"
	generate.pressed.emit()
	_expect(_sandbox._map == hex_map and (_sandbox.hud.get_node("%SeedError") as Control).visible,
		"oversized input leaves the current board intact")

	_check_gateway_move(hex_map)
	if _failures == 0:
		print("PASS: cave sandbox")
	quit(0 if _failures == 0 else 1)


func _check_gateway_move(map: MapData) -> void:
	var session := GameSession.new(map, 2)
	for entrance: Vector2i in map.gateways:
		if map.depth_zone(entrance) != MapData.DepthZone.SURFACE:
			continue
		var from := map.tiles_by_coord[entrance]
		var to := map.tiles_by_coord[map.gateways[entrance]]
		var found := session.submit({"kind": &"found", "actor": GameSession.PLAYER,
			"tile": from.id, "revision": session.snapshot().revision})
		_expect(found.accepted, "the surface gateway is accessible from a founding site")
		for neighbor: Vector2i in map.neighbors(entrance):
			if neighbor == to.coord or map.depth_zone(neighbor) == MapData.DepthZone.SURFACE:
				continue
			var blocked := map.tiles_by_coord[neighbor]
			if TerrainRegistry.get_definition(blocked.terrain_id).traversable:
				var before := session.snapshot()
				var rejected := session.submit({"kind": &"move", "actor": GameSession.PLAYER,
					"tile": blocked.id, "revision": before.revision})
				_expect(not rejected.accepted and rejected.reason == &"requires_gateway"
					and session.snapshot() == before, "a non-gateway crossing leaves the session intact")
		var result := session.submit({"kind": &"move", "actor": GameSession.PLAYER,
			"tile": to.id, "revision": session.snapshot().revision})
		_expect(result.accepted and session.snapshot().army_tile == to.id, "move through a gateway into the cave")
		return
	_expect(false, "custom hex has a surface gateway")


func _check_random_board() -> void:
	var map := _sandbox._map
	_expect(map.cave == null and map.generator_version == MapGenerator.GATEWAY_VERSION
		and map.tiles.size() == 127, "sandbox uses the standard seeded hex board")
	_expect(not _sandbox.cave_view._shell.is_empty(), "the surrounding cave is rendered independently")


func _check_view(size: Vector2i) -> void:
	var rig := _sandbox.rig
	var camera := rig.camera
	var view := _sandbox.cave_view
	var start_tile := _sandbox.board.tile_by_id(_sandbox._session.eligible_starts()[0])
	var label := "%dx%d" % [size.x, size.y]
	_key(KEY_HOME)
	var overview := camera.position.z
	_key(KEY_EQUAL)
	_expect(is_equal_approx(camera.position.z, overview), "keyboard zoom starts without snapping")
	rig._zoom_tween.custom_step(StrategyCamera.ZOOM_TRANSITION_SECONDS * 0.4)
	_expect(camera.position.z < overview and camera.position.z > overview / 1.14,
		"camera passes through intermediate distances")
	_key(KEY_EQUAL)
	await _finish_zoom()
	_expect(is_equal_approx(camera.position.z, overview / pow(1.14, 2)), "rapid zoom steps accumulate")
	_key(KEY_MINUS)
	_key(KEY_KP_SUBTRACT)
	await _finish_zoom()
	_expect(is_equal_approx(camera.position.z, overview), "minus and keypad minus reverse the zoom")
	_key(KEY_PLUS, true)
	await _finish_zoom()
	_expect(is_equal_approx(camera.position.z, overview / 1.14), "shift plus zooms in")
	_key(KEY_MINUS)
	_key(KEY_HOME)
	await _finish_zoom()
	_expect(is_equal_approx(camera.position.z, overview), "Home cancels pending zoom")
	var input := _sandbox.hud.get_node("%SeedInput") as LineEdit
	input.grab_focus()
	_key(KEY_KP_ADD)
	await _finish_zoom()
	_expect(is_equal_approx(camera.position.z, overview), "zoom ignores keys while editing seed")
	input.release_focus()

	var saw_cutaway := false
	for index: int in range(8):
		rig.rotate_with_keys(1.0, 0.6)
		var hidden := await _check_cutaway(view, rig)
		saw_cutaway = saw_cutaway or hidden
		if index in [1, 5]:
			await _capture(label + "-overview-" + str(index))
	_expect(saw_cutaway, "orbit fades rock when it crosses the viewing path")
	_key(KEY_HOME)
	var center := HexCoordinates.world_position(start_tile.coord)
	center.y = start_tile.surface.center_height
	rig.focus_play(center)
	for index: int in range(16):
		_key(KEY_KP_ADD)
	await _finish_zoom()
	_expect(is_equal_approx(camera.position.z, StrategyCamera.MIN_ZOOM) and camera.global_position.y < 5.6,
		"keypad zoom enters the shell and stops in a close strategy view")
	for index: int in range(8):
		rig.rotate_with_keys(1.0, 0.6)
		await _check_cutaway(view, rig)
		var picked := _sandbox.board.pick(camera, camera.unproject_position(center))
		_expect(picked == start_tile, "nearby shell cannot intercept a tile pick")
		if index in [1, 5]:
			await _capture(label + "-close-" + str(index))
	_key(KEY_HOME)
	_expect(is_equal_approx(camera.position.z, overview) and rig.position.is_zero_approx(),
		"Home restores the overview")


func _check_cutaway(view: CaveView, rig: StrategyCamera) -> bool:
	await _settle()
	view.update_cutaway(rig.camera, rig.position, 0.03)
	view.update_cutaway(rig.camera, rig.position, 0.25)
	var solid := 0
	var hidden := 0
	for section: MeshInstance3D in view._shell:
		solid += int(section.visible)
		hidden += int(not section.visible)
	_expect(solid > 0, "cutaway keeps some shell visible")
	return hidden > 0


func _capture(label: String) -> void:
	if _capture_dir.is_empty() or DisplayServer.get_name() == "headless":
		return
	_sandbox.cave_view.update_cutaway(_sandbox.rig.camera, _sandbox.rig.position, 0.25)
	await process_frame
	RenderingServer.force_draw(false)
	var screenshot := _viewport.get_texture().get_image()
	_expect(screenshot.save_png(_capture_dir.path_join(label + ".png")) == OK, "save cave capture")
	await process_frame


func _finish_zoom() -> void:
	await create_timer(StrategyCamera.ZOOM_TRANSITION_SECONDS + 0.08).timeout


func _settle() -> void:
	await process_frame
	await physics_frame
	await process_frame


func _key(key: Key, shift: bool = false) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.shift_pressed = shift
	event.pressed = true
	_viewport.push_input(event, true)
	event = event.duplicate()
	event.pressed = false
	_viewport.push_input(event, true)


func _expect(condition: bool, description: String) -> void:
	if not condition:
		_failures += 1
		printerr("FAIL: ", description)
