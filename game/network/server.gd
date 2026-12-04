extends SceneTree
const Room := preload("res://game/network/room.gd")
const Codes := preload("res://game/network/room_codes.gd")
var listener := TCPServer.new()
var peers: Dictionary = {}
var rooms: Dictionary = {}
var next_id := 0

func _initialize() -> void:
	var error := listener.listen(8790)
	if error != OK:
		quit(1)

func _process(_delta: float) -> bool:
	while listener.is_connection_available():
		var stream := listener.take_connection()
		if peers.size() >= 100:
			stream.disconnect_from_host()
			continue
		var socket := WebSocketPeer.new()
		socket.inbound_buffer_size = 262144
		socket.accept_stream(stream)
		next_id += 1
		peers[next_id] = {"socket": socket, "room": "", "seat": -1, "last": Time.get_ticks_msec(), "count": 0, "born": Time.get_ticks_msec()}
	for id: int in peers.keys():
		var peer: Dictionary = peers[id]
		peer.socket.poll()
		if peer.socket.get_ready_state() == WebSocketPeer.STATE_CONNECTING and Time.get_ticks_msec() - int(peer.born) > 5000:
			peer.socket.close()
			_disconnect(id)
			continue
		if peer.socket.get_ready_state() == WebSocketPeer.STATE_CLOSED:
			_disconnect(id)
			continue
		if peer.room.is_empty() and Time.get_ticks_msec() - int(peer.born) > 30000:
			peer.socket.close(1000, "Join timeout")
			continue
		while peer.socket.get_available_packet_count() > 0:
			var packet: PackedByteArray = peer.socket.get_packet()
			if packet.size() > 131072:
				peer.socket.close(1009)
				break
			var message: Variant = JSON.parse_string(packet.get_string_from_utf8())
			if message is Dictionary:
				_handle(id, message)
	var now := Time.get_ticks_msec()
	for code: String in rooms.keys():
		var room: RefCounted = rooms[code]
		var timeout := 3600000 if room.started else 1800000
		if room.started and room.game.snapshot().complete:
			timeout = 900000
		if now - room.touched > timeout:
			for id: int in peers.keys():
				if peers[id].room == code:
					peers[id].socket.close(1000, "Room expired")
			rooms.erase(code)
	return false

func _disconnect(id: int) -> void:
	var peer: Dictionary = peers[id]
	peers.erase(id)
	if rooms.has(peer.room):
		rooms[peer.room].seats[peer.seat].connected = false
		_broadcast(peer.room)

func _send(id: int, data: Dictionary) -> void:
	if not peers.has(id) or peers[id].socket.get_ready_state() != WebSocketPeer.STATE_OPEN:
		return
	data["v"] = 1
	peers[id].socket.send_text(JSON.stringify(data))

func _broadcast(code: String, events: Array[Dictionary] = [], action: Dictionary = {}) -> void:
	for id: int in peers:
		if peers[id].room == code:
			var data: Dictionary = rooms[code].project(peers[id].seat, events)
			data["room"] = code
			data["action"] = action
			_send(id, data)

func _handle(id: int, message: Dictionary) -> void:
	var peer: Dictionary = peers[id]
	if message.get("v") != 1:
		_send(id, {"error": "Reload to update the game"})
		return
	var now := Time.get_ticks_msec()
	if now - peer.last > 1000:
		peer.last = now
		peer.count = 0
	peer.count += 1
	if peer.count > 20:
		return
	var kind: String = str(message.get("kind", ""))
	if kind == "ping":
		_send(id, {"kind": "pong"})
		return
	if kind in ["create", "join"] and peer.room.is_empty():
		var code := str(message.get("room", "")).strip_edges().to_upper()
		if not message.get("name", "") is String or not DiceExpeditionSettings.check({"player_names": [message.get("name", "")]}).is_empty():
			_send(id, {"error": "Use a name of up to 20 visible characters"})
			return
		if kind == "create":
			if rooms.size() >= 20:
				_send(id, {"error": "Server full"})
				return
			code = Codes.generate(rooms)
			if code.is_empty():
				_send(id, {"error": "Could not create a room. Try again."})
				return
			rooms[code] = Room.new()
			print("Online room created · %d rooms · %d connections" % [rooms.size(), peers.size()])
		if not rooms.has(code):
			_send(id, {"error": "Room unavailable"})
			return
		var room: RefCounted = rooms[code]
		var seat: int = room.join(str(message.get("token", "")), message.get("name", ""))
		if seat < 0:
			_send(id, {"error": "Room full or already started"})
			return
		for other: int in peers.keys():
			if other != id and peers[other].room == code and peers[other].seat == seat:
				peers[other].room = ""
				peers[other].socket.close(1000, "Seat resumed elsewhere")
		peer.room = code
		peer.seat = seat
		room.seats[seat].connected = true
		room.touched = now
		_send(id, {"token": room.seats[seat].token, "room": code})
		_broadcast(code)
		return
	if not rooms.has(peer.room):
		return
	var room: RefCounted = rooms[peer.room]
	if kind == "release" and not room.started:
		var requested: Variant = message.get("seat", peer.seat)
		if not (requested is int or (requested is float and requested == floor(requested))):
			_send(id, {"error": "Invalid seat"})
			return
		var target := int(message.get("seat", peer.seat))
		if target >= 0 and target < room.seats.size() and (target == peer.seat or (peer.seat == 0 and target > 0 and not room.seats[target].connected)):
			if target == 0:
				for other: int in peers:
					if peers[other].room == peer.room:
						peers[other].socket.close(1000, "Host closed room")
				rooms.erase(peer.room)
			else:
				room.seats[target] = {"token": "", "connected": false}
				if target == peer.seat:
					peer.room = ""
					peer.socket.close(1000, "Left room")
				_broadcast_room_members(room)
		return
	var accepted := false
	var events: Array[Dictionary] = []
	var committed_action: Dictionary = {}
	if kind == "configure" and peer.seat == 0 and message.get("settings") is Dictionary and message.get("layout") is Dictionary:
		accepted = room.configure(_integers(message.settings), _normalize(message.layout))
	elif kind == "start" and peer.seat == 0:
		accepted = room.start()
		if accepted:
			print("Online match started · %d players" % room.seats.size())
	elif kind == "action" and room.started and message.get("action") is Dictionary and (message.get("revision") is int or (message.get("revision") is float and message.revision == floor(message.revision))):
		var command := {"actor": peer.seat, "revision": int(message.get("revision", -1)), "action": _integers(message.action)}
		var result: CommandResult = room.game.submit(command)
		accepted = result.accepted
		events = result.events
		if accepted:
			committed_action = command.action
	if accepted:
		room.touched = now
	else:
		_send(id, {"error": "Request unavailable"})
	_broadcast(peer.room, events, committed_action)

func _integers(data: Dictionary) -> Dictionary:
	return _normalize(data)

func _normalize(value: Variant) -> Variant:
	if value is float and value == floor(value):
		return int(value)
	if value is Dictionary:
		for key: Variant in value:
			value[key] = _normalize(value[key])
	elif value is Array:
		for index: int in range(value.size()):
			value[index] = _normalize(value[index])
	return value

func _broadcast_room_members(room: RefCounted) -> void:
	for code: String in rooms:
		if rooms[code] == room:
			_broadcast(code)
			return
