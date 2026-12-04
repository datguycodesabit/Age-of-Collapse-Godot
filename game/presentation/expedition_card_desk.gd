class_name ExpeditionCardDesk
extends ColorRect

const INK := Color("35291f")
const PARCHMENT := Color("d2b986")
const BACK := Color("47352b")
const GOLD := Color("bd965e")
const CARD_SIZE := Vector2(246, 340)

var _font := SystemFont.new()
var _tray: Control
var _paper: Control
var _reveal: bool
var _continue: Button
var _cards: Array[Dictionary] = []
var _index := 0
var _face_up := false
var _flip: Tween


func _ready() -> void:
	_font.font_names = PackedStringArray(["Georgia", "Times New Roman"])
	color = Color(0.06, 0.045, 0.035, 0.77)
	mouse_filter = MOUSE_FILTER_STOP
	z_index = 80
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 12)
	center.add_child(stack)
	_tray = Control.new()
	_tray.custom_minimum_size = Vector2(460, 350)
	_tray.mouse_filter = MOUSE_FILTER_IGNORE
	_tray.draw.connect(_draw_deck)
	stack.add_child(_tray)
	_paper = Control.new()
	_paper.size = CARD_SIZE
	_paper.mouse_filter = MOUSE_FILTER_IGNORE
	_paper.draw.connect(_draw_card)
	_tray.add_child(_paper)
	_continue = Button.new()
	_continue.custom_minimum_size.y = 40
	_continue.add_theme_font_override("font", _font)
	var button_style := StyleBoxFlat.new()
	button_style.bg_color = BACK
	button_style.border_color = GOLD
	button_style.set_border_width_all(1)
	var hover := button_style.duplicate() as StyleBoxFlat
	hover.bg_color = BACK.lightened(0.15)
	_continue.add_theme_stylebox_override("normal", button_style)
	_continue.add_theme_stylebox_override("hover", hover)
	_continue.add_theme_stylebox_override("pressed", button_style)
	_continue.add_theme_color_override("font_color", PARCHMENT)
	_continue.pressed.connect(_advance)
	stack.add_child(_continue)
	hide()


func show_cards(cards: Array[Dictionary], reveal: bool) -> void:
	if cards.is_empty():
		return
	_reveal = reveal
	_cards = cards.duplicate(true)
	_index = 0
	show()
	_show_current(reveal)


func close() -> void:
	if _flip != null:
		_flip.kill()
	hide()


func _show_current(reveal: bool) -> void:
	if _flip != null:
		_flip.kill()
	var landing := Vector2(196.0 if reveal else (_tray.size.x - CARD_SIZE.x) * 0.5, 4.0)
	_paper.position = landing
	_paper.rotation = 0.0
	_paper.pivot_offset = CARD_SIZE * 0.5
	_tray.queue_redraw()
	_paper.scale = Vector2.ONE
	_face_up = not reveal
	_paper.queue_redraw()
	_continue.text = "Next card" if _index < _cards.size() - 1 else "Return to cave"
	_continue.disabled = reveal
	_continue.grab_focus()
	if not reveal:
		return
	_paper.position = Vector2(-38, 17)
	_paper.scale = Vector2.ONE * 0.49
	_paper.rotation = -0.10
	_flip = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_flip.tween_property(_paper, "position", landing, 0.31)
	_flip.parallel().tween_property(_paper, "scale", Vector2.ONE, 0.31)
	_flip.parallel().tween_property(_paper, "rotation", 0.0, 0.31)
	_flip.tween_property(_paper, "scale:x", 0.025, 0.13)
	_flip.tween_callback(func() -> void:
		_face_up = true
		_paper.queue_redraw())
	_flip.tween_property(_paper, "scale:x", 1.0, 0.20)
	_flip.tween_callback(func() -> void:
		_continue.disabled = false
		_continue.grab_focus())


func _advance() -> void:
	_index += 1
	if _index == _cards.size():
		close()
	else:
		_show_current(_reveal)


func _draw_deck() -> void:
	if not _reveal or _cards.is_empty() or _index >= _cards.size():
		return
	var card := _cards[_index]
	var remaining := int(card.get("remaining", -1))
	var layers := mini(5, remaining) if remaining >= 0 else 4
	var source := String(card.get("source", "Discovery"))
	var deck_area := Rect2(23, 103, 123, 170)
	_tray.draw_rect(deck_area.grow(7), Color(0.0, 0.0, 0.0, 0.23))
	if layers == 0:
		_tray.draw_rect(deck_area, GOLD.darkened(0.42), false, 1.0)
	for layer: int in range(layers - 1, -1, -1):
		var card_rect := Rect2(deck_area.position + Vector2(0, layer * 2.5), deck_area.size)
		_tray.draw_rect(card_rect, PARCHMENT.darkened(0.28))
		_tray.draw_rect(card_rect.grow(-2), _back_color(source))
		_tray.draw_rect(card_rect.grow(-7), GOLD, false, 1.0)
		var center := card_rect.get_center()
		_tray.draw_colored_polygon(PackedVector2Array([center - Vector2(0, 32), center + Vector2(22, 0),
			center + Vector2(0, 32), center - Vector2(22, 0)]), GOLD)
	var label := source.to_upper() + " DECK"
	if remaining >= 0:
		label += " · %d" % remaining
	var width := _font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
	_tray.draw_string(_font, Vector2(deck_area.get_center().x - width * 0.5, 303), label,
		HORIZONTAL_ALIGNMENT_LEFT, -1, 12, PARCHMENT)


func _back_color(source: String) -> Color:
	match source:
		"Discovery":
			return Color("4b3647")
		"Equipment":
			return Color("30483f")
		"Treasure":
			return Color("6a4429")
	return BACK


func _draw_card() -> void:
	var border := Rect2(Vector2.ZERO, CARD_SIZE)
	var back := _back_color(String(_cards[_index].get("source", "Discovery")))
	var accent := GOLD if not _face_up else INK
	_paper.draw_rect(border, PARCHMENT if _face_up else back)
	_paper.draw_rect(border.grow(-5), accent, false, 2.0)
	_paper.draw_rect(border.grow(-10), accent, false, 1.0)
	for corner: Vector2 in [Vector2(16, 16), Vector2(230, 16), Vector2(16, 324), Vector2(230, 324)]:
		_diamond(corner, Vector2(5, 8), accent)

	if not _face_up:
		_diamond(Vector2(123, 166), Vector2(47, 70), GOLD)
		_diamond(Vector2(123, 166), Vector2(37, 57), back)
		_diamond(Vector2(123, 166), Vector2(14, 29), GOLD)
		_write(String(_cards[_index].get("source", "Descent")).to_upper(), 273, 19, GOLD)
		return

	var card := _cards[_index]
	var category := String(card.kind).to_upper()
	_write(category, 37, 14, INK)
	_paper.draw_line(Vector2(25, 48), Vector2(221, 48), INK)
	_paper.draw_circle(Vector2(123, 131), 68, Color("b19462"))
	_draw_art(card.get("art", &"gem"))
	_write(String(card.name), 231, 23, INK)
	_paper.draw_line(Vector2(25, 243), Vector2(221, 243), INK)
	if card.has("value"):
		_write("%d TREASURE" % card.value, 281, 18, INK)
	else:
		var line := ""
		var baseline := 264
		for word: String in String(card.get("perk", "")).split(" "):
			var next := word if line.is_empty() else line + " " + word
			if _font.get_string_size(next, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x > 190.0:
				_write(line, baseline, 15, INK)
				baseline += 19
				line = word
			else:
				line = next
		_write(line, baseline, 15, INK)


func _draw_art(art: StringName) -> void:
	var hue := Color("825e3e")
	match art:
		&"Guide", &"Guard", &"Scout":
			var cloak := Color("56604b") if art == &"Guide" else (Color("744735") if art == &"Guard" else Color("4f566a"))
			_paper.draw_colored_polygon(PackedVector2Array([Vector2(63, 174), Vector2(87, 142),
				Vector2(103, 137), Vector2(106, 113), Vector2(141, 113), Vector2(145, 137),
				Vector2(161, 144), Vector2(183, 174)]), INK)
			_paper.draw_colored_polygon(PackedVector2Array([Vector2(76, 174), Vector2(98, 147),
				Vector2(123, 155), Vector2(150, 146), Vector2(170, 174)]), cloak)
			_paper.draw_circle(Vector2(123, 113), 18, PARCHMENT)
			_paper.draw_line(Vector2(111, 114), Vector2(118, 114), INK, 2.0)
			_paper.draw_line(Vector2(128, 114), Vector2(135, 114), INK, 2.0)
			_paper.draw_line(Vector2(119, 126), Vector2(128, 126), hue, 2.0)
			if art == &"Guard":
				_paper.draw_rect(Rect2(101, 92, 44, 18), INK)
				_paper.draw_rect(Rect2(114, 108, 18, 25), hue)
			elif art == &"Guide":
				_paper.draw_colored_polygon(PackedVector2Array([Vector2(98, 108), Vector2(96, 85),
					Vector2(130, 85), Vector2(151, 108)]), cloak)
			else:
				_paper.draw_colored_polygon(PackedVector2Array([Vector2(97, 126), Vector2(105, 91),
					Vector2(125, 77), Vector2(144, 93), Vector2(150, 126), Vector2(139, 106), Vector2(108, 106)]), cloak)
		&"monster":
			_diamond(Vector2(123, 133), Vector2(47, 53), INK)
			_paper.draw_circle(Vector2(110, 124), 5, Color("df925e"))
			_paper.draw_circle(Vector2(136, 124), 5, Color("df925e"))
		&"empty":
			_paper.draw_arc(Vector2(123, 132), 38, 0.0, TAU, 40, INK, 2.0, true)
			_paper.draw_line(Vector2(99, 150), Vector2(147, 114), INK, 3.0, true)
		&"lantern":
			_paper.draw_arc(Vector2(123, 101), 19, PI, TAU, 22, INK, 5, true)
			_paper.draw_rect(Rect2(101, 103, 44, 64), INK)
			_paper.draw_rect(Rect2(109, 114, 28, 42), Color("eac57d"))
		&"blade":
			_paper.draw_colored_polygon(PackedVector2Array([Vector2(123, 77), Vector2(137, 99),
				Vector2(130, 150), Vector2(117, 150), Vector2(110, 99)]), Color("dbd1b7"))
			_paper.draw_line(Vector2(100, 151), Vector2(145, 151), INK, 8, true)
			_paper.draw_line(Vector2(123, 151), Vector2(123, 177), INK, 10, true)
		&"helm":
			_paper.draw_circle(Vector2(123, 130), 35, INK)
			_paper.draw_rect(Rect2(89, 128, 68, 36), hue)
			_paper.draw_rect(Rect2(98, 130, 50, 10), INK)
		_:
			_diamond(Vector2(123, 132), Vector2(40, 47), INK)
			_diamond(Vector2(123, 132), Vector2(32, 37), Color("8a5148"))
			_diamond(Vector2(123, 125), Vector2(15, 24), Color("d6a178"))


func _diamond(center: Vector2, radius: Vector2, shade: Color) -> void:
	_paper.draw_colored_polygon(PackedVector2Array([center - Vector2(0, radius.y),
		center + Vector2(radius.x, 0), center + Vector2(0, radius.y),
		center - Vector2(radius.x, 0)]), shade)


func _write(text: String, baseline: int, font_size: int, shade: Color) -> void:
	var width := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	_paper.draw_string(_font, Vector2((CARD_SIZE.x - width) * 0.5, baseline),
		text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, shade)
