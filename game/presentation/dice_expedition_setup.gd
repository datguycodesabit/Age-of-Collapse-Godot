class_name DiceExpeditionSetup
extends DiceExpeditionDialog

signal start_requested(seed_value: int, board: DiceExpeditionBoard, settings: DiceExpeditionSettings)

const Style := preload("res://game/presentation/dice_expedition_style.gd")
const Rules := preload("res://game/simulation/dice_expedition_rules.gd")
const Board := preload("res://game/simulation/dice_expedition_board.gd")
const Enemy := preload("res://game/simulation/dice_enemy_combat.gd")
const Monsters := preload("res://game/presentation/dice_expedition_monsters.gd")
const Fields := DiceExpeditionSettings.FIELDS
const SYMBOLS := [".", "M", "F", "S", "#"]
const TILE_NAMES := ["Open", "Mine", "Farm", "Shop", "Rock"]
const TILE_COLORS := [Style.TEXT, Color("d8b4f3"), Color("efd17c"), Color("91e1d2"), Color("ed9c91")]
const DEPTH_COLORS := [Color("2f3b2b"), Color("492f24"), Color("253841"), Color("3d2e4a")]

var _tabs := TabContainer.new()
var _status := Label.new()
var _seed := LineEdit.new()
var _brush := OptionButton.new()
var _rows: Array = []
var _custom_layout: Dictionary
var _map_mode := OptionButton.new()
var _reset_map: Button
var _tiles: Array[Button] = []
var _gates: Array[OptionButton] = []
var _fields: Dictionary[String, SpinBox] = {}
var _profile_fields: Array[Dictionary] = []
var _profile_energy := OptionButton.new()
var _enemy_odds := Enemy.new()
var _map_details := Label.new()
var _trials := SpinBox.new()
var _report := Label.new()
var _run_button := Button.new()
var _study: DiceExpeditionStudy
var _trial_total := 0
var _online_mode := false
var _lineup_shortcuts: HBoxContainer
var _lineup_note: Label
var _start_button: Button
var _name_fields: Array[LineEdit] = []
var _names_box := VBoxContainer.new()


func _ready() -> void:
	title = "Expedition Setup"
	ok_button_text = "Close"
	super._ready()
	var body := VBoxContainer.new()
	body.custom_minimum_size = Vector2(540, 430)
	body.add_theme_constant_override("separation", 10)
	add_content(body)
	_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(_tabs)
	_build_match()
	_build_map()
	_build_rules()
	_build_enemies()
	_build_balance()
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.custom_minimum_size.y = 26
	body.add_child(_status)
	visibility_changed.connect(_on_visibility_changed)
	set_process(false)


func populate(game: DiceExpeditionMatch) -> void:
	var data := game.serialize()
	_seed.text = data.seed
	_custom_layout = data.layout
	if _map_mode.selected == 0:
		_update_generated_preview()
	else:
		_load_layout(_custom_layout)
	_load_fields(game.settings_values())
	_status.text = ""
	_report.text = ""


func prepare_new() -> void:
	if _map_mode.selected == 1:
		_custom_layout = _edit_layout()
	_map_mode.select(0)
	_random_seed()


func _random_seed() -> void:
	_seed.text = str(randi_range(1, 2147483647))
	_update_generated_preview()


func _update_generated_preview() -> void:
	if _map_mode.selected == 0 and _seed.text.is_valid_int():
		_load_layout(Board.generate(int(_seed.text)).layout())


func _change_map_mode(index: int) -> void:
	if index == 0:
		_custom_layout = _edit_layout()
		_update_generated_preview()
	else:
		_load_layout(_custom_layout)


func _tab(tab_name: String) -> VBoxContainer:
	var margin := MarginContainer.new()
	margin.name = tab_name
	for edge: String in ["top", "bottom", "left", "right"]:
		margin.add_theme_constant_override("margin_" + edge, 12)
	_tabs.add_child(margin)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 10)
	margin.add_child(content)
	return content


func _build_match() -> void:
	var content := _tab("Match")
	_lineup_note = _label(content, "Seats without a human are played by bots.")
	var seed_row := HBoxContainer.new()
	content.add_child(seed_row)
	_label(seed_row, "Seed")
	_seed.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_seed.max_length = 20
	seed_row.add_child(_seed)
	_button(seed_row, "Random seed", _random_seed)
	_seed.text_changed.connect(func(_value: String) -> void: _update_generated_preview())
	_field(content, "seats")
	_field(content, "humans")
	_field(content, "bot_lookahead")
	_fields.bot_lookahead.tooltip_text = "1 Easy · 2 Standard · 3 Hard · 4 Expert"
	_fields.seats.value_changed.connect(func(count: float) -> void:
		_fields.humans.max_value = count
		if _online_mode:
			_fields.humans.value = count
		_refresh_names()
	)
	content.add_child(_names_box)
	for seat: int in range(5):
		var row := HBoxContainer.new()
		_names_box.add_child(row)
		_label(row, "Seat %d name" % (seat + 1))
		var field := LineEdit.new()
		field.max_length = 20
		field.placeholder_text = "Player %d" % (seat + 1)
		field.accessibility_name = "Seat %d name" % (seat + 1)
		field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(field)
		_name_fields.append(field)
	var shortcuts := HBoxContainer.new()
	_lineup_shortcuts = shortcuts
	content.add_child(shortcuts)
	_button(shortcuts, "Solo vs four bots", _select_lineup.bind(5, 1))
	_button(shortcuts, "Five humans", _select_lineup.bind(5, 5))
	_button(shortcuts, "Watch five bots", _select_lineup.bind(5, 0))
	_start_button = _button(content, "Start match", _start)


func _build_map() -> void:
	var content := _tab("Map")
	content.add_theme_constant_override("separation", 6)
	var tools := HBoxContainer.new()
	content.add_child(tools)
	_map_mode.add_item("Generated map")
	_map_mode.add_item("Custom map")
	_map_mode.item_selected.connect(_change_map_mode)
	tools.add_child(_map_mode)
	for tile_name: String in TILE_NAMES:
		_brush.add_item(tile_name)
	tools.add_child(_brush)
	_reset_map = _button(tools, "Load fixed preset", _load_layout.bind({"rows": Rules.ROWS, "gates": Rules.GATES}))
	var board := GridContainer.new()
	board.columns = Board.WIDTH
	board.add_theme_constant_override("v_separation", 2)
	content.add_child(board)
	for tile: int in range(Board.TILE_COUNT):
		var button := _button(board, ".", _paint.bind(tile))
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.custom_minimum_size.y = 24
		button.theme_type_variation = &"ExpeditionMapCell"
		button.add_theme_font_size_override("font_size", 13)
		_tiles.append(button)
	var gates := HBoxContainer.new()
	content.add_child(gates)
	for boundary: int in range(3):
		_label(gates, ["Exit", "Z1 → Z2", "Z2 → Z3"][boundary])
		var picker := OptionButton.new()
		for column: int in range(Board.WIDTH):
			picker.add_item(char(65 + column))
		gates.add_child(picker)
		picker.item_selected.connect(func(_index: int) -> void: _refresh_map())
		_gates.append(picker)
	_map_details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(_map_details)


func _build_rules() -> void:
	var content := _tab("Rules")
	_button(content, "Reset rules to preset", func() -> void:
		var preset := DiceExpeditionSettings.create({
			"seats": int(_fields.seats.value), "humans": int(_fields.humans.value),
			"bot_lookahead": int(_fields.bot_lookahead.value),
		})
		_load_fields(preset.values())
	)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(scroll)
	var fields := VBoxContainer.new()
	fields.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(fields)
	for key: String in Fields:
		if key not in ["seats", "humans", "bot_lookahead"]:
			_field(fields, key)


func _build_balance() -> void:
	var content := _tab("Balance")
	_label(content, "Compare your rules with the preset using the same map, seed series, and bot lineup.").autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var row := HBoxContainer.new()
	content.add_child(row)
	_label(row, "Matched games")
	_trials.update_on_text_changed = true
	_trials.min_value = 1
	_trials.max_value = 100
	_trials.value = 10
	row.add_child(_trials)
	_run_button.text = "Run comparison"
	_run_button.pressed.connect(_toggle_study)
	row.add_child(_run_button)
	_report.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_report.add_theme_font_size_override("font_size", 16)
	content.add_child(_report)


func _build_enemies() -> void:
	var content := _tab("Enemies")
	var help := _label(content, "Rolled enemies use these profiles. Odds use zone-level gear and Energy after mining.")
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var energy_row := HBoxContainer.new()
	content.add_child(energy_row)
	_label(energy_row, "Fight Energy")
	for energy: int in [1, 2, 4, 6, 8]:
		_profile_energy.add_item(str(energy), energy)
	_profile_energy.select(1)
	_profile_energy.item_selected.connect(func(_index: int) -> void: _refresh_enemy_odds())
	energy_row.add_child(_profile_energy)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(grid)
	for heading: String in ["Monster", "HP", "d6 combat values", "Win chance"]:
		_label(grid, heading)
	for zone: int in range(1, 4):
		for archetype: int in range(Enemy.ARCHETYPES.size()):
			_label(grid, "%s · Zone %d" % [Monsters.NAMES[zone - 1][archetype], zone])
			var hp := SpinBox.new()
			hp.min_value = 1
			hp.max_value = 100
			hp.update_on_text_changed = true
			hp.value_changed.connect(func(_value: float) -> void: _refresh_enemy_odds())
			grid.add_child(hp)
			var faces := LineEdit.new()
			faces.custom_minimum_size.x = 118
			faces.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			faces.tooltip_text = "Six damage values separated by slashes"
			faces.text_changed.connect(func(_value: String) -> void: _refresh_enemy_odds())
			grid.add_child(faces)
			var odds := _label(grid, "")
			odds.custom_minimum_size.x = 148
			_profile_fields.append({"hp": hp, "faces": faces, "odds": odds})
	var legend := _label(content, "Win chance order: no gear / Sword / Shield / both")
	legend.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_fields.sword_bonus.value_changed.connect(func(_value: float) -> void: _refresh_enemy_odds())
	_fields.opposed_rolls.value_changed.connect(func(_value: float) -> void: _refresh_enemy_odds())
	_load_profiles(Enemy.PROFILES)


func _load_profiles(profiles: Array) -> void:
	for index: int in range(_profile_fields.size()):
		@warning_ignore("integer_division")
		var profile: Array = profiles[index / 3][index % 3]
		var row := _profile_fields[index]
		row.hp.set_value_no_signal(profile[0])
		row.faces.text = "/".join(PackedStringArray(profile[1].map(func(hit: int) -> String: return str(hit))))
	_refresh_enemy_odds()


func _read_faces(edit: LineEdit) -> Array:
	var faces: Array = []
	for token: String in edit.text.split("/"):
		var value := token.strip_edges()
		if not value.is_valid_int() or int(value) < 0 or int(value) > 20:
			return []
		faces.append(int(value))
	return faces if faces.size() == 6 else []


func _refresh_enemy_odds() -> void:
	var energy := _profile_energy.get_selected_id()
	for index: int in range(_profile_fields.size()):
		var row := _profile_fields[index]
		var faces := _read_faces(row.faces)
		if faces.is_empty():
			row.odds.text = "Enter six faces"
			continue
		@warning_ignore("integer_division")
		var zone := index / 3 + 1
		var sword := zone + int(_fields.sword_bonus.value)
		var block: int = Enemy.SHIELD_BLOCK[zone]
		var percentages := PackedStringArray()
		for kit: Vector2i in [Vector2i.ZERO, Vector2i(sword, 0), Vector2i(0, block), Vector2i(sword, block)]:
			var health := int(row.hp.value)
			var probability := _enemy_odds.opposed_odds(health, energy, kit.x, 0, faces, kit.y).x \
				if _fields.opposed_rolls.value else _enemy_odds.odds(health, energy, kit.x, 0, faces, kit.y).x
			percentages.append("%d%%" % roundi(100.0 * probability))
		row.odds.text = " / ".join(percentages)


func _field(parent: Node, key: String) -> void:
	var row := HBoxContainer.new()
	parent.add_child(row)
	_label(row, Fields[key][0]).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var spinner := SpinBox.new()
	spinner.update_on_text_changed = true
	spinner.min_value = Fields[key][2]
	spinner.max_value = Fields[key][3]
	spinner.value = Fields[key][1]
	spinner.custom_minimum_size.x = 88
	row.add_child(spinner)
	_fields[key] = spinner


func _label(parent: Node, text_value: String) -> Label:
	var label := Label.new()
	label.text = text_value
	parent.add_child(label)
	return label


func _button(parent: Node, caption: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = caption
	button.pressed.connect(action)
	parent.add_child(button)
	return button


func _select_lineup(seats: int, humans: int) -> void:
	_fields.seats.value = seats
	_fields.humans.value = humans


func _load_fields(values: Dictionary) -> void:
	_select_lineup(values.seats, values.humans)
	for key: String in _fields:
		_fields[key].value = values[key]
	_load_profiles(values.enemy_profiles)
	var names: Array = values.get("player_names", [])
	for seat: int in range(_name_fields.size()):
		_name_fields[seat].text = names[seat] if seat < names.size() else ""
	_refresh_names()


func _refresh_names() -> void:
	_names_box.visible = not _online_mode
	for seat: int in range(_name_fields.size()):
		_name_fields[seat].get_parent().visible = seat < int(_fields.seats.value)


func _load_layout(layout: Dictionary) -> void:
	_rows = layout.rows.duplicate()
	for boundary: int in range(3):
		_gates[boundary].select(layout.gates[boundary])
	_refresh_map()


func _paint(tile: int) -> void:
	if _map_mode.selected != 1:
		return
	var point := Board.coord(tile)
	var symbol: String = SYMBOLS[_brush.selected]
	if point.y == 0 and symbol in ["F", "M"]:
		_status.text = "Place mines and farms underground."
		return
	var row: String = _rows[point.y]
	_rows[point.y] = row.substr(0, point.x) + symbol + row.substr(point.x + 1)
	_status.text = ""
	_refresh_map()


func _edit_layout() -> Dictionary:
	var gates: Array[int] = []
	for picker: OptionButton in _gates:
		gates.append(picker.selected)
	return {"rows": _rows.duplicate(), "gates": gates}


func _layout_board() -> DiceExpeditionBoard:
	var layout := _edit_layout()
	return Board.create(layout.rows, layout.gates)


func _refresh_map() -> void:
	var generated := _map_mode.selected == 0
	_brush.disabled = generated
	_reset_map.disabled = generated
	for picker: OptionButton in _gates:
		picker.disabled = generated
	var border_tiles: Dictionary[int, bool] = {}
	for boundary: int in range(3):
		var column := _gates[boundary].selected
		border_tiles[boundary * 3 * Board.WIDTH + column] = true
		border_tiles[(boundary * 3 + 1) * Board.WIDTH + column] = true
	for tile: int in range(_tiles.size()):
		var point := Board.coord(tile)
		var symbol: String = _rows[point.y][point.x]
		var button := _tiles[tile]
		button.disabled = generated
		button.text = symbol if not border_tiles.has(tile) else "↕ " + symbol
		var color: Color = TILE_COLORS[SYMBOLS.find(symbol)]
		button.add_theme_color_override("font_color", color)
		button.add_theme_color_override("font_disabled_color", color)
		button.add_theme_color_override("font_hover_color", color)
		button.add_theme_color_override("font_focus_color", color)
		var depth := Board.zone(tile)
		var is_gate := border_tiles.has(tile)
		var tile_style := _tile_style(depth, is_gate)
		button.add_theme_stylebox_override("normal", tile_style)
		button.add_theme_stylebox_override("disabled", tile_style)
		button.tooltip_text = "%s%d · %s" % [char(65 + point.x), point.y + 1, TILE_NAMES[SYMBOLS.find(symbol)]]
	var board := _layout_board()
	if board == null:
		_map_details.text = "Gate tiles must be open, with every walkable tile connected to the Exit."
		return
	var counts := [0, 0, 0]
	for tile: int in range(Board.TILE_COUNT):
		if board.mark(tile) in ["M", "F"]:
			counts[Board.zone(tile) - 1] += 1
	_map_details.text = "Mining sites   Z1 %d · Z2 %d · Z3 %d" % counts


func _tile_style(depth: int, is_gate: bool) -> StyleBoxFlat:
	var cell := StyleBoxFlat.new()
	cell.bg_color = DEPTH_COLORS[depth]
	cell.border_color = Style.COPPER if is_gate else Style.EDGE
	cell.set_border_width_all(1)
	return cell


func _read_inputs() -> Dictionary:
	if not _seed.text.is_valid_int():
		_status.text = "Enter a whole-number seed."
		return {}
	var values := {}
	for key: String in _fields:
		values[key] = int(_fields[key].value)
	var profiles: Array = [[], [], []]
	for index: int in range(_profile_fields.size()):
		var row := _profile_fields[index]
		@warning_ignore("integer_division")
		profiles[index / 3].append([int(row.hp.value), _read_faces(row.faces)])
	values["enemy_profiles"] = profiles
	values["player_names"] = _name_fields.map(func(field: LineEdit) -> String: return field.text.strip_edges())
	var reason := DiceExpeditionSettings.check(values)
	if not reason.is_empty():
		_status.text = reason
		return {}
	var board := Board.generate(int(_seed.text)) if _map_mode.selected == 0 else _layout_board()
	if board == null:
		_status.text = "Fix the blocked gate or isolated tiles in Map."
		return {}
	_status.text = ""
	return {"seed": int(_seed.text), "board": board, "settings": DiceExpeditionSettings.create(values)}


func _start() -> void:
	var inputs := _read_inputs()
	if inputs.is_empty():
		return
	hide()
	start_requested.emit(inputs.seed, inputs.board, inputs.settings)


func _toggle_study() -> void:
	if _study != null:
		_finish_study()
		return
	var inputs := _read_inputs()
	if inputs.is_empty():
		return
	_trial_total = int(_trials.value)
	_study = DiceExpeditionStudy.new(inputs.board, inputs.settings, inputs.seed)
	_run_button.text = "Stop comparison"
	_report.text = "Running %d matched games…" % _trial_total
	set_process(true)


func _process(_delta: float) -> void:
	if _study == null:
		return
	var progress := _study.step(24)
	if progress == DiceExpeditionStudy.Progress.RUNNING:
		return
	if progress == DiceExpeditionStudy.Progress.FAILED:
		_status.text = "A bot game could not finish. The report shows completed pairs."
		_finish_study()
		return
	var report := _study.report()
	_show_report(report)
	if report.pairs == _trial_total:
		_finish_study()


func _show_report(report: Dictionary) -> void:
	var games: int = report.pairs
	if games == 0:
		return
	var seats: int = games * report.seats
	var base: Dictionary = report.baseline
	var tuned: Dictionary = report.candidate
	var baseline_rate: float = 100.0 * base.qualifiers / seats
	var tuned_rate: float = 100.0 * tuned.qualifiers / seats
	_report.text = ("%d / %d matched games   ·   Preset → Tuned\n\n"
		+ "Scoring qualification   %.1f%% → %.1f%% (%+.1f pp)\n"
		+ "Scored gold per seat   %.2f → %.2f\n"
		+ "Cards drawn per game   %.1f → %.1f\n"
		+ "Zones collapsed per game   %.1f → %.1f\n"
		+ "Games without a winner   %d → %d\n"
		+ "Boss attempts / wins   %d / %d → %d / %d\n"
		+ "Player duels per game   %.1f → %.1f\n\n"
		+ "Cards drawn per game by zone\nZone 1   %.1f → %.1f\nZone 2   %.1f → %.1f\nZone 3   %.1f → %.1f") % [
		games, _trial_total, baseline_rate, tuned_rate, tuned_rate - baseline_rate,
		float(base.bank) / seats, float(tuned.bank) / seats,
		float(base.cards) / games, float(tuned.cards) / games,
		float(base.collapsed_zones) / games, float(tuned.collapsed_zones) / games,
		base.matches_without_winner, tuned.matches_without_winner,
		base.boss_attempts, base.boss_kills, tuned.boss_attempts, tuned.boss_kills,
		float(base.duels) / games, float(tuned.duels) / games,
		float(base.cards_by_zone[0]) / games, float(tuned.cards_by_zone[0]) / games,
		float(base.cards_by_zone[1]) / games, float(tuned.cards_by_zone[1]) / games,
		float(base.cards_by_zone[2]) / games, float(tuned.cards_by_zone[2]) / games,
	]


func _finish_study() -> void:
	_study = null
	_run_button.text = "Run comparison"
	set_process(false)


func _on_visibility_changed() -> void:
	if not visible and _study != null:
		_finish_study()


func set_online_mode(enabled: bool) -> void:
	_online_mode = enabled
	_refresh_names()
	_fields.seats.min_value = 2 if enabled else 1
	_fields.humans.get_parent().visible = not enabled
	_fields.bot_lookahead.get_parent().visible = not enabled
	_lineup_shortcuts.visible = not enabled
	_lineup_note.text = "Every online seat is controlled by a human." if enabled else "Seats without a human are played by bots."
	_start_button.text = "Apply room setup" if enabled else "Start match"
	_tabs.set_tab_hidden(4, enabled)
	if enabled:
		_fields.humans.value = _fields.seats.value


func populate_configuration(values: Dictionary, layout: Dictionary) -> void:
	# The resolved board is authoritative even when its original seed is unknown.
	_custom_layout = layout.duplicate(true)
	_map_mode.select(1)
	_load_layout(_custom_layout)
	_load_fields(values)
	_status.text = ""
