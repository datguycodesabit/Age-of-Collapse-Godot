extends SceneTree
const Room := preload("res://game/network/room.gd")
const Codes := preload("res://game/network/room_codes.gd")
func _initialize() -> void:
	var occupied := {}
	for index: int in range(1000):
		var code := Codes.generate(occupied)
		assert(code.length() == 5 and not occupied.has(code))
		for letter: String in code:
			assert(letter in Codes.ALPHABET)
		occupied[code] = true
	var attempts := [0]
	var collided := Codes.generate({"AAAAA": true}, func() -> PackedByteArray:
		attempts[0] += 1
		return PackedByteArray([0,0,0,0,0] if attempts[0] == 1 else [1,1,1,1,1]))
	assert(collided == "BBBBB" and attempts[0] == 2)
	assert(Codes.generate({"AAAAA": true}, func() -> PackedByteArray: return PackedByteArray([0,0,0,0,0])).is_empty())
	var room := Room.new()
	assert(room.join("", " Ada ") == 0)
	assert(room.join("", "bad\nname") == -1 and room.seats.size() == 1)
	var settings: Dictionary = room.settings.duplicate(true)
	settings.seats = 2
	settings.humans = 2
	assert(room.configure(settings, room.layout))
	assert(not room.start())
	assert(room.join("", "Bo") == 1)
	assert(room.project(0).settings.player_names == ["Ada", "Bo"])
	assert(room.start())
	assert(room.join() == -1)
	assert(room.join(room.seats[0].token, "Imposter") == 0)
	assert(room.project(1).settings.player_names == ["Ada", "Bo"])
	assert(room.game.settings_values().player_names == ["Ada", "Bo"])
	var before := room.game.serialize()
	assert(not room.game.submit({"actor": 1, "revision": 0, "action": {"kind": "end_turn"}}).accepted)
	assert(before == room.game.serialize())
	var events: Array[Dictionary] = [{"kind": "card_drawn", "actor": 0, "card": {"kind": "Treasure", "value": 99}}]
	assert(room.project(1, events).events[0].kind == "hidden_draw")
	assert(room.project(0, events).events[0].card.value == 99)
	assert(not room.project(1).has("decks"))
	var exchanges: Array = [{"left": {"die": 3, "total": 6, "bow": 3, "grenade": 0}, "right": {"die": 2, "total": 2}, "net": 4}]
	var combat: Array[Dictionary] = [{"kind": "combat", "actor": 0, "exchanges": exchanges}]
	assert(not room.project(1, combat).events[0].exchanges[0].left.has("bow"))
	assert(room.project(0, combat).events[0].exchanges[0].left.bow == 3)
	assert(combat[0].exchanges[0].left.bow == 3)
	var configured := Room.new()
	configured.join()
	var invalid: Dictionary = configured.settings.duplicate(true)
	invalid.humans = 0
	assert(not configured.configure(invalid, configured.layout))
	var layout_before: Dictionary = configured.layout.duplicate(true)
	assert(not configured.configure({"seats": 2, "humans": 2}, {"rows": [], "gates": []}))
	assert(configured.layout == layout_before)
	# Pickaxe choices and already-held items belong only to their owner.
	for tile: int in range(6, 24):
		if room.game._board.mark(tile) == "M":
			room.game._players[0].tile = tile
			break
	room.game._players[0].give_item("Pickaxe")
	room.game._decks[1].assign([{"kind": "Treasure", "name": "Private gold", "value": 23}, {"kind": "Nothing", "name": "Blank"}])
	var pick_result := room.game.submit({"actor": 0, "revision": 0, "action": {"kind": "use", "item": "Pickaxe"}})
	assert(pick_result.accepted)
	assert(room.project(0).hand.pick_options.size() == 2)
	assert(room.project(1).hand.pick_options.is_empty())
	var mine := room.game.submit({"actor": 0, "revision": 1, "action": {"kind": "mine", "pick": 0}})
	assert(mine.accepted)
	assert(room.project(0).hand.carried.has(23))
	assert(not room.project(1).hand.carried.has(23))
	assert(room.project(1, mine.events).events[0].kind == "hidden_draw")
	var committed := room.game.serialize()
	assert(not room.game.submit({"actor": 0, "revision": 1, "action": {"kind": "mine", "pick": 0}}).accepted)
	assert(room.game.serialize() == committed)
	print("PASS: online rooms")
	quit()
