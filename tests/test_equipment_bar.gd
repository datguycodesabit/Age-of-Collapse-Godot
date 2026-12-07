extends SceneTree
const Scene := preload("res://game/presentation/dice_expedition.tscn")
const Room := preload("res://game/network/room.gd")
const OnlineView :=  preload("res://game/network/online_match.gd")
var failures := 0
var screen: DiceExpeditionScreen

func _initialize() -> void:
	_run.call_deferred()

func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		printerr("FAIL: " + message)

func card(item: String) -> Button:
	for button: Button in screen._equipment.cards.get_children():
		if button.get_meta("item") == item:
			return button
	return null

func open(game: DiceExpeditionMatch) -> void:
	screen._open_match(game)
	screen._motion.button_pressed = false
	screen._turn_pressed()

func _run() -> void:
	root.size = Vector2i(1280, 720)
	screen = Scene.instantiate()
	root.add_child(screen)
	await process_frame
	await process_frame
	_test_inventory()
	_test_targets()
	await _test_board_combat()
	_test_purchase_and_restore()
	_test_online_privacy()
	_test_online_theft()
	for dimensions: Vector2i in [Vector2i(800, 600), Vector2i(1280, 720), Vector2i(1920, 1080)]:
		root.size = dimensions
		await process_frame
		await process_frame
		check(screen._panel.get_global_rect().encloses(screen._equipment.get_global_rect()), "equipment fits dock at " + str(dimensions))
		check(screen._view.offset_bottom == -screen._panel.size.y, "board clears equipment dock")
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("/tmp/aoc-targeting.png")
	screen.queue_free()
	await process_frame
	await process_frame
	if failures == 0:
		print("PASS: equipment bar")
	quit(1 if failures else 0)

func _test_inventory() -> void:
	var game := DiceExpeditionMatch.new(18)
	game._players[0].tile = 15
	for item: String in ["Energy Potion", "Energy Potion", "Bow", "Coupon", "Energy Canister", "Pickaxe", "Shovel", "Speed Potion", "Grenade"]:
		game._players[0].give_item(item)
	open(game)
	check(card("Energy Potion") != null and "×2" in card("Energy Potion").text, "duplicate drawn equipment stacks")
	check(card("Bow").disabled and "Active" in card("Bow").text, "passive Bow is visible")
	check(card("Coupon").disabled and card("Energy Canister").disabled, "passive benefits stay represented")
	card("Energy Potion").pressed.emit()
	check(game.snapshot().players[0].energy == 7 and game.private_snapshot(0).items["Energy Potion"] == 1, "card uses one stored potion")
	card("Energy Potion").pressed.emit()
	check(game.snapshot().players[0].energy == 10 and card("Energy Potion") == null, "last consumed card leaves the bar")
	game._players[0].give_item("Energy Potion")
	screen._refresh()
	var before := game.serialize()
	check(card("Energy Potion").disabled and "full" in card("Energy Potion").tooltip_text, "full Energy keeps the potion visible and explains why")
	screen._equipment_pressed("Energy Potion")
	check(game.serialize() == before, "unavailable card spends no state or randomness")
	card("Speed Potion").pressed.emit()
	check(card("Speed Potion").disabled and "Active" in card("Speed Potion").text, "spent Speed Potion keeps an active-effect card")
	card("Grenade").pressed.emit()
	check(card("Grenade").disabled and "Armed" in card("Grenade").text, "armed Grenade stays visible")
	for action_button: Button in screen._action_list.get_children():
		check(not action_button.text.contains("Potion") and not action_button.text.contains("Shovel"), "item actions have one equipment-card entry")
	screen._turn_pressed()
	check(not screen._equipment.visible, "pass-and-play handoff hides private equipment")
	screen._turn_pressed()
	check(card("Energy Potion") == null, "next player cannot see the prior hand")
	# A real draw resolves into an owned equipment card.
	game = DiceExpeditionMatch.new(18)
	game._players[0].tile = 15
	game._decks[1].assign([{"kind": "Item", "name": "Shovel"}])
	open(game)
	screen._submit({"kind": "mine"})
	check(card("Shovel") != null and card("Shovel").disabled, "drawn equipment enters the bar even at an already-used site")

func _test_targets() -> void:
	var game := DiceExpeditionMatch.new(19)
	game._players[0].tile = 15
	game._players[1].tile = 16
	game._players[2].tile = 17
	game._players[1].carried.assign([5])
	game._players[0].give_item("Teleport Potion")
	game._players[0].give_item("Thief’s Tools")
	open(game)
	card("Teleport Potion").pressed.emit()
	check(screen._item_targets.visible and screen._target_choices.get_child_count() == 3, "one teleport card opens a legal player selector")
	(screen._target_choices.get_child(1) as Button).pressed.emit()
	check(screen._teleport_target == 1 and not screen._item_targets.visible, "selected target switches to destination markers")
	screen._choose_tile(12)
	check(game.snapshot().players[1].tile == 12 and card("Teleport Potion") == null, "teleport card submits the existing targeted command")
	var before := game.serialize()
	card("Thief’s Tools").pressed.emit()
	check(screen._theft_targeting and game.serialize() == before, "theft waits for an explicit board target")
	screen._choose_player(0)
	check(game.serialize() == before, "invalid theft target preserves card and RNG")
	screen._choose_player(1)
	check(game.private_snapshot(0).carried == [5] and card("Thief’s Tools") == null, "single-target theft uses one card")

func _test_purchase_and_restore() -> void:
	var game: DiceExpeditionMatch
	for seed_value: int in range(1, 101):
		var candidate := DiceExpeditionMatch.new(seed_value)
		candidate.submit({"actor": 0, "revision": 0, "action": {"kind": "move", "tile": 12}})
		candidate.submit({"actor": 0, "revision": 1, "action": {"kind": "mine"}})
		if candidate.snapshot().actor != 0 or candidate.snapshot().players[0].energy < 1 or DiceExpeditionPlayer.total(candidate.private_snapshot(0).carried) < 2:
			continue
		var result := candidate.submit({"actor": 0, "revision": 2, "action": {"kind": "move", "tile": 0}})
		if result.accepted:
			game = candidate
			break
	check(game != null, "seeded purchase fixture reaches the shop with gold")
	if game == null:
		return
	open(game)
	screen._submit({"kind": "buy", "item": "Boots"})
	check(card("Boots") != null and card("Boots").disabled and "Equipped" in card("Boots").text, "buying Boots immediately adds an equipped card")
	var restored := DiceExpeditionMatch.restore(game.serialize())
	check(restored != null, "existing save format restores the purchase journal")
	if restored != null:
		open(restored)
		check(card("Boots") != null and restored.snapshot().players[0].boots, "restored Boots are represented")
		for seat: int in range(5):
			restored.submit({"actor": seat, "revision": restored.snapshot().revision, "action": {"kind": "end_turn"}})
		check(restored.legal_actions(0).has({"kind": "move", "tile": 18}), "equipped Boots retain their four-square movement benefit")

func _test_online_privacy() -> void:
	var room := Room.new()
	room.join()
	room.join()
	var settings: Dictionary = room.settings.duplicate(true)
	settings.seats = 2
	settings.humans = 2
	room.configure(settings, room.layout)
	room.start()
	room.game._players[0].give_item("Energy Potion")
	room.game._players[1].give_item("Shovel")
	room.game.submit({"actor": 0, "revision": 0, "action": {"kind": "end_turn"}})
	var projection: DiceExpeditionMatch = OnlineView.new(0)
	projection.view = room.project(0)
	screen._online_socket = WebSocketPeer.new()
	screen._online_seat = 0
	screen._open_match(projection)
	check(screen._equipment.visible and card("Energy Potion") != null and card("Energy Potion").disabled,
		"online player sees their own inventory while waiting")
	check(card("Shovel") == null, "opponent private equipment never enters the bar")

func _test_board_combat() -> void:
	var game := DiceExpeditionMatch.new(71)
	game._players[0].tile = 12
	game._players[0].sword = 3
	game._players[1].tile = 13
	game._players[1].energy = 1
	open(game)
	var before := int(game.snapshot().revision)
	screen._view.player_pressed.emit(1)
	check(int(game.snapshot().revision) == before + 1, "clicking a player miniature submits a duel")
	# This fixture checks click wiring, so make victory independent of balance tuning.
	game = DiceExpeditionMatch.new(38, null, DiceExpeditionSettings.create({
		"boss_arrival": 1, "boss_hp": 1, "boss_attack": 0}))
	game._players[0].tile = 49
	game._players[0].sword = 3
	open(game)
	screen._view.boss_pressed.emit()
	check(game.snapshot().boss_defeated_by == 0, "clicking the boss submits a diagonal challenge")
	# Exercise the actual miniature raycast, rather than only the signal wiring.
	game = DiceExpeditionMatch.new(71)
	game._players[0].tile = 12
	game._players[1].tile = 13
	open(game)
	await physics_frame
	await physics_frame
	var view := screen._view
	var camera := view._rig.camera
	var pawn: Node3D = view._pawns[1]
	var seen: Array[int] = []
	view.player_pressed.connect(func(seat: int) -> void: seen.append(seat))
	view._pending_click = camera.unproject_position(pawn.global_position + Vector3.UP * 0.4)
	view._physics_process(0.016)
	check(seen == [1], "ray through a miniature selects its player instead of the terrain below")

func _test_online_theft() -> void:
	var room := Room.new()
	for seat: int in range(3):
		room.join()
	var settings: Dictionary = room.settings.duplicate(true)
	settings.seats = 3
	settings.humans = 3
	room.configure(settings, room.layout)
	room.start()
	room.game._players[0].tile = 12
	room.game._players[0].give_item("Thief’s Tools")
	for seat: int in [1, 2]:
		room.game._players[seat].tile = 12 + seat
		room.game._players[seat].carried.assign([5])
	var projection: DiceExpeditionMatch = OnlineView.new(0)
	projection.view = screen._online_numbers(JSON.parse_string(JSON.stringify(room.project(0))))
	screen._online_socket = WebSocketPeer.new()
	screen._online_seat = 0
	screen._open_match(projection)
	var actions := projection.legal_actions(0)
	screen._equipment.show_inventory(projection.snapshot().players[0], projection.private_snapshot(0), projection.settings_values(), actions, true)
	check(card("Thief’s Tools") != null and not card("Thief’s Tools").disabled, "JSON online projection enables owned thieves' tools on an active connected turn")
	check(actions.has({"kind": "use", "item": "Thief’s Tools", "target": 1})
		and actions.has({"kind": "use", "item": "Thief’s Tools", "target": 2}), "online projection includes both legal theft targets")
	check(not projection.snapshot().players[1].has("carried"), "theft targeting does not expose another player's carried hand")
	# Reuse those authoritative rules locally for a selectable three-player board.
	open(room.game)
	card("Thief’s Tools").pressed.emit()
	check(screen._theft_targeting and screen._action_list.get_child_count() == 3, "theft offers both legal targets and cancel")
	screen._cancel_teleport()
	check(not screen._theft_targeting and room.game._players[0].has_item("Thief’s Tools"), "canceling theft retains the tools")
	card("Thief’s Tools").pressed.emit()
