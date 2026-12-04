extends SceneTree

const SANDBOX := preload("res://game/presentation/main.tscn")
var _failures: int = 0
var _scene: MapSandbox


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(1152, 720)
	_scene = SANDBOX.instantiate() as MapSandbox
	_scene.underground = false
	_scene.surface_to_depth = false
	_scene.remnant_civilization_count = 0
	_scene.square_tiles = false
	_scene.expedition_mode = false
	root.add_child(_scene)
	await _settle()
	_scene.rig.toggle_top_down()
	_scene.rig.frame_board()
	await _settle()
	var hud := _scene.hud
	var session: GameSession = _scene.get("_session")
	var home := _scene.board.tile_by_id("tile_0_0")
	var quarry := _scene.board.tile_by_id("tile_1_-1")
	var panel := hud.get_node("%EconomyPanel") as Control
	var build := hud.get_node("%BuildButton") as Button
	var grow := hud.get_node("%GrowButton") as Button
	var recruit := hud.get_node("%RecruitButton") as Button
	var end_turn := hud.get_node("%EndTurnButton") as Button
	_expect(not panel.visible, "placement hides economy controls")
	await _inspect(home)
	var overview_distance := _scene.rig.camera.position.z
	await _press("%FoundButton")
	_expect(_scene.rig.camera.position.z < overview_distance, "founding brings the board closer")
	_expect(panel.visible and _label("%Reserves").contains("Food 3") and _label("%Reserves").contains("Knowledge 2"),
		"HUD shows post-production opening balances")
	_expect(_label("%IncomeBreakdown").contains("Settlement: +1 Food") and _label("%IncomeBreakdown").contains("Buildings: None"),
		"HUD distinguishes income sources")
	_expect(hud.get_node("%ProductionNotice").visible and _label("%ProductionNotice").contains("Round 1 income"),
		"founding displays the income notification")
	_expect(not grow.disabled and not recruit.disabled, "notification leaves economy actions usable")

	await _inspect(quarry)
	_expect(build.visible and build.disabled and _label("%BuildInfo").contains("Tile not owned."),
		"unowned quarry shows its unavailable building and reason")
	await _inspect(home)
	await _press("%GrowButton")
	await _press("%RecruitButton")
	var army := _scene.pieces.get_node("Army") as Node3D
	_expect(session.snapshot().population == 3 and army.get_child_count() == 3, "growth and recruitment update state and pieces")
	_expect(recruit.disabled and _label("%RecruitInfo").contains("unit cap") and recruit.text.contains("3 / 3"),
		"recruitment shows the cap")
	_expect(build.disabled and _label("%BuildInfo").contains("No actions left."), "exhaustion disables construction")

	await _press("%EndTurnButton")
	await _inspect(home)
	await _inspect(quarry)
	_expect(_scene.pieces.is_moving() and army.get_child_count() == 3, "all three soldiers start the hop together")
	_expect(build.disabled and _label("%BuildInfo").contains("Army moving"), "animation locks construction")
	var captain_leg := army.get_node("Soldier1/LeftLeg") as Node3D
	await create_timer(0.12).timeout
	_expect(absf(captain_leg.rotation.x) > 0.05, "captain articulates during movement")
	await create_timer(CivilizationView.MOVE_SECONDS).timeout
	_expect(is_zero_approx(captain_leg.rotation.x), "captain returns to a standing pose")
	_expect(is_equal_approx(army.position.y, quarry.surface.center_height), "three-unit stack lands on quarry floor")
	_expect(not build.disabled, "claimed quarry can be built with remaining action")
	await _press("%BuildButton")
	var quarry_works := _scene.pieces.get_node_or_null("Production_" + quarry.id) as Node3D
	_expect(quarry_works != null and is_equal_approx(quarry_works.position.y, quarry.surface.center_height),
		"quarry machinery is grounded on the floor")
	_expect(build.disabled and _label("%BuildInfo").contains("Already built."), "occupied slot explains rejection")
	_expect(_label("%Reserves").contains("Materials 0") and _label("%IncomeBreakdown").contains("Buildings: +1 Materials"),
		"build spends Materials now and previews next-round output")
	await _press("%EndTurnButton")
	_expect(_label("%Reserves").contains("Materials 2") and _label("%ProductionNotice").contains("+2 Materials"),
		"quarry payout appears when the round begins")

	_escape()
	await _inspect(home)
	await _press("%BuildButton")
	var storehouse := _scene.pieces.get_node_or_null("Production_" + home.id) as Node3D
	var settlement := _scene.pieces.get_node("Settlement") as Node3D
	_expect(storehouse != null and storehouse.position.distance_to(settlement.position) > 0.4,
		"storehouse and settlement have separate footprints")
	await _inspect(quarry)
	await _inspect(home)
	await create_timer(CivilizationView.MOVE_SECONDS + 0.09).timeout
	_expect(session.snapshot().army_tile == home.id and army.get_child_count() == 3
		and army.position.distance_to(storehouse.position) > 0.4, "settlement tile fits both buildings and the recruited army")
	var home_node := _scene.board.get_node("Tile_q0_r0/Scenery")
	var hidden := 0
	for prop: MeshInstance3D in home_node.get_children():
		if not prop.visible:
			hidden += 1
	_expect(hidden > 0, "scenery clearance is applied where pieces and buildings stand")

	for size: Vector2i in [Vector2i(1152, 720), Vector2i(1920, 1080)]:
		root.size = size
		await _settle()
		_expect(root.get_visible_rect().encloses(panel.get_global_rect()), "economy panel fits %s" % size)
		_expect(hud.blocks_board_at(panel.get_global_rect().get_center()), "economy HUD consumes board clicks")
		var cards := hud.get_node("%ActionCards") as Control
		var dock_rect := cards.get_global_rect()
		_expect(root.get_visible_rect().encloses(dock_rect)
			and dock_rect.position.y >= root.get_visible_rect().size.y * 0.8, "action cards fit along the bottom at %s" % size)
		_expect(hud.blocks_board_at(end_turn.get_global_rect().get_center()), "action cards consume their own clicks")

	var snapshot := session.snapshot()
	await _press("%RestartButton")
	var confirmation := hud.get_node("%ConfirmReset") as ConfirmationDialog
	confirmation.get_cancel_button().pressed.emit()
	await _settle()
	_expect(session.snapshot() == snapshot and is_instance_valid(storehouse), "canceled reset preserves economy and buildings")
	for round_number: int in range(3, 16):
		end_turn.pressed.emit()
		await process_frame
	_expect(_label("%RunStatus").contains("Army 3 / 3 · Buildings 2") and _label("%IncomeBreakdown") == "Final reserves",
		"completion shows army, building count, and final reserves")
	await _press("%RestartButton")
	var reset: GameSession = _scene.get("_session")
	_expect(reset.snapshot().resources.values() == [0, 0, 0] and reset.snapshot().buildings.is_empty()
		and _scene.pieces.get_child_count() == 0 and not panel.visible, "restart clears economy state and meshes")

	if _failures == 0:
		print("PASS: economy sandbox")
	quit(0 if _failures == 0 else 1)


func _label(path: String) -> String:
	return (_scene.hud.get_node(path) as Label).text


func _press(path: String) -> void:
	var button := _scene.hud.get_node(path) as Button
	_expect(button.visible and not button.disabled, "%s is available" % path)
	_click(button.get_global_rect().get_center())
	await _settle()


func _inspect(tile: MapTile) -> void:
	var position := HexCoordinates.world_position(tile.coord)
	position.y = tile.surface.center_height
	_click(_scene.rig.camera.unproject_position(position))
	await _settle()


func _click(point: Vector2) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = point
		event.global_position = point
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		root.push_input(event, true)


func _escape() -> void:
	var event := InputEventKey.new()
	event.keycode = KEY_ESCAPE
	event.pressed = true
	root.push_input(event, true)


func _settle() -> void:
	await process_frame
	await physics_frame
	await physics_frame
	await process_frame


func _expect(ok: bool, description: String) -> void:
	if not ok:
		_failures += 1
		printerr("FAIL: " + description)
