extends SceneTree

const SANDBOX := preload("res://game/presentation/main.tscn")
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
	var hud := sandbox.hud
	var session: GameSession = sandbox.get("_session")
	var board := sandbox.board
	var found := hud.get_node("%FoundButton") as Button
	var end_turn := hud.get_node("%EndTurnButton") as Button
	var restart := hud.get_node("%RestartButton") as Button
	var select_army := hud.get_node("%SelectArmyButton") as Button
	var details := hud.get_node("%TileDetails") as Label
	var status := hud.get_node("%RunStatus") as Label
	var hint := hud.get_node("%RunHint") as Label
	var seed := hud.get_node("%SeedInput") as LineEdit
	var confirm := hud.get_node("%ConfirmReset") as ConfirmationDialog
	_check(found.disabled and not confirm.visible, "launches with an unconfirmed placement")
	_check(board.get_node_or_null("SettlementCandidates") != null, "eligible starts are marked")
	sandbox.rig.toggle_top_down()
	sandbox.rig.frame_board()
	await _settle()

	var route := _quarry_route(sandbox, session)
	_check(route.size() == 2, "seed 1 has a visible orchard or farmland start next to a quarry")
	if route.size() != 2:
		quit(1)
		return
	var home := route[0]
	var quarry := route[1]
	_click(_point(sandbox, home))
	await _settle()
	_check(not found.disabled and session.snapshot().phase == GameSession.Phase.PLACEMENT, "click previews the site")
	_click(found.get_global_rect().end - Vector2(6, 6))
	await _settle()
	_check(session.snapshot().army_tile == home.id and session.snapshot().actions == 2, "HUD founding creates two actions")
	_check(status.text.contains("Round 1 / 15") and status.text.contains("Population 2"), "HUD displays round and population")
	_check(details.text.contains("Army: 2 units") and select_army.visible, "shared tile exposes army size and button")
	_check(sandbox.pieces.get_child_count() == 2 and sandbox.pieces.get_node("Army").get_child_count() == 2,
		"settlement and two soldier figures are visible")
	var home_scenery := board.get_node("Tile_q%d_r%d/Scenery" % [home.coord.x, home.coord.y])
	var hidden_count := 0
	for prop: MeshInstance3D in home_scenery.get_children():
		if not prop.visible:
			hidden_count += 1
	_check(hidden_count > 0, "scenery beneath the pieces is hidden")
	_check(board.get_node_or_null("CivilizationBorder") != null, "settlement gains an ownership border")

	_click(select_army.get_global_rect().get_center())
	await _settle()
	_check(board.get_node_or_null("LegalDestinations") != null, "Select Army shows legal destinations")
	var blocked := _visible_blocked_tile(sandbox)
	if blocked != null:
		_click(_point(sandbox, blocked))
		await _settle()
		_check(hint.text.contains("cannot cross") and session.snapshot().actions == 2, "inspecting blocked terrain explains rejection")
	_press_escape()
	_check(board.get_node_or_null("LegalDestinations") == null, "Escape clears army selection")
	_click(_point(sandbox, quarry))
	await _settle()
	_check(session.snapshot().army_tile == home.id and session.snapshot().actions == 2, "quarry inspection alone is free")
	_click(_point(sandbox, home))
	await _settle()
	_click(_point(sandbox, quarry))
	await _settle()
	_check(sandbox.pieces.is_moving() and session.snapshot().army_tile == quarry.id and session.snapshot().actions == 1,
		"quarry move commits before animation")
	var moving_state := session.snapshot()
	end_turn.pressed.emit()
	_click(_point(sandbox, home))
	await _settle()
	_check(session.snapshot() == moving_state and end_turn.disabled, "gameplay input is blocked during movement")
	var previous_yaw := sandbox.rig.rotation.y
	Input.action_press(&"rotate_camera_right")
	await process_frame
	await process_frame
	Input.action_release(&"rotate_camera_right")
	_check(sandbox.rig.rotation.y != previous_yaw and sandbox.pieces.is_moving(), "camera remains usable during movement")
	sandbox.rig.frame_board()
	sandbox.pieces.interrupt()
	var army := sandbox.pieces.get_node("Army") as Node3D
	_check(not sandbox.pieces.is_moving() and is_equal_approx(army.position.y, quarry.surface.center_height),
		"interruption snaps to the committed quarry floor")
	_check(session.snapshot() == moving_state, "interruption cannot repeat a move")
	_click(_point(sandbox, home))
	await _settle()
	await create_timer(CivilizationView.MOVE_SECONDS + 0.08).timeout
	var returned := session.snapshot()
	_check(returned.army_tile == home.id and returned.actions == 0 and returned.ownership.has(quarry.id),
		"return costs the second action and preserves quarry ownership")
	_check(hint.text.contains("No actions left") and status.text.contains("Actions 0 / 2"), "HUD prompts End Turn")

	seed.text = "73"
	seed.text_submitted.emit(seed.text)
	await _settle()
	_check(confirm.visible, "active generation requests confirmation")
	confirm.get_cancel_button().pressed.emit()
	await _settle()
	_check(not confirm.visible and session.snapshot() == returned and board.get_child_count() == 127, "canceled generation preserves the run")
	restart.pressed.emit()
	await _settle()
	_check(confirm.visible, "active restart requests confirmation")
	confirm.get_cancel_button().pressed.emit()
	await _settle()
	_check(session.snapshot() == returned, "canceled restart preserves the run")
	for round_number: int in range(1, 16):
		_check(session.snapshot().round == round_number, "end turn advances one round")
		end_turn.pressed.emit()
		await process_frame
	_check(status.text.contains("Exploration complete") and session.snapshot().phase == GameSession.Phase.FINISHED,
		"ending Round 15 shows the completion summary")
	_check(not end_turn.visible and restart.visible, "completion offers Restart")
	var first_tile := board.get_child(0)
	restart.pressed.emit()
	await _settle()
	_check(board.get_child(0) == first_tile and seed.text == "1", "restart keeps the map and restores its seed in the field")
	_check(sandbox.pieces.get_child_count() == 0 and board.get_node_or_null("CivilizationBorder") == null,
		"restart clears pieces and ownership")
	_check(board.get_node_or_null("SettlementCandidates") != null and found.visible, "restart returns to placement")

	# Confirm a map replacement from an active run.
	_click(_point(sandbox, home))
	await _settle()
	found.pressed.emit()
	await _settle()
	seed.text = "17"
	seed.text_submitted.emit(seed.text)
	await _settle()
	_check(confirm.visible, "second active run opens confirmation")
	confirm.get_ok_button().pressed.emit()
	await _settle()
	_check(not confirm.visible and board.get_child_count() == 127 and board.get_child(0) != first_tile,
		"confirmed generation replaces the board once")
	_check(sandbox.pieces.get_child_count() == 0 and found.visible and hud.get_node("%MapInfo").text.contains("Seed 17"),
		"confirmed generation starts fresh on the requested seed")
	if _failures == 0:
		print("PASS: playable sandbox")
	quit(0 if _failures == 0 else 1)


func _quarry_route(sandbox: MapSandbox, session: GameSession) -> Array[MapTile]:
	for id: String in session.eligible_starts():
		var home := sandbox.board.tile_by_id(id)
		if sandbox.hud.blocks_board_at(_point(sandbox, home)):
			continue
		for coord: Vector2i in HexCoordinates.neighbors(home.coord):
			var tile := sandbox.board.tile_by_id("tile_%d_%d" % [coord.x, coord.y])
			if tile.terrain_id == &"mineral_deposit" and not sandbox.hud.blocks_board_at(_point(sandbox, tile)):
				return [home, tile]
	return []


func _visible_blocked_tile(sandbox: MapSandbox) -> MapTile:
	for node: Node in sandbox.board.get_children():
		var id: String = node.get_node("PickBody").get_meta(&"tile_id")
		var tile := sandbox.board.tile_by_id(id)
		if tile.terrain_id == &"lake" and not sandbox.hud.blocks_board_at(_point(sandbox, tile)):
			return tile
	return null


func _point(sandbox: MapSandbox, tile: MapTile) -> Vector2:
	var center := HexCoordinates.world_position(tile.coord)
	center.y = tile.surface.center_height
	return sandbox.rig.camera.unproject_position(center)


func _press_escape() -> void:
	var event := InputEventKey.new()
	event.keycode = KEY_ESCAPE
	event.pressed = true
	root.push_input(event, true)


func _click(point: Vector2, button: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = point
		event.global_position = point
		event.button_index = button
		event.pressed = pressed
		event.factor = 1.0
		root.push_input(event, true)


func _settle() -> void:
	await process_frame
	await physics_frame
	await physics_frame
	await process_frame


func _check(ok: bool, description: String) -> void:
	if not ok:
		_failures += 1
		printerr("FAIL: " + description)
