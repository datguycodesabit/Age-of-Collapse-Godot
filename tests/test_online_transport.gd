extends SceneTree
## Run against a dedicated server, or pass -- --url=wss://host/multiplayer.
var endpoint := "ws://127.0.0.1:8790"
var clients: Array[WebSocketPeer] = []
var states: Array[Dictionary] = []
var tokens: Array[String] = []
var code := ""

func _initialize() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--url="):
			endpoint = argument.trim_prefix("--url=")
	_run.call_deferred()

func require(condition: bool, message: String) -> void:
	if not condition:
		printerr("FAIL: online transport · " + message)
		quit(1)
		# Stop this coroutine immediately. External watchdog also bounds the suite.
		assert(condition, message)

func receive(socket: WebSocketPeer) -> Dictionary:
	var deadline := Time.get_ticks_msec() + 5000
	while Time.get_ticks_msec() < deadline:
		socket.poll()
		if socket.get_available_packet_count():
			var data: Variant = JSON.parse_string(socket.get_packet().get_string_from_utf8())
			if data is Dictionary:
				return data
		await process_frame
	require(false, "response timeout")
	return {}

func send(socket: WebSocketPeer, message: Dictionary) -> void:
	message.v = 1
	require(socket.send_text(JSON.stringify(message)) == OK, "send")

func connect_peer() -> WebSocketPeer:
	var socket := WebSocketPeer.new()
	socket.inbound_buffer_size = 1048576
	socket.handshake_headers = PackedStringArray(["Origin: https://play.dalioprojects.com"])
	socket.connect_to_url(endpoint)
	var deadline := Time.get_ticks_msec() + 5000
	while socket.get_ready_state() != WebSocketPeer.STATE_OPEN and Time.get_ticks_msec() < deadline:
		socket.poll()
		await process_frame
	require(socket.get_ready_state() == WebSocketPeer.STATE_OPEN, "connect")
	return socket

func broadcast() -> void:
	for i: int in range(clients.size()):
		states[i] = await receive(clients[i])
		require(not states[i].has("error"), "unexpected server rejection")

func action(seat: int, value: Dictionary) -> void:
	var revision := int(states[seat].state.revision)
	send(clients[seat], {"kind": "action", "revision": revision, "action": value})
	await broadcast()
	require(int(states[seat].state.revision) == revision + 1, "action revision")

func match_run(count: int) -> void:
	clients.clear()
	states.clear()
	tokens.clear()
	clients.append(await connect_peer())
	states.append({})
	send(clients[0], {"kind": "create", "name": "Ada"})
	var identity := await receive(clients[0])
	code = identity.room
	require(code.length() == 5, "five-character room code")
	tokens.append(identity.token)
	states[0] = await receive(clients[0])
	var settings: Dictionary = states[0].settings
	require(int(settings.sword_bonus) == 0, "new online rooms use reduced Sword bonuses")
	var defaults := DiceExpeditionSettings.create()
	for zone: int in range(1, 4):
		for profile: int in range(3):
			var expected := defaults.monster_profile(zone, profile)
			var actual: Array = settings.enemy_profiles[zone - 1][profile]
			require(int(actual[0]) == expected[0], "online default monster HP matches current rules")
			for face: int in range(6):
				require(int(actual[1][face]) == expected[1][face],
					"online default monster attacks match current rules")
	require(int(settings.boss_hp) == defaults.value("boss_hp")
		and int(settings.boss_attack) == defaults.value("boss_attack"),
		"online default boss matches current rules")
	settings.seats = count
	settings.humans = count
	settings.boss_arrival = 0
	send(clients[0], {"kind": "configure", "settings": settings, "layout": states[0].layout})
	await broadcast()
	for i: int in range(1, count):
		clients.append(await connect_peer())
		states.append({})
		send(clients[i], {"kind": "join", "room": " " + code.to_lower() + " ", "name": "Guest %d" % i})
		identity = await receive(clients[i])
		tokens.append(identity.token)
		await broadcast()
	send(clients[0], {"kind": "start"})
	await broadcast()
	require(states[0].started, "start")
	require(states[0].settings.player_names[0] == "Ada"
		and states[0].settings.player_names[count - 1] == "Guest %d" % (count - 1), "names reach every participant")
	# A second connection with the same private token resumes exactly that seat.
	var previous := clients[count - 1]
	clients[count - 1] = await connect_peer()
	send(clients[count - 1], {"kind": "join", "room": code, "token": tokens[count - 1]})
	identity = await receive(clients[count - 1])
	require(identity.token == tokens[count - 1], "resume token")
	await broadcast()
	previous.close()
	require(int(states[count - 1].seat) == count - 1, "resume seat")
	require(states[count - 1].settings.player_names[count - 1] == "Guest %d" % (count - 1), "reconnect preserves chosen name")
	# Forged actor identity is ignored. The connection's own seat remains authoritative.
	send(clients[1], {"kind": "action", "actor": 0, "revision": 0, "action": {"kind": "end_turn"}})
	var rejection := await receive(clients[1])
	require(rejection.has("error"), "reject wrong seat")
	await broadcast()
	require(int(states[0].state.revision) == 0, "rejection preserves revision")
	var limit := 0
	while not states[0].state.complete and limit < 200:
		var actor := int(states[0].state.actor)
		await action(actor, {"kind": "end_turn"})
		limit += 1
	require(states[0].state.complete, "full match completion")
	for state: Dictionary in states:
		require(state.state == states[0].state, "consistent final public state")
		require(not state.has("decks") and not state.has("rng"), "server secrets")
	for client: WebSocketPeer in clients:
		client.close()
	print("PASS: online transport %d players, resume, rejection and full match" % count)

func _run() -> void:
	await match_run(2)
	await match_run(5)
	print("PASS: online transport")
	quit()
