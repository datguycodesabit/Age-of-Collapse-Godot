class_name EnergyDial
extends Control

const SWEEP := PI * 1.5
const START_ANGLE := PI * 0.75
const GOLD := Color("dbb678")
const DIM := Color("9b8f7d")

var _capacity: int = 1
var _energy: int
var _position: float
var _motion: Tween


func show_energy(energy: int, capacity: int) -> void:
	if _energy == energy and _capacity == capacity:
		return
	_energy = energy
	_capacity = maxi(1, capacity)
	if _motion != null:
		_motion.kill()
	_motion = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_motion.tween_method(_set_needle, _position, float(energy), 0.23)
	queue_redraw()


func _set_needle(value: float) -> void:
	_position = value
	queue_redraw()


func _draw() -> void:
	var center := size * 0.5
	var radius := minf(size.x, size.y) * 0.47
	draw_circle(center, radius, Color("18130f"), true, -1.0, true)
	draw_arc(center, radius - 3.0, START_ANGLE, START_ANGLE + SWEEP, 48, DIM, 1.5, true)
	var font := get_theme_default_font()
	var stride := maxi(1, ceili(_capacity / 12.0))
	for number: int in range(_capacity + 1):
		if number % stride != 0 and number != _capacity:
			continue
		var angle := START_ANGLE + SWEEP * number / _capacity
		var axis := Vector2.from_angle(angle)
		draw_line(center + axis * (radius - 8.0), center + axis * (radius - 4.0), GOLD, 1.0, true)
		var label := str(number)
		var offset := Vector2(font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x * -0.5, 4.0)
		draw_string(font, center + axis * (radius - 16.0) + offset, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, GOLD)
	var heading := Vector2.from_angle(START_ANGLE + SWEEP * _position / _capacity)
	draw_line(center, center + heading * (radius - 24.0), GOLD, 3.0, true)
	draw_circle(center, 4.0, GOLD, true, -1.0, true)
	var readout := "%d / %d" % [_energy, _capacity]
	var width := font.get_string_size(readout, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
	draw_string(font, center + Vector2(-width * 0.5, radius * 0.68), readout, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, GOLD)
