class_name DiceExpeditionDialog
extends Control

signal confirmed
signal canceled

var title := ""
var ok_button_text := "Close"
var dialog_text := ""
var _body := VBoxContainer.new()
var _panel := PanelContainer.new()
var _buttons := HBoxContainer.new()
var _ok := Button.new()
var _cancel: Button
var _message: Label
var _previous_focus: Control


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var shade := ColorRect.new()
	shade.color = Color(0.04, 0.03, 0.06, 0.38)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel.theme_type_variation = &"ExpeditionCover"
	center.add_child(_panel)
	_panel.add_child(_body)
	_body.add_theme_constant_override("separation", 10)
	var heading := Label.new()
	heading.text = title
	heading.theme_type_variation = &"ExpeditionTitle"
	heading.add_theme_font_size_override("font_size", 22)
	add_content(heading)
	_message = Label.new()
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_message.hide()
	add_content(_message)
	_body.add_child(_buttons)
	_buttons.alignment = BoxContainer.ALIGNMENT_END
	_ok.text = ok_button_text
	_ok.pressed.connect(func() -> void:
		_close()
		confirmed.emit()
	)
	_buttons.add_child(_ok)
	hide()


func add_content(content: Control) -> void:
	_body.add_child(content)
	if _buttons.get_parent() == _body:
		_body.move_child(content, _buttons.get_index())


func enable_cancel() -> void:
	_cancel = Button.new()
	_cancel.text = "Cancel"
	_cancel.pressed.connect(_dismiss)
	_buttons.add_child(_cancel)
	_buttons.move_child(_cancel, 0)
	_ok.text = "Confirm"


func popup_centered(minimum: Vector2i = Vector2i.ZERO) -> void:
	_previous_focus = get_viewport().gui_get_focus_owner()
	_panel.custom_minimum_size = Vector2(minimum)
	_message.text = dialog_text
	_message.visible = not dialog_text.is_empty()
	show()
	_ok.grab_focus()


func get_ok_button() -> Button:
	return _ok


func _close() -> void:
	hide()
	if is_instance_valid(_previous_focus) and _previous_focus.is_visible_in_tree():
		_previous_focus.grab_focus()


func _dismiss() -> void:
	_close()
	canceled.emit()


func _unhandled_key_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		_dismiss()


func _input(event: InputEvent) -> void:
	if not visible or not event is InputEventKey or event.keycode != KEY_TAB or not event.pressed:
		return
	var current: Control = get_viewport().gui_get_focus_owner()
	var candidate: Control = null
	if current != null and is_ancestor_of(current):
		candidate = current.find_prev_valid_focus() if event.shift_pressed else current.find_next_valid_focus()
	if candidate == null or not is_ancestor_of(candidate):
		var focusable: Array[Control] = []
		_collect_focus(_panel, focusable)
		if not focusable.is_empty():
			candidate = focusable[-1] if event.shift_pressed else focusable[0]
	if candidate != null:
		candidate.grab_focus()
	get_viewport().set_input_as_handled()


func _collect_focus(parent: Control, focusable: Array[Control]) -> void:
	for node: Node in parent.get_children():
		var control := node as Control
		if control == null or not control.is_visible_in_tree():
			continue
		if control.focus_mode == Control.FOCUS_ALL and not (control is BaseButton and control.disabled):
			focusable.append(control)
		_collect_focus(control, focusable)
