extends SceneTree
const Scene := preload("res://game/presentation/dice_expedition.tscn")
const Room := preload("res://game/network/room.gd")
var screen: DiceExpeditionScreen
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		printerr("FAIL: " + message)

func packet(room: RefCounted, events: Array[Dictionary] = [], action: Dictionary = {}) -> Dictionary:
	var data: Dictionary = room.project(screen._online_seat, events)
	data.room = "combat-test"
	data.action = action
	return screen._online_numbers(JSON.parse_string(JSON.stringify(data)))

func fixture(viewer: int, actor: int, seats: int = 2) -> RefCounted:
	var room := Room.new()
	for seat: int in range(seats):
		room.join()
	var settings: Dictionary = room.settings.duplicate(true)
	settings.seats = seats
	settings.humans = seats
	room.configure(settings, {"rows": DiceExpeditionRules.ROWS, "gates": DiceExpeditionRules.GATES})
	room.start()
	if actor == 1:
		room.game.submit({"actor": 0, "revision": 0, "action": {"kind": "end_turn"}})
	room.game._players[actor].tile = 15
	room.game._players[actor].energy = 3
	room.game._decks[1].assign([{"kind": "Monster", "name": "Test Striker", "value": 20,
		"attack_faces": [10, 10, 10, 10, 10, 10]}])
	screen._online_socket = WebSocketPeer.new()
	screen._online_seat = viewer
	screen._online_match_room = ""
	screen._online_dialog.popup_centered()
	screen._receive_online_match(packet(room))
	check(not screen._online_dialog.visible, "starting the online match closes its lobby")
	screen._motion.button_pressed = true
	return room

func enter_fight() -> bool:
	if screen._playback == null:
		check(false, "online command starts playback")
		return false
	screen._playback.pause()
	for step: int in range(128):
		if screen._encounter.visible:
			break
		screen._playback.custom_step(0.15)
	if not screen._encounter.visible:
		check(false, "committed combat opens the encounter")
		return false
	if screen._encounter._intro != null:
		screen._encounter._intro.custom_step(0.60)
	return true

func _run() -> void:
	root.size = Vector2i(1280, 720)
	screen = Scene.instantiate()
	root.add_child(screen)
	await process_frame
	await process_frame
	_test_guest_queue()
	_test_host()
	_test_duel_participant(1, false)
	_test_duel_participant(2, true)
	_test_spectator_catchup()
	_test_missing_revision()
	_test_manual_backlog()
	_test_preserve_queued_participation()
	await _test_pending_action()
	screen.queue_free()
	await process_frame
	await process_frame
	if failures == 0:
		print("PASS: online combat controls")
	quit(1 if failures else 0)

func _test_pending_action() -> void:
	var room := fixture(0, 0)
	room.game._players[0].carried.assign([3, 5])
	screen._match.view = packet(room)
	screen.set_process(false)
	screen._motion.button_pressed = false
	var listener := TCPServer.new()
	check(listener.listen(0, "127.0.0.1") == OK, "local action acknowledgment test listens")
	var client := WebSocketPeer.new()
	client.connect_to_url("ws://127.0.0.1:%d" % listener.get_local_port())
	var server := WebSocketPeer.new()
	var accepted := false
	var deadline := Time.get_ticks_msec() + 2000
	while Time.get_ticks_msec() < deadline:
		client.poll()
		if not accepted and listener.is_connection_available():
			server.accept_stream(listener.take_connection())
			accepted = true
		if accepted:
			server.poll()
		if server.get_ready_state() == WebSocketPeer.STATE_OPEN and client.get_ready_state() == WebSocketPeer.STATE_OPEN:
			break
		await process_frame
	if client.get_ready_state() != WebSocketPeer.STATE_OPEN:
		check(false, "local action acknowledgment test connects")
		listener.stop()
		screen.set_process(true)
		return
	screen._online_socket = client
	screen._refresh()
	screen._commit({"kind": "move", "tile": 14}, false)
	screen._commit({"kind": "move", "tile": 14}, false)
	await process_frame
	server.poll()
	check(screen._online_action_pending and screen._turn_button.disabled and screen._actions.is_empty()
		and server.get_available_packet_count() == 1, "rapid repeat clicks send exactly one action before acknowledgment")
	server.get_packet()
	screen._receive_online_match(packet(room))
	check(screen._online_action_pending, "presence updates cannot acknowledge an uncommitted command")
	server.send_text(JSON.stringify({"error": "Request unavailable"}))
	await process_frame
	screen._poll_online(0.01)
	check(not screen._online_action_pending and not screen._actions.is_empty(), "a server rejection restores legal input")
	screen._commit({"kind": "move", "tile": 14}, false)
	await process_frame
	server.poll()
	check(server.get_available_packet_count() == 1, "a rejected command can be retried")
	server.get_packet()
	var result: CommandResult = room.game.submit({"actor": 0, "revision": 0, "action": {"kind": "move", "tile": 14}})
	server.send_text(JSON.stringify(packet(room, result.events, {"kind": "move", "tile": 14})))
	await process_frame
	screen._online_action_elapsed = 9.9
	screen._poll_online(1.0)
	check(not screen._online_action_pending and screen._state == room.game.snapshot(), "new authoritative revision acknowledges the action")
	check(client.get_ready_state() == WebSocketPeer.STATE_OPEN, "a buffered acknowledgment survives a long browser frame")
	check("Carried gold  8" in screen._private.text, "a JSON treasure hand renders its actual total after acknowledgment")
	screen._commit({"kind": "move", "tile": 13}, false)
	screen._poll_online(10.1)
	check(client.get_ready_state() != WebSocketPeer.STATE_OPEN, "an unacknowledged action times out into reconnect instead of blocking forever")
	server.close()
	listener.stop()
	screen._online_action_pending = false
	screen._online_socket = null
	screen.set_process(true)

func _test_preserve_queued_participation() -> void:
	var room := fixture(1, 0)
	room.game._players[1].tile = 12
	room.game._players[1].energy = 3
	screen._match.view = packet(room)
	screen._state = room.game.snapshot()
	var passed: CommandResult = room.game.submit({"actor": 0, "revision": 0, "action": {"kind": "end_turn"}})
	screen._receive_online_match(packet(room, passed.events, {"kind": "end_turn"}))
	var fought: CommandResult = room.game.submit({"actor": 1, "revision": 1, "action": {"kind": "mine"}})
	screen._receive_online_match(packet(room, fought.events, {"kind": "mine"}))
	var following: CommandResult = room.game.submit({"actor": 0, "revision": 2, "action": {"kind": "end_turn"}})
	screen._receive_online_match(packet(room, following.events, {"kind": "end_turn"}))
	screen._advance_online_playback()
	if enter_fight():
		check(not screen._encounter._automatic and screen._encounter._event.actor == 1
			and screen._online_updates.size() == 1, "catch-up retains a queued participating fight between public updates")
	screen._skip_feedback()
	screen._advance_online_playback()
	check(screen._state == room.game.snapshot(), "continuing the preserved fight finishes on the latest board")

func _test_spectator_catchup() -> void:
	var room := fixture(1, 0)
	var combat: CommandResult = room.game.submit({"actor": 0, "revision": 0, "action": {"kind": "mine"}})
	screen._receive_online_match(packet(room, combat.events, {"kind": "mine"}))
	screen._advance_online_playback()
	if not enter_fight():
		return
	check(screen._encounter._automatic, "uninvolved viewer plays the combat automatically")
	var actor: int = room.game.snapshot().actor
	var next: CommandResult = room.game.submit({"actor": actor, "revision": room.game.snapshot().revision,
		"action": {"kind": "end_turn"}})
	screen._receive_online_match(packet(room, next.events, {"kind": "end_turn"}))
	screen._advance_online_playback()
	check(screen._playback == null and not screen._encounter.visible and screen._state == room.game.snapshot(),
		"new server turns end stale spectator combat and catch up immediately")

func _test_missing_revision() -> void:
	var room := fixture(0, 0)
	for ignored: int in range(3):
		var actor: int = room.game.snapshot().actor
		room.game.submit({"actor": actor, "revision": room.game.snapshot().revision, "action": {"kind": "end_turn"}})
	# A reconnect snapshot may skip packets and carry no transition history.
	screen._receive_online_match(packet(room, [{"kind": "round_started", "round": 99}], {"kind": "end_turn"}))
	screen._advance_online_playback()
	check(screen._playback == null and screen._state == room.game.snapshot(),
		"a revision gap snaps to the full authoritative board instead of animating from stale positions")

func _test_manual_backlog() -> void:
	var room := fixture(1, 1)
	var fight: CommandResult = room.game.submit({"actor": 1, "revision": room.game.snapshot().revision,
		"action": {"kind": "mine"}})
	screen._receive_online_match(packet(room, fight.events, {"kind": "mine"}))
	screen._advance_online_playback()
	if not enter_fight():
		return
	var playback := screen._playback
	for ignored: int in range(6):
		var actor: int = room.game.snapshot().actor
		var result: CommandResult = room.game.submit({"actor": actor, "revision": room.game.snapshot().revision,
			"action": {"kind": "end_turn"}})
		screen._receive_online_match(packet(room, result.events, {"kind": "end_turn"}))
	check(screen._playback == playback and screen._encounter._next.text == "Roll"
		and screen._encounter._sync_notice.visible, "queued turns preserve a participating fight and explain the live-state difference")
	var committed: Dictionary = room.game.serialize()
	screen._skip_feedback()
	screen._advance_online_playback()
	check(screen._playback == null and screen._online_updates.is_empty() and screen._state == room.game.snapshot()
		and room.game.serialize() == committed, "finish or Skip drains old public animations without changing simulation state")

func _test_guest_queue() -> void:
	var room := fixture(1, 1)
	var result: CommandResult = room.game.submit({"actor": 1, "revision": room.game.snapshot().revision,
		"action": {"kind": "mine"}})
	check(result.accepted and room.game.snapshot().actor == 0, "guest combat can end the turn before visual playback finishes")
	var fight := packet(room, result.events, {"kind": "mine"})
	screen._receive_online_match(fight)
	screen._advance_online_playback()
	if not enter_fight():
		return
	var encounter := screen._encounter
	check(not encounter._automatic and encounter._active == 1 and encounter._next.visible and encounter._next.text == "Roll",
		"guest owns Roll regardless of next authoritative actor")
	var playback := screen._playback
	room.seats[0].connected = false
	screen._receive_online_match(packet(room))
	screen._advance_online_playback()
	check(screen._playback == playback and encounter.visible and encounter._index == 0 and encounter._next.text == "Roll",
		"same-revision presence update cannot skip a guest roll")
	check(not screen._match.view.connected[0], "presence still updates during a paused fight")
	var next: CommandResult = room.game.submit({"actor": 0, "revision": room.game.snapshot().revision,
		"action": {"kind": "end_turn"}})
	check(next.accepted, "host can commit the following turn")
	var following := packet(room, next.events, {"kind": "end_turn"})
	screen._receive_online_match(following)
	screen._receive_online_match(following)
	screen._advance_online_playback()
	check(screen._online_updates.size() == 1 and screen._playback == playback and encounter._next.text == "Roll",
		"newer and duplicate updates queue once without preempting manual combat")
	var committed: Dictionary = room.game.serialize()
	encounter._next.pressed.emit()
	check(encounter._roll != null, "guest Roll starts the committed exchange")
	if encounter._roll != null:
		encounter._roll.pause()
		encounter._roll.custom_step(12.0)
	check(encounter._next.text == "Continue" and room.game.serialize() == committed,
		"guest roll waits for Continue and spends no new resources or randomness")
	encounter._next.pressed.emit()
	if encounter._intro != null:
		encounter._intro.custom_step(0.35)
	if screen._playback != null:
		screen._playback.custom_step(30.0)
	check(screen._playback == null and not encounter.visible, "guest Continue finishes their own fight")
	screen._motion.button_pressed = false
	screen._advance_online_playback()
	check(screen._state == room.game.snapshot() and screen._online_updates.is_empty(), "queued turn catches up to authoritative state in order")
	screen._receive_online_match(fight)
	screen._advance_online_playback()
	check(screen._playback == null and screen._state == room.game.snapshot(), "old combat revision is never replayed")
	check(not screen._match.view.connected[0], "stale snapshots do not rewind connection status")

func _test_host() -> void:
	var room := fixture(0, 0)
	var result: CommandResult = room.game.submit({"actor": 0, "revision": 0, "action": {"kind": "mine"}})
	screen._receive_online_match(packet(room, result.events, {"kind": "mine"}))
	screen._advance_online_playback()
	if enter_fight():
		check(not screen._encounter._automatic and screen._encounter._active == 0, "host keeps manual Roll controls")
	screen._skip_feedback()

func _test_duel_participant(viewer: int, automatic: bool) -> void:
	var room := fixture(viewer, 0, 3)
	for seat: int in range(2):
		room.game._players[seat].sword = 1
		room.game._players[seat].give_item("Bow")
		room.game._players[seat].grenade = true
	room.game._players[1].tile = 16
	room.game._players[1].energy = 3
	# Rebase the initial public state to include the defender's position.
	screen._match.view = packet(room)
	screen._state = room.game.snapshot()
	var result: CommandResult = room.game.submit({"actor": 0, "revision": 0,
		"action": {"kind": "attack_player", "target": 1}})
	check(result.accepted, "duel fixture is legal")
	screen._receive_online_match(packet(room, result.events, {"kind": "attack_player", "target": 1}))
	screen._advance_online_playback()
	if enter_fight():
		check(screen._encounter._automatic == automatic, "duel participant controls Roll while uninvolved spectator watches automatically")
		if not automatic:
			check(screen._encounter._active == viewer and screen._encounter._next.text == "Roll", "defending guest uses their own manual controls")
		var encounter := screen._encounter
		var committed: Dictionary = room.game.serialize()
		if not automatic:
			encounter._next.pressed.emit()
		encounter._roll.pause()
		var exchange: Dictionary = encounter._event.exchanges[0]
		# Inspect the same first exchange for manual viewers and faster spectators.
		encounter._roll.set_speed_scale(1.0)
		encounter._automatic = false
		encounter._roll.custom_step(2.3)
		for side: int in range(2):
			var roll: Dictionary = exchange.left if side == 0 else exchange.right
			if side == viewer:
				continue
			check(not roll.has("sword") and not roll.has("bow") and not roll.has("grenade"),
				"opponent equipment stays private in the projection")
			check(encounter._roll_modifiers[side].visible
				and encounter._roll_modifiers[side].text == "+%d bonus" % (roll.total - roll.die),
				"redacted opponent bonus is visible before merging into its die value")
			check(encounter._roll_values[side].text == str(roll.die),
				"the lifted face keeps its raw value until the bonus arrives")
		encounter._roll.custom_step(3.7)
		check(encounter._roll_values[0].text == str(exchange.left.total)
			and encounter._roll_values[1].text == str(exchange.right.total),
			"the animated totals reach both committed attacks")
		for side: int in range(2):
			var roll: Dictionary = exchange.left if side == 0 else exchange.right
			var card = encounter._fighter_cards[side]
			check(card._faces[0] == 1 + roll.total - roll.die
				and card._faces[5] == 6 + roll.total - roll.die,
				"online duel cards show the six exact attacks for each fighter")
			if side != viewer:
				check("bonus" in card._explanation.text and not ("Bow" in card._explanation.text)
					and not ("Grenade" in card._explanation.text), "reference cards preserve opponent equipment privacy")
		check(room.game.serialize() == committed, "displaying hidden bonus arithmetic preserves the committed match")
	screen._skip_feedback()
