extends SceneTree

const Scene := preload("res://game/presentation/dice_expedition.tscn")
const Art := preload("res://game/presentation/dice_expedition_art.gd")
var failures := 0

class CountingBoard extends HexBoard:
	var picks := 0
	func pick(_camera: Camera3D, _position: Vector2) -> MapTile:
		picks += 1
		return null

func _initialize() -> void:
	_run.call_deferred()

func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)

func _run() -> void:
	root.size = Vector2i(1280, 720)
	var screen := Scene.instantiate() as DiceExpeditionScreen
	root.add_child(screen)
	await process_frame
	check(not screen._view.is_visible_in_tree(), "opening menu keeps the unused 3D viewport hidden")
	check(screen._match == null, "opening menu does not generate a disposable match")
	screen._open_match(DiceExpeditionMatch.new(5))
	await process_frame
	var view := screen._view
	view.set_process(false)
	view.set_physics_process(false)
	var cave := view._cave
	var camera := view._rig.camera
	cave.update_cutaway(camera, view._rig.position, 1.0)
	var changes := [0]
	for section: MeshInstance3D in cave._shell:
		section.material_override.changed.connect(func() -> void: changes[0] += 1)
	for frame: int in range(50):
		cave.update_cutaway(camera, view._rig.position, 0.016)
	check(changes[0] == 0, "settled cave materials are not rewritten while camera is still")
	# The production cache must still follow camera movement and finish the fade.
	camera.position.z += 30.0
	cave.update_cutaway(camera, view._rig.position, 0.016)
	for frame: int in range(20):
		cave.update_cutaway(camera, view._rig.position, 0.05)
	var settled: int = changes[0]
	cave.update_cutaway(camera, view._rig.position, 0.05)
	check(changes[0] == settled, "camera-triggered cave fade settles without further material writes")
	check(not cave._fading, "camera movement does not leave a permanent fade loop")

	var original := view._board
	var counting := CountingBoard.new()
	view._board = counting
	view._hover = Vector2(100, 100)
	view._physics_process(0.016)
	var initial := counting.picks
	for frame: int in range(20):
		view._physics_process(0.016)
	check(initial == 1 and counting.picks == 1, "stationary pointer casts only one hover ray")
	camera.position.x += 1.0
	view._physics_process(0.016)
	check(counting.picks == 2, "moving camera refreshes hover under a stationary pointer")
	camera.fov += 1.0
	view._physics_process(0.016)
	check(counting.picks == 3, "projection changes refresh hover")
	view.set_gameplay_blocked(true)
	view.set_gameplay_blocked(false)
	view._hover = Vector2(100, 100)
	view._physics_process(0.016)
	check(counting.picks == 4, "unblocking gameplay refreshes hover")
	view._board = original
	counting.free()

	var a := Art.mine()
	var b := Art.mine()
	var first := a.get_child(0) as GeometryInstance3D
	var second := b.get_child(0) as GeometryInstance3D
	check(first.material_override == second.material_override, "cached art shares material resources")
	if first is MultiMeshInstance3D:
		check(first.multimesh == second.multimesh, "cached art shares geometry resources")
	a.hide()
	check(b.visible, "cached models retain independent root visibility")
	a.free()
	b.free()
	var boundaries := original.get_node("ProspectorGateways")
	check(boundaries.get_child_count() == 3, "static boundaries batch into the three independently collapsing rows")
	original.show_collapse(2)
	for row: Node3D in boundaries.get_children():
		check(row.visible == (int(row.get_meta("row")) < 2), "boundary batches retain row collapse visibility")

	var before_failure := screen._match.serialize()
	screen._suspend_for_web_failure([])
	check(paused and not RenderingServer.render_loop_enabled, "web failure suspends the scene and renderer for HTML recovery")
	check(screen._match.serialize() == before_failure, "web recovery leaves match state and RNG untouched")
	paused = false
	RenderingServer.render_loop_enabled = true
	# Exercise the same asynchronous construction path used by local start and
	# online join. Input/AI stay blocked until the fully built board is ready.
	var before_build := screen._match.serialize()
	screen._begin_web_match(screen._match.board_layout(), true)
	check(screen._building_match and screen._preparing, "staged match construction owns the preparation lock")
	check(not screen._view.is_visible_in_tree(), "partial board remains hidden during construction")
	for frame: int in range(120):
		if not screen._building_match:
			break
		await process_frame
	check(not screen._building_match and not screen._preparing, "staged construction releases input after completion")
	check(screen._view.is_visible_in_tree(), "completed staged board becomes visible")
	check(screen._match.serialize() == before_build, "staged construction preserves match state and RNG")

	screen.queue_free()
	await process_frame
	if failures == 0:
		print("PASS: render work")
	quit(1 if failures else 0)
