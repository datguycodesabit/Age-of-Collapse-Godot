extends SceneTree

var _failures: int


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_test_session()
	_test_cards()
	_test_fixed_board_and_boss()
	await _test_hud()
	await _test_discovery_tile()
	if _failures == 0:
		print("PASS: expedition")
	quit(int(_failures > 0))


func _test_session() -> void:
	var seed_with_treasure := 0
	for seed: int in range(50):
		if ExpeditionState.new(seed).discover("2").outcome == &"treasure":
			seed_with_treasure = seed
			break
	var map := MapData.new(seed_with_treasure)
	map.dimensions = Vector2i(1, 4)
	map.surface_to_depth = true
	for row: int in range(4):
		var coord := Vector2i(0, row)
		var tile := MapTile.new(str(row), coord, &"ruins" if row == 2 else &"farmland")
		map.tiles.append(tile)
		map.tiles_by_coord[coord] = tile
		if row < 3:
			map.gateways[coord] = coord + Vector2i.DOWN
	var session := GameSession.new(map, 0, true)
	_check(_submit(session, &"found", "0").accepted and session.snapshot().energy == 4, "start with four Energy")
	_check(not _submit(session, &"extract").accepted, "must enter cave before extracting")
	var before_purchase := session.private_expedition_snapshot()
	_check(_submit(session, &"buy_equipment").reason == &"not_at_shop"
		and before_purchase == session.private_expedition_snapshot(), "the Surface entrance is not a shop")
	_check(not _submit(session, &"recruit", "0").accepted, "recruiting is disabled")
	_check(_submit(session, &"move", "1").accepted and session.snapshot().energy == 3, "light movement spends one")
	_submit(session, &"end_turn")
	_check(session.snapshot().energy == 5, "next round adds two to carried Energy")
	var result := _submit(session, &"move", "2")
	_check(result.accepted and result.events.size() == 2 and result.events[1].kind == &"site_discovered", "first ruins entry draws a card")
	_check(session.snapshot().searched_sites.has("2"), "site stays explored")
	var private_state := session.private_expedition_snapshot()
	var before := session.snapshot()
	_check(not _submit(session, &"move", "0").accepted, "invalid move rejected")
	_check(before == session.snapshot() and private_state == session.private_expedition_snapshot(), "rejections preserve Energy and deck")
	for turn: int in range(5):
		_submit(session, &"end_turn")
	_check(session.snapshot().energy == 12, "Energy caps at twelve")
	_submit(session, &"move", "3")
	result = _submit(session, &"move", "2")
	_check(result.accepted and result.events.size() == 1 and private_state == session.private_expedition_snapshot(), "returning to a site does not redraw")
	_check(not session.snapshot().has("treasure"), "unextracted treasure is private")
	_submit(session, &"move", "1")
	var bought := _submit(session, &"buy_equipment")
	_check(bought.accepted and bought.events[0].kind == &"equipment_bought"
		and session.private_treasure_cards().is_empty(), "purchase spends treasure and draws gear on a gateway tile")
	_check(_submit(session, &"buy_equipment").reason == &"shop_used", "gateway purchase cannot be repeated")
	_submit(session, &"move", "0")
	_check(_submit(session, &"extract").accepted, "return to surface and extract")
	_check(session.snapshot().extracted and session.snapshot().phase == GameSession.Phase.FINISHED, "extraction finishes the run")


func _test_cards() -> void:
	var expedition := ExpeditionState.new(17)
	var replay := ExpeditionState.new(17)
	expedition.begin_round(1)
	replay.begin_round(1)
	var outcomes: Dictionary = {}
	for index: int in range(ExpeditionRules.DISCOVERY_CARDS.size()):
		var event := expedition.discover(str(index))
		_check(event == replay.discover(str(index)), "card order and encounters replay from seed")
		outcomes[event.outcome] = true
	_check(outcomes.size() == 4, "deck includes all four outcomes")
	_check(expedition.treasure_cards().size() == 2 and expedition.treasure_score() >= 4 and expedition.treasure_score() <= 9, "treasure cards score privately")
	_check(expedition.equipment.size() == 1, "gear finds draw once from the equipment deck")
	var initial_item := expedition.equipment[0]
	var lowest := 999
	for card: Dictionary in expedition.treasure_cards():
		lowest = mini(lowest, int(card.value))
	var score := expedition.treasure_score()
	var purchase := expedition.buy_equipment("shop-1")
	_check(purchase.equipment != initial_item and expedition.equipment.has(purchase.equipment),
		"shop reveals an unowned equipment card")
	_check(expedition.treasure_score() == score - lowest and expedition.shop_reason("shop-1") == &"shop_used",
		"shop spends the lowest-value treasure card and sells once")
	_check(expedition.shop_reason("shop-2") == &"", "a different gateway can sell another card")
	expedition.buy_equipment("shop-2")
	_check(String(ExpeditionRules.FLASHLIGHT) in expedition.equipment
		and expedition.move_cost(MapData.DepthZone.DEEP) == 1, "public Flashlight lowers dark movement cost")
	_check(expedition.shop_reason("shop-3") == &"shop_empty", "gear deck can run out without duplicates")


func _test_fixed_board_and_boss() -> void:
	var map := MapGenerator.generate_expedition(17)
	var replay := MapGenerator.generate_expedition(17)
	var regenerated := MapGenerator.generate_expedition(25)
	_check(map.dimensions == Vector2i(6, 10) and map.tiles.size() == 60, "expedition uses the 6 by 10 board")
	var mouths := 0
	for tile: MapTile in map.tiles:
		_check(tile.terrain_id == replay.tiles_by_coord[tile.coord].terrain_id, "the same seed reproduces terrain")
		var surface := tile.coord.y == 0
		mouths += int(surface and map.gateways.has(tile.coord))
		for point: Vector3 in tile.surface.faces:
			_check(is_equal_approx(point.y, 0.42 if surface else 0.0), "expedition is flat except for the Surface shelf")
	_check(mouths == 2 and map.gateways == regenerated.gateways, "both cave mouths and deeper crossings stay fixed")
	_check(_terrain_listing(map) != _terrain_listing(regenerated), "a different seed changes cave terrain")
	for seed: int in range(40):
		var generated := MapGenerator.generate_expedition(seed)
		var reach := RemnantSites._distances(generated, Vector2i(ExpeditionRules.BOSS_ROUTE_COLUMN, 0))
		_check(reach.size() == generated.tiles.size() - generated.terrain_counts[&"lake"],
			"all dry tiles remain reachable from the surface")
	var column := ExpeditionRules.BOSS_ROUTE_COLUMN
	var start := map.tiles_by_coord[Vector2i(column, 0)].id
	var session := GameSession.new(map, 0, true)
	_submit(session, &"found", start)
	var same_seed := GameSession.new(map, 0, true)
	_submit(same_seed, &"found", start)
	_check(not session.snapshot().character.is_empty() and session.snapshot().character == same_seed.snapshot().character,
		"character draw is seeded")
	var before := session.snapshot()
	_check(not _submit(session, &"attack_boss").accepted and before == session.snapshot(), "boss cannot be attacked before it spawns")
	for round_number: int in range(2, ExpeditionRules.DEADLINE_ROUND + 1):
		_submit(session, &"end_turn")
		if round_number == ExpeditionRules.BOSS_ARRIVAL_ROUND:
			_check(session.snapshot().boss_row == 9 and session.snapshot().boss_health == ExpeditionRules.BOSS_HEALTH,
				"boss spawns in the deepest row")
	_check(session.snapshot().boss_row == 0, "boss sweeps to the Surface by the deadline")
	_check(_submit(session, &"end_turn").accepted and session.snapshot().outcome == &"cave_wins",
		"standing on the Surface at the deadline is not extraction")

	var fighter := GameSession.new(map, 0, true)
	_submit(fighter, &"found", start)
	for row: int in range(1, 10):
		var id := map.tiles_by_coord[Vector2i(column, row)].id
		while fighter.movement_reason(id) == &"insufficient_energy":
			_submit(fighter, &"end_turn")
		_check(_submit(fighter, &"move", id).accepted, "central route reaches the boss")
	while fighter.snapshot().round < ExpeditionRules.BOSS_ARRIVAL_ROUND:
		_submit(fighter, &"end_turn")
	for attack: int in range(floori(float(ExpeditionRules.MAX_ENERGY) / ExpeditionRules.BOSS_ATTACK_COST)):
		if fighter.snapshot().phase != GameSession.Phase.ACTIVE:
			break
		if fighter.boss_attack_reason() == &"":
			_submit(fighter, &"attack_boss")
	_check(fighter.snapshot().outcome == &"boss_defeated" and fighter.snapshot().treasure_score >= ExpeditionRules.BOSS_TREASURE,
		"boss defeat grants treasure and ends the run")

	var trapped := GameSession.new(map, 0, true)
	_submit(trapped, &"found", start)
	for row: int in range(1, 10):
		var id := map.tiles_by_coord[Vector2i(column, row)].id
		while trapped.movement_reason(id) == &"insufficient_energy":
			_submit(trapped, &"end_turn")
		_submit(trapped, &"move", id)
	for round_number: int in range(trapped.snapshot().round, ExpeditionRules.BOSS_ARRIVAL_ROUND + 1):
		_submit(trapped, &"end_turn")
	_check(trapped.snapshot().outcome == &"cave_wins", "destruction catches an expedition that stays behind")


func _test_hud() -> void:
	var sandbox := preload("res://game/presentation/main.tscn").instantiate() as MapSandbox
	root.add_child(sandbox)
	sandbox._generate(1)
	await process_frame
	var map := sandbox._map
	for entrance: Vector2i in map.gateways:
		if map.depth_zone(entrance) != MapData.DepthZone.SURFACE:
			continue
		sandbox._inspect_or_move(map.tiles_by_coord[entrance])
		var begin := sandbox.hud.get_node("%FoundButton") as Button
		_check(begin.text == "Begin Expedition" and not begin.disabled, "HUD exposes expedition start")
		begin.pressed.emit()
		await process_frame
		_check(sandbox.hud.card_desk.visible and not sandbox.hud.card_desk._face_up, "character begins face down")
		await create_timer(0.65).timeout
		_check(sandbox.hud.card_desk._face_up, "character card flips face up")
		var capture := OS.get_environment("AOC_EXPEDITION_CAPTURE")
		if not capture.is_empty() and DisplayServer.get_name() != "headless":
			RenderingServer.force_draw(false)
			root.get_texture().get_image().save_png(capture)
		sandbox.hud.card_desk.close()
		var dial := sandbox.hud.get_node("%EnergyDial") as EnergyDial
		_check(dial.is_visible_in_tree() and dial._energy == 4, "HUD dial reads current Energy")
		_check(root.get_visible_rect().encloses((sandbox.hud.get_node("%ExpeditionPanel") as Control).get_global_rect()),
			"Energy panel fits inside the viewport")
		_check(not sandbox.hud.card_desk.visible, "treasure hand stays hidden until opened")
		var exit := sandbox.hud.get_node("%ExtractButton") as Button
		_check(not exit.visible, "extract button is hidden at the initial camp")
		sandbox._inspect_or_move(map.tiles_by_coord[map.gateways[entrance]])
		sandbox.pieces.interrupt()
		_check(dial._energy <= 3, "moving updates the dial")
		sandbox._inspect_or_move(map.tiles_by_coord[entrance])
		sandbox.pieces.interrupt()
		_check(exit.visible and not exit.disabled, "extract button appears after returning")
		exit.pressed.emit()
		_check(sandbox._session.snapshot().extracted, "extract button completes expedition")
		var previous_seed := sandbox._deal_seed
		sandbox._restart()
		_check(sandbox._map == map and sandbox._deal_seed != previous_seed, "Restart deals new cards on the same map")
		for tile: MapTile in map.tiles:
			_check(sandbox._map.tiles_by_coord[tile.coord].terrain_id == tile.terrain_id,
				"restart keeps the authored board layout")
		sandbox._inspect_or_move(sandbox._map.tiles_by_coord[entrance])
		begin.pressed.emit()
		for round_number: int in range(ExpeditionRules.BOSS_ARRIVAL_ROUND):
			sandbox._end_turn()
		_check(sandbox.pieces.has_node("CaveBoss"), "boss appears in the rendered cave")
		var deepest := map.tiles_by_coord[Vector2i(ExpeditionRules.BOSS_ROUTE_COLUMN, 9)]
		var root_name := "Tile_q%d_r%d" % [deepest.coord.x, deepest.coord.y]
		var destroyed := sandbox.board.get_node(root_name) as Node3D
		_check(not destroyed.visible, "destroyed tile disappears from the board")
		var character := sandbox.hud.get_node("%CharacterCard") as Button
		_check(character.text.contains(sandbox._session.snapshot().character.name), "HUD shows the drawn character")
		sandbox._restart()
		sandbox._new_run_rng.seed = 15
		var generate := sandbox.hud.get_node("%GenerateButton") as Button
		generate.pressed.emit()
		_check(sandbox._map.seed != map.seed and sandbox._map.gateways == map.gateways
			and _terrain_listing(sandbox._map) != _terrain_listing(map),
			"Generate reshuffles with an unchanged seed field and keeps entrances fixed")
		sandbox.free()
		return
	_check(false, "default board has a surface gateway")


func _test_discovery_tile() -> void:
	var sandbox := preload("res://game/presentation/main.tscn").instantiate() as MapSandbox
	root.add_child(sandbox)
	var selected_seed := 0
	for seed: int in range(50):
		if ExpeditionState.new(seed).discover("test").outcome == &"treasure":
			selected_seed = seed
			break
	sandbox._generate(selected_seed)
	await process_frame
	var map := sandbox._map
	var start := map.tiles_by_coord[Vector2i(3, 0)]
	var entry := map.tiles_by_coord[Vector2i(3, 1)]
	var discovery := map.tiles_by_coord[Vector2i(2, 1)]
	var plinth := sandbox.board.get_node("Tile_q2_r1/DiscoverySite") as Node3D
	_check((plinth.get_node("Deck") as Node3D).visible, "unexplored ruin has a physical card stack")
	sandbox._inspect_or_move(start)
	sandbox._found()
	var desk := sandbox.hud.card_desk
	desk.close()
	sandbox._inspect_or_move(entry)
	sandbox.pieces.interrupt()
	sandbox._inspect_or_move(discovery)
	sandbox.pieces.interrupt()
	_check(desk.visible and not desk._face_up and desk._cards[0].source == "Discovery",
		"entering a marked tile pulls a face-down Discovery card")
	_check(not (plinth.get_node("Deck") as Node3D).visible and (plinth.get_node("RevealedCard") as Node3D).visible,
		"explored plinth replaces the deck with a face-up marker")
	await create_timer(0.83).timeout
	_check(desk._face_up and desk._cards.size() == 2, "treasure discovery reveals a second card")
	var capture := OS.get_environment("AOC_DISCOVERY_CAPTURE")
	if not capture.is_empty() and DisplayServer.get_name() != "headless":
		RenderingServer.force_draw(false)
		root.get_texture().get_image().save_png(capture)
	desk._advance()
	_check(not desk._face_up and desk._cards[1].source == "Treasure", "reward pulls from the separate Treasure deck")
	await create_timer(0.83).timeout
	_check(desk._face_up and desk._cards[1].has("value"), "reward card flips to show a private value")
	desk.close()
	sandbox._inspect_or_move(entry)
	sandbox.pieces.interrupt()
	sandbox._inspect_or_move(discovery)
	sandbox.pieces.interrupt()
	_check(not desk.visible, "re-entering a spent discovery tile does not draw again")
	sandbox.free()


func _terrain_listing(map: MapData) -> Array:
	return map.tiles.map(func(tile: MapTile) -> StringName: return tile.terrain_id)


func _submit(session: GameSession, kind: StringName, tile: String = "") -> CommandResult:
	return session.submit({"kind": kind, "actor": GameSession.PLAYER, "tile": tile,
		"revision": session.snapshot().revision})


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures += 1
		printerr("FAIL: ", message)
