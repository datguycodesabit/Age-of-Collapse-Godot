class_name DiceExpeditionOnlineMenu
extends DiceExpeditionDialog
## Online entry and lobby presentation. Connections and commands belong to the screen.
signal create_requested(seats: int)
signal join_requested(code: String)
signal resume_requested
signal setup_requested
signal review_requested
signal start_requested
signal release_requested(seat: int)
signal leave_requested

var tabs := TabContainer.new()
var code := LineEdit.new()
var player_name := LineEdit.new()
var count := OptionButton.new()
var entry := VBoxContainer.new()
var lobby := VBoxContainer.new()
var players := VBoxContainer.new()
var notice := Label.new()
var room_label := Label.new()
var connected_label := Label.new()
var create_button: Button
var join_button: Button
var resume_button: Button
var setup_button: Button
var start_button: Button
var review_button: Button
var leave_button: Button
var invite_url := ""

func _ready() -> void:
	title = "Play Online"
	super._ready()
	var body := VBoxContainer.new()
	body.custom_minimum_size.x = 420
	body.add_theme_constant_override("separation", 14)
	add_content(body)
	body.add_child(entry)
	entry.add_theme_constant_override("separation", 12)
	var name_label := Label.new()
	name_label.text = "Your name"
	entry.add_child(name_label)
	player_name.placeholder_text = "Choose a name (optional)"
	player_name.accessibility_name = "Your name"
	player_name.max_length = 20
	player_name.custom_minimum_size.y = 40
	entry.add_child(player_name)
	entry.add_child(tabs)
	var create := _tab("Create")
	var row := HBoxContainer.new()
	create.add_child(row)
	var label := Label.new()
	label.text = "Players"
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	count.accessibility_name = "Player count"
	for seats: int in range(2, 6):
		count.add_item(str(seats), seats)
	count.select(3)
	count.custom_minimum_size.x = 90
	row.add_child(count)
	create_button = _button(create, "Create room", func() -> void: create_requested.emit(count.get_selected_id()))
	create_button.theme_type_variation = &"ExpeditionPrimary"
	var join := _tab("Join")
	code.accessibility_name = "Room code"
	code.placeholder_text = "5-character room code"
	code.max_length = 12
	code.custom_minimum_size.y = 40
	join.add_child(code)
	join_button = _button(join, "Join room", _join)
	join_button.theme_type_variation = &"ExpeditionPrimary"
	code.text_submitted.connect(func(_text: String) -> void: _join())
	code.text_changed.connect(func(_text: String) -> void: join_button.disabled = code.text.strip_edges().is_empty())
	join_button.disabled = true
	tabs.tab_changed.connect(func(index: int) -> void:
		set_notice("")
		if visible:
			(code if index == 1 else create_button).grab_focus())
	resume_button = _button(entry, "Rejoin saved room", func() -> void: resume_requested.emit())
	body.add_child(lobby)
	lobby.add_theme_constant_override("separation", 12)
	var room_row := HBoxContainer.new()
	lobby.add_child(room_row)
	room_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	room_label.add_theme_color_override("font_color", Color("f7cf87"))
	room_row.add_child(room_label)
	_button(room_row, "Copy invite", func() -> void:
		DisplayServer.clipboard_set(invite_url)
		set_notice("Invite copied."))
	lobby.add_child(connected_label)
	lobby.add_child(players)
	var actions := HBoxContainer.new()
	lobby.add_child(actions)
	setup_button = _button(actions, "Setup", func() -> void: setup_requested.emit())
	review_button = _button(actions, "View setup", func() -> void: review_requested.emit())
	start_button = _button(actions, "Start game", func() -> void: start_requested.emit())
	start_button.theme_type_variation = &"ExpeditionPrimary"
	leave_button = _button(lobby, "Leave room", func() -> void: leave_requested.emit())
	notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(notice)
	show_entry(false)

func _tab(caption: String) -> VBoxContainer:
	var margin := MarginContainer.new()
	margin.name = caption
	for edge: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + edge, 12)
	tabs.add_child(margin)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 12)
	margin.add_child(body)
	return body

func _button(parent: Node, caption: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size.y = 40
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.pressed.connect(action)
	parent.add_child(button)
	return button

func _join() -> void:
	var value := code.text.strip_edges().to_upper()
	if not value.is_empty() and not join_button.disabled:
		join_requested.emit(value)

func show_entry(has_saved_seat: bool) -> void:
	entry.show()
	lobby.hide()
	resume_button.visible = has_saved_seat
	set_busy(false)
	set_notice("")

func set_invite(value: String) -> void:
	code.text = value
	tabs.current_tab = 1
	join_button.disabled = value.strip_edges().is_empty()

func set_busy(busy: bool) -> void:
	player_name.editable = not busy
	create_button.disabled = busy
	join_button.disabled = busy or code.text.strip_edges().is_empty()
	resume_button.disabled = busy
	code.editable = not busy
	count.disabled = busy

func set_notice(message: String) -> void:
	notice.text = message
	notice.visible = not message.is_empty()

func show_lobby(data: Dictionary, url: String) -> void:
	if entry.visible:
		set_notice("")
	entry.hide()
	lobby.show()
	set_busy(false)
	invite_url = url
	room_label.text = "Room " + str(data.room)
	connected_label.text = "%d / %d connected" % [data.connected.count(true), int(data.settings.seats)]
	for child: Node in players.get_children():
		players.remove_child(child)
		child.queue_free()
	var host := int(data.seat) == 0
	for seat: int in range(int(data.settings.seats)):
		var row := HBoxContainer.new()
		players.add_child(row)
		var label := Label.new()
		var name_text := DiceExpeditionSettings.seat_name(data.settings, seat)
		if seat == int(data.seat):
			name_text += " · You"
		if seat == 0:
			name_text += " · Host"
		var connected: bool = seat < data.connected.size() and data.connected[seat]
		label.text = name_text + ("    Connected" if connected else "    Waiting")
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(label)
		if host and seat > 0 and seat < data.connected.size() and not connected and not data.started:
			var remove := _button(row, "Remove", func() -> void: release_requested.emit(seat))
			remove.size_flags_horizontal = Control.SIZE_SHRINK_END
	setup_button.visible = host and not data.started
	review_button.visible = not host or data.started
	start_button.visible = host and not data.started
	start_button.disabled = data.connected.count(true) != int(data.settings.seats)
	leave_button.visible = not data.started

func popup_centered(minimum: Vector2i = Vector2i.ZERO) -> void:
	super.popup_centered(minimum)
	if entry.visible:
		(code if tabs.current_tab == 1 else create_button).grab_focus()
	elif start_button.visible and not start_button.disabled:
		start_button.grab_focus()
