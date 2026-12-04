class_name MapSandbox
extends Node3D

@export var expedition_mode: bool = true
@export var square_tiles: bool = true
@export var surface_to_depth: bool = true
@export var underground: bool = false
@export_range(0, 6) var remnant_civilization_count: int = 2

@onready var board: HexBoard = $Board
@onready var rig: StrategyCamera = $StrategyCamera
@onready var hud: MapHud = $MapHud
@onready var cave_view: CaveView = $Cave
@onready var pieces: CivilizationView = $Civilization

var _deal_seed: int = -1
var _new_run_rng := RandomNumberGenerator.new()
var _orbiting: bool = false
var _pointer_in_window: bool = true
var _pending_selection: Vector2 = Vector2.INF
var _selected_id: String = ""
var _map: MapData
var _session: GameSession
var _army_selected: bool = false
var _combat_hint: String = ""
var _pending_reset: Callable
var _card_anchor: Vector3 = Vector3.INF
var _card_neighbors := PackedVector3Array()



func _ready() -> void:
	hud.generate_requested.connect(_request_generate)
	hud.found_requested.connect(_found)
	hud.equipment_purchase_requested.connect(func() -> void: _submit(&"buy_equipment"))
	hud.extract_requested.connect(func() -> void: _submit(&"extract"))
	hud.boss_attack_requested.connect(func() -> void: _submit(&"attack_boss"))
	hud.army_selection_requested.connect(_select_army)
	hud.end_turn_requested.connect(_end_turn)
	hud.economy_requested.connect(_economy_action)
	hud.tile_card_closed.connect(_close_tile_card)
	hud.restart_requested.connect(_request_restart)
	hud.reset_confirmed.connect(_confirm_reset)
	hud.reset_canceled.connect(_cancel_reset)
	pieces.move_finished.connect(func() -> void: _refresh(_combat_hint))
	hud.camera_reset_requested.connect(_reset_camera)
	get_window().focus_exited.connect(_on_focus_exited)
	get_window().mouse_entered.connect(_set_pointer_in_window.bind(true))
	get_window().mouse_exited.connect(_set_pointer_in_window.bind(false))
	_new_run_rng.randomize()
	_generate(_next_expedition_seed() if expedition_mode else 1)
	rig.frame_board()


func _process(delta: float) -> void:
	var focused := get_viewport().gui_get_focus_owner()
	var direction := Vector2.ZERO
	if focused == null:
		direction = Input.get_vector(&"pan_left", &"pan_right", &"pan_up", &"pan_down")
	elif focused is BaseButton:
		# The arrow keys navigate the HUD while a button has focus.
		direction.x = float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A))
		direction.y = float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W))
	if not focused is LineEdit:
		var turn := Input.get_axis(&"rotate_camera_left", &"rotate_camera_right")
		if turn != 0.0:
			rig.rotate_with_keys(turn, delta)
	if direction != Vector2.ZERO:
		rig.pan(direction.limit_length(), delta)
	cave_view.update_cutaway(rig.camera, rig.position, delta)
	_update_tile_card()


func _physics_process(_delta: float) -> void:
	var hovered: MapTile
	var pointer := get_viewport().get_mouse_position()
	if (
		_pointer_in_window and not _orbiting
		and get_viewport().get_visible_rect().has_point(pointer)
		and not hud.blocks_board_at(pointer)
	):
		hovered = board.pick(rig.camera, pointer)
	if _pending_selection != Vector2.INF:
		var selected := board.pick(rig.camera, _pending_selection)
		_pending_selection = Vector2.INF
		_inspect_or_move(selected)
	board.set_highlights(hovered.id if hovered != null else "", _selected_id)


func _input(event: InputEvent) -> void:
	if not _orbiting:
		return
	if event is InputEventMouseMotion:
		rig.orbit(event.relative)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and not event.pressed:
		_orbiting = false
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if hud.card_desk.visible:
		return
	if event.is_action_pressed(&"ui_cancel") and _army_selected and not _pending_reset.is_valid():
		_army_selected = false
		_refresh()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed(&"frame_board"):
		_reset_camera()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed(&"toggle_top_down") and not get_viewport().gui_get_focus_owner() is LineEdit:
		rig.toggle_top_down()
		get_viewport().set_input_as_handled()
		return
	if not get_viewport().gui_get_focus_owner() is LineEdit:
		if event.is_action_pressed(&"zoom_in") or event.is_action_pressed(&"zoom_out"):
			rig.zoom(-1.0 if event.is_action_pressed(&"zoom_in") else 1.0, true)
			get_viewport().set_input_as_handled()
			return
	if not (event is InputEventMouseButton and event.pressed):
		return
	if hud.blocks_board_at(event.position):
		return
	match event.button_index:
		MOUSE_BUTTON_RIGHT:
			_release_ui_focus()
			_orbiting = true
		MOUSE_BUTTON_LEFT:
			_release_ui_focus()
			if not _gameplay_locked():
				_pending_selection = event.position
		MOUSE_BUTTON_WHEEL_UP:
			rig.zoom(-event.factor)
		MOUSE_BUTTON_WHEEL_DOWN:
			rig.zoom(event.factor)


func _request_generate(seed: int, radius: int = HexCoordinates.BOARD_RADIUS, dimensions: Vector2i = Vector2i.ZERO, square: bool = true) -> void:
	if _gameplay_locked():
		return
	if expedition_mode and seed == _map.seed:
		seed = _fresh_seed_after(_map.seed)
	if _session.snapshot().phase == GameSession.Phase.ACTIVE:
		if seed == _map.seed and radius == _map.radius and dimensions == _map.dimensions and (dimensions == Vector2i.ZERO or square == _map.square_tiles):
			return
		_pending_reset = _generate.bind(seed, radius, dimensions, square)
		hud.confirm_reset("Generating this map will discard the current exploration run.")
	else:
		_generate(seed, radius, dimensions, square)


func _request_restart() -> void:
	if _gameplay_locked():
		return
	match _session.snapshot().phase:
		GameSession.Phase.ACTIVE:
			_pending_reset = _restart
			hud.confirm_reset("Restarting will discard your civilization and keep this map.")
		GameSession.Phase.FINISHED:
			_restart()


func _confirm_reset() -> void:
	var action := _pending_reset
	_pending_reset = Callable()
	if action.is_valid():
		action.call()


func _cancel_reset() -> void:
	_pending_reset = Callable()


func _generate(seed: int, radius: int = HexCoordinates.BOARD_RADIUS, dimensions: Vector2i = Vector2i(-1, -1), square: bool = true) -> void:
	if dimensions == Vector2i(-1, -1):
		dimensions = Vector2i.ZERO
		if _map != null:
			dimensions = _map.dimensions
			square = _map.square_tiles
		elif square_tiles and not underground:
			dimensions = Vector2i(9, 9)
	var map := MapGenerator.generate_expedition(seed) if expedition_mode else MapGenerator.generate(
		seed, underground, CaveLayout.ATTEMPTS, radius, surface_to_depth and not underground, dimensions, square)
	if map == null:
		return
	var size_changed := _map != null and (_map.radius != map.radius or _map.dimensions != map.dimensions or _map.square_tiles != map.square_tiles)
	_map = map
	pieces.configure(board, map)
	board.rebuild(map)
	cave_view.rebuild(map)
	rig.set_terrain_bounds(map.bounds, map.radius, map.dimensions)
	if size_changed:
		rig.frame_board()
	hud.show_map(map)
	hud.set_tile_count_enabled(not underground and not expedition_mode)
	_start_placement()


func _next_expedition_seed() -> int:
	return _fresh_seed_after(_deal_seed)


func _fresh_seed_after(previous: int) -> int:
	if previous < 0:
		return _new_run_rng.randi_range(MapGenerator.MIN_SEED, MapGenerator.MAX_SEED)
	var offset := _new_run_rng.randi_range(1, MapGenerator.MAX_SEED)
	return posmod(previous + offset, MapGenerator.MAX_SEED + 1)


func _restart() -> void:
	pieces.reset()
	hud.show_map(_map)
	_start_placement(_next_expedition_seed() if expedition_mode else -1)


func _start_placement(deal_seed: int = -1) -> void:
	_combat_hint = ""
	_deal_seed = _map.seed if deal_seed < 0 else deal_seed
	_session = GameSession.new(_map, remnant_civilization_count, expedition_mode, _deal_seed)
	_clear_selection()
	board.set_highlights("", "")
	board.show_collapse(-1)
	_refresh()


func _close_tile_card() -> void:
	_selected_id = ""
	_pending_selection = Vector2.INF
	_refresh()


func _clear_selection() -> void:
	_pending_selection = Vector2.INF
	_selected_id = ""
	_army_selected = false


func _gameplay_locked() -> bool:
	return pieces.is_moving() or _pending_reset.is_valid()


func _inspect_or_move(tile: MapTile) -> void:
	if _gameplay_locked():
		return
	_selected_id = tile.id if tile != null else ""
	var state := _session.snapshot()
	if tile != null and state.phase == GameSession.Phase.ACTIVE:
		if tile.id == state.army_tile and state.army_size > 0:
			_army_selected = true
		elif _army_selected and _session.attack_reason(tile.id) == &"":
			_submit(&"attack", tile.id)
			return
		elif _army_selected and _session.legal_destinations().has(tile.id):
			_submit(&"move", tile.id)
			return
	_refresh()


func _select_army() -> void:
	var state := _session.snapshot()
	if not _gameplay_locked() and state.phase == GameSession.Phase.ACTIVE and _selected_id == state.army_tile:
		_army_selected = true
		_refresh()


func _found() -> void:
	_submit(&"found", _selected_id)


func _end_turn() -> void:
	_submit(&"end_turn")


func _economy_action(kind: StringName) -> void:
	_submit(kind, _selected_id)


func _submit(kind: StringName, tile: String = "") -> void:
	if _gameplay_locked():
		return
	var result := _session.submit({
		"kind": kind, "actor": GameSession.PLAYER, "revision": _session.snapshot().revision, "tile": tile,
	})
	if not result.accepted:
		var message := MapHud.economy_message(result.reason, kind)
		_refresh(_reason_text(result.reason) if message.is_empty() else message)
		return
	var state := _session.snapshot()
	if state.phase == GameSession.Phase.FINISHED:
		_clear_selection()
		board.set_highlights("", "")
	pieces.render(state, result.events)
	if kind == &"found":
		_army_selected = expedition_mode
		rig.focus_play(_map.world_position(board.tile_by_id(tile).coord))
	_combat_hint = ""
	for event: Dictionary in result.events:
		if event.kind == &"combat_resolved":
			var outcome := "Site captured" if event.won else "Attack repelled · 1 soldier lost"
			_combat_hint = "%s. Blue %d (rolled %d), Remnants %d (rolled %d)." % [
				outcome, event.attacker_strength, event.attacker_die, event.defender_strength, event.defender_die]
		elif event.kind == &"boss_attacked":
			_combat_hint = "Boss attack · Rolled %d (+%d) · %s" % [
				event.roll, event.bonus, "Hit" if event.hit else "Miss"]
		elif event.kind == &"site_discovered":
			match event.outcome:
				&"treasure":
					_combat_hint = "Treasure found. Check your private cards."
				&"equipment":
					_combat_hint = "Equipment found: %s." % event.equipment
				&"monster":
					_combat_hint = "Monster encounter · Rolled %d · %d Energy lost." % [event.roll, event.energy_lost]
				&"nothing":
					_combat_hint = "You searched the site. Nothing was found."
	if state.army_size == 0:
		_army_selected = false
	_refresh(_combat_hint)
	hud.show_production(result.events)
	for event: Dictionary in result.events:
		match event.kind:
			&"expedition_started":
				hud.reveal_character(state.character)
			&"equipment_bought":
				hud.reveal_equipment(event.equipment, event.reward_remaining)
			&"site_discovered":
				board.play_discovery_flip(event.tile)
				var treasure := _session.private_treasure_cards()
				hud.reveal_discovery(event, treasure[-1] if event.outcome == &"treasure" else {})


func _refresh(override_hint: String = "") -> void:
	var state := _session.snapshot()
	var starts := _session.eligible_starts()
	var locked := _gameplay_locked()
	var destinations := _session.legal_destinations() if _army_selected and not locked else PackedStringArray()
	var attacks := PackedStringArray()
	if _army_selected and not locked:
		for id: String in state.remnants:
			if _session.attack_reason(id) == &"":
				attacks.append(id)
	board.set_gameplay_markers(starts, destinations, state.ownership, attacks)
	pieces.show_remnants(state.remnants)
	board.show_collapse(state.get("boss_row", -1))
	board.show_discovery_sites(state.get("searched_sites", {}))
	pieces.show_boss(state.get("boss_tile", ""), state.get("boss_health", 0))
	var tile := board.tile_by_id(_selected_id)
	if tile != null and _map.surface_to_depth:
		state["depth_zone"] = _map.depth_zone(tile.coord)
		state["gateway"] = _map.gateways.has(tile.coord) or tile.coord in _map.gateways.values()
		for entrance: Vector2i in _map.gateways:
			if _map.depth_zone(entrance) == MapData.DepthZone.SURFACE and (tile.coord == entrance or tile.coord == _map.gateways[entrance]):
				state["cave_entrance"] = expedition_mode
				break
	hud.show_tile(tile, state, _map.cave)
	var reasons := {
		"build": _session.economy_reason(&"build", _selected_id),
		"grow_population": _session.economy_reason(&"grow_population", _selected_id),
		"recruit": _session.economy_reason(&"recruit", _selected_id),
	}
	hud.show_economy(state, tile, reasons, locked)
	hud.show_expedition_cards(state, _session.private_treasure_cards())
	_set_tile_card_anchor(tile)
	var hint := override_hint
	if hint.is_empty():
		hint = _run_hint(state, starts, destinations, locked)
	hud.show_run(state, starts.has(_selected_id), _selected_id == state.army_tile and state.army_size > 0, locked, hint)


func _set_tile_card_anchor(tile: MapTile) -> void:
	_card_neighbors.clear()
	if tile == null:
		_card_anchor = Vector3.INF
		return
	_card_anchor = _tile_surface_center(tile)
	for coord: Vector2i in _map.neighbors(tile.coord):
		var neighbor := _map.tiles_by_coord.get(coord) as MapTile
		if neighbor != null:
			_card_neighbors.append(_tile_surface_center(neighbor))
	_update_tile_card()


func _tile_surface_center(tile: MapTile) -> Vector3:
	var center := _map.world_position(tile.coord)
	center.y = tile.surface.center_height
	return center


func _update_tile_card() -> void:
	if _card_anchor == Vector3.INF:
		return
	if rig.camera.is_position_behind(_card_anchor):
		hud.position_tile_card(Vector2.INF, PackedVector2Array())
		return
	var nearby := PackedVector2Array()
	for point: Vector3 in _card_neighbors:
		nearby.append(rig.camera.unproject_position(point))
	hud.position_tile_card(rig.camera.unproject_position(_card_anchor), nearby)


func _run_hint(state: Dictionary, starts: PackedStringArray, destinations: PackedStringArray, locked: bool) -> String:
	if expedition_mode:
		return _expedition_hint(state, starts, destinations, locked)
	match state.phase:
		GameSession.Phase.PLACEMENT:
			if starts.is_empty():
				return "No eligible start. Generate another map."
			if starts.has(_selected_id):
				return "Confirm this site with Found Settlement."
			return "Choose a mint-outlined tile on the Surface." if _map.surface_to_depth else "Choose a mint-outlined farmland or orchard."
		GameSession.Phase.FINISHED:
			return "Restart to found a new settlement on this map."
	if locked:
		return "Army moving…"
	if state.actions == 0:
		return "No actions left. End Turn to continue."
	if state.army_size == 0:
		return "Recruit at your settlement to rebuild the army."
	if not _army_selected:
		return "Select the army to move, or choose an economy action." if _selected_id == state.settlement else "Click the army’s tile to select it."
	if not _selected_id.is_empty() and _selected_id != state.army_tile and not destinations.has(_selected_id):
		return _reason_text(_session.movement_reason(_selected_id))
	return "Click a cyan diamond to move or an amber diamond to attack. Esc deselects." if not state.remnants.is_empty() else "Click a diamond to move and claim. Esc deselects."


func _expedition_hint(state: Dictionary, starts: PackedStringArray, destinations: PackedStringArray, locked: bool) -> String:
	match state.phase:
		GameSession.Phase.PLACEMENT:
			return "Choose a highlighted starting tile, then Begin Expedition." if not starts.is_empty() else "No valid start. Generate another map."
		GameSession.Phase.FINISHED:
			return "The cave wins. Restart to try again." if state.outcome == &"cave_wins" else "Restart to begin another expedition."
	if locked:
		return "Expedition moving…"
	if state.can_extract:
		return "You’re back at the surface. Extract to end the expedition."
	if state.energy == 0:
		return "End Turn to gain Energy."
	if not _army_selected:
		return "Click the expedition’s tile to move."
	if not _selected_id.is_empty() and _selected_id != state.army_tile and not destinations.has(_selected_id):
		return _reason_text(_session.movement_reason(_selected_id))
	return "Move to a marked tile. Ruins draw a card on first entry."


func _reason_text(reason: StringName) -> String:
	match reason:
		&"ineligible_start":
			return "Choose a highlighted settlement site."
		&"requires_attack":
			return "Select your army and click an adjacent Remnant site to attack."
		&"blocked_terrain":
			return "The army cannot cross mountains or lakes."
		&"requires_gateway":
			return "Use a cave entrance or marked gateway to cross into the next zone."
		&"blocked_crossing":
			return "Cross the ravine at the rock bridge or the wall ledge."
		&"not_adjacent":
			return "The army moves one tile at a time."
		&"collapsed_tile":
			return "That part of the cave has collapsed."
		&"insufficient_energy":
			return "This move needs more Energy. End Turn to gain more."
		&"requires_surface_return":
			return "Enter the cave and return to the surface to extract."
		&"no_actions":
			return "No actions left. End Turn to continue."
		_:
			return "That action is unavailable."


func _on_focus_exited() -> void:
	_cancel_pointer_input()
	pieces.interrupt()


func _reset_camera() -> void:
	_cancel_pointer_input()
	rig.frame_board()


func _cancel_pointer_input() -> void:
	_orbiting = false
	_pending_selection = Vector2.INF


func _set_pointer_in_window(inside: bool) -> void:
	_pointer_in_window = inside


func _release_ui_focus() -> void:
	var focused := get_viewport().gui_get_focus_owner()
	if focused != null:
		focused.release_focus()
