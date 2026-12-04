extends SceneTree
const Menu := preload("res://game/presentation/dice_expedition_online_menu.gd")
const Style := preload("res://game/presentation/dice_expedition_style.gd")
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func check(condition: bool, description: String) -> void:
	if not condition:
		failures += 1
		printerr("FAIL: " + description)

func _run() -> void:
	var menu := Menu.new()
	menu.theme = Style.build()
	root.add_child(menu)
	await process_frame
	menu.popup_centered()
	check(menu.tabs.current_tab == 0 and menu.entry.visible and not menu.lobby.visible,
		"entry starts on Create with lobby controls hidden")
	check(menu.count.get_selected_id() == 5 and not menu.resume_button.visible, "default seats and conditional rejoin")
	check(menu.player_name.visible and menu.player_name.max_length == 20, "Create and Join share a bounded name entry")
	menu.player_name.text = "Ada"
	menu.count.select(0)
	var created: Array[int] = []
	menu.create_requested.connect(func(seats: int) -> void: created.append(seats))
	menu.create_button.pressed.emit()
	check(created == [2], "selected player count is used by Create")
	menu.set_invite("abc123")
	check(menu.tabs.current_tab == 1 and menu.code.text == "abc123", "invite selects Join and fills code")
	var joined: Array[String] = []
	menu.join_requested.connect(func(code: String) -> void: joined.append(code))
	menu.join_button.pressed.emit()
	check(joined == ["ABC123"], "Join submits the normalized code")
	menu.set_busy(true)
	check(menu.create_button.disabled and menu.join_button.disabled and not menu.code.editable,
		"connection in progress disables duplicate entry actions")
	menu.show_entry(true)
	check(menu.resume_button.visible and not menu.resume_button.disabled, "saved seat can rejoin")
	var lobby := {"room": "TEST123", "seat": 0, "settings": {"seats": 5, "player_names": ["Ada", "Bo"]},
		"connected": [true, true, false], "started": false}
	menu.show_lobby(lobby, "http://localhost/#room=TEST123")
	check(menu.lobby.visible and not menu.entry.visible and menu.players.get_child_count() == 5,
		"lobby replaces entry and lists every seat")
	check("Ada" in menu.players.get_child(0).get_child(0).text
		and "Bo" in menu.players.get_child(1).get_child(0).text, "lobby uses chosen names")
	check(menu.setup_button.visible and menu.start_button.disabled and not menu.review_button.visible,
		"host sees Setup and gated Start")
	var released: Array[int] = []
	menu.release_requested.connect(func(seat: int) -> void: released.append(seat))
	(menu.players.get_child(2).get_child(1) as Button).pressed.emit()
	check(released == [2], "seat removal identifies the selected disconnected player")
	lobby.connected = [true, true, true, true, true]
	menu.show_lobby(lobby, "http://localhost/#room=TEST123")
	check(not menu.start_button.disabled, "full connected lobby enables Start")
	lobby.seat = 1
	menu.show_lobby(lobby, "http://localhost/#room=TEST123")
	check(not menu.setup_button.visible and not menu.start_button.visible and menu.review_button.visible,
		"guest sees View setup without host controls")
	for dimensions: Vector2i in [Vector2i(800, 600), Vector2i(1280, 720), Vector2i(1920, 1080)]:
		root.size = dimensions
		await process_frame
		await process_frame
		check(menu.get_global_rect().encloses(menu._panel.get_global_rect()),
			"lobby fits " + str(dimensions))
	menu.queue_free()
	var setup := DiceExpeditionSetup.new()
	root.add_child(setup)
	await process_frame
	setup.set_online_mode(true)
	setup._seed.text = "17"
	var settings := DiceExpeditionSettings.create({"seats": 3, "humans": 3, "round_limit": 4})
	var board := DiceExpeditionBoard.generate(172)
	setup.populate_configuration(settings.values(), board.layout())
	var inputs := setup._read_inputs()
	check(not inputs.is_empty() and inputs.settings.value("round_limit") == 4 and inputs.board.layout() == board.layout(),
		"reopening setup preserves rules and resolved layout")
	setup.queue_free()
	await process_frame
	if failures == 0:
		print("PASS: online menu")
	quit(1 if failures else 0)
