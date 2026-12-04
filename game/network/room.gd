extends RefCounted
## Room lifecycle and recipient projections, independent of transport.
var game: DiceExpeditionMatch
var settings: Dictionary = DiceExpeditionSettings.create().values()
var layout: Dictionary = DiceExpeditionBoard.generate(1).layout()
var seats: Array[Dictionary] = []
var touched := Time.get_ticks_msec()
var started := false

func join(token: String = "", player_name: String = "") -> int:
	if not DiceExpeditionSettings.check({"player_names": [player_name]}).is_empty():
		return -1
	for i: int in range(seats.size()):
		if seats[i].token == token and not token.is_empty():
			return i
	if not started:
		for i: int in range(seats.size()):
			if seats[i].token.is_empty():
				seats[i] = {"token": Crypto.new().generate_random_bytes(32).hex_encode(), "connected": true, "name": player_name.strip_edges()}
				return i
	if started or seats.size() >= int(settings.seats):
		return -1
	seats.append({"token": Crypto.new().generate_random_bytes(32).hex_encode(), "connected": true, "name": player_name.strip_edges()})
	return seats.size() - 1

func configure(values: Dictionary, board: Dictionary) -> bool:
	if started or not DiceExpeditionSettings.check(values).is_empty():
		return false
	if not values.has("seats") or not values.has("humans"):
		return false
	if int(values.seats) < maxi(2, seats.size()) or int(values.humans) != int(values.seats):
		return false
	if not board.get("rows") is Array or not board.get("gates") is Array:
		return false
	var candidate := DiceExpeditionBoard.create(board.rows, board.gates)
	if candidate == null:
		return false
	settings = DiceExpeditionSettings.create(values).values()
	settings.player_names = seats.map(func(seat: Dictionary) -> String: return seat.get("name", ""))
	layout = candidate.layout()
	return true

func start() -> bool:
	if started or seats.size() != int(settings.seats) or seats.size() < 2:
		return false
	for seat: Dictionary in seats:
		if not seat.connected or seat.token.is_empty():
			return false
	var seed_bytes := Crypto.new().generate_random_bytes(4)
	settings.player_names = seats.map(func(seat: Dictionary) -> String: return seat.get("name", ""))
	game = DiceExpeditionMatch.new(int(seed_bytes.decode_u32(0)),
		DiceExpeditionBoard.create(layout.rows, layout.gates), DiceExpeditionSettings.create(settings))
	started = true
	return true

func project(seat: int, events: Array[Dictionary] = []) -> Dictionary:
	settings.player_names = seats.map(func(member: Dictionary) -> String: return member.get("name", ""))
	var result := {"started": started, "seat": seat, "settings": settings, "layout": layout,
		"connected": seats.map(func(value: Dictionary) -> bool: return value.connected)}
	if not started:
		return result
	result.state = game.snapshot()
	result.hand = game.private_snapshot(seat)
	result.actions = game.legal_actions(seat)
	result.sites = game.open_mining_sites(seat)
	result.prices = {}
	for item: String in ["Sword", "Shield", "Boots"]:
		result.prices[item] = game.shop_price(seat, item)
	result.events = []
	for event: Dictionary in events:
		var visible := event.duplicate(true)
		if event.kind == "card_drawn" and int(event.actor) != seat:
			visible = {"kind": "hidden_draw", "actor": event.actor}
		if event.kind in ["combat", "duel"]:
			for exchange: Dictionary in visible.exchanges:
				if exchange.has("left"):
					if int(event.actor) != seat:
						_hide_bonuses(exchange.left)
					if event.kind == "duel" and int(event.target) != seat:
						_hide_bonuses(exchange.right)
				elif int(exchange.get("actor", event.actor)) != seat:
					_hide_bonuses(exchange)
		if event.kind == "use" and int(event.actor) != seat:
			visible.erase("gold")
		result.events.append(visible)
	return result

func _hide_bonuses(roll: Dictionary) -> void:
	for key: String in ["sword", "bow", "grenade"]:
		roll.erase(key)
