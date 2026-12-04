extends RefCounted
## Local theme and original pixel icons for Dice Expedition.

const INK := Color("15121b")
const PANEL := Color("24202c")
const STONE := Color("322b3b")
const EDGE := Color("625464")
const COPPER := Color("d59364")
const GOLD := Color("f7cf87")
const TEXT := Color("f2e6d9")
const MUTED := Color("cbbcc6")

# Each character is one pixel. Dots are transparent, followed by shadow, base and light.
const PIXELS := {
	&"gold": [
		"...........", "...11111...", "..1222221..", ".123333321.", ".123222321.",
		".123232321.", ".123222321.", ".122333221.", "..1222221..", "...11111...",
		"...........",
	],
	&"monster": [
		".11.....11.", ".121...121.", ".122111221.", "..1222221..", ".122222221.",
		".123222321.", ".123222321.", ".122222221.", "..1211121..", "..11...11..",
		"...........",
	],
	&"potion": [
		"...11111...", "...13331...", "....121....", "....121....", "...13331...",
		"..1322231..", "..1322231..", "..1223231..", "..1232321..", "...11111...",
		"...........",
	],
	&"pick": [
		"....111....", "..1133311..", ".133111231.", ".111.11221.", "....132131.",
		"...1321.11.", "..1321.....", ".1321......", ".121.......", ".11........",
		"...........",
	],
	&"sword": [
		".......111.", "......1321.", ".....1321..", "....1321...", "...1321....",
		".11321.....", ".1211......", "..1221.....", ".12111.....", ".11........",
		"...........",
	],
	&"gear": [
		"....11111..", "...132221..", "...132221..", "...132221..", "...1322221.",
		"...1322221.", "..11222221.", ".132222221.", ".122222221.", "..1111111..",
		"...........",
	],
	&"ticket": [
		"...........", "..1111111..", ".133333331.", ".132121231.", "..3212123..",
		"..3212123..", ".132121231.", ".133333331.", "..1111111..", "...........",
		"...........",
	],
	&"empty": [
		"...........", "..1111111..", ".132222231.", ".132222231.", ".132222231.",
		".131111131.", ".132222231.", ".132222231.", ".132222231.", "..1111111..",
		"...........",
	],
	&"card_back": [
		"...11111...", "..1333331..", "..1322231..", "..1321231..", "..1313131..",
		"..1321231..", "..1322231..", "..1323231..", "..1333331..", "...11111...",
		"...........",
	],
	&"gate": [
		"...11111...", "..1332331..", ".132222231.", ".132111231.", ".131...131.",
		".131...131.", ".131...131.", ".131...131.", ".131...131.", ".111...111.",
		"...........",
	],
}

const ICON_COLORS := {
	&"gold": [Color("a96a44"), GOLD],
	&"monster": [Color("ad5c65"), Color("ffb184")],
	&"potion": [Color("594c9a"), Color("c5b5ff")],
	&"pick": [Color("747d8c"), Color("dadde7")],
	&"sword": [Color("b27973"), Color("ffe0cb")],
	&"gear": [Color("407778"), Color("9dd5cc")],
	&"ticket": [Color("987248"), Color("f4dbac")],
	&"empty": [Color("6c5d75"), Color("baabca")],
	&"card_back": [Color("644057"), COPPER],
	&"gate": [Color("945e51"), GOLD],
}

const DECK_TINTS := [Color("d89b62"), Color("70c3be"), Color("b998de")]
static var _backs: Dictionary[int, ImageTexture] = {}
static var _icons: Dictionary[StringName, ImageTexture] = {}


static func deck_back(zone: int) -> Texture2D:
	if not _backs.has(zone):
		var tint: Color = DECK_TINTS[zone - 1]
		var art := _card_border(tint.darkened(0.78), tint)
		for y: int in range(9, 87):
			for x: int in range(9, 59):
				var edge := absi(x - 34) + absi(y - 48)
				if edge in [21, 29]:
					art.set_pixel(x, y, tint.darkened(0.27))
				elif (x + y) % 8 == 0 and edge > 29:
					art.set_pixel(x, y, tint.darkened(0.62))
		var emblems: Array[StringName] = [&"gate", &"pick", &"monster"]
		_stamp(art, emblems[zone - 1], 2)
		_backs[zone] = ImageTexture.create_from_image(art)
	return _backs[zone]


static func card_face(card: Dictionary, zone: int) -> Texture2D:
	var tint: Color = DECK_TINTS[zone - 1]
	var art := _card_border(Color("e1c4a1"), tint.darkened(0.36))
	art.fill_rect(Rect2i(9, 15, 50, 57), tint.darkened(0.75))
	art.fill_rect(Rect2i(12, 18, 44, 51), tint.darkened(0.52))
	for band: int in range(3):
		var y := 78 + 3 * band
		var width := 27 - 5 * band
		art.fill_rect(Rect2i(34 - (width >> 1), y, width, 1), tint.darkened(0.48))
	_stamp(art, card_icon(card), 3)
	return ImageTexture.create_from_image(art)


static func _card_border(paper: Color, trim: Color) -> Image:
	var art := Image.create_empty(68, 96, false, Image.FORMAT_RGBA8)
	art.fill(Color("1b1520"))
	art.fill_rect(Rect2i(2, 2, 64, 92), trim)
	art.fill_rect(Rect2i(4, 4, 60, 88), paper)
	for corner: Vector2i in [Vector2i(6, 6), Vector2i(58, 6), Vector2i(6, 86), Vector2i(58, 86)]:
		art.fill_rect(Rect2i(corner, Vector2i(4, 4)), trim)
	return art


static func _stamp(art: Image, mark: StringName, factor: int) -> void:
	var emblem := icon(mark).get_image()
	emblem.resize(emblem.get_width() * factor, emblem.get_height() * factor, Image.INTERPOLATE_NEAREST)
	var center := (art.get_size() - emblem.get_size()) / Vector2i(2, 2)
	art.blend_rect(emblem, Rect2i(Vector2i.ZERO, emblem.get_size()), center)


static func build() -> Theme:
	var theme := Theme.new()
	theme.default_font_size = 15
	theme.set_color("font_color", "Label", TEXT)
	theme.set_color("default_color", "RichTextLabel", TEXT)
	theme.set_color("font_color", "LineEdit", TEXT)
	theme.set_color("font_placeholder_color", "LineEdit", MUTED)
	theme.set_color("caret_color", "LineEdit", GOLD)
	theme.set_stylebox("normal", "LineEdit", _frame(INK, EDGE, 1, 6, 4))
	theme.set_stylebox("focus", "LineEdit", _focus())
	theme.set_stylebox("panel", "PanelContainer", _frame(PANEL, EDGE, 1, 0, 0))
	theme.set_stylebox("panel", "AcceptDialog", _frame(PANEL, EDGE, 2, 9, 9))
	theme.set_stylebox("panel", "PopupMenu", _frame(PANEL, EDGE, 1, 8, 5))
	theme.set_stylebox("hover", "PopupMenu", _frame(STONE, COPPER, 1, 6, 4))
	theme.set_color("font_color", "PopupMenu", TEXT)
	theme.set_stylebox("panel", "TabContainer", _frame(INK, EDGE, 1, 0, 0))
	theme.set_stylebox("tab_unselected", "TabContainer", _frame(PANEL, EDGE, 1, 9, 5))
	theme.set_stylebox("tab_selected", "TabContainer", _frame(STONE, COPPER, 1, 9, 5))
	theme.set_stylebox("tab_hovered", "TabContainer", _frame(STONE, EDGE, 1, 9, 5))
	theme.set_stylebox("tab_focus", "TabContainer", _focus())
	theme.set_color("font_selected_color", "TabContainer", GOLD)
	theme.set_color("font_unselected_color", "TabContainer", MUTED)
	theme.set_stylebox("separator", "HSeparator", _frame(EDGE, EDGE, 0, 0, 1))

	_buttons(theme, &"Button", STONE, EDGE, TEXT, 8, 5)
	_buttons(theme, &"OptionButton", STONE, EDGE, TEXT, 8, 5)
	_buttons(theme, &"CheckButton", PANEL, EDGE, TEXT, 8, 5)
	theme.set_type_variation(&"ExpeditionPrimary", &"Button")
	_buttons(theme, &"ExpeditionPrimary", Color("734d3d"), COPPER, Color("fff1d8"), 12, 6)
	theme.set_type_variation(&"ExpeditionDock", &"PanelContainer")
	var dock := _frame(INK, EDGE, 0, 0, 0)
	dock.border_width_top = 2
	theme.set_stylebox("panel", "ExpeditionDock", dock)
	theme.set_type_variation(&"ExpeditionTurnBadge", &"PanelContainer")
	var badge := _frame(PANEL, EDGE, 1, 12, 5)
	badge.border_width_left = 3
	theme.set_stylebox("panel", "ExpeditionTurnBadge", badge)
	_action_buttons(theme, &"ExpeditionExplore", Color("392b25"), Color("bf8957"))
	_action_buttons(theme, &"ExpeditionGear", Color("2b283c"), Color("9d88c9"))
	_action_buttons(theme, &"ExpeditionTrade", Color("233331"), Color("70a69b"))
	_action_buttons(theme, &"ExpeditionCombat", Color("3c272c"), Color("c57d7d"))
	_action_buttons(theme, &"ExpeditionTurn", Color("624330"), COPPER)
	theme.set_type_variation(&"ExpeditionMapCell", &"Button")
	_buttons(theme, &"ExpeditionMapCell", INK, EDGE, TEXT, 4, 3)
	theme.set_type_variation(&"ExpeditionTitle", &"Label")
	theme.set_color("font_color", "ExpeditionTitle", GOLD)
	theme.set_type_variation(&"ExpeditionCard", &"PanelContainer")
	theme.set_stylebox("panel", "ExpeditionCard", _frame(STONE, COPPER, 1, 9, 7))
	theme.set_type_variation(&"ExpeditionCover", &"PanelContainer")
	var cover := _frame(PANEL, EDGE, 2, 30, 24)
	cover.border_width_top = 4
	cover.shadow_color = Color(0, 0, 0, 0.6)
	cover.shadow_size = 12
	cover.shadow_offset = Vector2(0, 8)
	theme.set_stylebox("panel", "ExpeditionCover", cover)
	return theme


static func _action_buttons(theme: Theme, type: StringName, background: Color, edge: Color) -> void:
	theme.set_type_variation(type, &"Button")
	_buttons(theme, type, background, edge, TEXT, 10, 4)
	theme.set_constant("h_separation", type, 8)
	for state: StringName in [&"normal", &"hover", &"pressed", &"disabled"]:
		var box := theme.get_stylebox(state, type) as StyleBoxFlat
		box.border_width_bottom = 3
		box.set_corner_radius_all(4)


static func _buttons(theme: Theme, type: StringName, background: Color, edge: Color, text: Color,
		horizontal: float, vertical: float) -> void:
	theme.set_stylebox("normal", type, _frame(background, edge, 1, horizontal, vertical))
	theme.set_stylebox("hover", type, _frame(background.lightened(0.09), COPPER, 1, horizontal, vertical))
	theme.set_stylebox("pressed", type, _frame(background.darkened(0.20), COPPER, 1, horizontal, vertical))
	theme.set_stylebox("disabled", type, _frame(PANEL, EDGE.darkened(0.27), 1, horizontal, vertical))
	theme.set_stylebox("focus", type, _focus())
	theme.set_color("font_color", type, text)
	theme.set_color("font_hover_color", type, TEXT)
	theme.set_color("font_pressed_color", type, TEXT)
	theme.set_color("font_disabled_color", type, MUTED.darkened(0.29))


static func _frame(background: Color, edge: Color, border: int, horizontal: float, vertical: float) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = background
	box.border_color = edge
	box.set_border_width_all(border)
	box.content_margin_left = horizontal
	box.content_margin_right = horizontal
	box.content_margin_top = vertical
	box.content_margin_bottom = vertical
	return box


static func _focus() -> StyleBoxFlat:
	var box := _frame(Color.TRANSPARENT, GOLD, 2, 0, 0)
	box.draw_center = false
	return box


static func card_icon(card: Dictionary) -> StringName:
	match card.kind:
		"Treasure":
			return &"gold"
		"Monster":
			return &"monster"
		"Nothing":
			return &"empty"
	return item_icon(card.name)


static func item_icon(item: String) -> StringName:
	if item in ["Pickaxe", "Shovel"]:
		return &"pick"
	if item == "Sword":
		return &"sword"
	if item == "Coupon":
		return &"ticket"
	if item.contains("Potion") or item.begins_with("Energy"):
		return &"potion"
	return &"gear"


static func icon(symbol: StringName) -> ImageTexture:
	if _icons.has(symbol):
		return _icons[symbol]
	var rows: Array = PIXELS[symbol]
	var colors: Array = ICON_COLORS[symbol]
	# Bake a 2× pixel grid so icons also stay crisp in RichTextLabel.
	var image := Image.create_empty(rows[0].length() * 2, rows.size() * 2, false, Image.FORMAT_RGBA8)
	for y: int in range(rows.size()):
		var row: String = rows[y]
		for x: int in range(row.length()):
			if row[x] == ".":
				continue
			var shade := int(row[x])
			var color: Color = INK if shade == 1 else colors[shade - 2]
			image.fill_rect(Rect2i(x * 2, y * 2, 2, 2), color)
	var texture := ImageTexture.create_from_image(image)
	_icons[symbol] = texture
	return texture


static func die_face(value: int) -> ImageTexture:
	var key := StringName("d6_%d" % value)
	if _icons.has(key):
		return _icons[key]
	var image := Image.create_empty(22, 22, false, Image.FORMAT_RGBA8)
	image.fill_rect(Rect2i(2, 2, 18, 18), INK)
	image.fill_rect(Rect2i(4, 4, 14, 14), GOLD)
	var pips: Array[Vector2i] = []
	if value % 2 == 1:
		pips.append(Vector2i(10, 10))
	if value >= 2:
		pips.append_array([Vector2i(6, 14), Vector2i(14, 6)])
	if value >= 4:
		pips.append_array([Vector2i(6, 6), Vector2i(14, 14)])
	if value == 6:
		pips.append_array([Vector2i(6, 10), Vector2i(14, 10)])
	for pip: Vector2i in pips:
		image.fill_rect(Rect2i(pip, Vector2i(2, 2)), INK)
	var texture := ImageTexture.create_from_image(image)
	_icons[key] = texture
	return texture


static func draw_masonry(canvas: Control) -> void:
	var area := canvas.size
	canvas.draw_rect(Rect2(Vector2.ZERO, area), INK)
	var block := Vector2(112, 38)
	for row: int in range(ceili(area.y / block.y)):
		for column: int in range(-1, ceili(area.x / block.x)):
			var origin := Vector2((column + 0.5 * (row % 2)) * block.x, row * block.y)
			var tint := float(posmod(row * 11 + column * 17, 7)) * 0.004
			canvas.draw_rect(Rect2(origin, block - Vector2(3, 3)), PANEL.darkened(0.21 + tint))
			canvas.draw_rect(Rect2(origin, Vector2(block.x - 3, 1)), EDGE.darkened(0.65))
