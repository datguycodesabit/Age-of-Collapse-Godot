extends SceneTree

const Monsters := preload("res://game/presentation/dice_expedition_monsters.gd")
const Art := preload("res://game/presentation/dice_expedition_art.gd")
const Scene := preload("res://game/presentation/dice_expedition.tscn")
var failures := 0
var capture_dir := ""


func _initialize() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--capture-dir="):
			capture_dir = argument.trim_prefix("--capture-dir=")
	_run.call_deferred()


func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _run() -> void:
	root.size = Vector2i(1152, 720)
	var screen := Scene.instantiate() as DiceExpeditionScreen
	root.add_child(screen)
	await process_frame
	var profiles := DiceEnemyCombat.PROFILES.duplicate(true)
	profiles[2][1] = [17, [0, 2, 3, 5, 7, 10]]
	var game := DiceExpeditionMatch.new(20261205, null,
		DiceExpeditionSettings.create({"enemy_profiles": profiles}))
	screen._open_match(game)
	var before := game.serialize()
	var names: Array[String] = []
	var events: Array[Dictionary] = []
	for zone: int in range(3):
		for profile: int in range(3):
			var raw := "Z%d %s %d" % [zone + 1, DiceEnemyCombat.ARCHETYPES[profile], 11 + profile]
			var name: String = Monsters.NAMES[zone][profile]
			check(not names.has(name), "each zone/profile has a unique creature")
			names.append(name)
			check(Monsters.identity(raw) == Vector2i(zone, profile)
				and Monsters.display_name(raw) == name and Monsters.display_name(name) == name,
				"legacy numbered cards and display names resolve to the same creature")
			var model := Art.monster(raw)
			var copy := Art.monster(name)
			check(model.name == name.replace(" ", "") and model.name == copy.name
				and model != copy and model.get_child_count() > 0, "arena and portrait use independent creature roots")
			model.hide()
			check(copy.visible, "cached creature visibility is independent")
			model.free()
			copy.free()
			var hp: int = profiles[zone][profile][0]
			var faces: Array = profiles[zone][profile][1]
			var card := {"kind": "Monster", "name": raw, "value": hp, "attack_faces": faces}
			var title := screen._card_title(card)
			check(name in title and str(hp) + " HP" in title and not raw in title,
				"draw feedback uses creature name and original HP")
			var gap := DiceEnemyCombat.resolve_gap(3, faces[2], 0, 0).x
			var event := {"kind": "combat", "actor": 0, "monster": raw, "health": hp,
				"boss": false, "lost": false, "bounty": 1, "exchanges": [{
					"left": {"die": 3, "total": 3, "sword": 0, "bow": 0, "grenade": 0},
					"right": {"die": 3, "total": faces[2]}, "net": gap, "blocked": 0,
					"left_remaining": 10 + mini(gap, 0), "right_remaining": hp - maxi(gap, 0)}]}
			# Hidden bot draws have no revealed card: preserve the legacy profile lookup.
			check(screen._encounter_faces(event) == faces, "hidden combat retains exact configured faces")
			event["attack_faces"] = screen._encounter_faces(event)
			var original := event.duplicate(true)
			screen._encounter.open_fight(event, [10, 10], PackedStringArray(["Player 1", "Player 2"]),
				0, "Victory", 10, false)
			check(screen._encounter._fighter_cards[1]._name.text == name
				and screen._encounter._fighter_cards[1]._faces == faces
				and screen._encounter._right.value == hp, "combat name, portrait and configured attributes agree")
			check(event == original, "display conversion never mutates incoming combat events")
			screen._encounter.close()
			screen._show_event(event, true)
			check(name in screen._feed.back() and not raw in screen._feed.back(), "public log uses the creature name")
			events.append(event)
	check(names.size() == 9, "the roster covers all nine existing profiles")
	for custom: String in ["Test Striker", "Z3 Striker custom", "Boss", "Z4 Tank 1"]:
		check(Monsters.display_name(custom) == custom and Monsters.identity(custom) == Vector2i(-1, -1),
			"unknown, boss and custom titles remain readable")
		var fallback := Art.monster(custom)
		check(fallback.get_child_count() > 0, "unknown custom creatures retain a fallback model")
		fallback.free()
	var labels: Array[String] = []
	_collect_labels(screen._setup, labels)
	for name: String in names:
		check(labels.any(func(label: String) -> bool: return label.begins_with(name + " · Zone ")),
			"setup labels every unchanged profile with its creature and zone")
	check(game.serialize() == before, "all presentation leaves deck order, profiles, RNG and state unchanged")
	var restored := DiceExpeditionMatch.restore(before)
	check(restored != null and restored.serialize() == before, "existing save data restores without migration")
	for step: int in range(12):
		var commands := game.legal_actions(game.snapshot().actor)
		if commands.is_empty():
			break
		var command: Dictionary = commands[step % commands.size()]
		var a := game.submit(command)
		var b := restored.submit(command)
		check(a.accepted == b.accepted and a.events == b.events and game.serialize() == restored.serialize(),
			"identical seeded commands remain identical after display and save restoration")
	if not capture_dir.is_empty():
		DirAccess.make_dir_recursive_absolute(capture_dir)
		for resolution: Vector2i in [Vector2i(1152, 720), Vector2i(1920, 1080)]:
			DisplayServer.window_set_size(resolution)
			root.size = resolution
			await process_frame
			for index: int in range(events.size()):
				var encounter := screen._encounter
				encounter.open_fight(events[index], [10, 10], PackedStringArray(["Player 1", "Player 2"]),
					0, "Victory", 10, false)
				encounter._intro.custom_step(0.60)
				await _capture("%dx%d_%d_ready" % [resolution.x, resolution.y, index])
				encounter._next.pressed.emit()
				encounter._roll.pause()
				encounter._roll.custom_step(4.3)
				await _capture("%dx%d_%d_clash" % [resolution.x, resolution.y, index])
				encounter.close()
	screen.queue_free()
	await process_frame
	if failures == 0:
		print("PASS: monster presentation")
	quit(1 if failures else 0)


func _collect_labels(node: Node, labels: Array[String]) -> void:
	if node is Label:
		labels.append(node.text)
	for child: Node in node.get_children():
		_collect_labels(child, labels)


func _capture(title: String) -> void:
	for frame: int in range(3):
		await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	check(image.save_png(capture_dir.path_join(title + ".png")) == OK, "capture saves successfully")
