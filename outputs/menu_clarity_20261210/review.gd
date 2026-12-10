extends SceneTree

var failures: int = 0

func _initialize() -> void:
	call_deferred("review")

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func review() -> void:
	var screen := load("res://game/presentation/dice_expedition.tscn").instantiate() as DiceExpeditionScreen
	root.add_child(screen)
	await process_frame
	await process_frame
	check(screen._solo.has_focus(), "Solo has initial keyboard focus")
	check(not screen._resume.visible, "Fresh menu hides Resume")
	check(screen._solo_difficulty.get_selected_id() == 2, "Standard retains two-turn lookahead")
	for index: int in range(4):
		check(screen._solo_difficulty.get_item_id(index) == index + 1, "Difficulty values preserved")
	for target: Vector2i in [Vector2i(1280, 720), Vector2i(1024, 600)]:
		root.size = target
		await process_frame
		await process_frame
		var panel := screen._front.get_child(0) as Control
		check(root.get_visible_rect().encloses(panel.get_global_rect()), "Menu fits %s" % target)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("/tmp/aoc-menu-%dx%d.png" % [target.x, target.y])
	root.size = Vector2i(1280, 720)
	screen._open_match(DiceExpeditionMatch.new(20261210))
	screen._show_front()
	await process_frame
	await process_frame
	check(screen._resume.visible and screen._resume.has_focus(), "Active match exposes and focuses Resume")
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("/tmp/aoc-menu-resume.png")
	screen._state.complete = true
	screen._state.boss_defeated_by = 0
	screen._state.winners = [0]
	screen._state.standings = [0]
	screen._show_front()
	await process_frame
	await process_frame
	check(screen._solo.text == "Play solo again" and screen._resume.text == "View final board", "Results actions preserved")
	check(root.get_visible_rect().encloses((screen._front.get_child(0) as Control).get_global_rect()), "Boss results fit viewport")
	check(not screen._instructions.visible and screen._results.get_parent().visible, "Results replace introduction")
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("/tmp/aoc-menu-results.png")
	screen.queue_free()
	await process_frame
	print("MENU_REVIEW failures=%d" % failures)
	quit(int(failures > 0))
