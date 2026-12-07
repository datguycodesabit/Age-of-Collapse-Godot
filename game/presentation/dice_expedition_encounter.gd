extends Control

signal continued
signal skip_requested
signal sound_requested(cue: StringName)

const Art := preload("res://game/presentation/dice_expedition_art.gd")
const Monsters := preload("res://game/presentation/dice_expedition_monsters.gd")
const Style := preload("res://game/presentation/dice_expedition_style.gd")
const StageDie := preload("res://game/presentation/dice_expedition_stage_die.gd")
const FighterCard := preload("res://game/presentation/dice_expedition_fighter_card.gd")
const GOLD := Color("ffdb96")
const SHIELD := Color("9ee2ec")
const IMPACT := Color("ffab8b")

var _title: Label
var _card: PanelContainer
var _stage: SubViewportContainer
var _world: SubViewport
var _arena: Control
var _stage_overlay: VBoxContainer
var _tokens: Array[HBoxContainer] = []
var _impact_tag: Label3D
var _impact_ring: MeshInstance3D
var _ring_light: StandardMaterial3D
var _fighters: Node3D
var _left_model: Node3D
var _right_model: Node3D
var _left: ProgressBar
var _right: ProgressBar
var _left_name: Label
var _right_name: Label
var _fighter_cards: Array[FighterCard] = []
var _veil: ColorRect
var _stage_note: Label
var _dice: Array[StageDie] = []
var _roll_values: Array[Label3D] = []
var _roll_modifiers: Array[Label3D] = []
var _roll_captions: Array[Label3D] = []
var _buttons: HBoxContainer
var _sync_notice: Label
var _next: Button
var _skip: Button
var _event: Dictionary
var _energy: Array[int]
var _names: PackedStringArray
var _active := -1
var _index := 0
var _roll: Tween
var _intro: Tween
var _automatic := false
var _exiting := false


var _built := false


func _ready() -> void:
	hide()


func _ensure_built() -> void:
	if _built:
		return
	_built = true
	_title = Label.new()
	_card = PanelContainer.new()
	_stage = SubViewportContainer.new()
	_world = SubViewport.new()
	_arena = Control.new()
	_stage_overlay = VBoxContainer.new()
	_impact_tag = Label3D.new()
	_impact_ring = MeshInstance3D.new()
	_ring_light = StandardMaterial3D.new()
	_fighters = Node3D.new()
	_left = ProgressBar.new()
	_right = ProgressBar.new()
	_left_name = Label.new()
	_right_name = Label.new()
	_veil = ColorRect.new()
	_stage_note = Label.new()
	_buttons = HBoxContainer.new()
	_sync_notice = Label.new()
	_next = Button.new()
	_skip = Button.new()
	_veil.color = Color(0.043, 0.031, 0.061, 0.84)
	add_child(_veil)
	_veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_card.theme_type_variation = &"ExpeditionCover"
	center.add_child(_card)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 8)
	_card.add_child(body)
	_heading(body, _title, 29)
	var battle := HBoxContainer.new()
	battle.add_theme_constant_override("separation", 10)
	body.add_child(battle)
	for side: int in range(2):
		var fighter_card := FighterCard.new()
		battle.add_child(fighter_card)
		fighter_card.build(_left_name if side == 0 else _right_name,
			_left if side == 0 else _right, Color("c98548") if side == 0 else Color("ae6174"))
		_fighter_cards.append(fighter_card)
		if side == 0:
			var arena_column := VBoxContainer.new()
			arena_column.alignment = BoxContainer.ALIGNMENT_CENTER
			battle.add_child(arena_column)
			_build_stage(arena_column)
	_buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	_sync_notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sync_notice.add_theme_font_size_override("font_size", 14)
	body.add_child(_sync_notice)
	_sync_notice.hide()
	body.add_child(_buttons)
	_next.theme_type_variation = &"ExpeditionPrimary"
	_next.custom_minimum_size = Vector2(136, 42)
	_next.pressed.connect(_next_pressed)
	_buttons.add_child(_next)
	_skip.text = "Skip animation"
	_skip.custom_minimum_size.y = 42
	_skip.pressed.connect(func() -> void: skip_requested.emit())
	_buttons.add_child(_skip)
	_link_focus(_next, _skip)
	_link_focus(_skip, _next)
	resized.connect(_fit_arena)
	_fit_arena()


func _fit_arena() -> void:
	_arena.custom_minimum_size.x = clampf(get_viewport_rect().size.x - 480.0, 330.0, 730.0)


func _update_fighter_cards(exchange: Dictionary) -> void:
	if not exchange.has("left"):
		for fighter_card: FighterCard in _fighter_cards:
			fighter_card.set_faces([], "Legacy combat")
		return
	for side: int in range(2):
		var roll: Dictionary = exchange.left if side == 0 else exchange.right
		if side == 1 and _event.kind == "combat":
			_fighter_cards[side].set_faces(_event.get("attack_faces", []), "Each face uses the attack shown above.")
		else:
			var bonus: int = roll.total - roll.die
			var faces: Array = []
			for face: int in range(1, 7):
				faces.append(face + bonus)
			var seat: int = _event.actor if side == 0 else _event.target
			var modifiers := _modifiers(roll, seat)
			_fighter_cards[side].set_faces(faces, "Roll only" if modifiers.is_empty() else "Roll " + " ".join(modifiers))


func is_over_panel(point: Vector2) -> bool:
	return visible and _card.get_global_rect().has_point(point)


func _link_focus(button: Button, other: Button) -> void:
	var path := button.get_path_to(other)
	button.focus_next = path
	button.focus_previous = path
	button.focus_neighbor_left = path
	button.focus_neighbor_right = path
	button.focus_neighbor_top = path
	button.focus_neighbor_bottom = path


func _input(event: InputEvent) -> void:
	if visible and event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		skip_requested.emit()
	elif visible and event is InputEventKey and event.keycode == KEY_TAB and event.pressed:
		get_viewport().set_input_as_handled()
		if _skip.is_visible_in_tree():
			if _next.is_visible_in_tree() and not _next.disabled and _skip.has_focus():
				_next.grab_focus()
			else:
				_skip.grab_focus()


func _heading(parent: Node, label: Label, font_size: int) -> void:
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.theme_type_variation = &"ExpeditionTitle"
	parent.add_child(label)


func _build_stage(parent: VBoxContainer) -> void:
	_arena.custom_minimum_size = Vector2(730, 306)
	_arena.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(_arena)
	_stage.stretch = true
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_arena.add_child(_stage)
	_stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_arena.add_child(_stage_overlay)
	_stage_overlay.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_stage_overlay.offset_top = -62.0
	_stage_overlay.offset_bottom = -9.0
	_stage_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_heading(_arena, _stage_note, 16)
	_stage_note.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_stage_note.offset_top = 8.0
	_stage_note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage_note.add_theme_constant_override("outline_size", 8)
	_stage_note.add_theme_color_override("font_outline_color", Color("1c1421"))
	for index: int in range(2):
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 7)
		row.custom_minimum_size.y = 27
		_stage_overlay.add_child(row)
		_tokens.append(row)
	_world.own_world_3d = true
	_world.msaa_3d = Viewport.MSAA_2X
	_stage.add_child(_world)
	var scenery := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("1d1725")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("c7b8e4")
	environment.ambient_light_energy = 0.54
	scenery.environment = environment
	_world.add_child(scenery)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-38, -30, 0)
	light.light_color = Color("ffcc9b")
	light.light_energy = 1.18
	light.shadow_enabled = true
	_world.add_child(light)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 2.48
	_world.add_child(camera)
	camera.position = Vector3(0, 2.85, 5.5)
	camera.look_at(Vector3(0, 0.49, 0))
	camera.current = true
	_world.add_child(Art.encounter_dungeon())
	_world.add_child(_fighters)
	for x: float in [-1.16, 1.16]:
		var plinth := MeshInstance3D.new()
		var mesh := CylinderMesh.new()
		mesh.height = 0.20
		mesh.top_radius = 0.77
		mesh.bottom_radius = 0.86
		mesh.radial_segments = 8
		plinth.mesh = mesh
		var stone := StandardMaterial3D.new()
		stone.albedo_color = Color("554356")
		plinth.material_override = stone
		plinth.position = Vector3(x, -0.12, 0)
		_world.add_child(plinth)
	for tint: Color in [Color("ffe7bd"), Color("d0b6ed")]:
		var die := StageDie.new()
		_world.add_child(die)
		die.build(tint)
		_dice.append(die)
	for side: int in range(2):
		var value := _floating_label(76, GOLD)
		_roll_values.append(value)
		var modifier := _floating_label(32, SHIELD)
		_roll_modifiers.append(modifier)
		var caption := _floating_label(26, GOLD)
		caption.position = Vector3(-0.70 if side == 0 else 0.70, 1.67, 0.90)
		_roll_captions.append(caption)
	_impact_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_impact_tag.no_depth_test = true
	_impact_tag.pixel_size = 0.008
	_impact_tag.font_size = 31
	_impact_tag.outline_size = 10
	_fighters.add_child(_impact_tag)
	_impact_tag.hide()
	var ring := TorusMesh.new()
	ring.inner_radius = 0.20
	ring.outer_radius = 0.25
	ring.rings = 16
	ring.ring_segments = 8
	_impact_ring.mesh = ring
	_impact_ring.rotation.x = 1.10
	_ring_light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ring_light.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_impact_ring.material_override = _ring_light
	_impact_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fighters.add_child(_impact_ring)
	_impact_ring.hide()


func open_fight(event: Dictionary, energy: Array[int], names: PackedStringArray,
		active: int, result: String, energy_cap: int, automatic: bool) -> void:
	_ensure_built()
	event = event.duplicate(true)
	if event.kind == "combat" and not event.boss:
		event.monster = Monsters.display_name(event.monster)
	_event = event
	_event["result_text"] = result
	_energy = energy.duplicate()
	_names = names
	_active = active
	_index = 0
	_automatic = automatic
	_exiting = false
	_clear_roll()
	_veil.color.a = 0.46
	_next.visible = not _automatic
	for model: Node3D in [_left_model, _right_model]:
		if is_instance_valid(model):
			_fighters.remove_child(model)
			model.queue_free()
	var actor: int = event.actor
	var duel: bool = event.kind == "duel"
	_left_model = Art.prospector(actor, DiceExpeditionView.COLORS[actor])
	if duel:
		_right_model = Art.prospector(event.target, DiceExpeditionView.COLORS[event.target])
	elif event.boss:
		_right_model = Art.boss()
	else:
		_right_model = Art.monster(event.monster)
	_place(_left_model, -1.32, PI + 0.47, 2.45)
	_place(_right_model, 1.32, PI - 0.47, 1.52 if not duel else 2.45)
	_fighter_cards[0].set_fighter(names[actor], Art.prospector(actor, DiceExpeditionView.COLORS[actor]), 2.45)
	var portrait: Node3D = Art.prospector(event.target, DiceExpeditionView.COLORS[event.target]) if duel else (Art.boss() if event.boss else Art.monster(event.monster))
	_fighter_cards[1].set_fighter(names[event.target] if duel else event.monster, portrait, 2.45 if duel else 1.52)
	_update_fighter_cards(event.exchanges[0])
	var enemy_name: String = names[event.target] if duel else event.monster
	var enemy_stat: int = energy[event.target] if duel else event.health
	_title.text = "%s  vs  %s" % [names[actor], enemy_name]
	_left.max_value = maxi(energy_cap, energy[actor])
	_right.max_value = maxi(energy_cap, enemy_stat) if duel else enemy_stat
	_left.value = energy[actor]
	_right.value = enemy_stat
	_label_meter(_left_name, names[actor], energy[actor], "Energy")
	_label_meter(_right_name, enemy_name, enemy_stat, "Energy" if duel else "HP")
	_stage_note.text = ""
	_card.show()
	show()
	_world.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_next.disabled = true
	_skip.grab_focus()
	_stage_entrance(0.0)
	_intro = create_tween()
	_intro.tween_method(_stage_entrance, 0.0, 1.0, 0.56).set_trans(Tween.TRANS_CUBIC)
	_intro.tween_callback(_begin_fight)


func _stage_entrance(progress: float) -> void:
	_arena.modulate.a = lerpf(0.30, 1.0, progress)
	_left_model.position.x = lerpf(-1.67, -1.32, progress)
	_right_model.position.x = lerpf(1.67, 1.32, progress)


func _begin_fight() -> void:
	_intro = null
	if _automatic:
		_play_exchange()
	else:
		_ready_button("Roll")


func _place(model: Node3D, x: float, yaw: float, size_factor: float) -> void:
	_fighters.add_child(model)
	model.position = Vector3(x, 0, 0)
	model.rotation.y = yaw
	model.scale = Vector3.ONE * size_factor


func _label_meter(label: Label, _fighter: String, remaining: int, unit: String) -> void:
	label.text = "%d %s" % [remaining, unit]


func _ready_button(title: String) -> void:
	_world.render_target_update_mode = SubViewport.UPDATE_ONCE
	_next.text = title
	_next.disabled = false
	_next.grab_focus()


func _next_pressed() -> void:
	if _automatic or _next.disabled or not visible:
		return
	if _index == _event.exchanges.size():
		_leave_fight()
	else:
		_play_exchange()


func _play_exchange() -> void:
	_world.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var exchange: Dictionary = _event.exchanges[_index]
	_update_fighter_cards(exchange)
	_next.disabled = true
	_clear_roll()
	_roll = create_tween()
	if _automatic:
		_roll.set_speed_scale(1.20)
	if exchange.has("net"):
		_queue_clash(exchange)
		_roll.tween_interval(0.64)
		_roll.tween_callback(_end_exchange)
		return
	var duel: bool = _event.kind == "duel"
	var striker: int = exchange.actor if duel else _event.actor
	var left_attacks: bool = striker == _event.actor
	var total: int = exchange.raw_attack if duel else exchange.damage
	_queue_throw(left_attacks, exchange.die, _names[striker])
	_queue_number(0, "Top face %d" % exchange.die, GOLD, 19)
	for modifier: String in _modifiers(exchange, striker):
		_roll.tween_interval(0.22)
		_queue_number(0, modifier, GOLD)
	if not duel and exchange.health > 0:
		_roll.tween_interval(0.30)
	_queue_total(0, total, exchange.blocked if duel else 0)
	var opposite := _right_model if left_attacks else _left_model
	var attacker := _left_model if left_attacks else _right_model
	var hit: int = exchange.hit if duel else exchange.damage
	var shield: int = exchange.blocked if duel else 0
	var meter := _right if left_attacks else _left
	var remaining: int = exchange.energy if duel else exchange.health
	_queue_impact(attacker, opposite, hit, shield, meter, remaining, _land_attack.bind(exchange))
	if not duel and exchange.health > 0:
		_roll.tween_interval(0.36)
		_queue_counter(exchange)
	_roll.tween_interval(0.53)
	_roll.tween_callback(_end_exchange)


func _queue_clash(exchange: Dictionary) -> void:
	var left: Dictionary = exchange.left
	var right: Dictionary = exchange.right
	var duel: bool = _event.kind == "duel"
	var left_name := _names[_event.actor]
	var right_name: String = _names[_event.target] if duel else _event.monster
	_roll.tween_callback(_set_note.bind("Both sides roll"))
	_roll.tween_callback(sound_requested.emit.bind(&"dice"))
	_roll.tween_callback(_dice[0].launch.bind(-1.0, left.die))
	_roll.tween_callback(_dice[1].launch.bind(1.0, right.die))
	_roll.tween_method(_dice[0].tumble.bind(-1.0, left.die), 0.0, 1.0, 1.04)
	_roll.parallel().tween_method(_dice[1].tumble.bind(1.0, right.die), 0.0, 1.0, 1.04)
	_roll.tween_callback(_dice[0].settle.bind(-1.0, left.die))
	_roll.tween_callback(_dice[1].settle.bind(1.0, right.die))
	_roll.tween_callback(_fighter_cards[0].highlight.bind(left.die))
	_roll.tween_callback(_fighter_cards[1].highlight.bind(right.die))
	_roll.tween_callback(_set_note.bind("Read the highlighted top faces"))
	_roll.tween_callback(_begin_lift.bind(left.die, right.die))
	_roll.tween_method(_lift_faces, 0.0, 1.0, 0.62).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_roll.tween_interval(0.35)
	_queue_roll_modifiers(left, right, duel)
	_roll.tween_callback(_set_note.bind("Higher attack wins"))
	_roll.tween_interval(0.55)
	if exchange.net == 0:
		_roll.tween_callback(_show_clash_result.bind("Tie · %d vs %d · No damage" % [left.total, right.total], -1))
		return
	var left_wins: bool = exchange.net > 0
	var high: int = left.total if left_wins else right.total
	var low: int = right.total if left_wins else left.total
	var winner := left_name if left_wins else right_name
	var winner_row := 0 if left_wins else 1
	_roll.tween_callback(_show_clash_result.bind("%s wins · %d vs %d" % [winner, high, low], winner_row))
	_roll.tween_interval(0.65)
	var damage: int = absi(exchange.net)
	var detail := "%s wins · %d damage" % [winner, damage]
	if exchange.blocked > 0:
		detail = "%s wins · %d − %d Shield = %d damage" % [winner, high - low, exchange.blocked, damage]
	_roll.tween_callback(_set_note.bind(detail))
	_roll.tween_interval(0.45)
	var remaining: int = exchange.right_remaining if left_wins else exchange.left_remaining
	var defender_name := right_name if left_wins else left_name
	var unit := "HP" if left_wins and not duel else "Energy"
	_queue_impact(_left_model if left_wins else _right_model, _right_model if left_wins else _left_model,
		damage, exchange.blocked, _right if left_wins else _left, remaining,
		_label_meter.bind(_right_name if left_wins else _left_name, defender_name, remaining, unit))


func _floating_label(font_size: int, tint: Color) -> Label3D:
	var label := Label3D.new()
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.font_size = font_size
	label.pixel_size = 0.006
	label.outline_size = 12
	label.modulate = tint
	_world.add_child(label)
	label.hide()
	return label


func _begin_lift(left: int, right: int) -> void:
	_stage_overlay.hide()
	for row: int in range(2):
		_roll_values[row].text = str(left if row == 0 else right)
		_roll_values[row].show()
	_lift_faces(0.0)


func _lift_faces(progress: float) -> void:
	for row: int in range(2):
		var side := -1.0 if row == 0 else 1.0
		var start := _dice[row].position + Vector3(0, 0.23, 0)
		_roll_values[row].position = start.lerp(Vector3(side * 0.70, 1.25, 0.90), progress)
		_roll_values[row].scale = Vector3.ONE * lerpf(0.48, 1.0, progress)
		_roll_values[row].modulate.a = minf(progress * 5.0, 1.0)


func _modifier_steps(roll: Dictionary, seat: int) -> Array[Dictionary]:
	var steps: Array[Dictionary] = []
	if seat < 0:
		steps.append({"label": "Face %d = %d attack" % [roll.die, roll.total], "from": roll.die, "to": roll.total})
		return steps
	var value: int = roll.die
	for modifier: String in _modifiers(roll, seat):
		var next := value + modifier.get_slice(" ", 0).to_int()
		steps.append({"label": modifier, "from": value, "to": next})
		value = next
	return steps


func _queue_roll_modifiers(left: Dictionary, right: Dictionary, duel: bool) -> void:
	var left_steps := _modifier_steps(left, _event.actor)
	var right_steps := _modifier_steps(right, _event.target if duel else -1)
	_roll.tween_callback(_show_attack_captions)
	for index: int in range(maxi(left_steps.size(), right_steps.size())):
		_roll.tween_callback(_set_note.bind("Adding modifiers"))
		for row: int in range(2):
			var steps := left_steps if row == 0 else right_steps
			if index < steps.size():
				_roll.tween_callback(_show_modifier.bind(row, steps[index].label))
		_roll.tween_interval(0.45)
		for row: int in range(2):
			var steps := left_steps if row == 0 else right_steps
			if index < steps.size():
				if row == 1 and index < left_steps.size():
					_roll.parallel()
				_roll.tween_method(_merge_modifier.bind(row, steps[index].to), 0.0, 1.0, 0.42)
		_roll.tween_interval(0.22)


func _show_attack_captions() -> void:
	for row: int in range(2):
		_roll_captions[row].text = "Your attack" if (_event.actor if row == 0 else _event.get("target", -1)) == _active else ("Enemy attack" if _event.kind == "combat" and row == 1 else "Rival attack")
		_roll_captions[row].show()


func _show_modifier(row: int, text: String) -> void:
	var label := _roll_modifiers[row]
	label.text = text
	label.position = Vector3(-0.70 if row == 0 else 0.70, 0.78, 0.90)
	label.modulate = SHIELD
	label.show()


func _merge_modifier(progress: float, row: int, total: int) -> void:
	var label := _roll_modifiers[row]
	label.position.y = lerpf(0.78, 1.25, progress)
	label.modulate.a = 1.0 - progress
	_roll_values[row].scale = Vector3.ONE * (1.0 + 0.14 * sin(PI * progress))
	if progress >= 1.0:
		_roll_values[row].text = str(total)
		label.hide()


func _show_clash_result(text: String, winner: int) -> void:
	_set_note(text)
	for row: int in range(2):
		_roll_values[row].modulate = SHIELD if winner < 0 else (GOLD if row == winner else Color("8c8796"))


func _queue_throw(from_left: bool, value: int, fighter: String) -> void:
	var side := -1.0 if from_left else 1.0
	_roll.tween_callback(_set_note.bind(fighter + " attacks"))
	_roll.tween_callback(sound_requested.emit.bind(&"dice"))
	_dice[0 if from_left else 1].throw_die(_roll, side, value)
	_roll.tween_callback(_set_note.bind("Read the highlighted top face"))


func _queue_counter(exchange: Dictionary) -> void:
	var raw: int = exchange.get("raw_attack", exchange.hit + exchange.blocked)
	var enemy_face: int = exchange.get("enemy_die", 0)
	if enemy_face > 0:
		_queue_throw(false, enemy_face, _event.monster)
		_queue_number(1, "Top face %d" % enemy_face, GOLD, 19)
		if enemy_face != raw:
			_roll.tween_interval(0.22)
			_queue_number(1, "→ %d attack" % raw, GOLD)
	else:
		_roll.tween_callback(_set_note.bind(_event.monster + " counters"))
		_queue_number(1, "%d attack" % raw, GOLD)
	_roll.tween_interval(0.21)
	_queue_total(1, raw, exchange.blocked)
	var loss: int = exchange.get("energy_lost", mini(exchange.hit, _energy[_event.actor]))
	_queue_impact(_right_model, _left_model, loss, exchange.blocked, _left, exchange.energy,
		_land_counter.bind(exchange))


func _queue_total(row: int, total: int, blocked: int) -> void:
	if blocked > 0:
		_queue_number(row, "−%d Shield" % blocked, SHIELD)
		_roll.tween_interval(0.23)
	_queue_number(row, "= %d" % (total - blocked), IMPACT, 22)
	_roll.tween_interval(0.32)


func _set_note(value: String) -> void:
	_stage_note.text = value


func _queue_number(row: int, text: String, tint: Color, font_size: int = 17) -> void:
	_roll.tween_callback(_add_number.bind(row, text, tint, font_size))


func _add_number(row: int, text: String, tint: Color, font_size: int) -> void:
	var chip := Label.new()
	chip.text = text
	chip.add_theme_color_override("font_color", tint)
	chip.add_theme_color_override("font_outline_color", Color("1c1421"))
	chip.add_theme_constant_override("outline_size", 9)
	chip.add_theme_font_size_override("font_size", font_size)
	chip.modulate.a = 0.0
	_tokens[row].add_child(chip)
	var fade := chip.create_tween().set_parallel()
	fade.tween_property(chip, "modulate:a", 1.0, 0.16)
	fade.tween_method(_pop_number.bind(chip), 0.0, 1.0, 0.21).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _pop_number(progress: float, chip: Label) -> void:
	chip.pivot_offset = chip.size * 0.5
	chip.scale = Vector2.ONE * lerpf(0.70, 1.0, progress)


func _queue_impact(attacker: Node3D, defender: Node3D, damage: int, block: int,
		meter: ProgressBar, remaining: int, apply: Callable) -> void:
	var advance: float = -signf(attacker.position.x) * 0.25
	_roll.tween_method(_lunge.bind(attacker, advance), 0.0, 1.0, 0.23).set_trans(Tween.TRANS_QUAD)
	_roll.tween_callback(apply)
	_roll.tween_callback(_begin_impact.bind(defender, damage, block))
	_roll.tween_method(_react.bind(attacker, defender, advance, damage), 0.0, 1.0, 0.48)
	_roll.parallel().tween_property(meter, "value", remaining, 0.38).set_trans(Tween.TRANS_SINE)
	_roll.tween_callback(_impact_tag.hide)


func _lunge(progress: float, fighter: Node3D, advance: float) -> void:
	fighter.position.x = -signf(advance) * 1.32 + advance * progress
	fighter.position.y = 0.09 * sin(progress * PI)
	fighter.rotation.z = -advance * progress


func _begin_impact(defender: Node3D, damage: int, block: int) -> void:
	_impact_tag.text = "−%d" % damage if damage > 0 else ("Blocked" if block > 0 else "No damage")
	_impact_tag.position = defender.position + Vector3(0.0, 1.45, 0.28)
	_impact_tag.modulate = IMPACT if damage > 0 else SHIELD
	_impact_tag.outline_modulate.a = 1.0
	_impact_tag.show()
	_impact_ring.position = defender.position + Vector3(0.0, 0.73, 0.40)
	_ring_light.albedo_color = SHIELD if block > 0 else IMPACT
	_impact_ring.scale = Vector3.ONE * 0.60
	_impact_ring.show()
	sound_requested.emit(&"block" if block > 0 else &"hit")


func _react(progress: float, attacker: Node3D, defender: Node3D, advance: float, damage: int) -> void:
	_lunge(1.0 - progress, attacker, advance)
	defender.position.x = signf(advance) * (1.32 + sin(PI * progress) * (0.18 if damage > 0 else 0.06))
	defender.rotation.z = -signf(advance) * sin(PI * progress) * 0.15
	_impact_tag.position.y = 1.45 + 0.22 * progress
	var fade := 1.0 - smoothstep(0.58, 1.0, progress)
	_impact_tag.modulate.a = fade
	_impact_tag.outline_modulate.a = fade
	_impact_ring.scale = Vector3.ONE * lerpf(0.60, 2.05, progress)
	_ring_light.albedo_color.a = 0.92 * (1.0 - smoothstep(0.0, 0.70, progress))


func _clear_roll() -> void:
	_stage_overlay.show()
	for labels: Array in [_roll_values, _roll_modifiers, _roll_captions]:
		for label: Label3D in labels:
			label.hide()
			label.modulate = GOLD
	for die: StageDie in _dice:
		die.hide()
	_impact_tag.hide()
	_impact_ring.hide()
	for row: HBoxContainer in _tokens:
		row.modulate = Color.WHITE
		for chip: Node in row.get_children():
			row.remove_child(chip)
			chip.queue_free()


func _modifiers(exchange: Dictionary, striker: int) -> PackedStringArray:
	var mods := PackedStringArray()
	# Online projections retain the committed total but redact equipment fields.
	# A missing Sword field does not turn a prospector into a monster roll.
	if not exchange.has("sword") and exchange.has("total"):
		var bonus: int = exchange.total - exchange.die
		if bonus > 0:
			mods.append("+%d bonus" % bonus)
		return mods
	var sword: int = exchange.get("sword", 0)
	if sword > 0:
		mods.append("+%d Sword" % sword)
	var bow: int = exchange.get("bow", 0)
	var grenade: int = exchange.get("grenade", 0)
	if striker != _active:
		if bow + grenade > 0:
			mods.append("+%d bonus" % (bow + grenade))
		return mods
	if bow > 0:
		mods.append("+%d Bow" % bow)
	if grenade > 0:
		mods.append("+%d Grenade" % grenade)
	return mods


func _land_attack(exchange: Dictionary) -> void:
	if _event.kind == "duel":
		var left: bool = exchange.target == _event.actor
		_energy[exchange.target] = exchange.energy
		_label_meter(_left_name if left else _right_name,
			_names[exchange.target], exchange.energy, "Energy")
	else:
		_label_meter(_right_name, _event.monster, exchange.health, "HP")


func _land_counter(exchange: Dictionary) -> void:
	_energy[_event.actor] = exchange.energy
	_label_meter(_left_name, _names[_event.actor], exchange.energy, "Energy")


func _end_exchange() -> void:
	_roll = null
	_index += 1
	if _index < _event.exchanges.size():
		if _automatic:
			_play_exchange()
		else:
			_ready_button("Roll")
	else:
		_title.text = _event.result_text
		if _automatic:
			_intro = create_tween()
			_intro.tween_interval(1.06)
			_intro.tween_callback(_leave_fight)
		else:
			_ready_button("Continue")


func _leave_fight() -> void:
	if _exiting:
		return
	_exiting = true
	_next.disabled = true
	_intro = create_tween()
	_intro.tween_property(_card, "modulate:a", 0.0, 0.30)
	_intro.tween_callback(continued.emit)


func close() -> void:
	if not _built:
		return
	_world.render_target_update_mode = SubViewport.UPDATE_DISABLED
	set_online_backlog(0)
	if _intro != null and _intro.is_valid():
		_intro.kill()
	_intro = null
	if _roll != null:
		_roll.kill()
		_roll = null
	_card.modulate.a = 1.0
	_clear_roll()
	_event.clear()
	hide()


func set_online_backlog(count: int) -> void:
	if not _built:
		return
	_sync_notice.visible = count > 0
	_sync_notice.text = "Live match has advanced · Finish this fight or Skip to catch up"
	_skip.text = "Skip to live" if count > 0 else "Skip animation"
