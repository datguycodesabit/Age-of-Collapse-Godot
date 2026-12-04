extends PanelContainer
## A passive encounter reference: portrait, current pool and six attack outcomes.
const Style := preload("res://game/presentation/dice_expedition_style.gd")
var _name := Label.new()
var _explanation := Label.new()
var _rows: Array[PanelContainer] = []
var _attacks: Array[Label] = []
var _portrait := SubViewport.new()
var _model: Node3D
var _faces: Array = []

func build(stat: Label, meter: ProgressBar, tint: Color) -> void:
	custom_minimum_size.x = 180
	var frame := StyleBoxFlat.new()
	frame.bg_color = Color("241d2d")
	frame.border_color = tint.darkened(0.45)
	frame.set_border_width_all(2)
	frame.content_margin_left = 12
	frame.content_margin_right = 12
	frame.content_margin_top = 10
	frame.content_margin_bottom = 10
	add_theme_stylebox_override("panel", frame)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 5)
	add_child(body)
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name.add_theme_font_size_override("font_size", 17)
	_name.custom_minimum_size.x = 156
	_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(_name)
	var image := TextureRect.new()
	image.custom_minimum_size = Vector2(156, 106)
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(image)
	add_child(_portrait)
	_portrait.size = Vector2i(312, 212)
	_portrait.render_target_update_mode = SubViewport.UPDATE_DISABLED
	image.texture = _portrait.get_texture()
	_portrait.own_world_3d = true
	_portrait.transparent_bg = true
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 1.9
	_portrait.add_child(camera)
	camera.position = Vector3(0, 0.9, 3.2)
	camera.look_at(Vector3(0, 0.7, 0))
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-30, -25, 0)
	light.light_energy = 1.5
	_portrait.add_child(light)
	stat.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stat.add_theme_font_size_override("font_size", 15)
	body.add_child(stat)
	meter.show_percentage = false
	meter.custom_minimum_size.y = 10
	var fill := StyleBoxFlat.new()
	fill.bg_color = tint
	meter.add_theme_stylebox_override("fill", fill)
	body.add_child(meter)
	var heading := Label.new()
	heading.text = "DIE             ATTACK"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 12)
	body.add_child(heading)
	for face: int in range(6):
		var panel := PanelContainer.new()
		var line := HBoxContainer.new()
		line.alignment = BoxContainer.ALIGNMENT_CENTER
		line.add_theme_constant_override("separation", 18)
		body.add_child(panel)
		panel.add_child(line)
		var icon := TextureRect.new()
		icon.texture = Style.die_face(face + 1)
		icon.custom_minimum_size = Vector2(22, 22)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		line.add_child(icon)
		var attack := Label.new()
		attack.custom_minimum_size.x = 30
		attack.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		attack.add_theme_font_size_override("font_size", 16)
		line.add_child(attack)
		_rows.append(panel)
		_attacks.append(attack)
	_explanation.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_explanation.custom_minimum_size.x = 156
	_explanation.add_theme_font_size_override("font_size", 12)
	body.add_child(_explanation)
	highlight(0)

func set_fighter(fighter: String, model: Node3D, size_factor: float) -> void:
	_name.text = fighter
	if is_instance_valid(_model):
		_portrait.remove_child(_model)
		_model.queue_free()
	_model = model
	_portrait.add_child(model)
	model.scale = Vector3.ONE * size_factor
	model.rotation.y = PI + 0.25
	_portrait.render_target_update_mode = SubViewport.UPDATE_ONCE

func set_faces(faces: Array, explanation: String) -> void:
	_faces = faces.duplicate()
	for index: int in range(6):
		_attacks[index].text = str(faces[index]) if faces.size() == 6 and int(faces[index]) >= 0 else "?"
	_explanation.text = explanation
	highlight(0)

func highlight(face: int) -> void:
	for index: int in range(6):
		var style := StyleBoxFlat.new()
		style.bg_color = Color("745631") if index + 1 == face else Color("302736")
		style.content_margin_top = 1
		style.content_margin_bottom = 1
		_rows[index].add_theme_stylebox_override("panel", style)
