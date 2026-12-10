class_name DiceExpeditionScreen
extends Control

const Rules := preload("res://game/simulation/dice_expedition_rules.gd")
const Board := preload("res://game/simulation/dice_expedition_board.gd")
const SAVE_PATH := "user://dice_expedition.json"
const Style := preload("res://game/presentation/dice_expedition_style.gd")
const Monsters := preload("res://game/presentation/dice_expedition_monsters.gd")
const FEED_LIMIT := 24
const Dialog := preload("res://game/presentation/dice_expedition_dialog.gd")
const Encounter := preload("res://game/presentation/dice_expedition_encounter.gd")
const Audio := preload("res://game/presentation/dice_expedition_audio.gd")
const ACTION_STYLES: Array[StringName] = [
	&"ExpeditionExplore", &"ExpeditionGear", &"ExpeditionTrade", &"ExpeditionCombat",
]

@onready var _view: DiceExpeditionView = $BoardView
@onready var _panel: PanelContainer = $Panel

const OnlineMatch := preload("res://game/network/online_match.gd")
var _online_socket: WebSocketPeer
var _online_room := ""
var _online_seat := -1
var _online_pending: Dictionary = {}
var _online_retry := 0.0
var _online_retry_delay := 1.0
var _online_token := ""
var _online_started := false
var _online_updates: Array[Dictionary] = []
var _online_match_room := ""
var _online_connections: Array = []
var _online_heartbeat := 0.0
var _online_dialog := preload("res://game/presentation/dice_expedition_online_menu.gd").new()
var _online_create_count := 0
var _online_action_pending := false
var _online_action_revision := -1
var _online_action_elapsed := 0.0
var _online_fast_forward := false
var _quick_name_fields: Array[LineEdit] = []
var _online_connect_elapsed := 0.0
var _online_config: Dictionary = {}
var _online_configuring := false
var _match: DiceExpeditionMatch
var _board: DiceExpeditionBoard
var _state: Dictionary
var _actions: Array[Dictionary] = []
var _turn_open := false
var _teleport_target := -1
var _theft_targeting := false
var _active_label: Label
var _energy_label: Label
var _round_label: Label
var _standings: VBoxContainer
var _encounter := Encounter.new()
var _audio := Audio.new()
var _audio_dialog := Dialog.new()
var _controls_dialog := Dialog.new()
var _menu := Dialog.new()
var _details := Dialog.new()
var _controls_button: Button
var _menu_button: Button
var _ambience_slider := HSlider.new()
var _effects_slider := HSlider.new()
var _private_card: PanelContainer
var _private: Label
var _status: Label
var _equipment := preload("res://game/presentation/dice_expedition_equipment_bar.gd").new()
var _item_targets := Dialog.new()
var _target_choices := VBoxContainer.new()
var _action_list: HFlowContainer
var _log: RichTextLabel
var _turn_button: Button
var _menu_controls: Array[Button] = []
var _front: CenterContainer
var _front_title: Label
var _instructions: Label
var _results: Label
var _resume: Button
var _continue_save: Button
var _solo: Button
var _solo_difficulty := OptionButton.new()
var _local: Button
var _front_notice: Label
var _front_descriptions: Array[Label] = []
var _started := false
var _preparing := false
var _building_match := false
var _initializing := true
var _web_failure_callback: RefCounted
var _feed: Array[String] = []
var _setup := DiceExpeditionSetup.new()
var _policy: DiceExpeditionBot
var _settings: Dictionary
var _bot_wait := 0.0
var _feedback_card: PanelContainer
var _feedback_icon: TextureRect
var _feedback: Label
var _skip_playback: Button
var _motion: CheckButton
var _playback: Tween
var _turn_events: Array[Dictionary]
var _handoff := false
var _playback_bot := false
var _confirm := Dialog.new()


func _ready() -> void:
	_view.hide()
	if OS.has_feature("web"):
		_web_failure_callback = JavaScriptBridge.create_callback(_suspend_for_web_failure)
		JavaScriptBridge.get_interface("window").aocSuspendGame = _web_failure_callback
	theme = Style.build()
	_setup.theme = theme
	_confirm.theme = theme
	add_child(_audio)
	_build_panel()
	if OS.has_feature("web"):
		await get_tree().process_frame
	_build_encounter()
	_build_front()
	if OS.has_feature("web"):
		await get_tree().process_frame
	_build_online()
	_view.tile_pressed.connect(_choose_tile)
	_view.player_pressed.connect(_choose_player)
	_view.boss_pressed.connect(_choose_boss)
	_view.tile_hovered.connect(_inspect_tile)
	_view.deck_pressed.connect(_draw_from_stack)
	_view.card_sound.connect(_audio.play)
	_setup.start_requested.connect(_request_new)
	_show_front()
	_initializing = false
	if OS.has_feature("web"):
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var browser := JavaScriptBridge.get_interface("window")
		if browser.aocGameReady != null:
			browser.aocGameReady()


func _suspend_for_web_failure(_arguments: Array) -> void:
	# HTML owns recovery; stop presentation/AI without changing the match.
	RenderingServer.render_loop_enabled = false
	get_tree().paused = true


func _build_front() -> void:
	_front = CenterContainer.new()
	_front.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(_front)
	move_child(_front, 2)
	_front.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var card := PanelContainer.new()
	_front.draw.connect(Style.draw_masonry.bind(_front))
	_front.resized.connect(_front.queue_redraw)
	card.theme_type_variation = &"ExpeditionCover"
	_front.add_child(card)
	var body := VBoxContainer.new()
	body.custom_minimum_size.x = 490
	body.add_theme_constant_override("separation", 12)
	card.add_child(body)
	var heading := HBoxContainer.new()
	heading.add_theme_constant_override("separation", 14)
	body.add_child(heading)
	var gate := _icon(44)
	gate.texture = Style.icon(&"gate")
	heading.add_child(gate)
	var titles := VBoxContainer.new()
	titles.add_theme_constant_override("separation", 0)
	heading.add_child(titles)
	_label(titles, "Age of Collapse", 16).theme_type_variation = &"ExpeditionTitle"
	_front_title = _label(titles, "Dice Expedition", 42)
	_instructions = _label(body,
		"Collect gold, bank it at the Exit, and escape before the cave collapses.", 17)
	_instructions.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var results_card := PanelContainer.new()
	results_card.theme_type_variation = &"ExpeditionCard"
	body.add_child(results_card)
	_results = _label(results_card, "", 17)
	_resume = _button(body, "Resume match", _show_game)
	var solo_group := VBoxContainer.new()
	solo_group.add_theme_constant_override("separation", 6)
	body.add_child(solo_group)
	_solo = _front_mode(solo_group, "Play solo", "Against four computer opponents",
		_start_quick_match.bind(1))
	_solo.theme_type_variation = &"ExpeditionPrimary"
	var difficulty := HBoxContainer.new()
	solo_group.add_child(difficulty)
	_label(difficulty, "Difficulty", 15).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_solo_difficulty.accessibility_name = "Solo difficulty"
	_solo_difficulty.custom_minimum_size = Vector2(150, 40)
	var names := ["Easy", "Standard", "Hard", "Expert"]
	for index: int in range(4):
		_solo_difficulty.add_item(names[index], index + 1)
	_solo_difficulty.select(DiceExpeditionSettings.FIELDS.bot_lookahead[1] - 1)
	difficulty.add_child(_solo_difficulty)
	_local = _front_mode(body, "Pass and play", "Five players on one device",
		_start_quick_match.bind(5))
	var online := _button(body, "Play online", _show_online)
	body.add_child(HSeparator.new())
	var options := HBoxContainer.new()
	options.add_theme_constant_override("separation", 10)
	body.add_child(options)
	_continue_save = _button(options, "Load match", _request_load)
	_continue_save.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var custom := _button(options, "Match setup", _show_setup)
	custom.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var names_dialog := Dialog.new()
	names_dialog.title = "Player names"
	names_dialog.ok_button_text = "Done"
	add_child(names_dialog)
	var name_list := VBoxContainer.new()
	name_list.custom_minimum_size.x = 360
	names_dialog.add_content(name_list)
	_label(name_list, "For your next solo or pass-and-play match.", 14)
	for seat: int in range(5):
		var row := HBoxContainer.new()
		name_list.add_child(row)
		_label(row, "Seat %d" % (seat + 1), 15)
		var field := LineEdit.new()
		field.accessibility_name = "Seat %d name" % (seat + 1)
		field.placeholder_text = "Player %d" % (seat + 1)
		field.max_length = 20
		field.custom_minimum_size = Vector2(240, 36)
		row.add_child(field)
		_quick_name_fields.append(field)
	var player_names := _button(options, "Player names", func() -> void: names_dialog.popup_centered())
	player_names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_front_notice = _label(body, "", 15)
	_front_notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for button: Button in [_resume, _solo, _local, online, _continue_save, custom, player_names]:
		button.custom_minimum_size.y = 40


func _front_mode(parent: VBoxContainer, caption: String, detail: String, pressed: Callable) -> Button:
	var group := VBoxContainer.new()
	group.add_theme_constant_override("separation", 4)
	parent.add_child(group)
	var button := _button(group, caption, pressed)
	button.accessibility_description = detail
	var description := _label(group, detail, 14)
	description.add_theme_color_override("font_color", Style.MUTED)
	description.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_front_descriptions.append(description)
	return button


func _show_front() -> void:
	var complete: bool = _state.get("complete", false)
	_audio.set_board_visible(false)
	_menu.hide()
	_details.hide()
	_view.hide()
	_panel.hide()
	_front.show()
	_front_notice.hide()
	_front_title.text = "Expedition results" if complete else "Dice Expedition"
	_instructions.visible = not complete
	for description: Label in _front_descriptions:
		description.visible = not complete
	_results.get_parent().visible = complete
	if complete:
		_results.text = _result_text()
	_resume.visible = _started
	_resume.text = "View final board" if complete else "Resume match"
	_solo.text = "Play solo again" if complete else "Play solo"
	_continue_save.disabled = not FileAccess.file_exists(SAVE_PATH)
	if _started and not complete:
		_resume.grab_focus()
	else:
		_solo.grab_focus()


func _show_game() -> void:
	_audio.set_board_visible(true)
	_front.hide()
	_panel.show()
	_view.show()
	_sync_board_input()
	if _turn_button.visible and not _turn_button.disabled and not _turn_open:
		_turn_button.grab_focus()


func _start_quick_match(humans: int) -> void:
	_online_configuring = false
	var settings := DiceExpeditionSettings.create({"humans": humans,
		"bot_lookahead": _solo_difficulty.get_selected_id(),
		"player_names": _quick_name_fields.map(func(field: LineEdit) -> String: return field.text.strip_edges())})
	var seed_value := randi_range(1, 2147483647)
	_request_new(seed_value, Board.generate(seed_value), settings)


func _result_text() -> String:
	var lines := PackedStringArray()
	if _state.winners.is_empty():
		lines.append("No survivors on Surface")
	else:
		var names := PackedStringArray()
		for seat: int in _state.winners:
			names.append(_seat_name(seat))
		lines.append("%s wins" % names[0] if names.size() == 1 else "%s tie for first" % ", ".join(names))
	lines.append("")
	if _state.boss_defeated_by >= 0:
		lines.append("%s defeated the boss and banked the hoard." % _seat_name(_state.boss_defeated_by))
	var previous_gold := -1
	var rank := 0
	for index: int in range(_state.standings.size()):
		var seat: int = _state.standings[index]
		var gold: int = _state.players[seat].bank
		if gold != previous_gold:
			rank = index + 1
		lines.append("%d.  %s   ·   %d gold" % [rank, _seat_name(seat), gold])
		previous_gold = gold
	for seat: int in range(_state.players.size()):
		if not _state.standings.has(seat):
			var outcome := "Lost to the collapse" if _state.players[seat].killed else "Still underground"
			lines.append("%s   ·   %s" % [_seat_name(seat), outcome])
	return "\n".join(lines)


func _build_panel() -> void:
	_panel.theme_type_variation = &"ExpeditionDock"
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_top", 6)
	margin.add_theme_constant_override("margin_bottom", 8)
	_panel.add_child(margin)
	var panel := VBoxContainer.new()
	panel.add_theme_constant_override("separation", 6)
	margin.add_child(panel)

	var rail := HBoxContainer.new()
	rail.add_theme_constant_override("separation", 10)
	panel.add_child(rail)
	_round_label = _label(rail, "", 14)
	_round_label.theme_type_variation = &"ExpeditionTitle"
	_status = _label(rail, "", 14)
	_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_status.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_status.add_theme_color_override("font_color", Style.MUTED)
	_menu_controls.append(_button(rail, "Details", func() -> void:
		_details.popup_centered(Vector2i(400, 0))))
	_menu_button = _button(rail, "Menu", func() -> void:
		_menu.popup_centered(Vector2i(285, 0)))
	_menu_controls.append(_menu_button)
	for button: Button in _menu_controls:
		button.custom_minimum_size.y = 30

	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 12)
	panel.add_child(bar)
	var identity := PanelContainer.new()
	identity.theme_type_variation = &"ExpeditionTurnBadge"
	identity.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.add_child(identity)
	var actor := VBoxContainer.new()
	actor.add_theme_constant_override("separation", 0)
	identity.add_child(actor)
	_active_label = _label(actor, "", 14)
	_energy_label = _label(actor, "", 17)

	_action_list = HFlowContainer.new()
	_action_list.alignment = FlowContainer.ALIGNMENT_CENTER
	_action_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_action_list.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_action_list.add_theme_constant_override("h_separation", 6)
	_action_list.add_theme_constant_override("v_separation", 5)
	bar.add_child(_action_list)

	_turn_button = _button(bar, "", _turn_pressed)
	_turn_button.theme_type_variation = &"ExpeditionTurn"
	_skip_playback = _button(bar, "Skip animation", _skip_feedback)
	for button: Button in [_turn_button, _skip_playback]:
		button.custom_minimum_size = Vector2(104, 45)
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER

	panel.add_child(_equipment)
	_equipment.item_pressed.connect(_equipment_pressed)
	_item_targets.title = "Choose player"
	add_child(_item_targets)
	_item_targets.add_content(_target_choices)
	_item_targets.visibility_changed.connect(_sync_board_input)

	_feedback_card = PanelContainer.new()
	_feedback_card.theme_type_variation = &"ExpeditionCard"
	panel.add_child(_feedback_card)
	panel.move_child(_feedback_card, 0)
	var cue := HBoxContainer.new()
	_feedback_card.add_child(cue)
	_feedback_icon = _icon(26)
	cue.add_child(_feedback_icon)
	_feedback = _label(cue, "", 15)
	_feedback.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hide_feedback()
	_panel.resized.connect(_resize_board)
	_resize_board()

	_build_details()
	_build_menu()
	_confirm.title = "Dice Expedition"
	add_child(_confirm)
	_confirm.enable_cancel()
	add_child(_setup)
	for dialog: Dialog in [_menu, _details, _confirm, _setup, _controls_dialog, _audio_dialog]:
		dialog.visibility_changed.connect(_sync_board_input)


func _resize_board() -> void:
	_view.offset_bottom = -_panel.size.y


func _build_details() -> void:
	_details.title = "Expedition details"
	add_child(_details)
	_private_card = PanelContainer.new()
	_private_card.theme_type_variation = &"ExpeditionCard"
	_details.add_content(_private_card)
	_private = _label(_private_card, "", 15)
	_private.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_standings = VBoxContainer.new()
	_details.add_content(_standings)
	for seat: int in range(Rules.PLAYER_COUNT):
		var line := _label(_standings, "", 15)
		line.add_theme_color_override("font_color", DiceExpeditionView.COLORS[seat])
	_details.add_content(HSeparator.new())
	_log = RichTextLabel.new()
	_log.custom_minimum_size.y = 135
	_log.scroll_following = true
	_log.add_theme_font_size_override("normal_font_size", 14)
	_details.add_content(_log)


func _build_menu() -> void:
	_menu.title = "Expedition menu"
	add_child(_menu)
	var choices := VBoxContainer.new()
	_menu.add_content(choices)
	_controls_button = _button(choices, tr("Controls"), func() -> void:
		_menu.hide()
		_controls_dialog.popup_centered(Vector2i(388, 0)))
	_button(choices, "Audio", func() -> void:
		_menu.hide()
		_audio_dialog.popup_centered(Vector2i(350, 0)))
	_button(choices, "Setup & Balance", func() -> void:
		_menu.hide()
		_show_setup())
	_button(choices, "Save", func() -> void:
		_menu.hide()
		_save_match())
	_button(choices, "Load", func() -> void:
		_menu.hide()
		_request_load())
	_button(choices, "Main menu", _show_front)
	_motion = CheckButton.new()
	_motion.text = "Animate"
	_motion.button_pressed = true
	_motion.toggled.connect(func(enabled: bool) -> void:
		if not enabled and _playback != null:
			_skip_feedback()
	)
	choices.add_child(_motion)
	_build_controls_dialog()
	_build_audio_dialog()


func _build_encounter() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 4
	add_child(layer)
	layer.add_child(_encounter)
	_encounter.theme = theme
	_encounter.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_encounter.continued.connect(_continue_encounter)
	_encounter.skip_requested.connect(_skip_feedback)
	_encounter.sound_requested.connect(_audio.play)
	_encounter.visibility_changed.connect(_sync_board_input)


func _build_controls_dialog() -> void:
	_controls_dialog.title = tr("Controls")
	_controls_dialog.ok_button_text = tr("Close")
	_controls_dialog.theme = theme
	add_child(_controls_dialog)
	_controls_dialog.visibility_changed.connect(_restore_menu_focus.bind(_controls_dialog))
	var sections := VBoxContainer.new()
	sections.add_theme_constant_override("separation", 10)
	_controls_dialog.add_content(sections)
	_label(sections, tr("Play"), 17).theme_type_variation = &"ExpeditionTitle"
	var play := _label(sections, "\n".join([
		tr("Begin turn to reveal your hand."),
		tr("Move one or two spaces for 1 Energy. Click your highlighted destination."),
		tr("Boots increase the range to four spaces; Speed Potion doubles it."),
		tr("Click Draw or the glowing zone stack to mine or farm."),
		tr("Return to the Exit to bank carried gold."),
		tr("In a fight, use Roll and then Continue."),
		tr("Click End turn to pass play."),
	]), 15)
	play.add_theme_constant_override("line_spacing", 5)
	sections.add_child(HSeparator.new())
	_label(sections, tr("Camera"), 17).theme_type_variation = &"ExpeditionTitle"
	var camera := _label(sections, "\n".join([
		tr("Right-drag or Q / E · Orbit"),
		tr("Scroll or + / − · Zoom"),
		tr("WASD or arrow keys · Pan"),
		tr("O · Toggle overhead view"),
		tr("Home · Frame the board"),
	]), 15)
	camera.add_theme_constant_override("line_spacing", 5)


func _build_audio_dialog() -> void:
	_audio_dialog.title = "Dungeon audio"
	_audio_dialog.theme = theme
	add_child(_audio_dialog)
	var levels := VBoxContainer.new()
	levels.add_theme_constant_override("separation", 10)
	_audio_dialog.add_content(levels)
	_add_audio_level(levels, _ambience_slider, "Ambience", _audio.ambience_level)
	_add_audio_level(levels, _effects_slider, "Effects", _audio.effects_level)
	_ambience_slider.value_changed.connect(_audio_changed)
	_effects_slider.value_changed.connect(_audio_changed)
	_audio_dialog.confirmed.connect(_audio.save_levels)
	_audio_dialog.canceled.connect(_audio.save_levels)


func _add_audio_level(parent: VBoxContainer, slider: HSlider, title: String, level: float) -> void:
	var row := HBoxContainer.new()
	parent.add_child(row)
	_label(row, title, 15).custom_minimum_size.x = 76
	slider.max_value = 1.0
	slider.step = 0.01
	slider.value = level
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.accessibility_name = title + " volume"
	row.add_child(slider)
	var mute := CheckButton.new()
	mute.text = "Mute"
	mute.set_pressed_no_signal(is_zero_approx(level))
	row.add_child(mute)
	var audible := [level if level > 0.0 else 0.70]
	mute.toggled.connect(func(muted: bool) -> void:
		if muted and slider.value > 0.0:
			audible[0] = slider.value
		slider.value = 0.0 if muted else audible[0])
	slider.value_changed.connect(func(value: float) -> void:
		mute.set_pressed_no_signal(is_zero_approx(value)))


func _audio_changed(_value: float) -> void:
	_audio.set_levels(_ambience_slider.value, _effects_slider.value)


func _restore_menu_focus(dialog: Dialog) -> void:
	if not dialog.visible and _menu_button.is_visible_in_tree():
		_menu_button.grab_focus.call_deferred()


func _dialog_open() -> bool:
	return _menu.visible or _details.visible or _setup.visible or _confirm.visible \
		or _audio_dialog.visible or _controls_dialog.visible or _online_dialog.visible or _item_targets.visible


func _sync_board_input() -> void:
	_view.set_gameplay_blocked(_building_match or _online_action_pending or _dialog_open() or _encounter.visible or _playback != null)
	_equipment.set_input_blocked(_online_action_pending or _dialog_open() or _encounter.visible or _playback != null or _teleport_target >= 0)


func _input(event: InputEvent) -> void:
	if _initializing or _preparing:
		get_viewport().set_input_as_handled()
		return
	var board_pointer := false
	if event is InputEventMouse:
		board_pointer = _view.get_global_rect().has_point(event.position) \
			and not _panel.get_global_rect().has_point(event.position)
		# The shade is transparent to camera input. Dialog contents retain pointer input.
		if _encounter.is_over_panel(event.position):
			board_pointer = false
		for dialog: Dialog in [_menu, _details, _setup, _confirm, _audio_dialog, _controls_dialog]:
			if dialog.visible and dialog._panel.get_global_rect().has_point(event.position):
				board_pointer = false
				break
	if _view.handle_camera_input(event, board_pointer):
		get_viewport().set_input_as_handled()


func _unhandled_key_input(event: InputEvent) -> void:
	if _playback != null and event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		_skip_feedback()


func _label(parent: Node, title: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = title
	label.add_theme_font_size_override("font_size", font_size)
	parent.add_child(label)
	return label


func _icon(side: int) -> TextureRect:
	var icon := TextureRect.new()
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.custom_minimum_size = Vector2(side, side)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return icon


func _button(parent: Node, title: String, pressed: Callable) -> Button:
	var button := Button.new()
	button.text = title
	button.pressed.connect(pressed)
	parent.add_child(button)
	return button


func _show_setup() -> void:
	_online_configuring = false
	_setup.set_online_mode(false)
	_setup.prepare_new()
	_setup.popup_centered(Vector2i(605, 0))


func _request_new(seed_value: int, board: DiceExpeditionBoard, settings: DiceExpeditionSettings) -> void:
	if _preparing:
		return
	if _online_configuring:
		var values := settings.values()
		values.humans = values.seats
		_online_send({"kind": "configure", "settings": values, "layout": board.layout()})
		_online_configuring = false
		_online_dialog.popup_centered()
		return
	_confirm_replace("Replace the current expedition with a new match?",
		func() -> void: _prepare_match(func() -> void: _open_match(DiceExpeditionMatch.new(seed_value, board, settings))))


func _request_load() -> void:
	if _preparing:
		return
	_online_configuring = false
	if not FileAccess.file_exists(SAVE_PATH):
		_status.text = "No saved match."
		_front_notice.text = _status.text
		_front_notice.show()
		return
	_confirm_replace("Load the saved match?", func() -> void: _prepare_match(_load_match))


func _confirm_replace(prompt: String, action: Callable) -> void:
	if _state.is_empty() or _state.complete or _state.revision == 0:
		action.call()
		return
	for connection: Dictionary in _confirm.confirmed.get_connections():
		_confirm.confirmed.disconnect(connection.callable)
	_confirm.confirmed.connect(action, CONNECT_ONE_SHOT)
	_confirm.dialog_text = prompt
	_confirm.popup_centered(Vector2i(390, 0))


func _prepare_match(action: Callable) -> void:
	if _preparing:
		return
	_preparing = true
	_front_notice.text = "Preparing the cave…"
	_front_notice.show()
	_status.text = _front_notice.text
	# Let the preparing indicator reach the browser before constructing geometry.
	await get_tree().process_frame
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
	action.call()
	if _building_match:
		return # The staged web builder owns completion and input release.
	_preparing = false
	if _front_notice.text == "Preparing the cave…":
		_front_notice.hide()


func _open_match(next_match: DiceExpeditionMatch, show_board: bool = true) -> void:
	_online_updates.clear()
	_online_match_room = ""
	_item_targets.hide()
	if not next_match is OnlineMatch and _online_socket != null:
		_online_socket.close()
		_online_socket = null
		_online_room = ""
	_encounter.close()
	_audio.stop_effects()
	if _playback != null:
		_playback.kill()
		_playback = null
	_hide_feedback()
	_match = next_match
	_settings = next_match.settings_values()
	var layout := _match.board_layout()
	_board = Board.create(layout.rows, layout.gates)
	_policy = DiceExpeditionBot.new(_board)
	_started = true
	_bot_wait = 0.0
	_turn_open = false
	_theft_targeting = false
	_teleport_target = -1
	_turn_events.clear()
	_feed.clear()
	_log.clear()
	if OS.has_feature("web"):
		_begin_web_match(layout, show_board)
		return
	_view.rebuild(layout, _settings.seats, _settings.get("player_names", []))
	if not _match is OnlineMatch:
		_setup.populate(_match)
	_finish_open_match(show_board)


func _begin_web_match(layout: Dictionary, show_board: bool) -> void:
	_building_match = true
	_preparing = true
	_show_front()
	_front_notice.text = "Preparing the cave…"
	_front_notice.show()
	_status.text = _front_notice.text
	_build_web_match.call_deferred(layout, show_board)


func _build_web_match(layout: Dictionary, show_board: bool) -> void:
	var browser: JavaScriptObject
	if OS.has_feature("web"):
		browser = JavaScriptBridge.get_interface("window")
		if browser.aocMatchPreparing != null:
			browser.aocMatchPreparing()
	await get_tree().process_frame
	_view.rebuild(layout, _settings.seats, _settings.get("player_names", []))
	if browser != null and browser.aocMatchStage != null:
		browser.aocMatchStage("board")
	await get_tree().process_frame
	if not _match is OnlineMatch:
		_setup.populate(_match)
	if browser != null and browser.aocMatchStage != null:
		browser.aocMatchStage("setup")
	await get_tree().process_frame
	_finish_open_match(show_board)
	await get_tree().process_frame
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
	_building_match = false
	_preparing = false
	_front_notice.hide()
	_sync_board_input()
	if browser != null and browser.aocMatchReady != null:
		browser.aocMatchReady()


func _finish_open_match(show_board: bool) -> void:
	_refresh()
	_view.call_deferred("focus_opening", _state.players[0].tile)
	if show_board and not _state.complete:
		_show_game()


func _save_match() -> void:
	if _match is OnlineMatch:
		_status.text = "Online seats are restored by reconnecting."
		return
	var result := DiceExpeditionMatchFile.write(SAVE_PATH, _match)
	_status.text = "Match saved." if result == OK else "Save failed: %s" % error_string(result)


func _load_match() -> void:
	var restored := DiceExpeditionMatchFile.read(SAVE_PATH)
	if restored == null:
		_status.text = "The save could not be loaded."
		_front_notice.text = _status.text
		_front_notice.show()
		return
	_open_match(restored)
	_status.text = "Match loaded."


func _turn_pressed() -> void:
	if _front.visible or _playback != null or _bot_turn() or _state.complete or _dialog_open():
		return
	if not _turn_open:
		_turn_open = true
		_hide_feedback()
		_refresh()
	else:
		_submit({"kind": "end_turn"})


func _refresh() -> void:
	for button: Button in _menu_controls:
		button.disabled = false
	_sync_board_input()
	_state = _match.snapshot()
	if _match is OnlineMatch:
		_turn_open = _state.actor == _online_seat and not _online_action_pending and _online_updates.is_empty() and _online_socket.get_ready_state() == WebSocketPeer.STATE_OPEN
	var actor: int = _state.actor
	for seat: int in range(_standings.get_child_count()):
		var label := _standings.get_child(seat) as Label
		label.visible = seat < _state.players.size()
		if not label.visible:
			continue
		var player: Dictionary = _state.players[seat]
		var prefix := "› " if seat == actor else "   "
		var activity := "%d Energy" % player.energy if not player.killed else "Lost"
		if _state.complete and not player.killed:
			activity = "Surface" if _state.standings.has(seat) else "Underground"
			if _state.boss_defeated_by == seat:
				activity = "Boss defeated"
		label.text = "%s%s   %s   ·   %d banked" % [prefix, _seat_name(seat), activity, player.bank]
	_round_label.text = "Round %d / %d" % [_state.round, _state.round_limit]
	if _state.boss_defeated_by >= 0:
		_round_label.text += "   ·   Boss defeated"
	elif _state.first_closed_zone == 1:
		_round_label.text += "   ·   Entrance sealed"
	elif _state.boss_zone > 0:
		_round_label.text += "   ·   Boss in Zone %d" % _state.boss_zone

	_active_label.text = "Expedition complete" if _state.complete else ""
	_energy_label.text = ""
	if actor >= 0:
		_active_label.text = _seat_name(actor)
		_active_label.add_theme_color_override("font_color", DiceExpeditionView.COLORS[actor])
		_energy_label.text = "%d Energy" % _state.players[actor].energy

	_actions.clear()
	if _turn_open and not _bot_turn():
		_actions = _match.legal_actions(actor)
	_private.hide()
	_private.tooltip_text = ""
	_private_card.hide()
	_clear_actions()
	_turn_button.visible = not _state.complete and not _bot_turn()
	_turn_button.disabled = _turn_open and not _actions.has({"kind": "end_turn"})
	var moves := PackedStringArray()
	var targets := PackedStringArray()
	if _state.complete:
		var names := PackedStringArray()
		for seat: int in _state.winners:
			names.append(_seat_name(seat))
		_status.text = "No players made it to Surface." if names.is_empty() else "Winner%s  %s" % [
			"s" if names.size() > 1 else "", ", ".join(names)]
	elif _match is OnlineMatch and _online_action_pending:
		_turn_button.hide()
		_status.text = "Waiting for server…"
	elif _match is OnlineMatch and not _online_updates.is_empty():
		_turn_button.hide()
		_status.text = "Updating the board…"
	elif _match is OnlineMatch and actor != _online_seat:
		_turn_button.hide()
		_status.text = "Waiting for %s" % _seat_name(actor)
		if not _match.view.connected[actor]:
			_status.text += " to reconnect"
	elif _bot_turn():
		_status.text = "%s · %s is taking a turn." % [_seat_name(actor), _policy.style_name(_match, actor)]
	elif _turn_open:
		_turn_button.text = "End turn"
		_show_hand(actor)
		_add_actions(moves, targets)
		_inspect_tile(-1)
	else:
		_turn_button.text = "Begin turn"
		_status.text = "Click Begin turn to reveal your hand." if _state.human_count == 1 \
			else "Pass to %s to reveal their hand." % _seat_name(actor)
	_view.show_state(_state, moves, targets)
	_refresh_decks()
	_refresh_equipment()
	if _state.complete:
		_show_front()


func _refresh_decks() -> void:
	var draw_zone := -1
	var draw_tile := -1
	var action := ""
	if _ordinary_draw_available():
		draw_zone = _current_zone()
		draw_tile = _state.players[_state.actor].tile
		action = _draw_label(_mine_details(_state.actor))
	for index: int in range(_view.decks.size()):
		var zone := index + 1
		_view.decks[index].update_deck(_state.deck_remaining[index], zone >= _state.first_closed_zone,
			action if zone == draw_zone else "")
	_view.show_draw_prompt(draw_tile, "↓ Draw from Zone %d" % draw_zone)


func _draw_label(details: Vector2i) -> String:
	return "Draw %d %s · %d Energy" % [details.y, "card" if details.y == 1 else "cards", details.x]


func _ordinary_draw_available() -> bool:
	return _turn_open and _playback == null and _teleport_target < 0 and not _theft_targeting and _actions.has({"kind": "mine"})


func _current_zone() -> int:
	return Board.zone(_state.players[_state.actor].tile)


func _draw_from_stack(zone: int) -> void:
	if _ordinary_draw_available() and zone == _current_zone():
		_submit({"kind": "mine"})


func _mine_details(actor: int) -> Vector2i:
	var tile: int = _state.players[actor].tile
	var farm := _mark(tile) == "F"
	var cards := mini(2 if farm else 1, _state.deck_remaining[Board.zone(tile) - 1])
	return Vector2i(_settings.farm_cost if farm else _settings.mine_cost, cards)


func _show_hand(actor: int) -> void:
	var hand := _match.private_snapshot(actor)
	var player: Dictionary = _state.players[actor]
	var gear := PackedStringArray()
	if player.sword > 0:
		gear.append("Sword %d · +%d damage" % [player.sword, player.sword + _settings.sword_bonus])
	if player.shield > 0:
		gear.append("Shield %d · %d blocked" % [
			player.shield, DiceEnemyCombat.blocked(_settings, player.shield)])
	if player.boots:
		gear.append("Boots")
	var items := PackedStringArray()
	for item: String in hand.items:
		items.append("%s ×%d" % [item, hand.items[item]])
	if hand.haste:
		items.append("Speed active")
	if hand.grenade:
		items.append("Grenade armed")
	var values := PackedStringArray()
	for value: int in hand.carried:
		values.append(str(value))
	_private.text = "Carried gold  %d" % DiceExpeditionPlayer.total(hand.carried)
	_private.tooltip_text = "Card values: " + ", ".join(values) if not values.is_empty() else ""
	if not gear.is_empty():
		_private.text += "\n" + "   ·   ".join(gear)
	if not items.is_empty():
		_private.text += "\n" + ", ".join(items)
	_private.show()
	_private_card.show()


func _clear_actions() -> void:
	for child: Node in _action_list.get_children():
		_action_list.remove_child(child)
		child.queue_free()


func _add_actions(moves: PackedStringArray, targets: PackedStringArray) -> void:
	if _theft_targeting:
		_action_slot("Cancel theft", &"potion", ACTION_STYLES[1], _cancel_teleport)
		for action: Dictionary in _actions:
			if action.get("item") == "Thief’s Tools":
				targets.append(str(_state.players[int(action.target)].tile))
				_action_slot("Steal from " + _seat_name(int(action.target)), &"potion", ACTION_STYLES[1], _submit.bind(action))
		return
	if _teleport_target >= 0:
		var cancel := _action_slot("Cancel teleport", &"potion", ACTION_STYLES[1], _cancel_teleport)
		cancel.grab_focus()
	var hand := _match.private_snapshot(_state.actor)
	for action: Dictionary in _actions:
		var title := ""
		var icon := &"pick"
		var style := ACTION_STYLES[0]
		var detail := ""
		match action.kind:
			"move":
				if _teleport_target < 0:
					moves.append(str(action.tile))
			"mine":
				if action.has("tile"):
					if _teleport_target < 0:
						targets.append(str(action.tile))
				elif action.has("pick"):
					var card: Dictionary = hand.pick_options[action.pick]
					icon = Style.card_icon(card)
					detail = _card_title(card)
					title = "Draw " + detail
					if card.kind == "Monster":
						title = "Draw %s\n%d HP" % [Monsters.display_name(card.name), card.value]
				else:
					var draw := _mine_details(_state.actor)
					title = "Draw\n%d %s · %d EN" % [draw.y, "card" if draw.y == 1 else "cards", draw.x]
					detail = _draw_label(draw)
			"buy":
				style = ACTION_STYLES[2]
				icon = Style.item_icon(action.item)
				title = "%s %s\n%d gold" % ["Upgrade" if _level(action.item) > 0 else "Buy",
					action.item, _match.shop_price(_state.actor, action.item)]
			"attack_boss":
				targets.append(str(_state.boss_tile))
				style = ACTION_STYLES[3]
				icon = &"monster"
				title = "Fight boss\n1 Energy · %d HP" % _settings.boss_hp
				detail = "Defeat the boss to bank its %d-gold hoard and end the match." % _settings.boss_hoard
			"attack_player":
				targets.append(str(_state.players[int(action.target)].tile))
				style = ACTION_STYLES[3]
				icon = &"sword"
				title = "Challenge %s\n1 Energy" % _seat_name(action.target)
				detail = "Fight until one player falls. The winner takes the loser's carried gold."
			"use":
				if action.item == "Teleport Potion" and _teleport_target == int(action.target):
					targets.append(str(action.tile))
		if not title.is_empty() and _teleport_target < 0:
			_action_slot(title, icon, style, _submit.bind(action), detail)
	var slots := _action_list.get_children()
	for style: StringName in ACTION_STYLES:
		for button: Button in slots:
			if button.theme_type_variation == style:
				_action_list.move_child(button, -1)


func _action_slot(title: String, icon: StringName, style: StringName, pressed: Callable,
		detail: String = "") -> Button:
	var button := _button(_action_list, title, pressed)
	button.theme_type_variation = style
	button.icon = Style.icon(icon)
	button.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	button.custom_minimum_size.y = 48
	button.add_theme_font_size_override("font_size", 13)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	var summary := title.replace("\n", " · ").replace(" EN", " Energy")
	button.tooltip_text = detail if not detail.is_empty() else summary
	button.accessibility_name = summary
	return button


func _level(item: String) -> int:
	var player: Dictionary = _state.players[_state.actor]
	return player.get(item.to_lower(), 0) if item != "Boots" else int(player.boots)


func _choose_teleport(seat: int) -> void:
	_theft_targeting = false
	_teleport_target = seat
	_refresh()


func _cancel_teleport() -> void:
	_theft_targeting = false
	_teleport_target = -1
	_refresh()


func _choose_player(seat: int) -> void:
	if _dialog_open() or _playback != null or _online_action_pending or not _turn_open or _bot_turn():
		return
	if _teleport_target >= 0 or (seat == int(_state.actor) and not _theft_targeting):
		_choose_tile(int(_state.players[seat].tile))
		return
	var wanted := {"kind": "use", "item": "Thief’s Tools", "target": seat} if _theft_targeting else {"kind": "attack_player", "target": seat}
	for action: Dictionary in _actions:
		if action == wanted:
			_submit(action)
			return
	_status.text = "Choose a highlighted player with carried Treasure in your zone." if _theft_targeting else "Duel requires an adjacent player in your underground zone and at least 2 Energy."


func _choose_boss() -> void:
	if _dialog_open() or _playback != null or _online_action_pending or not _turn_open or _bot_turn() or _theft_targeting or _teleport_target >= 0:
		return
	for action: Dictionary in _actions:
		if action.kind == "attack_boss":
			_submit(action)
			return
	_status.text = "Move next to the boss (diagonals included) with at least 2 Energy to fight."


func _choose_tile(tile: int) -> void:
	if _dialog_open() or _playback != null or _online_action_pending:
		return
	if _teleport_target < 0:
		if not _theft_targeting and tile == int(_state.boss_tile) and _actions.has({"kind": "attack_boss"}):
			_choose_boss()
			return
		for seat: int in range(_state.players.size()):
			if seat != int(_state.actor) and not _state.players[seat].killed and int(_state.players[seat].tile) == tile \
					and (_theft_targeting or _actions.has({"kind": "attack_player", "target": seat})):
				_choose_player(seat)
				return
		if _theft_targeting:
			_status.text = "Choose a highlighted player with carried Treasure in your zone."
			return
	for action: Dictionary in _actions:
		if action.get("tile", -1) != tile:
			continue
		var is_teleport: bool = action.get("item") == "Teleport Potion"
		if (_teleport_target < 0 and not is_teleport) or (is_teleport and action.target == _teleport_target):
			_submit(action)
			return
	_inspect_tile(tile)


func _mark(tile: int) -> String:
	return _board.mark(tile)


func _inspect_tile(tile: int) -> void:
	if not _turn_open or _state.complete or _playback != null:
		return
	if _theft_targeting:
		_status.text = "Click a highlighted player to steal one Treasure, or Cancel theft."
	elif _teleport_target >= 0:
		_status.text = "Choose a marked destination for %s." % _seat_name(_teleport_target)
	elif tile < 0:
		var here: int = _state.players[_state.actor].tile
		var mark := _mark(here)
		if not _match.private_snapshot(_state.actor).pick_options.is_empty():
			_status.text = "Choose one of the cards revealed by your Pickaxe."
		elif mark in ["M", "F"] and not _actions.has({"kind": "mine"}):
			var zone := Board.zone(here)
			var hand := _match.private_snapshot(_state.actor)
			var cost: int = _settings.farm_cost if mark == "F" else _settings.mine_cost
			if _state.deck_remaining[zone - 1] == 0:
				_status.text = "The Zone %d deck is empty." % zone
			elif hand.mined.has(here):
				_status.text = "You already used this site this round."
			elif not _match.open_mining_sites(_state.actor).has(here):
				_status.text = "This farm has reached its shared limit for the round."
			else:
				_status.text = "This site needs %d Energy." % cost
		elif _state.players[_state.actor].energy < Rules.MOVE_COST:
			_status.text = "Out of Energy. Use an Energy item or end your turn."
		elif _ordinary_draw_available():
			_status.text = "Draw here or click the glowing Zone %d stack." % _current_zone()
		else:
			var player: Dictionary = _state.players[_state.actor]
			var reach: int = _settings.boots_reach if player.boots else _settings.move_reach
			reach *= 2 if _match.private_snapshot(_state.actor).haste else 1
			_status.text = "Move 1–%d spaces for 1 Energy. Click a highlighted destination." % reach
	else:
		var point := Board.coord(tile)
		var zone := Board.zone(tile)
		var location := "Surface" if zone == 0 else "Zone %d" % zone
		var site := ""
		if _state.rocks.has(tile):
			site = "Rock"
		else:
			match _mark(tile):
				"F":
					site = "Farm"
				"M":
					site = "Mine"
				"S":
					site = "Shop" if zone <= 1 else "Blacksmith"
			if tile == _board.exit_tile(0):
				site = "Exit · Banks carried gold"
			elif site.is_empty() and _board.is_shop(tile):
				site = "Blacksmith"
		_status.text = "%s  ·  %s%d" % [location, char(65 + point.x), point.y + 1]
		if not site.is_empty():
			_status.text += "  ·  " + site
		if _actions.has({"kind": "move", "tile": tile}):
			_status.text += "  ·  Move here: 1 Energy"


func _seat_name(seat: int) -> String:
	return DiceExpeditionSettings.seat_name(_settings, seat)


func _bot_turn() -> bool:
	return not _state.is_empty() and _state.actor >= _state.human_count


func _process(delta: float) -> void:
	if _initializing or _building_match:
		return
	_poll_online(delta)
	if _preparing or _front.visible or _playback != null or not _bot_turn() or _dialog_open():
		return
	_bot_wait += delta
	if _bot_wait < (0.12 if _motion.button_pressed else 0.0):
		return
	_bot_wait = 0.0
	_commit(_policy.choose(_match, _state, _settings), true)


func _submit(action: Dictionary) -> void:
	if not _front.visible and _turn_open and not _bot_turn() and _playback == null \
		and not _dialog_open():
		_commit(action, false)


func _commit(action: Dictionary, bot: bool) -> void:
	if _match is OnlineMatch:
		if int(_state.actor) != _online_seat or _online_action_pending or not _online_updates.is_empty() \
				or _online_socket == null or _online_socket.get_ready_state() != WebSocketPeer.STATE_OPEN:
			return
		_online_action_pending = true
		_online_action_revision = int(_state.revision)
		_online_action_elapsed = 0.0
		_actions.clear()
		_clear_actions()
		_turn_button.disabled = true
		_refresh_decks()
		_equipment.set_input_blocked(true)
		_sync_board_input()
		_status.text = "Waiting for server…"
		_online_send({"kind": "action", "revision": _state.revision, "action": action})
		return
	var actor: int = _state.actor
	var result := _match.submit({"actor": actor, "revision": _state.revision, "action": action})
	if not result.accepted:
		_refresh()
		_status.text = "Action unavailable · %s" % result.reason.replace("_", " ")
		if not bot:
			return
		# Keep the match playable if a policy ever returns an unavailable action.
		action = {"kind": "end_turn"}
		result = _match.submit({"actor": actor, "revision": _state.revision, "action": action})
		if not result.accepted:
			return
	var next := _match.snapshot()
	_handoff = next.actor != actor or next.round != _state.round or next.complete
	_turn_events = result.events
	_playback_bot = bot
	_theft_targeting = false
	_teleport_target = -1
	_actions.clear()
	_turn_button.disabled = true
	_equipment.set_input_blocked(true)
	_clear_actions()
	_refresh_decks()
	if _motion.button_pressed and not result.events.is_empty():
		_view.show_state(_state, PackedStringArray(), PackedStringArray())
		_play_events(action)
	else:
		var cue := _instant_cue() if not bot else &""
		_finish_feedback()
		if not cue.is_empty():
			_audio.play(cue)


func _instant_cue() -> StringName:
	for index: int in range(_turn_events.size() - 1, -1, -1):
		var event := _turn_events[index]
		match event.kind:
			"bank", "boss_defeated":
				return &"bank"
			"boss_roll":
				if event.collapse > 0:
					return &"collapse"
			"combat", "duel":
				return &"hit"
			"card_drawn":
				return &"treasure" if event.card.kind == "Treasure" else &"flip"
			"rock_cleared":
				return &"mine"
	return &""


func _play_events(action: Dictionary) -> void:
	_playback = create_tween()
	_sync_board_input()
	_status.text = ""
	_turn_button.hide()
	_skip_playback.show()
	for button: Button in _menu_controls:
		button.disabled = true
	var pace := 0.46 if _playback_bot else 1.0
	var energy: Array[int] = []
	for player: Dictionary in _state.players:
		energy.append(player.energy)
	match action.kind:
		"mine":
			if not _playback_bot:
				_playback.tween_callback(_audio.play.bind(&"mine"))
				_playback.tween_interval(0.20)
			if not action.has("tile"):
				energy[_state.actor] -= _mine_details(_state.actor).x
		"use":
			if action.item == "Shovel":
				energy[_state.actor] -= Rules.SHOVEL_COST
				if not _playback_bot:
					_playback.tween_callback(_audio.play.bind(&"mine"))
					_playback.tween_interval(0.20)
		"attack_boss", "attack_player":
			energy[_state.actor] -= 1
	var collapse := 0
	var framed_draw := false
	for event: Dictionary in _turn_events:
		_view.queue_animation(_playback, event, pace)
		match event.kind:
			"card_drawn":
				var zone := _current_zone()
				if not _playback_bot and not framed_draw:
					_playback.tween_callback(_view.ensure_deck_visible.bind(zone))
					framed_draw = true
				_view.decks[zone - 1].queue_draw(_playback, event.card, _card_title(event.card),
					not _playback_bot, pace)
			"combat", "duel":
				_queue_fight(event, energy)
			"boss_roll":
				collapse = event.collapse
				if collapse > 0:
					_playback.tween_callback(_audio.play.bind(&"collapse"))
				_queue_cue("Boss d6 rolled %d" % event.die,
					"Zone %d collapses" % collapse if collapse > 0 else "Zone %d holds" % event.zone,
					0.80 if collapse > 0 else 0.60, {"texture": Style.die_face(event.die)})
			"bank":
				_playback.tween_callback(_audio.play.bind(&"bank"))
				_queue_cue("Gold banked", "%s deposits %d gold" % [_seat_name(event.actor), event.gold],
					0.85 * pace, {"texture": Style.icon(&"gold"), "actor": event.actor,
						"caption": "+%d banked" % event.gold, "tint": Style.GOLD, "bank": true})
			"boss_defeated":
				_playback.tween_callback(_audio.play.bind(&"bank"))
				_queue_cue("Boss hoard banked", "+%d gold" % event.gold, 0.52 * pace,
					{"texture": Style.icon(&"gold"), "actor": event.actor,
						"caption": "+%d banked" % event.gold, "tint": Style.GOLD})
	if collapse > 0:
		_view.queue_animation(_playback, {"kind": "collapse", "zone": collapse}, 1.0)
	_playback.tween_callback(_finish_feedback)


func _queue_fight(event: Dictionary, energy: Array[int]) -> void:
	var names := PackedStringArray()
	for seat: int in range(_state.players.size()):
		names.append(_seat_name(seat))
	var outcome := ""
	var final: Dictionary = event.exchanges.back()
	if event.kind == "duel":
		outcome = "%s takes %d gold" % [names[event.winner], event.gold]
	else:
		if event.lost:
			var dropped := 0
			for follow_up: Dictionary in _turn_events:
				if follow_up.kind == "knockdown" and follow_up.actor == event.actor:
					dropped = follow_up.gold_lost
			outcome = "Knocked down · %d gold dropped" % dropped
		elif event.boss:
			outcome = "Boss defeated · %d gold banked" % event.bounty
		else:
			outcome = "Victory · %d gold earned" % event.bounty
	_playback.tween_callback(_pause_for_fight.bind(event, energy.duplicate(), names, outcome))
	_playback.tween_interval(0.05)
	if event.kind == "combat":
		energy[event.actor] = final.get("left_remaining", final.get("energy", 0))


func _pause_for_fight(event: Dictionary, energy: Array[int], names: PackedStringArray, outcome: String) -> void:
	_playback.pause()
	var automatic := _playback_bot
	var viewer: int = _state.actor
	if _match is OnlineMatch:
		viewer = _online_seat
		automatic = int(event.actor) != viewer and not (event.kind == "duel" and int(event.target) == viewer)
	var shown := event.duplicate(true)
	if event.kind == "combat":
		shown["attack_faces"] = _encounter_faces(event)
	_encounter.open_fight(shown, energy, names, -1 if automatic else viewer,
		outcome, _settings.energy_cap, automatic)
	_encounter.set_online_backlog(_online_updates.size() if _match is OnlineMatch else 0)


func _encounter_faces(event: Dictionary) -> Array:
	# Prefer the revealed card. Public enemy profiles also cover hidden bot draws
	# on existing servers, whose combat events predate the reference cards.
	for drawn: Dictionary in _turn_events:
		if drawn.kind == "card_drawn" and drawn.actor == event.actor \
				and drawn.card.get("name", "") == event.monster:
			return drawn.card.get("attack_faces", []).duplicate()
	if event.boss:
		return DiceEnemyCombat.boss_faces(_settings.boss_attack)
	for zone: int in range(1, 4):
		for archetype: int in range(DiceEnemyCombat.ARCHETYPES.size()):
			if event.monster.begins_with("Z%d %s " % [zone, DiceEnemyCombat.ARCHETYPES[archetype]]):
				return _settings.enemy_profiles[zone - 1][archetype][1].duplicate()
	# Unknown legacy/custom cards show only observed faces rather than invented values.
	var faces: Array = [-1, -1, -1, -1, -1, -1]
	for exchange: Dictionary in event.exchanges:
		if exchange.has("right"):
			faces[exchange.right.die - 1] = exchange.right.total
	return faces


func _continue_encounter() -> void:
	_encounter.close()
	if _playback != null:
		_playback.play()


func _skip_feedback() -> void:
	_audio.stop_effects()
	_finish_feedback()


func _queue_cue(title: String, detail: String, seconds: float, visual: Dictionary = {}) -> void:
	_playback.tween_callback(_present_cue.bind(title, detail, visual.get("texture")))
	if visual.has("actor"):
		_view.queue_reaction(_playback, visual.actor, visual.caption, visual.tint, seconds,
			visual.get("recoil", false), visual.get("bank", false))
	else:
		_playback.tween_interval(seconds)


func _present_cue(title: String, detail: String, texture: Texture2D) -> void:
	_feedback.text = title if detail.is_empty() else title + "\n" + detail
	_feedback_icon.texture = texture
	_feedback_icon.visible = texture != null
	_feedback_icon.scale = Vector2.ONE
	_feedback_icon.pivot_offset = _feedback_icon.size * 0.5
	_feedback_card.show()


func _hide_feedback() -> void:
	_view.clear_draws()
	_skip_playback.hide()
	_feedback_card.hide()
	_feedback_icon.hide()
	_feedback_icon.texture = null
	_feedback_icon.scale = Vector2.ONE
	_feedback.text = ""


func _finish_feedback() -> void:
	_encounter.close()
	if _playback != null:
		_playback.kill()
		_playback = null
	if _handoff:
		_turn_open = false
		_log.clear()
		for message: String in _feed:
			_log.add_text(message + "\n")
	_hide_feedback()
	_refresh()
	for event: Dictionary in _turn_events:
		_show_event(event, _handoff or _playback_bot)
	_turn_events.clear()


func _show_event(event: Dictionary, public_only: bool) -> void:
	var message := ""
	match event.kind:
		"card_drawn":
			if not public_only and event.card.kind != "Monster":
				message = "Drew an empty card." if event.card.kind == "Nothing" else "Drew %s." % _card_title(event.card)
		"combat":
			var rolls := PackedStringArray()
			for exchange: Dictionary in event.exchanges:
				if exchange.has("net"):
					var outcome: String = "%d damage to %s" % [absi(exchange.net),
						Monsters.display_name(event.monster) if exchange.net > 0 else _seat_name(event.actor)] if exchange.net else "Tie"
					rolls.append("%d vs %d · %s" % [exchange.left.total, exchange.right.total, outcome])
				else:
					rolls.append("d6 %d → %d damage · %s" % [
						exchange.die, exchange.damage, _counter_description(exchange)])
			message = "%s · %s (%d HP)\n%s" % [
				_seat_name(event.actor), Monsters.display_name(event.monster), event.health, "\n".join(rolls)]
			if not event.lost:
				message += "\nBoss hoard · %d gold banked" % event.bounty if event.boss \
					else "\nVictory · %d gold bounty" % event.bounty
		"duel":
			message = "%s defeats %s and takes %d carried gold." % [
				_seat_name(event.winner), _seat_name(event.loser), event.gold]
		"knockdown":
			message = "%s is knocked back." % _seat_name(event.actor) if event.get("duel", false) \
				else "%s drops their hand and retreats." % _seat_name(event.actor)
		"buy":
			message = "Bought %s for %d gold." % [event.item, event.price]
		"bank":
			message = "%s banks %d gold." % [_seat_name(event.actor), event.gold]
		"rock_cleared":
			message = "Rock cleared."
		"use":
			message = "%s used." % event.item
			if event.has("energy"):
				message += " +%d Energy" % event.energy
		"deep_tonic":
			message = "Found an Energy Tonic."
		"boss_roll":
			message = "Boss rolls %d · Zone %d %s." % [
				event.die, event.zone, "collapses" if event.collapse > 0 else "holds"]
		"boss_ejected":
			message = "%s is forced toward Surface." % _seat_name(event.actor)
		"boss_killed":
			message = "%s is lost in the cave." % _seat_name(event.actor)
		"round_started":
			message = "Round %d · Energy refilled." % event.round
	if not message.is_empty():
		if event.kind == "card_drawn":
			_log.add_image(Style.icon(Style.card_icon(event.card)))
			_log.add_text("  ")
		else:
			_feed.append(message)
			if _feed.size() > FEED_LIMIT:
				_feed.pop_front()
		_log.add_text(message + "\n")


func _card_title(card: Dictionary) -> String:
	match card.kind:
		"Monster":
			if card.has("attack_faces"):
				return "%s · %d HP · d6 %s" % [
					Monsters.display_name(card.name), card.value, "/".join(PackedStringArray(card.attack_faces.map(str)))]
			return "%s · %d HP" % [Monsters.display_name(card.name), card.value]
		"Treasure":
			return "%d gold" % card.value
		"Nothing":
			return "Nothing"
		_:
			return card.name


func _counter_description(exchange: Dictionary) -> String:
	if exchange.has("enemy_die"):
		if exchange.enemy_die == 0:
			return "Killing blow"
		return "Enemy d6 %d → %d · %d blocked · −%d Energy" % [
			exchange.enemy_die, exchange.raw_attack, exchange.blocked, exchange.energy_lost]
	return "%d blocked · −%d Energy" % [exchange.blocked, exchange.hit]


func _build_online() -> void:
	add_child(_online_dialog)
	_online_dialog.create_requested.connect(func(seats: int) -> void:
		_online_create_count = seats
		_online_connect({"kind": "create", "name": _online_dialog.player_name.text.strip_edges()}))
	_online_dialog.join_requested.connect(func(code: String) -> void:
		_online_create_count = 0
		_online_connect({"kind": "join", "room": code, "name": _online_dialog.player_name.text.strip_edges()}))
	_online_dialog.resume_requested.connect(_online_resume)
	_online_dialog.setup_requested.connect(func() -> void:
		if _online_seat == 0 and not _online_started:
			_setup.set_online_mode(true)
			_setup.populate_configuration(_online_config.settings, _online_config.layout)
			_online_configuring = true
			_online_dialog.hide()
			_setup.popup_centered())
	_online_dialog.review_requested.connect(_review_online_setup)
	_online_dialog.start_requested.connect(func() -> void: _online_send({"kind": "start"}))
	_online_dialog.release_requested.connect(func(seat: int) -> void:
		_online_send({"kind": "release", "seat": seat}))
	_online_dialog.leave_requested.connect(_leave_online_lobby)
	_online_dialog.show_entry(_has_saved_online_seat())
	if OS.has_feature("web"):
		var hash_value := str(JavaScriptBridge.get_interface("window").location.hash).trim_prefix("#")
		if hash_value.begins_with("room="):
			_online_dialog.set_invite(hash_value.trim_prefix("room="))

func _has_saved_online_seat() -> bool:
	var config := ConfigFile.new()
	return config.load("user://online_seat.cfg") == OK and not str(config.get_value("seat", "token", "")).is_empty()

func _show_online() -> void:
	if _online_room.is_empty():
		_online_dialog.show_entry(_has_saved_online_seat())
	_online_dialog.popup_centered()

func _review_online_setup() -> void:
	var review := Dialog.new()
	review.title = "Room setup"
	add_child(review)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(520, 400)
	review.add_content(scroll)
	var text := Label.new()
	text.text = _online_configuration_text()
	scroll.add_child(text)
	review.confirmed.connect(review.queue_free)
	review.canceled.connect(review.queue_free)
	review.popup_centered()

func _leave_online_lobby() -> void:
	_online_send({"kind": "release", "seat": _online_seat})
	if _online_socket != null:
		_online_socket.close()
		_online_socket = null
	_online_room = ""
	_online_token = ""
	_online_seat = -1
	_online_started = false
	_online_create_count = 0
	DirAccess.remove_absolute("user://online_seat.cfg")
	_online_dialog.show_entry(false)
	_online_dialog.set_notice("Left room.")

func _online_resume() -> void:
	_online_create_count = 0
	var config := ConfigFile.new()
	if config.load("user://online_seat.cfg") == OK:
		_online_connect({"kind": "join", "room": config.get_value("seat", "room", ""),
			"token": config.get_value("seat", "token", "")})

func _online_connect(message: Dictionary) -> void:
	_online_action_pending = false
	_online_fast_forward = false
	_online_updates.clear()
	if _online_socket != null:
		_online_socket.close()
	_online_pending = message
	_online_connect_elapsed = 0.0
	_online_dialog.set_busy(true)
	_online_socket = WebSocketPeer.new()
	_online_socket.inbound_buffer_size = 1048576
	var url := "ws://localhost:8790"
	if OS.has_feature("web"):
		url = ("wss://" if str(JavaScriptBridge.get_interface("window").location.protocol) == "https:" else "ws://") + str(JavaScriptBridge.get_interface("window").location.host) + "/multiplayer"
	_online_socket.connect_to_url(url)
	_online_dialog.set_notice("Connecting…")

func _online_send(message: Dictionary) -> void:
	if _online_socket == null or _online_socket.get_ready_state() != WebSocketPeer.STATE_OPEN:
		return
	if message.get("kind") != "ping":
		_online_dialog.set_notice("")
	message["v"] = 1
	_online_socket.send_text(JSON.stringify(message))

func _poll_online(delta: float) -> void:
	if _online_socket == null:
		return
	_online_socket.poll()
	if _online_socket.get_ready_state() == WebSocketPeer.STATE_CLOSED:
		_online_dialog.set_busy(false)
		_online_dialog.set_notice("Connection lost. Reconnecting…" if not _online_token.is_empty() else "Could not connect. Try again.")
		if _match is OnlineMatch:
			_status.text = "Disconnected · Reconnecting…"
			_turn_open = false
			_clear_actions()
			_equipment.set_input_blocked(true)
		_online_retry += delta
		if _online_retry >= _online_retry_delay and not _online_room.is_empty() and not _online_token.is_empty():
			_online_retry = 0.0
			_online_retry_delay = minf(30.0, _online_retry_delay * 2.0)
			_online_connect({"kind": "join", "room": _online_room, "token": _online_token})
		return
	if _online_socket.get_ready_state() != WebSocketPeer.STATE_OPEN:
		_online_connect_elapsed += delta
		if _online_connect_elapsed > 15.0:
			_online_socket.close()
			_online_dialog.set_busy(false)
			_online_dialog.set_notice("Could not connect. Try again.")
		return
	if _online_action_pending:
		_online_action_elapsed += delta
		if _online_action_elapsed > 10.0 and _online_socket.get_available_packet_count() == 0:
			_online_socket.close()
			return
	if not _online_pending.is_empty():
		_online_send(_online_pending)
		_online_pending = {}
	_online_heartbeat += delta
	if _online_heartbeat > 20.0:
		_online_heartbeat = 0.0
		_online_send({"kind": "ping"})
	while _online_socket.get_available_packet_count() > 0 and not _building_match:
		var data: Variant = JSON.parse_string(_online_socket.get_packet().get_string_from_utf8())
		if not data is Dictionary:
			continue
		if data.has("error"):
			_online_action_pending = false
			_online_dialog.set_busy(false)
			_online_dialog.set_notice(data.error)
			if _match is OnlineMatch and _playback == null:
				_refresh()
				_status.text = str(data.error)
		elif data.has("token"):
			_online_room = data.room
			var config := ConfigFile.new()
			config.set_value("seat", "room", data.room)
			config.set_value("seat", "token", data.token)
			config.save("user://online_seat.cfg")
			_online_token = data.token
			_online_retry_delay = 1.0
		elif data.has("started"):
			_online_room = data.room
			_online_seat = int(data.seat)
			_online_started = data.started
			_online_config = _online_numbers({"settings": data.settings, "layout": data.layout})
			_online_dialog.show_lobby(data, _online_invite_url())
			if _online_create_count > 0 and not data.started:
				var values: Dictionary = _online_config.settings.duplicate(true)
				values.seats = _online_create_count
				values.humans = _online_create_count
				_online_create_count = 0
				_online_send({"kind": "configure", "settings": values, "layout": _online_config.layout})
			if data.started:
				_receive_online_match(_online_numbers(data))
	_advance_online_playback()

func _receive_online_match(data: Dictionary) -> void:
	if _online_action_pending and int(data.state.revision) > _online_action_revision:
		_online_action_pending = false
	if _match is OnlineMatch and str(data.room) == _online_match_room and int(data.state.revision) < int(_match.snapshot().revision):
		return
	_online_connections = data.connected.duplicate()
	if not _match is OnlineMatch or str(data.room) != _online_match_room:
		_online_dialog.hide()
		var projection: DiceExpeditionMatch = OnlineMatch.new(0)
		projection.view = data
		_open_match(projection)
		_online_match_room = data.room
		return
	# Room presence broadcasts can repeat a revision during a paused encounter.
	# Only update presence, leaving its committed events and controls intact.
	_match.view.connected = _online_connections.duplicate()
	var revision := int(data.state.revision)
	var current_revision := int(_match.snapshot().revision)
	if revision <= current_revision:
		if revision == current_revision and _playback == null and _online_updates.is_empty():
			_refresh()
		return
	if not _online_updates.is_empty() and revision <= int(_online_updates.back().state.revision):
		return
	_online_updates.append(data.duplicate(true))
	if _playback != null:
		_online_fast_forward = true
	if _playback != null and not _online_manual_events(_turn_events):
		# Public playback must not hold a spectator behind newer turns.
		_skip_feedback()
	elif _encounter.visible:
		_encounter.set_online_backlog(_online_updates.size())

func _online_manual_events(events: Array) -> bool:
	for event: Dictionary in events:
		if event.kind in ["combat", "duel"] and (int(event.actor) == _online_seat \
				or (event.kind == "duel" and int(event.target) == _online_seat)):
			return true
	return false

func _advance_online_playback() -> void:
	if _playback != null or _online_updates.is_empty():
		return
	# Drain older public updates immediately while retaining participating fights.
	var catching_up := _online_fast_forward or _online_updates.size() > 1
	while not _online_updates.is_empty() and _playback == null:
		_coalesce_online_public_updates()
		_apply_online_update(catching_up)
	if _online_updates.is_empty():
		_online_fast_forward = false

func _coalesce_online_public_updates() -> void:
	var count := 0
	for update: Dictionary in _online_updates:
		if _online_manual_events(update.events):
			break
		count += 1
	if count < 2:
		return
	var events: Array[Dictionary] = []
	var latest: Dictionary
	for ignored: int in range(count):
		latest = _online_updates.pop_front()
		for event: Dictionary in latest.events:
			events.append(event)
	latest.events = events
	_online_updates.push_front(latest)

func _apply_online_update(catching_up: bool = false) -> void:
	var data: Dictionary = _online_updates.pop_front()
	var consecutive := int(data.state.revision) == int(_state.revision) + 1
	var actor: int = _state.actor
	var projection: DiceExpeditionMatch = OnlineMatch.new(0)
	data.connected = _online_connections.duplicate()
	projection.view = data
	_match = projection
	_settings = data.settings
	_turn_events.clear()
	for event: Dictionary in data.events:
		_turn_events.append(event)
	_handoff = int(data.state.actor) != actor or int(data.state.round) != int(_state.round) or data.state.complete
	_playback_bot = actor != _online_seat
	_theft_targeting = false
	_teleport_target = -1
	_actions.clear()
	_turn_button.disabled = true
	_clear_actions()
	_equipment.set_input_blocked(true)
	var manual := _online_manual_events(_turn_events)
	var animate := consecutive and (manual or (not catching_up and _online_updates.is_empty()))
	if _motion.button_pressed and animate and not _turn_events.is_empty():
		_play_events(data.get("action", {"kind": "online"}))
	else:
		_finish_feedback()

func _online_numbers(value: Variant) -> Variant:
	if value is float and value == floor(value):
		return int(value)
	if value is Dictionary:
		for key: Variant in value:
			value[key] = _online_numbers(value[key])
	elif value is Array:
		for index: int in range(value.size()):
			value[index] = _online_numbers(value[index])
	return value


func _online_configuration_text() -> String:
	if _online_config.is_empty():
		return "Join a room to review its configuration."
	var lines := PackedStringArray(["Board", ""])
	for row: String in _online_config.layout.rows:
		lines.append(" ".join(row.split("")))
	lines.append(". Open    M Mine    F Farm    S Shop    # Rock")
	lines.append("Gates    " + str(_online_config.layout.gates))
	lines.append("")
	for key: String in _online_config.settings:
		if DiceExpeditionSettings.FIELDS.has(key):
			lines.append("%s    %s" % [DiceExpeditionSettings.FIELDS[key][0], str(_online_config.settings[key])])
		else:
			lines.append("%s    %s" % [key.capitalize(), str(_online_config.settings[key])])
	return "\n".join(lines)


func _online_invite_url() -> String:
	if OS.has_feature("web"):
		return str(JavaScriptBridge.get_interface("window").location.origin) + "/#room=" + _online_room
	return "https://play.dalioprojects.com/#room=" + _online_room


func _refresh_equipment() -> void:
	var owner := -1
	if _match is OnlineMatch:
		owner = _online_seat
	elif int(_state.human_count) == 1:
		owner = 0
	elif _turn_open and not _bot_turn():
		owner = int(_state.actor)
	if owner < 0 or _state.complete:
		_equipment.hide()
		return
	var usable := owner == int(_state.actor) and _turn_open and not _bot_turn()
	var item_actions: Array[Dictionary] = []
	if usable:
		item_actions = _actions
	_equipment.show_inventory(_state.players[owner], _match.private_snapshot(owner), _settings,
		item_actions, usable)
	_equipment.set_input_blocked(_dialog_open() or _playback != null or _teleport_target >= 0)

func _equipment_pressed(item: String) -> void:
	if _dialog_open() or _playback != null or not _turn_open or _bot_turn():
		return
	var choices: Array[Dictionary] = []
	for action: Dictionary in _actions:
		if action.get("kind") == "use" and action.get("item") == item:
			choices.append(action)
	if choices.is_empty():
		return
	if item == "Thief’s Tools":
		_theft_targeting = true
		_refresh()
		return
	if item not in ["Teleport Potion", "Thief’s Tools"]:
		_submit(choices[0])
		return
	var seats: Array[int] = []
	for action: Dictionary in choices:
		if not seats.has(int(action.target)):
			seats.append(int(action.target))
	if seats.size() == 1:
		_use_targeted_item(item, seats[0])
		return
	for child: Node in _target_choices.get_children():
		_target_choices.remove_child(child)
		child.queue_free()
	for seat: int in seats:
		_button(_target_choices, _seat_name(seat), func() -> void:
			_item_targets.hide()
			_use_targeted_item(item, seat))
	_item_targets.popup_centered(Vector2i(270, 0))

func _use_targeted_item(item: String, seat: int) -> void:
	if item == "Teleport Potion":
		_choose_teleport(seat)
	else:
		_submit({"kind": "use", "item": item, "target": seat})
