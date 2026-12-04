extends SceneTree

const SANDBOX: PackedScene = preload("res://game/presentation/main.tscn")

var _failures: int = 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(1152, 720)
	var sandbox := SANDBOX.instantiate() as MapSandbox
	sandbox.underground = false
	sandbox.surface_to_depth = false
	sandbox.remnant_civilization_count = 0
	sandbox.square_tiles = false
	sandbox.expedition_mode = false
	root.add_child(sandbox)
	await _settle()
	var board := sandbox.board
	var rig := sandbox.rig
	var hud := sandbox.hud
	var seed_input := hud.get_node("%SeedInput") as LineEdit
	var generate := hud.get_node("%GenerateButton") as Button
	var random_seed := hud.get_node("%RandomSeedButton") as Button
	var reset_camera := hud.get_node("%ResetCameraButton") as Button
	var seed_error := hud.get_node("%SeedError") as Label
	var details := hud.get_node("%TileDetails") as Control
	var map_info := hud.get_node("%MapInfo") as Label
	var inspector := hud.get_node("%InspectorPanel") as Control
	var seed_toggle := hud.get_node("%SeedToggle") as Button
	var seed_section := hud.get_node("%SeedSection") as Control

	_expect(not inspector.visible, "tile card starts hidden")
	_expect(seed_toggle.text == "^" and (hud.get_node("%HudPanel") as Control).is_ancestor_of(seed_toggle),
		"seed caret lives in the seed panel")
	_expect(ProjectSettings.get_setting("physics/3d/physics_engine") == "Jolt Physics",
		"project explicitly selects Jolt")
	_expect(seed_input.text == "1", "seed 1 at startup")
	_expect(map_info.text.contains(str(MapGenerator.generate(1).generator_version)), "version displayed")
	var initial_decoration := _scenery_transforms(board)
	var overview := rig.camera.global_transform
	var initial_map := MapGenerator.generate(1)
	_check_picks(sandbox, initial_map)
	await _check_inspector(sandbox, initial_map, details)

	var center := rig.camera.unproject_position(Vector3(0.0, initial_map.tiles_by_coord[Vector2i.ZERO].surface.center_height, 0.0))
	_click(center)
	await _settle()
	var selection := _control_text(details)
	_expect(selection.contains("(0, 0)"), "board click shows coordinates")
	_expect(inspector.visible and not inspector.get_global_rect().has_point(center), "card opens beside the tile")
	var card_position := inspector.position
	rig.pan(Vector2.RIGHT, 0.07)
	await _settle()
	_expect(inspector.position != card_position and _control_text(details) == selection, "card follows the selected tile during camera pan")
	rig.frame_board()
	await _settle()
	_click(seed_toggle.get_global_rect().get_center())
	await _settle()
	_expect(not seed_section.visible and reset_camera.visible and inspector.visible, "seed toggle keeps view controls and tile card")
	_expect(seed_toggle.text == "v", "collapsed seed panel can be expanded")
	_click(seed_toggle.get_global_rect().get_center())
	await _settle()
	_expect(seed_section.visible and seed_input.text == "1", "show seed restores the same seed")
	var close_tile := hud.get_node("%CloseTileButton") as Button
	_click(close_tile.get_global_rect().get_center())
	await _settle()
	_expect(not inspector.visible, "close button dismisses the card")
	_click(center)
	await _settle()
	_check_grounded_scenery_and_outline(board, initial_map)
	_click(seed_input.get_global_rect().get_center())
	await _settle()
	_expect(root.gui_get_focus_owner() == seed_input, "seed field receives keyboard focus")
	_expect(_control_text(details) == selection, "UI clicks preserve selection")
	var before_panel_scroll := rig.camera.position.z
	_click(seed_input.get_global_rect().get_center(), MOUSE_BUTTON_WHEEL_UP)
	_expect(rig.camera.position.z == before_panel_scroll, "scrolling over the HUD preserves camera zoom")

	var first_tile := board.get_child(0)
	for invalid: String in ["", "-1", "2147483648", "9999999999999999999999", "3.5", "abc"]:
		seed_input.text = invalid
		seed_input.text_submitted.emit(invalid)
		_expect(seed_error.visible and not seed_error.text.is_empty(), "invalid seed explained: " + invalid)
		_expect(board.get_child(0) == first_tile, "invalid seed preserves board")
		_expect(_control_text(details) == selection, "invalid seed preserves selection")
		_expect(rig.camera.global_transform == overview, "invalid seed preserves camera")

	random_seed.pressed.emit()
	_expect(seed_input.text.is_valid_int() and int(seed_input.text) >= 0
		and int(seed_input.text) <= 2147483647, "Random Seed fills a valid value")
	_expect(board.get_child(0) == first_tile, "Random Seed preserves the map until Generate")
	seed_input.release_focus()

	_send_button(center, MOUSE_BUTTON_RIGHT, true)
	var motion := InputEventMouseMotion.new()
	motion.position = center + Vector2(160.0, -30.0)
	motion.relative = Vector2(160.0, -30.0)
	motion.button_mask = MOUSE_BUTTON_MASK_RIGHT
	root.push_input(motion, true)
	_send_button(motion.position, MOUSE_BUTTON_RIGHT, false)
	_expect(rig.camera.global_transform != overview, "right drag orbits")
	var before_zoom := rig.camera.position.z
	_click(center, MOUSE_BUTTON_WHEEL_UP)
	_expect(rig.camera.position.z < before_zoom, "wheel zooms")
	var before_pan := rig.position
	Input.action_press(&"pan_right")
	await process_frame
	await process_frame
	Input.action_release(&"pan_right")
	_expect(rig.position != before_pan, "pan action moves camera")
	await _check_camera_modes(sandbox, initial_map, details)

	var camera_transform := rig.camera.global_transform
	for seed: int in [0, 2147483647, 93, 7, 1]:
		seed_input.text = str(seed)
		_click(generate.get_global_rect().get_center())
		await _settle()
		_expect(map_info.text.begins_with("Seed %d " % seed), "Generate applies seed %d" % seed)
		_expect(board.get_child_count() == 127, "regeneration retains exactly 127 tiles")
		_expect(rig.camera.global_transform == camera_transform, "regeneration preserves camera")
		_expect(_control_text(details) != selection, "regeneration clears selection")
	_expect(_scenery_transforms(board) == initial_decoration and not initial_decoration.is_empty(),
		"same-seed regeneration reproduces scenery transforms")

	reset_camera.pressed.emit()
	_expect(rig.camera.global_transform.is_equal_approx(overview), "Reset Camera restores overview")
	rig.orbit(Vector2(350.0, 1000.0))
	var home_key := InputEventKey.new()
	home_key.keycode = KEY_HOME
	home_key.pressed = true
	root.push_input(home_key, true)
	_expect(rig.camera.global_transform.is_equal_approx(overview), "Home restores overview")
	rig.zoom(-100.0)
	_expect(rig.camera.position.z >= StrategyCamera.MIN_ZOOM - 0.0001 and rig.camera.global_position.y > initial_map.bounds.end.y,
		"zoom in maintains terrain clearance")
	rig.pan(Vector2.RIGHT, 100.0)
	_expect(is_equal_approx(rig.position.length(), StrategyCamera.PAN_LIMIT), "pan is clamped")
	rig.frame_board()
	for viewport_size: Vector2i in [Vector2i(1152, 720), Vector2i(1920, 1080)]:
		root.size = viewport_size
		await _settle()
		var panel := hud.get_node("%HudPanel") as Control
		var command_bar := hud.get_node("%CommandBar") as Control
		_expect(root.get_visible_rect().encloses(panel.get_global_rect()), "HUD fits %s" % viewport_size)
		_expect(root.get_visible_rect().encloses(command_bar.get_global_rect())
			and hud.blocks_board_at(command_bar.get_global_rect().get_center()), "command bar fits and captures input")
		_expect(not hud.blocks_board_at(root.get_visible_rect().get_center()), "board center remains interactive")
		rig.frame_board()
		_click(rig.camera.unproject_position(Vector3(0.0, initial_map.tiles_by_coord[Vector2i.ZERO].surface.center_height, 0.0)))
		await _settle()
		_expect(inspector.visible and root.get_visible_rect().encloses(inspector.get_global_rect()), "tile card fits %s" % viewport_size)
		_click(close_tile.get_global_rect().get_center())
		_check_framing(rig.camera, initial_map, command_bar.get_global_rect().end.y)
		rig.toggle_top_down()
		rig.frame_board()
		_check_framing(rig.camera, initial_map, command_bar.get_global_rect().end.y)
		rig.toggle_top_down()

	if _failures == 0:
		print("PASS: sandbox integration")
	quit(0 if _failures == 0 else 1)


func _check_picks(sandbox: MapSandbox, map: MapData, minimum_visible: int = 90) -> void:
	var board := sandbox.board
	_expect(board.get_child_count() == 127, "127 rendered tile roots")
	for tile_node: Node in board.get_children():
		_expect(tile_node.find_children("*", "MeshInstance3D", true, false).size() > 0, "tile has mesh")
		_expect(tile_node.find_children("*", "CollisionShape3D", true, false).size() == 1, "one collider per tile")
	var space := sandbox.board.get_world_3d().direct_space_state
	var camera := sandbox.rig.camera
	var visible_centers := 0
	for tile: MapTile in map.tiles:
		var faces := tile.surface.faces
		var sample := (faces[0] + faces[1] + faces[2]) / 3.0
		var query := PhysicsRayQueryParameters3D.create(
			sample + Vector3.UP * 4.0, sample - Vector3.UP * 4.0, HexBoard.TILE_PICKING_LAYER)
		var hit := space.intersect_ray(query)
		_expect(not hit.is_empty(), "vertical ray hits " + tile.id)
		if not hit.is_empty():
			var collision_point: Vector3 = hit.position
			_expect(absf(collision_point.y - map.height_at(Vector2(sample.x, sample.z))) < 0.001,
				"collision and interpolation agree")
			_expect(hit.collider.get_meta(&"tile_id") == tile.id, "collision retains tile ID")

		var screen := camera.unproject_position(sample)
		query.from = camera.project_ray_origin(screen)
		query.to = query.from + camera.project_ray_normal(screen) * 80.0
		hit = space.intersect_ray(query)
		if not hit.is_empty() and hit.position.distance_to(query.from) < sample.distance_to(query.from) - 0.002:
			continue
		visible_centers += 1
		var picked := board.pick(camera, screen)
		_expect(picked != null and picked.id == tile.id and picked.terrain_id == tile.terrain_id,
			"unobstructed ray picks " + tile.id)
	_expect(visible_centers >= minimum_visible, "view has enough unobstructed samples (%d)" % visible_centers)


func _check_camera_modes(sandbox: MapSandbox, map: MapData, details: Control) -> void:
	var rig := sandbox.rig
	var pitch: Node3D = rig.get_node("Pitch")
	var initial_pitch := pitch.rotation.x
	var initial_yaw := rig.rotation.y
	var zoom := rig.camera.position.z
	var pan := rig.position
	var selection := _control_text(details)
	var tile := sandbox.board.get_child(0)

	var rotate_left := _physical_key(KEY_Q)
	var rotate_right := _physical_key(KEY_E)
	_expect(rotate_left.is_action_pressed(&"rotate_camera_left"), "Q is bound to rotate left")
	_expect(rotate_right.is_action_pressed(&"rotate_camera_right"), "E is bound to rotate right")
	Input.action_press(&"rotate_camera_left")
	await process_frame
	await process_frame
	Input.action_release(&"rotate_camera_left")
	_expect(rig.rotation.y > initial_yaw, "holding Q rotates left")
	var left_yaw := rig.rotation.y
	Input.action_press(&"rotate_camera_right")
	await process_frame
	await process_frame
	Input.action_release(&"rotate_camera_right")
	_expect(rig.rotation.y < left_yaw, "holding E rotates right")
	_expect(pitch.rotation.x == initial_pitch, "Q/E preserve pitch")

	var top_down_key := _physical_key(KEY_O)
	var yaw := rig.rotation.y
	root.push_input(top_down_key, true)
	_expect(is_equal_approx(pitch.rotation.x, initial_pitch), "O begins without snapping")
	await create_timer(StrategyCamera.VIEW_TRANSITION_SECONDS * 0.5).timeout
	var midway_pitch := pitch.rotation.x
	_expect(midway_pitch < initial_pitch and midway_pitch > -PI * 0.5, "O eases through an intermediate pitch")
	root.push_input(_physical_key(KEY_O), true)
	_expect(is_equal_approx(pitch.rotation.x, midway_pitch), "reversing O starts at the current pitch")
	await _wait_for_view_transition()
	_expect(is_equal_approx(pitch.rotation.x, initial_pitch), "reversal settles at the oblique pitch")
	root.push_input(_physical_key(KEY_O), true)
	await _wait_for_view_transition()
	_expect(is_equal_approx(pitch.rotation.x, -PI * 0.5), "O switches to directly overhead")
	rig.orbit(Vector2(0.0, 500.0))
	_expect(is_equal_approx(pitch.rotation.x, -PI * 0.5), "vertical drag preserves overhead view")
	_check_picks(sandbox, map, 127)
	top_down_key.echo = true
	root.push_input(top_down_key, true)
	_expect(is_equal_approx(pitch.rotation.x, -PI * 0.5), "holding O does not toggle repeatedly")
	root.push_input(_physical_key(KEY_O), true)
	await _wait_for_view_transition()
	_expect(is_equal_approx(pitch.rotation.x, initial_pitch), "O restores the previous oblique pitch")
	_expect(rig.rotation.y == yaw and rig.position == pan and rig.camera.position.z == zoom,
		"view toggle preserves heading, pan, and zoom")
	_expect(_control_text(details) == selection and sandbox.board.get_child(0) == tile,
		"camera controls preserve selection and board")


func _wait_for_view_transition() -> void:
	await create_timer(StrategyCamera.VIEW_TRANSITION_SECONDS + 0.10).timeout


func _check_framing(camera: Camera3D, map: MapData, top: float) -> void:
	var viewport := root.get_visible_rect()
	viewport.position.y += top
	viewport.size.y -= top
	for tile: MapTile in map.tiles:
		for vertex: Vector3 in tile.surface.faces:
			_expect(viewport.has_point(camera.unproject_position(vertex)), "framing includes " + tile.id)


func _physical_key(key: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.pressed = true
	return event


func _check_inspector(sandbox: MapSandbox, map: MapData, details: Control) -> void:
	var seen: Array[StringName] = []
	for tile: MapTile in map.tiles:
		if tile.terrain_id in seen:
			continue
		seen.append(tile.terrain_id)
		var center := HexCoordinates.world_position(tile.coord)
		center.y = tile.surface.center_height
		var screen := sandbox.rig.camera.unproject_position(center)
		if sandbox.hud.blocks_board_at(screen) or not _pick_matches(sandbox, screen, tile):
			seen.erase(tile.terrain_id)
			continue
		_click(sandbox.rig.camera.unproject_position(center))
		await _settle()
		var selection := _control_text(details)
		var definition := TerrainRegistry.get_definition(tile.terrain_id)
		_expect(selection.contains("(%d, %d)" % [tile.coord.x, tile.coord.y]),
			"inspector matches selected coordinates")
		_expect(selection.contains("Terrain: " + definition.display_name), "inspector matches selected terrain")
		_expect(selection.contains("Potential resource: " + definition.resource_category),
			"inspector matches resource")
		_expect(selection.contains("Elevation: %.2f" % tile.surface.center_height), "inspector matches center elevation")
		_expect(selection.contains("Traversable: Yes" if definition.traversable else "Traversable: No"),
			"inspector matches traversability")
	_expect(seen.size() == 7, "all seven terrain types can be inspected")


func _pick_matches(sandbox: MapSandbox, screen: Vector2, tile: MapTile) -> bool:
	var picked := sandbox.board.pick(sandbox.rig.camera, screen)
	return picked != null and picked.id == tile.id


func _check_grounded_scenery_and_outline(board: HexBoard, map: MapData) -> void:
	var selection := board.get_node("Tile_q0_r0/Highlights/Selection") as MeshInstance3D
	_check_draped_mesh(selection, map, 0.018)
	for root_node: Node in board.get_children():
		var scenery := root_node.get_node("Scenery")
		for prop: MeshInstance3D in scenery.get_children():
			if prop.name == &"GlowMossBeds":
				_check_draped_mesh(prop, map, 0.026)
			elif not String(prop.name).begins_with("MushroomCap"):
				var center := prop.global_position
				var ground := map.height_at(Vector2(center.x, center.z))
				var base := prop.to_global(Vector3(0.0, prop.get_aabb().position.y, 0.0))
				_expect(absf(base.y - ground) < 0.09, "prop base meets terrain")


func _check_draped_mesh(instance: MeshInstance3D, map: MapData, lift: float) -> void:
	_expect(instance != null and instance.mesh != null, "surface overlay exists")
	if instance == null or instance.mesh == null:
		return
	for vertex: Vector3 in instance.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		var point := instance.to_global(vertex)
		var ground := map.height_at(Vector2(point.x, point.z))
		_expect(absf(point.y - ground - lift) < 0.001, "overlay follows terrain")


func _scenery_transforms(board: HexBoard) -> Array[Transform3D]:
	var transforms: Array[Transform3D] = []
	for tile: Node in board.get_children():
		var scenery := tile.get_node_or_null("Scenery")
		if scenery == null:
			continue
		for prop: Node in scenery.find_children("*", "Node3D", true, false):
			transforms.append((prop as Node3D).transform)
	return transforms


func _control_text(control: Control) -> String:
	return str(control.get("text"))


func _settle() -> void:
	await process_frame
	await physics_frame
	await physics_frame
	await process_frame


func _click(position: Vector2, button: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	_send_button(position, button, true)
	_send_button(position, button, false)


func _send_button(position: Vector2, button: MouseButton, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.position = position
	event.global_position = position
	event.button_index = button
	event.factor = 1.0
	event.pressed = pressed
	root.push_input(event, true)


func _expect(condition: bool, description: String) -> void:
	if not condition:
		_failures += 1
		print("FAIL: " + description)
