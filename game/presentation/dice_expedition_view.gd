class_name DiceExpeditionView
extends SubViewportContainer

signal tile_pressed(tile: int)
signal player_pressed(seat: int)
signal boss_pressed

const PIECE_PICK_LAYER := 1 << 6
signal tile_hovered(tile: int)
signal deck_pressed(zone: int)
signal card_sound(cue: StringName)

const Deck := preload("res://game/presentation/dice_expedition_deck.gd")
const BOARD_VERSION := 13
const Art := preload("res://game/presentation/dice_expedition_art.gd")
const TerrainArt := preload("res://game/presentation/dice_expedition_terrain.gd")
const COLORS := [
	Color("e5ad62"), Color("69cdd3"), Color("dd8091"), Color("a9b9ed"), Color("9dd17e"),
]

@onready var _board: HexBoard = $World/Board
@onready var _rig: StrategyCamera = $World/StrategyCamera
@onready var _cave: CaveView = $World/Dungeon
@onready var _pieces: Node3D = $World/Pieces

var _map: MapData
var _surface_exit: int
var _pawns: Array[Node3D] = []
var _exit_chest: Node3D
var _boss: Node3D
var _boss_marker: Label3D
var _rocks: Dictionary[int, Node3D] = {}
var _pending_click := Vector2.INF
var _hover := Vector2.INF
var _hovered_id := ""
var _pick_dirty := true
var _pick_pointer := Vector2.INF
var _pick_camera := Transform3D()
var _pick_projection := Projection()
var _pick_viewport := Rect2()
var _selected_id := ""
var _orbiting := false
var _gameplay_blocked := false
var decks: Array[Deck] = []
var _draw_marker: Label3D
var _draw_ring: MeshInstance3D
var _draw_ring_material: StandardMaterial3D
var _draw_marker_position: Vector3
var _draw_pulse := 0.0
var _camera_before_draw := Vector3.INF
var _distance_before_draw := 0.0
var _floating_feedback: Label3D


func _ready() -> void:
	mouse_exited.connect(func() -> void: _hover = Vector2.INF)
	visibility_changed.connect(func() -> void: _orbiting = false)
	


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_orbiting = false


func rebuild(layout: Dictionary, seat_count: int = COLORS.size(), names: Array = []) -> void:
	_pick_dirty = true
	_pending_click = Vector2.INF
	_hover = Vector2.INF
	_hovered_id = ""
	_map = MapData.new(1, BOARD_VERSION)
	_map.dimensions = Vector2i(DiceExpeditionBoard.WIDTH, DiceExpeditionBoard.HEIGHT)
	_map.surface_to_depth = true
	for depth: int in range(3):
		var coord := Vector2i(layout.gates[depth], depth * 3)
		_map.gateways[coord] = coord + Vector2i.DOWN
	for child: Node in _pieces.get_children():
		_pieces.remove_child(child)
		child.queue_free()
	decks.clear()
	_rocks.clear()
	_pawns.clear()
	var layout_board := DiceExpeditionBoard.create(layout.rows, layout.gates)
	_surface_exit = layout_board.exit_tile(0)
	for tile: int in range(DiceExpeditionBoard.TILE_COUNT):
		var coord := DiceExpeditionBoard.coord(tile)
		var mark := layout_board.mark(tile)
		var terrain := &"farmland"
		if mark == "M":
			terrain = &"mineral_deposit"
		elif layout_board.is_shop(tile):
			terrain = &"research_site"
		var tile_data := MapTile.new(str(tile), coord, terrain)
		tile_data.surface = TerrainSurface.build(coord, terrain, 0, _map)
		tile_data.surface.apply_depth(_map, coord)
		_map.tiles.append(tile_data)
		_map.tiles_by_coord[coord] = tile_data
		for vertex: Vector3 in tile_data.surface.faces:
			_map.bounds = _map.bounds.expand(vertex)
	_board.rebuild(_map, func(_tile: MapTile) -> bool: return false, Art.gateway,
		TerrainArt.build.bind(layout_board), Art.boundary_wall)
	Art.batch_boundaries(_board.get_node("ProspectorGateways"))
	for tile: int in range(DiceExpeditionBoard.TILE_COUNT):
		_add_site(tile, layout_board)
	for seat: int in range(seat_count):
		var pawn := Art.prospector(seat, COLORS[seat])
		pawn.rotation.y = PI + 0.2
		_pieces.add_child(pawn)
		var seat_number := _label(str(seat + 1), 38, 0.006)
		if seat < names.size() and not str(names[seat]).is_empty():
			seat_number.text = "%d · %s" % [seat + 1, names[seat]]
			seat_number.font_size = 30
			seat_number.pixel_size = 0.0035
		seat_number.modulate = COLORS[seat].lightened(0.32)
		pawn.add_child(seat_number)
		seat_number.position.y = 0.60
		_add_piece_picker(pawn, Vector3(0.52, 0.75, 0.52), seat)
		_pawns.append(pawn)
	_boss = Art.boss()
	_add_piece_picker(_boss, Vector3(1.0, 1.6, 1.0), -1)
	_boss.rotation.y = PI + 0.2
	_boss.hide()
	_pieces.add_child(_boss)
	_boss_marker = _label("BOSS", 48, 0.010)
	_boss_marker.modulate = Color("ffb184")
	_boss_marker.position.y = 1.22
	_boss.add_child(_boss_marker)
	_floating_feedback = _label("", 40, 0.009)
	_floating_feedback.hide()
	_pieces.add_child(_floating_feedback)
	_cave.rebuild(_map, true)
	var frame_bounds := _map.bounds
	for zone: int in range(1, 4):
		var tile := DiceExpeditionBoard.tile_at(Vector2i(DiceExpeditionBoard.WIDTH - 1, zone * 3 - 1))
		var edge := _position(tile)
		var stack := Deck.new()
		stack.zone = zone
		stack.position = Vector3(_map.bounds.end.x + 1.13, edge.y, edge.z)
		_pieces.add_child(stack)
		stack.pressed.connect(deck_pressed.emit.bind(zone))
		stack.sound_requested.connect(card_sound.emit)
		decks.append(stack)
		_cave.add_sight_target(stack.position + Vector3.UP * 0.7)
		frame_bounds = frame_bounds.expand(stack.position + Vector3(0.83, 1.6, 0))
	_draw_ring = MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = 0.39
	ring.outer_radius = 0.43
	ring.rings = 24
	ring.ring_segments = 8
	_draw_ring.mesh = ring
	_draw_ring_material = StandardMaterial3D.new()
	_draw_ring_material.albedo_color = Color("ffdc8a")
	_draw_ring_material.emission_enabled = true
	_draw_ring_material.emission = Color("ed9d38")
	_draw_ring.material_override = _draw_ring_material
	_draw_ring.hide()
	_pieces.add_child(_draw_ring)
	_draw_marker = _label("", 48, 0.009)
	_draw_marker.modulate = Color("ffdc8a")
	_draw_marker.hide()
	_pieces.add_child(_draw_marker)
	_rig.set_terrain_bounds(frame_bounds, _map.radius, _map.dimensions)
	_rig.call_deferred("frame_board")


func focus_opening(tile: int) -> void:
	_rig.focus_play(_position(tile) + Vector3(0.5, 0, 2.0))
	_cave.update_cutaway(_rig.camera, _rig.position, 1.0)


func _add_site(tile: int, board: DiceExpeditionBoard) -> void:
	var mark := board.mark(tile)
	var zone := DiceExpeditionBoard.zone(tile)
	if mark == "#":
		var rock := Art.blockage()
		rock.position = _position(tile)
		rock.scale = Vector3.ONE * 1.23
		rock.rotation.y = float(tile % 7) * 0.47
		_rocks[tile] = rock
		_board.add_tile_decoration(str(tile), rock)
		return
	var model: Node3D
	var title: String
	var sign_height := 0.50
	var offset := Vector3(-0.52, 0, 0.31)
	var sign_offset := Vector3(-0.13, 0, -0.05)
	if tile == _surface_exit:
		model = Art.exit_cache()
		_exit_chest = model
		title = "Exit"
		offset = Vector3(0.58, 0, -0.50)
		sign_offset = Vector3(0.20, 0, -0.09)
		sign_height = 0.43
	elif mark == "F":
		model = Art.farm(zone)
		title = "Farm"
	elif mark == "M":
		model = Art.mine()
		title = "Mine"
	elif board.is_shop(tile):
		model = Art.shop() if zone <= 1 else Art.smith()
		title = "Shop" if zone <= 1 else "Smith"
		sign_height = 0.73
	else:
		if (tile * tile + tile * 13) % 23 < 6:
			var detail := Art.floor_detail(zone)
			detail.position = _position(tile, Vector3(0.56, 0, -0.52))
			detail.rotation.y = float(tile % 11) * 0.73
			_board.add_tile_decoration(str(tile), detail)
		return
	model.position = _position(tile, offset)
	model.rotation.y = PI
	model.scale = Vector3.ONE * 1.3
	_board.add_tile_decoration(str(tile), model)
	var signpost := _label(title, 40, 0.010)
	signpost.position = model.position + sign_offset + Vector3.UP * sign_height
	_board.add_tile_decoration(str(tile), signpost)


func _position(tile: int, offset: Vector3 = Vector3.ZERO) -> Vector3:
	var coord := DiceExpeditionBoard.coord(tile)
	var point := _map.world_position(coord) + offset
	var tile_data: MapTile = _map.tiles_by_coord[coord]
	point.y = tile_data.surface.height_at(Vector2(point.x, point.z))
	return point


func _label(title: String, font_size: int, pixel_size: float) -> Label3D:
	var marker := Label3D.new()
	marker.text = title
	marker.font_size = font_size
	marker.pixel_size = pixel_size
	marker.outline_size = 9
	marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	marker.no_depth_test = true
	return marker


func _add_piece_picker(piece: Node3D, bounds: Vector3, seat: int) -> void:
	var area := Area3D.new()
	area.name = "PiecePicker"
	area.collision_layer = PIECE_PICK_LAYER
	area.collision_mask = 0
	area.set_meta(&"piece_seat", seat)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = bounds
	shape.shape = box
	shape.position.y = bounds.y * 0.5
	area.add_child(shape)
	piece.add_child(area)


func show_state(state: Dictionary, moves: PackedStringArray, targets: PackedStringArray) -> void:
	_pick_dirty = true
	_floating_feedback.hide()
	_exit_chest.scale = Vector3.ONE * 1.3
	var first_closed: int = state.first_closed_zone
	_board.show_collapse(-1 if first_closed == 4 else 3 * (first_closed - 1))
	for tile: int in _rocks:
		_rocks[tile].visible = state.rocks.has(tile) and DiceExpeditionBoard.zone(tile) < first_closed
	for seat: int in range(_pawns.size()):
		var player: Dictionary = state.players[seat]
		var pawn := _pawns[seat]
		pawn.visible = not player.killed
		(pawn.get_node("PiecePicker") as Area3D).collision_layer = 0 if player.killed else PIECE_PICK_LAYER
		if player.killed:
			continue
		pawn.position = _pawn_position(player.tile, seat)
		pawn.scale = Vector3.ONE * (1.56 if seat == state.actor else 1.31)
		pawn.rotation.z = 0.0
	_selected_id = str(state.players[state.actor].tile) if state.actor >= 0 else ""
	_boss.visible = state.boss_tile >= 0
	(_boss.get_node("PiecePicker") as Area3D).collision_layer = PIECE_PICK_LAYER if _boss.visible else 0
	_boss_marker.visible = _boss.visible
	if _boss.visible:
		_boss.position = _position(state.boss_tile)
	_board.set_gameplay_markers(PackedStringArray(), moves, {}, targets)


func _pawn_position(tile: int, seat: int) -> Vector3:
	if tile == _surface_exit and _pawns.size() > 1:
		var offset := Vector2.from_angle(TAU * seat / _pawns.size() - PI / 2.0) * 0.48
		return _position(tile, Vector3(offset.x, 0.0, offset.y))
	return _position(tile)


func queue_animation(tween: Tween, event: Dictionary, pace: float) -> void:
	match event.kind:
		"move":
			for tile: int in event.path:
				_queue_move(tween, event.actor, tile, 0.13 * pace)
		"knockdown", "boss_ejected":
			_queue_move(tween, event.actor, event.tile, 0.36 * pace)
		"use":
			if event.item == "Teleport Potion":
				_queue_move(tween, event.target, event.tile, 0.23 * pace)
		"rock_cleared":
			if _rocks.has(event.tile):
				tween.tween_property(_rocks[event.tile], "position:y",
					_rocks[event.tile].position.y - 0.44, 0.25 * pace)
		"boss_killed":
			tween.tween_property(_pawns[event.actor], "scale", Vector3.ZERO, 0.21 * pace)
		"collapse":
			_board.queue_collapse(tween, 3 * (event.zone - 1), 0.43 * pace)


func _queue_move(tween: Tween, actor: int, tile: int, seconds: float) -> void:
	tween.tween_property(_pawns[actor], "position", _pawn_position(tile, actor), seconds).set_trans(Tween.TRANS_SINE)


func queue_reaction(tween: Tween, actor: int, caption: String, tint: Color, seconds: float, recoil: bool, bank: bool = false) -> void:
	var pawn := _pawns[actor]
	tween.tween_method(func(progress: float) -> void:
		if recoil:
			pawn.rotation.z = sin(progress * TAU) * (1.0 - progress) * 0.24
		if bank:
			_exit_chest.scale = Vector3.ONE * (1.30 + 0.16 * sin(progress * PI))
		if not caption.is_empty():
			_floating_feedback.text = caption
			_floating_feedback.modulate = Color(tint, 1.0 - smoothstep(0.58, 1.0, progress))
			_floating_feedback.position = pawn.position + Vector3.UP * (0.93 + 0.45 * progress)
			_floating_feedback.show()
	, 0.0, 1.0, seconds)
	tween.tween_callback(_floating_feedback.hide)


func ensure_deck_visible(zone: int) -> void:
	var stack := decks[zone - 1]
	var target := stack.global_position + Vector3(0, 0.5, -0.7)
	var camera := _rig.camera
	var safe_area := camera.get_viewport().get_visible_rect().grow(-95)
	var stack_top := stack.global_position + Deck.STACK_POSITION
	if camera.is_position_behind(target) or not safe_area.has_point(camera.unproject_position(target)) \
			or not safe_area.has_point(camera.unproject_position(stack_top)) or camera.position.z > 17.0:
		_camera_before_draw = _rig.position
		_distance_before_draw = camera.position.z
		_rig.focus_play(target)


func clear_draws() -> void:
	for stack: Deck in decks:
		stack.clear_draws()
	if _camera_before_draw != Vector3.INF:
		_rig.set_framing(_camera_before_draw, _distance_before_draw)
		_camera_before_draw = Vector3.INF


func show_draw_prompt(tile: int, text: String) -> void:
	_draw_marker.visible = tile >= 0 and not text.is_empty()
	_draw_ring.visible = _draw_marker.visible
	if _draw_marker.visible:
		_draw_marker.text = text
		var site := _position(tile)
		_draw_ring.position = site + Vector3.UP * 0.052
		_draw_marker_position = site + Vector3.UP * 1.34
		_draw_marker.position = _draw_marker_position


func _gui_input(event: InputEvent) -> void:
	if _gameplay_blocked:
		return
	if event is InputEventMouseMotion:
		_hover = event.position
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		grab_focus(true)
		_pending_click = event.position
		accept_event()


func _physics_process(_delta: float) -> void:
	if _map == null or _gameplay_blocked or not is_visible_in_tree():
		return
	var camera_transform := _rig.camera.get_camera_transform()
	var projection := _rig.camera.get_camera_projection()
	var viewport := _rig.camera.get_viewport().get_visible_rect()
	if _pick_dirty or _hover != _pick_pointer or camera_transform != _pick_camera \
			or projection != _pick_projection or viewport != _pick_viewport:
		_pick_dirty = false
		_pick_pointer = _hover
		_pick_camera = camera_transform
		_pick_projection = projection
		_pick_viewport = viewport
		var hovered := _board.pick(_rig.camera, _hover) if _hover != Vector2.INF else null
		var hovered_id: String = hovered.id if hovered != null else ""
		if hovered_id != _hovered_id:
			_hovered_id = hovered_id
			tile_hovered.emit(int(hovered_id) if not hovered_id.is_empty() else -1)
	_board.set_highlights(_hovered_id, _selected_id)
	if _pending_click != Vector2.INF:
		var click := _pending_click
		_pending_click = Vector2.INF
		var camera := _rig.camera
		var origin := camera.project_ray_origin(click)
		var ray := PhysicsRayQueryParameters3D.create(origin,
			origin + camera.project_ray_normal(click) * camera.far, Deck.PICK_LAYER | HexBoard.TILE_PICKING_LAYER | PIECE_PICK_LAYER)
		ray.collide_with_areas = true
		var hit := camera.get_world_3d().direct_space_state.intersect_ray(ray)
		var collider := hit.get("collider") as CollisionObject3D
		if collider != null and collider.has_meta(&"piece_seat"):
			var seat := int(collider.get_meta(&"piece_seat"))
			if seat < 0:
				boss_pressed.emit()
			else:
				player_pressed.emit(seat)
			return
		if collider != null and collider.has_meta(&"deck_zone"):
			var zone: int = collider.get_meta(&"deck_zone")
			if not decks[zone - 1].disabled:
				decks[zone - 1].pressed.emit()
			return
		var tile := _board.pick(camera, click)
		if tile != null:
			tile_pressed.emit(int(tile.id))


func set_gameplay_blocked(blocked: bool) -> void:
	_pick_dirty = true
	_gameplay_blocked = blocked
	if blocked:
		_pending_click = Vector2.INF
		_hover = Vector2.INF
		_hovered_id = ""
		_board.set_highlights("", _selected_id)


func _camera_available() -> bool:
	return is_visible_in_tree()


func _editing_text() -> bool:
	var focus := get_viewport().gui_get_focus_owner()
	return focus is LineEdit or focus is TextEdit


func handle_camera_input(event: InputEvent, board_pointer: bool) -> bool:
	if not _camera_available():
		return false
	if event is InputEventMouseMotion and _orbiting:
		_camera_before_draw = Vector3.INF
		_rig.orbit(event.relative)
		if not _gameplay_blocked:
			_hover = get_local_mouse_position() if board_pointer else Vector2.INF
		return true
	if event is InputEventMouseButton:
		match event.button_index:
			MOUSE_BUTTON_RIGHT:
				if _orbiting or (event.pressed and board_pointer):
					_orbiting = event.pressed
					return true
			MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
				if event.pressed and board_pointer:
					_camera_before_draw = Vector3.INF
					_rig.zoom(-1.0 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0, true)
					return true
		return false
	if not event is InputEventKey or _editing_text() or not event.pressed:
		return false
	if event.is_action_pressed(&"frame_board"):
		_rig.frame_board()
	elif event.is_action_pressed(&"toggle_top_down"):
		_rig.toggle_top_down()
	elif event.is_action_pressed(&"zoom_in"):
		_rig.zoom(-1.0, true)
	elif event.is_action_pressed(&"zoom_out"):
		_rig.zoom(1.0, true)
	else:
		for action: StringName in [&"pan_left", &"pan_right", &"pan_up", &"pan_down",
				&"rotate_camera_left", &"rotate_camera_right"]:
			if event.is_action(action):
				return true
		return false
	_camera_before_draw = Vector3.INF
	return true


func _process(delta: float) -> void:
	if _map == null or not _camera_available():
		return
	_cave.update_cutaway(_rig.camera, _rig.position, delta)
	if _draw_marker.visible:
		_draw_pulse += delta * 5.0
		_draw_ring_material.emission_energy_multiplier = 0.8 + 0.4 * sin(_draw_pulse)
		_draw_marker.position = _draw_marker_position + Vector3.UP * (0.09 * sin(_draw_pulse))
	if _editing_text():
		return
	var direction := Input.get_vector(&"pan_left", &"pan_right", &"pan_up", &"pan_down")
	if direction != Vector2.ZERO:
		_camera_before_draw = Vector3.INF
		_rig.pan(direction, delta)
	var rotation_axis := Input.get_axis(&"rotate_camera_left", &"rotate_camera_right")
	if rotation_axis != 0.0:
		_camera_before_draw = Vector3.INF
		_rig.rotate_with_keys(rotation_axis, delta)
