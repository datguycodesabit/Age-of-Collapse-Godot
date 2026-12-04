extends SceneTree

const SCENE := preload("res://game/presentation/dice_expedition.tscn")
var _failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(1280, 720)
	var screen := SCENE.instantiate() as DiceExpeditionScreen
	root.add_child(screen)
	await process_frame
	await process_frame
	_check(screen._front.visible and not screen._view.visible and not screen._resume.visible,
		"the game opens on a menu with no active match")
	_check(screen._match == null and screen._view._map == null and not screen._encounter._built,
		"menu startup constructs neither a disposable match nor combat scenery")
	screen._local.pressed.emit()
	_check(screen._preparing and screen._front_notice.visible and screen._match == null,
		"starting a match displays preparation before building geometry")
	for frame: int in range(8):
		if not screen._preparing:
			break
		await process_frame
	_check(not screen._front.visible and screen._state.human_count == 5, "local play starts from the menu")
	var started := screen._match.serialize()
	_check(started.layout == DiceExpeditionBoard.generate(int(started.seed)).layout(),
		"quick start plays a generated layout")
	screen._open_match(DiceExpeditionMatch.new(20261128))
	await process_frame
	await process_frame
	_check(not screen._turn_open and not screen._private.visible, "hand remains hidden until the player starts")
	screen._turn_button.pressed.emit()
	_check(screen._turn_open and screen._private.visible and screen._private.text.begins_with("Carried gold"),
		"start-turn button opens only the active hand")
	screen._inspect_tile(-1)
	_check("Move 1–2 spaces for 1 Energy" in screen._status.text,
		"movement explains that one Energy buys a choice of one or two spaces")
	for destination: int in [6, 12]:
		_check(screen._actions.has({"kind": "move", "tile": destination}),
			"both movement distances are available to click")
		screen._inspect_tile(destination)
		_check("Move here: 1 Energy" in screen._status.text, "legal destination hover states its Energy cost")
	await _test_controls(screen)
	await _test_player_names(screen)
	var view := screen._view
	var floor_mesh := view._cave.get_node("ChamberFloor") as MeshInstance3D
	_check(floor_mesh.get_aabb().end.y < view._map.bounds.position.y,
		"the highest point of the cave floor clears the deepest board geometry")
	var camera := view._rig.camera
	var point := camera.unproject_position(view._position(12))
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = point + view.global_position
	root.push_input(press, true)
	await physics_frame
	await physics_frame
	_check(screen._playback != null and screen._match.snapshot().players[0].tile == 12
		and screen._state.players[0].tile == 0, "animated move starts after the simulation commits")
	_check(screen._menu_button.disabled, "the menu cannot interrupt playback")
	screen._choose_tile(0)
	_check(screen._match.snapshot().revision == 1, "input cannot submit through a running animation")
	await _rotate_with_hud_focus(screen)
	_check(screen._skip_playback.visible, "skipping is available during movement playback")
	screen._skip_playback.pressed.emit()
	_check(not screen._skip_playback.visible and screen._motion.button_pressed, "skip keeps future animation enabled")
	screen._motion.button_pressed = false
	_check(screen._playback == null and view._pawns[0].position == view._pawn_position(12, 0),
		"canceling movement snaps the pawn to the accepted result")
	_check(screen._state.players[0].tile == 12 and screen._state.players[0].energy == 3,
		"clicking the projected farm submits a reachable two-step move")
	_check(screen._action_list.get_child_count() == 1, "farm action appears when standing on the farm")
	if screen._action_list.get_child_count() == 1:
		_check(not screen._view.decks[0].disabled and screen._view.decks[0].action_label.begins_with("Draw 2 cards"),
			"the available deck describes the farm")
		var before := screen._match.serialize()
		screen._view.decks[1].pressed.emit()
		_check(screen._match.serialize() == before, "a different deck cannot spend the action")
		(screen._action_list.get_child(0) as Button).pressed.emit()
	_check(screen._state.deck_remaining[0] < 50 and not screen._log.get_parsed_text().is_empty(),
		"farm uses the shared deck and displays the result")
	if screen._state.actor == 0:
		screen._turn_button.pressed.emit()
	_check(screen._state.actor == 1 and not screen._private.visible and screen._actions.is_empty(),
		"turn handoff clears private inventory and disables gameplay")
	screen._turn_button.pressed.emit()
	_check(screen._private.text == "Carried gold  0" and screen._private.tooltip_text.is_empty(),
		"next player sees their own empty hand")
	await _test_setup(screen)
	await _test_mining_feedback(screen)
	_test_staged_farm_parity(screen)
	_test_deck_items(screen)
	_test_bot_draw_privacy(screen)
	_test_duel_presentation(screen)
	_test_boss_feedback(screen)
	_test_rolled_boss(screen)
	await _test_full_solo(screen)
	screen.queue_free()
	await process_frame
	if _failures == 0:
		print("PASS: dice expedition screen")
	quit(int(_failures > 0))


func _test_controls(screen: DiceExpeditionScreen) -> void:
	var before := screen._match.serialize()
	screen._controls_button.pressed.emit()
	await process_frame
	_check(screen._controls_dialog.visible and screen._view._gameplay_blocked,
		"the reference blocks gameplay while the board remains visible")
	await _pan_with_focus(screen, screen._controls_dialog.get_ok_button())
	var camera := screen._view._rig
	var distance := camera.camera.position.z
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	wheel.pressed = true
	wheel.position = Vector2(60, 90)
	root.push_input(wheel, true)
	_check(camera._zoom_target < distance, "wheel zoom works over the exposed board through Controls")
	screen._choose_tile(12)
	_check(screen._match.serialize() == before, "opening Controls and clicking the board spend no actions")
	screen._controls_dialog.get_ok_button().pressed.emit()
	await process_frame
	_check(not screen._controls_dialog.visible and not screen._view._gameplay_blocked
		and screen._menu_button.has_focus(), "closing Controls restores board clicks and menu button focus")
	screen._view._rig.frame_board()
	screen._view.focus_opening(0)


func _pan_with_focus(screen: DiceExpeditionScreen, control: Control) -> void:
	control.grab_focus()
	var rig := screen._view._rig
	var before := rig.position
	var revision: int = screen._match.snapshot().revision
	Input.action_press(&"pan_right")
	await process_frame
	await process_frame
	Input.action_release(&"pan_right")
	_check(rig.position != before and screen._match.snapshot().revision == revision,
		"pan works with %s focused without submitting commands" % control.name)


func _rotate_with_hud_focus(screen: DiceExpeditionScreen) -> void:
	screen._menu_button.grab_focus()
	var view := screen._view
	var yaw := view._rig.rotation.y
	var revision: int = screen._match.snapshot().revision
	var selected: String = view._selected_id
	Input.action_press(&"rotate_camera_left")
	await process_frame
	await process_frame
	Input.action_release(&"rotate_camera_left")
	_check(not is_equal_approx(view._rig.rotation.y, yaw) and view._selected_id == selected,
		"Q/E orbit with HUD focus and preserve the board selection")
	_check(screen._match.snapshot().revision == revision, "camera input spends no gameplay action")


func _test_mining_feedback(screen: DiceExpeditionScreen) -> void:
	var game := DiceExpeditionMatch.new(77)
	game._players[0].tile = 12
	game._decks[1].assign([{"kind": "Treasure", "name": "Test", "value": 5}])
	screen._open_match(game)
	await process_frame
	await process_frame
	screen._turn_button.pressed.emit()
	var summary := screen._action_list.get_child(0) as Button
	_check(screen._action_list.get_child_count() == 1 and summary != null
		and summary.text == "Draw\n1 card · 2 EN" and summary.tooltip_text == "Draw 1 card · 2 Energy",
		"one-card Farm shows an actionable cost and draw count")
	screen._inspect_tile(12)
	_check(screen._status.text == "Zone 1  ·  A3  ·  Farm",
		"hover identifies a farm without a risk or Treasure value estimate")
	var camera := screen._view._rig
	for key: Key in [KEY_PLUS, KEY_EQUAL, KEY_KP_ADD, KEY_MINUS, KEY_KP_SUBTRACT]:
		camera.frame_board()
		var distance := camera.camera.position.z
		var input := InputEventKey.new()
		input.keycode = key
		input.pressed = true
		root.push_input(input, true)
		var outward := key in [KEY_MINUS, KEY_KP_SUBTRACT]
		if camera._zoom_tween != null:
			camera._zoom_tween.custom_step(0.25)
		_check(camera.camera.position.z > distance if outward else camera.camera.position.z < distance,
			"%s zooms in the intended direction" % OS.get_keycode_string(key))
		input.pressed = false
		root.push_input(input, true)
	for wheel: MouseButton in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		camera.frame_board()
		var distance := camera.camera.position.z
		var event := InputEventMouseButton.new()
		event.button_index = wheel
		event.pressed = true
		event.position = Vector2(160, 120)
		root.push_input(event, true)
		_check(camera._zoom_target < distance if wheel == MOUSE_BUTTON_WHEEL_UP else camera._zoom_target > distance,
			"wheel zoom matches keyboard direction")

	screen._motion.button_pressed = true
	await process_frame
	await process_frame
	camera.frame_board()
	var deck := screen._view.decks[0]
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = camera.camera.unproject_position(deck._stack.global_position) + screen._view.global_position
	root.push_input(click, true)
	await physics_frame
	await physics_frame
	_check(screen._playback != null and screen._action_list.get_child_count() == 0,
		"mining starts the flip and clears the action list")
	if screen._playback != null:
		screen._playback.pause()
		screen._playback.custom_step(0.31)
		_check(not screen._encounter.visible and deck._current != null
			and deck._current.texture == DiceExpeditionDeck.Style.deck_back(1),
			"the 3D card travels from the deck face down")
		screen._playback.custom_step(0.50)
		_check(deck._caption != null and "5 gold" in deck._caption.text and deck._current != null
			and deck._current.texture != DiceExpeditionDeck.Style.deck_back(1),
			"the committed draw is revealed after the flip")
	var accepted := game.serialize()
	screen._skip_playback.pressed.emit()
	_check(game.serialize() == accepted and deck._drawn.get_child_count() == 0
		and not screen._feedback_card.visible and not screen._skip_playback.visible,
		"skip clears the reveal without changing the committed match")
	_check("Drew 5 gold." in screen._log.get_parsed_text(), "skipping retains the owner's draw in the log")
	screen._choose_tile(0)
	if screen._playback != null:
		screen._playback.pause()
		screen._playback.custom_step(0.38)
		_check(screen._view._floating_feedback.visible and screen._view._floating_feedback.text == "+5 banked",
			"banking shows the public gold above the pawn")
		screen._skip_playback.pressed.emit()
	else:
		_check(false, "returning to bank starts playback")
	screen._turn_button.pressed.emit()
	_check("banks 5 gold" in screen._log.get_parsed_text()
		and not ("Drew 5 gold." in screen._log.get_parsed_text()) and not screen._private.visible,
		"the handoff clears the previous player's private draw")
	var drag := InputEventMouseButton.new()
	drag.button_index = MOUSE_BUTTON_RIGHT
	drag.position = Vector2(240, 180)
	drag.pressed = true
	root.push_input(drag, true)
	var yaw := camera.rotation.y
	var mouse := InputEventMouseMotion.new()
	mouse.position = Vector2(260, 180)
	mouse.relative = Vector2(20, 0)
	root.push_input(mouse, true)
	drag.pressed = false
	root.push_input(drag, true)
	_check(not is_equal_approx(yaw, camera.rotation.y) and not screen._view._orbiting,
		"right drag orbits during handoff and releases correctly")
	await _rotate_with_hud_focus(screen)
	await _test_combat_reaction(screen)
	_test_clean_clashes(screen)
	_test_lifted_modifiers(screen)
	await _test_fighter_cards(screen)


func _test_fighter_cards(screen: DiceExpeditionScreen) -> void:
	var encounter := screen._encounter
	var exchange := {"left": {"die": 2, "sword": 2, "bow": 0, "grenade": 4, "total": 8},
		"right": {"die": 6, "total": 9}, "net": -1, "blocked": 0,
		"left_remaining": 7, "right_remaining": 10}
	var event := {"kind": "combat", "actor": 0, "monster": "Test Monster", "boss": false,
		"health": 10, "attack_faces": [0, 1, 2, 4, 7, 9], "exchanges": [exchange]}
	encounter.open_fight(event, [8, 8], PackedStringArray(["Player 1", "Player 2"]), 0, "Finished", 10, false)
	var player_card = encounter._fighter_cards[0]
	var monster_card = encounter._fighter_cards[1]
	_check(player_card._model != null and monster_card._model != null
		and player_card._faces == [7, 8, 9, 10, 11, 12] and monster_card._faces == event.attack_faces,
		"fighter cards contain original portrait art and all six exact attacks")
	_check(encounter._left_name.text == "8 Energy" and encounter._right_name.text == "10 HP",
		"each fighter card names the correct resource pool")
	encounter._intro.custom_step(0.60)
	encounter._next.pressed.emit()
	encounter._roll.pause()
	encounter._roll.custom_step(1.1)
	_check(player_card._rows[1].get_theme_stylebox("panel").bg_color == Color("745631")
		and monster_card._rows[5].get_theme_stylebox("panel").bg_color == Color("745631"),
		"settled dice highlight the corresponding player and monster table rows")
	encounter._roll.custom_step(12.0)
	_check(encounter._left_name.text == "7 Energy" and encounter._right_name.text == "10 HP",
		"impact updates only the losing card's resource")
	var later := exchange.duplicate(true)
	later.left.grenade = 0
	later.left.total = 4
	encounter._update_fighter_cards(later)
	_check(player_card._faces == [3, 4, 5, 6, 7, 8], "the next exchange drops the spent Grenade from the table")
	for dimensions: Vector2i in [Vector2i(800, 600), Vector2i(1280, 720), Vector2i(1920, 1080)]:
		root.size = dimensions
		await process_frame
		await process_frame
		var panel: Rect2 = encounter._card.get_global_rect()
		_check(panel.position.x >= 0 and panel.end.x <= root.get_visible_rect().size.x + 1,
			"cards and battle fit within the viewport width")
	root.size = Vector2i(1280, 720)
	encounter.close()


func _test_lifted_modifiers(screen: DiceExpeditionScreen) -> void:
	var encounter := screen._encounter
	var exchange := {"left": {"die": 2, "sword": 2, "bow": 1, "grenade": 4, "total": 9},
		"right": {"die": 6, "total": 7}, "net": 2, "blocked": 0,
		"left_remaining": 8, "right_remaining": 8}
	encounter.open_fight({"kind": "combat", "actor": 0, "monster": "Test Monster", "boss": false,
		"health": 10, "exchanges": [exchange]}, [8, 8], PackedStringArray(["Player 1", "Player 2"]),
		0, "Victory", 10, false)
	encounter._intro.custom_step(0.60)
	encounter._next.pressed.emit()
	encounter._roll.pause()
	encounter._roll.custom_step(1.05)
	var start: Vector3 = encounter._roll_values[0].position
	encounter._roll.custom_step(0.60)
	_check(encounter._roll_values[0].position.y > start.y + 0.6
		and encounter._roll_values[0].text == "2" and encounter._roll_values[1].text == "6",
		"both raw numbers rise from their settled dice before any modifiers")
	encounter._roll.custom_step(0.65)
	_check(encounter._roll_modifiers[0].visible and encounter._roll_modifiers[0].text == "+2 Sword"
		and encounter._roll_values[0].text == "2", "Sword appears separately before merging")
	encounter._roll.custom_step(0.65)
	_check(encounter._roll_values[0].text == "4" and encounter._roll_values[1].text == "7",
		"Sword merges into the player number while the enemy face becomes its attack value")
	encounter._roll.custom_step(0.45)
	_check(encounter._roll_modifiers[0].text == "+1 Bow" and encounter._roll_values[0].text == "4",
		"Bow is presented after Sword with the running total retained")
	encounter._roll.custom_step(0.65)
	_check(encounter._roll_values[0].text == "5", "Bow increases the same floating number")
	encounter._roll.custom_step(0.45)
	_check(encounter._roll_modifiers[0].text == "+4 Grenade", "Grenade is the final separate modifier")
	encounter._roll.custom_step(0.60)
	_check(encounter._roll_values[0].text == "9" and encounter._left.value == 8 and encounter._right.value == 10,
		"all modifiers merge before either fighter takes damage")
	encounter.close()
	_check(not encounter._roll_values[0].visible and not encounter._roll_modifiers[0].visible,
		"skipping or closing clears lifted numbers and modifiers")


func _test_player_names(screen: DiceExpeditionScreen) -> void:
	var initial: DiceExpeditionMatch = screen._match
	var game := DiceExpeditionMatch.new(80, null, DiceExpeditionSettings.create({"player_names": ["Ada", "Bo"]}))
	screen._open_match(game)
	_check(screen._seat_name(0) == "Ada" and screen._seat_name(1) == "Bo", "HUD and combat resolve chosen names")
	screen._setup._name_fields[0].text = "Cora"
	var chosen: Dictionary = screen._setup._read_inputs()
	_check(chosen.settings.values().player_names[0] == "Cora", "custom setup reads edited player names")
	_check(screen._view._pawns[0].get_children().any(func(child: Node) -> bool:
		return child is Label3D and "Ada" in child.text), "board nameplate shows the chosen name")
	screen._quick_name_fields[0].text = "Dara"
	screen._start_quick_match(1)
	# Starting while already active opens the existing reset confirmation.
	screen._confirm.confirmed.emit()
	await _wait_prepared(screen)
	_check(screen._seat_name(0) == "Dara", "quick-start lineup uses names chosen in Player names")
	screen._quick_name_fields[0].clear()
	screen._open_match(initial)
	screen._turn_button.pressed.emit()


func _test_clean_clashes(screen: DiceExpeditionScreen) -> void:
	var encounter := screen._encounter
	for net: int in [2, -4, 0]:
		var enemy_attack := 1 if net > 0 else (9 if net < 0 else 3)
		var exchange := {"left": {"die": 3, "sword": 0, "bow": 0, "grenade": 0, "total": 3},
			"right": {"die": 6, "total": enemy_attack}, "net": net, "blocked": 2 if net < 0 else 0,
			"left_remaining": 4 if net < 0 else 8, "right_remaining": 8 if net > 0 else 10}
		encounter.open_fight({"kind": "combat", "actor": 0, "monster": "Test Monster", "boss": false,
			"health": 10, "exchanges": [exchange]}, [8, 8], PackedStringArray(["Player 1", "Player 2"]),
			0, "Finished", 10, false)
		encounter._intro.custom_step(0.60)
		encounter._next.pressed.emit()
		encounter._roll.pause()
		encounter._roll.custom_step(3.7)
		_check(encounter._tokens[0].get_child_count() == 0 and encounter._tokens[1].get_child_count() == 0
			and encounter._roll_values[0].text == "3" and encounter._roll_values[1].text == str(enemy_attack),
			"lifted dice become the committed attacks without repeated text equations")
		var winner := "Tie" if net == 0 else ("Player 1 wins" if net > 0 else "Test Monster wins")
		_check(encounter._stage_note.text.begins_with(winner)
			and encounter._left.value == 8 and encounter._right.value == 10,
			"the correct winner is announced before either gauge changes")
		_check(is_zero_approx(encounter._left_model.position.y)
			and is_zero_approx(encounter._right_model.position.y), "neither fighter attacks before the comparison")
		encounter._roll.custom_step(3.0)
		_check(encounter._left.value == exchange.left_remaining and encounter._right.value == exchange.right_remaining,
			"only the losing fighter's gauge changes, including monster wins and ties")
		if net < 0:
			_check("6 − 2 Shield = 4 damage" in encounter._stage_note.text,
				"Shield arithmetic stays on one outcome line")
		encounter.close()


func _test_combat_reaction(screen: DiceExpeditionScreen) -> void:
	var game := DiceExpeditionMatch.new(88)
	game._players[0].tile = 12
	game._players[0].energy = 3
	game._players[0].shield = 1
	game._decks[1].assign([{"kind": "Monster", "name": "Test Striker", "value": 20,
		"attack_faces": [10, 10, 10, 10, 10, 10]}])
	screen._open_match(game)
	screen._turn_button.pressed.emit()
	screen._view.decks[0].pressed.emit()
	if screen._playback != null:
		screen._playback.pause()
		_wait_for_fight(screen)
		var encounter := screen._encounter
		_check(encounter.visible and not screen._playback.is_running() and encounter._next.text == "Roll",
			"combat pauses after revealing the monster card")
		_check(encounter._left.value == 1 and encounter._right.value == 20,
			"both gauges start at pre-exchange Energy and HP")
		_check(encounter._fighter_cards[1]._faces == [10, 10, 10, 10, 10, 10],
			"the revealed custom monster card supplies its exact attack table")
		await _pan_with_focus(screen, encounter._next)
		var before := game.serialize()
		encounter._next.pressed.emit()
		encounter._roll.pause()
		var exchange: Dictionary = encounter._event.exchanges[0]
		encounter._roll.custom_step(0.22)
		var die = encounter._dice[0]
		var airborne: Vector3 = die.position
		_check(die.visible and encounter._dice[1].visible and die.face == 0 and airborne.y > 0.65
			and not die._top_face.visible and not encounter._dice[1]._top_face.visible,
			"the die enters between the combatants above the floor")
		encounter._roll.custom_step(0.85)
		_check(die.face == exchange.left.die and die.position.y < airborne.y
			and (die.basis * die.NORMALS[exchange.left.die - 1]).is_equal_approx(Vector3.UP),
			"the physical die tumbles and settles with the committed face up")
		_check("top faces" in encounter._stage_note.text, "the arena calls out the top faces before modifiers")
		for side: int in range(2):
			var settled = encounter._dice[side]
			var value: int = exchange.left.die if side == 0 else exchange.right.die
			_check(settled._top_face.is_visible_in_tree()
				and (settled.basis * settled._top_face.basis.y).is_equal_approx(Vector3.UP)
				and encounter._roll_values[side].text == str(value),
				"each highlight and calculation label match the upward face")
		encounter._roll.custom_step(12.0)
		_check("Shield" in encounter._stage_note.text and encounter._left.value == 0
			and encounter._right.value == 20 and encounter._dice[1].face == exchange.right.die,
			"the opposed calculation drains only the losing Energy bar")
		_check(game.serialize() == before and encounter._next.text == "Continue",
			"Roll only reveals a committed exchange and the outcome waits for Continue")
		await process_frame
	else:
		_check(false, "combat starts playback")
	var accepted := game.serialize()
	screen._skip_playback.pressed.emit()
	_check(game.serialize() == accepted and not screen._view._floating_feedback.visible
		and is_zero_approx(screen._view._pawns[0].rotation.z)
		and screen._view._pawns[0].position == screen._view._pawn_position(screen._state.players[0].tile, 0),
		"skipping a fight clears the popup and recoil and settles the pawn on the committed tile")


func _wait_for_fight(screen: DiceExpeditionScreen) -> void:
	for frame: int in range(120):
		if screen._encounter.visible or screen._playback == null:
			break
		screen._playback.custom_step(0.02)
	var entrance = screen._encounter._intro
	if entrance != null:
		entrance.pause()
		entrance.custom_step(0.69)


func _numbers(row: HBoxContainer) -> PackedStringArray:
	var result := PackedStringArray()
	for number: Label in row.get_children():
		result.append(number.text)
	return result


func _test_staged_farm_parity(screen: DiceExpeditionScreen) -> void:
	var expected: Dictionary
	var expected_log := ""
	for mode: String in ["complete", "skip", "off"]:
		var game := DiceExpeditionMatch.new(88)
		var player := game._players[0]
		player.tile = 12
		player.energy = 6
		player.shield = 1
		game._decks[1].assign([
			{"kind": "Monster", "name": "Test Striker", "value": 8, "attack_faces": [2, 2, 2, 2, 2, 2]},
			{"kind": "Treasure", "name": "Second", "value": 5}])
		screen._open_match(game)
		screen._turn_button.pressed.emit()
		screen._motion.button_pressed = mode != "off"
		screen._view.decks[0].pressed.emit()
		if mode != "off":
			screen._playback.pause()
			_wait_for_fight(screen)
			_check(screen._encounter._index == 0 and screen._encounter.visible, "farm waits on the first draw's fight")
			if mode == "skip":
				screen._encounter._next.pressed.emit()
				screen._encounter._roll.custom_step(0.20)
				_check(screen._encounter._dice[0].visible and screen._encounter._dice[0].face == 0,
					"skip interrupts the die before it settles")
				screen._skip_feedback()
				_check(not screen._encounter.visible and not screen._encounter._dice[0].visible,
					"skip clears the arena, dice and remaining animation")
			else:
				var exchanges := _complete_fight(screen)
				_check(exchanges >= 2, "each farm combat exchange waits for its own Roll")
				screen._playback.pause()
				screen._playback.custom_step(0.96)
				_check(not screen._encounter.visible and screen._view.decks[0]._caption != null
					and "5 gold" in screen._view.decks[0]._caption.text,
					"the second card follows the fight")
				screen._playback.custom_step(2.0)
		var state := game.serialize()
		var log := screen._log.get_parsed_text()
		if mode == "complete":
			expected = state
			expected_log = log
			_check("Drew 5 gold" in log and screen._playback == null and screen._view.decks[0].cards == 0,
				"continuing settles the public deck count and both draw results")
		else:
			_check(state == expected and log == expected_log, "playback %s preserves RNG, decks and log" % mode)


func _complete_fight(screen: DiceExpeditionScreen) -> int:
	var encounter := screen._encounter
	var rolls := 0
	for step: int in range(32):
		if encounter._next.text == "Continue":
			encounter._next.pressed.emit()
			encounter._intro.custom_step(0.35)
			break
		var before := screen._match.serialize()
		encounter._next.pressed.emit()
		var roll = encounter._roll
		if roll == null:
			break
		encounter._next.pressed.emit()
		_check(encounter._roll == roll, "a second click during a roll cannot start another exchange")
		roll.pause()
		roll.custom_step(8.0)
		_check(screen._match.serialize() == before, "revealing an exchange spends no RNG or resources")
		rolls += 1
	return rolls


func _test_deck_items(screen: DiceExpeditionScreen) -> void:
	var game := DiceExpeditionMatch.new(18)
	game._players[0].tile = 15
	game._players[0].give_item("Shovel")
	game._decks[1].assign([{"kind": "Nothing", "name": "Blank"},
		{"kind": "Treasure", "name": "Shovel gold", "value": 4}])
	screen._open_match(game)
	screen._motion.button_pressed = true
	screen._turn_button.pressed.emit()
	screen._submit({"kind": "use", "item": "Shovel"})
	screen._playback.pause()
	screen._playback.custom_step(2.10)
	_check(screen._view.decks[0]._caption != null and "4 gold" in screen._view.decks[0]._caption.text,
		"Shovel pulls two cards from the same physical stack")
	screen._skip_feedback()

	game = DiceExpeditionMatch.new(18)
	game._players[0].tile = 15
	game._players[0].give_item("Pickaxe")
	game._decks[1].assign([{"kind": "Nothing", "name": "Blank"},
		{"kind": "Treasure", "name": "Choice", "value": 5}])
	screen._open_match(game)
	screen._turn_button.pressed.emit()
	screen._submit({"kind": "use", "item": "Pickaxe"})
	screen._playback.custom_step(1.0)
	_check(screen._view.decks[0].disabled and screen._action_list.get_child_count() == 2
		and game.private_snapshot(1).pick_options.is_empty(), "a pending Pickaxe draw stays private")
	screen._submit({"kind": "mine", "pick": 1})
	screen._playback.pause()
	screen._playback.custom_step(0.83)
	_check(screen._view.decks[0]._caption != null and "5 gold" in screen._view.decks[0]._caption.text
		and game.serialize().decks[1][0].kind == "Nothing",
		"the chosen Pickaxe card flies out and leaves the unchosen top card")
	screen._skip_feedback()


func _test_bot_draw_privacy(screen: DiceExpeditionScreen) -> void:
	var settings := DiceExpeditionSettings.create({"seats": 2, "humans": 1})
	var game := DiceExpeditionMatch.new(246, null, settings)
	game._players[1].tile = 12
	game._decks[1].assign([{"kind": "Treasure", "name": "Private gold", "value": 5}])
	game.submit({"actor": 0, "revision": 0, "action": {"kind": "end_turn"}})
	screen._open_match(game)
	screen._motion.button_pressed = true
	screen._commit({"kind": "mine"}, true)
	screen._playback.pause()
	screen._playback.custom_step(0.22)
	var stack := screen._view.decks[0]
	_check(stack._current != null and stack._current.texture == DiceExpeditionDeck.Style.deck_back(1)
		and stack._caption != null and stack._caption.text == "Card drawn", "bot mining shows only the card back and a public caption")
	screen._skip_feedback()
	_check(stack._drawn.get_child_count() == 0 and "5 gold" not in screen._log.get_parsed_text(),
		"settling a bot draw leaves no private reveal")
	var before := game.serialize()
	screen._draw_from_stack(1)
	_check(game.serialize() == before and stack.disabled and stack.cards == 0,
		"an empty stack cannot spend an action")


func _test_duel_presentation(screen: DiceExpeditionScreen) -> void:
	var game := DiceExpeditionMatch.new(71)
	game._players[0].tile = 12
	game._players[0].energy = 10
	game._players[0].sword = 1
	game._players[1].tile = 13
	game._players[1].energy = 10
	game._players[1].give_item("Bow")
	screen._open_match(game)
	screen._turn_button.pressed.emit()
	screen._submit({"kind": "attack_player", "target": 1})
	screen._playback.pause()
	_wait_for_fight(screen)
	var encounter := screen._encounter
	_check("Player 1  vs  Player 2" == encounter._title.text, "a duel shows both prospectors")
	for strike: int in range(2):
		encounter._next.pressed.emit()
		encounter._roll.pause()
		encounter._roll.custom_step(12.0)
	var steps := encounter._modifier_steps(encounter._event.exchanges[encounter._index - 1].right, 1)
	_check(encounter._dice[1].visible and steps.any(func(step: Dictionary) -> bool: return step.label == "+1 bonus")
		and not steps.any(func(step: Dictionary) -> bool: return "Bow" in step.label),
		"the rival's modifiers animate without naming private equipment")

	screen._skip_feedback()

	var settings := DiceExpeditionSettings.create({"humans": 1})
	game = DiceExpeditionMatch.new(71, null, settings)
	game._players[0].tile = 12
	game._players[1].tile = 13
	game.submit({"actor": 0, "revision": 0, "action": {"kind": "end_turn"}})
	screen._open_match(game)
	screen._commit({"kind": "attack_player", "target": 0}, true)
	screen._playback.pause()
	_wait_for_fight(screen)
	_check(encounter.visible and not encounter._next.visible and encounter._roll != null,
		"bot-initiated fights use the same arena and roll automatically")
	var accepted := game.serialize()
	for exchange: int in range(20):
		var roll = encounter._roll
		if roll == null:
			break
		roll.pause()
		roll.custom_step(8.0)
	_check(encounter._intro != null and "takes" in encounter._title.text,
		"automatic playback holds the result before leaving the arena")
	encounter._intro.custom_step(1.12)
	encounter._intro.custom_step(0.32)
	screen._playback.custom_step(4.0)
	_check(not encounter.visible and game.serialize() == accepted and screen._playback == null,
		"automatic playback finishes and returns to the board without another command")


func _test_setup(screen: DiceExpeditionScreen) -> void:
	screen._show_setup()
	var setup := screen._setup
	_check(setup.visible and setup._tiles.size() == 60, "setup exposes the full editable grid")
	_check(screen._view._camera_available() and screen._view._gameplay_blocked,
		"setup leaves the camera available while blocking gameplay")
	var generated: Dictionary = setup._read_inputs()
	var generated_board: DiceExpeditionBoard = generated.board
	_check(generated_board.layout() == DiceExpeditionBoard.generate(generated.seed).layout()
		and setup._tiles[0].disabled, "setup defaults to a generated, read-only preview")
	setup._seed.grab_focus()
	var before_pan := screen._view._rig.position
	Input.action_press(&"pan_right")
	await process_frame
	await process_frame
	Input.action_release(&"pan_right")
	_check(screen._view._rig.position == before_pan, "a focused seed field has priority over camera keys")
	setup._map_mode.select(1)
	setup._change_map_mode(1)
	setup._brush.select(4)
	setup._paint(0)
	setup._start()
	_check(setup.visible and setup._status.text.begins_with("Fix"), "blocked exit prevents match setup")
	setup._brush.select(3)
	setup._paint(0)
	setup._select_lineup(3, 1)
	setup._fields.round_limit.value = 2
	setup._fields.start_energy.value = 6
	setup._fields.bot_lookahead.value = 3
	setup._fields.boss_arrival.value = 0
	var striker: Dictionary = setup._profile_fields[1]
	var previous_odds: String = striker.odds.text
	striker.hp.value = 8
	_check(striker.odds.text != previous_odds, "editing monster HP refreshes the exact odds")
	setup._trials.value = 1
	setup._toggle_study()
	for frame: int in range(120):
		if setup._study == null:
			break
		await process_frame
	_check(setup._report.text.begins_with("1 / 1 matched games") and "Zone 2" in setup._report.text,
		"in-game balance tab exposes completed draw counts by zone")
	setup._start()
	_check(screen._confirm.visible, "a valid replacement prompts before discarding the current match")
	screen._confirm.confirmed.emit()
	await _wait_prepared(screen)
	screen._confirm.hide()
	_check(screen._state.players.size() == 3 and screen._state.human_count == 1, "setup launches a solo match")
	_check(screen._settings.enemy_profiles[0][1][0] == 8, "the edited enemy profile is used in the new match")
	_check(screen._settings.bot_lookahead == 3, "custom setup applies the selected difficulty")
	screen._turn_button.pressed.emit()
	screen._turn_button.pressed.emit()
	_check(screen._bot_turn() and not screen._private.visible and not screen._turn_button.visible,
		"automated turn does not expose a human handoff or private cards")
	_check(screen._status.text == "Bot 2 · %s is taking a turn." % screen._policy.style_name(screen._match, 1),
		"the active bot's play style appears in the HUD")
	screen.set_process(false)
	await _rotate_with_hud_focus(screen)
	screen.set_process(true)
	var before := screen._match.serialize()
	screen._controls_button.pressed.emit()
	await process_frame
	await process_frame
	_check(screen._controls_dialog.visible and screen._match.serialize() == before,
		"bot turns wait while Controls is open")
	screen._controls_dialog.get_ok_button().pressed.emit()
	for frame: int in range(120):
		if not screen._bot_turn():
			break
		await process_frame
	_check(screen._state.actor == 0 and screen._state.round == 2 and screen._state.revision > 3,
		"computer turns resolve and return control to the human")


func _test_boss_feedback(screen: DiceExpeditionScreen) -> void:
	var settings := DiceExpeditionSettings.create({
		"seats": 1, "humans": 1, "boss_arrival": 1, "boss_advance": 1, "rolled_enemies": 0,
	})
	var game := DiceExpeditionMatch.new(31, null, settings)
	game._players[0].tile = 42
	game._players[0].sword = 3
	screen._open_match(game)
	screen._motion.button_pressed = true
	screen._turn_button.pressed.emit()
	screen._turn_button.pressed.emit()
	_check(screen._playback != null and game.snapshot().first_closed_zone == 3
		and screen._view._board._collapse_row == -1, "boss collapse commits before the visual sequence")
	screen._motion.button_pressed = false
	_check(screen._view._board._collapse_row == 6 and screen._state.players[0].tile == 36
		and not screen._view._board._tile_roots_by_id["42"].visible,
		"skipping boss feedback still hides the closed zone and lands the ejected pawn")
	screen._turn_button.pressed.emit()
	var log_text := screen._log.get_parsed_text()
	_check("Boss rolls" in log_text and "Zone 3 collapses" in log_text and "to advance" not in log_text,
		"the resolved boss roll and collapse stay in the log")


func _test_full_solo(screen: DiceExpeditionScreen) -> void:
	screen._open_match(DiceExpeditionMatch.new(20261128, null, DiceExpeditionSettings.create({"humans": 1})))
	screen._show_front()
	_check(screen._resume.visible, "an open match can be resumed from the menu")
	screen._resume.pressed.emit()
	screen._turn_button.pressed.emit()
	screen._choose_tile(12)
	screen._view.decks[0].pressed.emit()
	_check(screen._state.deck_remaining[0] == 48 and "Drew 4 gold." in screen._log.get_parsed_text()
		and screen._private.text == "Carried gold  4", "solo play farms two cards and reveals the Treasure")
	screen._choose_tile(0)
	_check(screen._state.players[0].bank == 4 and "banks 4 gold" in screen._log.get_parsed_text(),
		"returning to the Exit banks the mined Treasure")
	for round_number: int in range(1, 16):
		if not screen._bot_turn():
			if not screen._turn_open:
				screen._turn_button.pressed.emit()
			screen._turn_button.pressed.emit()
		if round_number == 1:
			var log := screen._log.get_parsed_text()
			_check("banks 4 gold" in log and "Drew 4 gold." not in log,
				"the handoff keeps public banking feedback and clears private draws")
		for frame: int in range(120):
			if not screen._bot_turn():
				break
			await process_frame
		_check(not screen._bot_turn(), "opponents finish round %d" % round_number)
	_check(screen._state.complete and screen._front.visible and screen._results.visible
		and "Player 1" in screen._results.text and "gold" in screen._results.text,
		"the 15-round match ends on a ranked results screen")
	screen._resume.pressed.emit()
	_check(screen._view.visible and not screen._turn_button.visible, "the completed board remains inspectable")
	screen._show_front()
	screen._solo_difficulty.select(3)
	screen._solo.pressed.emit()
	await _wait_prepared(screen)
	_check(not screen._front.visible and screen._state.round == 1 and screen._state.human_count == 1,
		"play again launches a fresh solo match from results")
	_check(screen._settings.bot_lookahead == 4, "solo quick start uses the selected difficulty")


func _test_rolled_boss(screen: DiceExpeditionScreen) -> void:
	var settings := DiceExpeditionSettings.create({"seats": 1, "humans": 1,
		"boss_arrival": 1, "boss_hp": 1, "boss_attack": 0})
	var game := DiceExpeditionMatch.new(31, null, settings)
	game._players[0].tile = 42
	game._players[0].sword = 3
	screen._open_match(game)
	screen._motion.button_pressed = true
	screen._turn_button.pressed.emit()
	_check(screen._view._boss_marker.visible and screen._round_label.text == "Round 1 / 15   ·   Boss in Zone 3",
		"the boss marker and its current zone are visible")
	for button: Node in screen._action_list.get_children():
		if button is Button and button.text.begins_with("Fight boss"):
			button.pressed.emit()
			break
	screen._playback.pause()
	_wait_for_fight(screen)
	_check(screen._encounter.visible and "Boss" in screen._encounter._title.text
		and not screen._state.complete, "the boss appears before the results screen")
	_check(_complete_fight(screen) == 1, "the winning clash resolves the one-HP boss in one exchange")
	var playback := screen._playback
	playback.pause()
	playback.custom_step(3.0)
	_check(screen._state.complete and screen._results.visible and "defeated the boss" in screen._results.text,
		"continuing after the boss victory opens scoring")
	screen._motion.button_pressed = false


func _check(ok: bool, explanation: String) -> void:
	if not ok:
		_failures += 1
		push_error(explanation)


func _wait_prepared(screen: DiceExpeditionScreen) -> void:
	for frame: int in range(8):
		if not screen._preparing:
			break
		await process_frame
	_check(not screen._preparing, "match preparation completes within bounded frames")
