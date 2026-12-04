class_name StrategyCamera
extends Node3D

const DEFAULT_YAW: float = deg_to_rad(25.0)
const DEFAULT_PITCH: float = deg_to_rad(52.0)
const MIN_PITCH: float = deg_to_rad(30.0)
const MAX_PITCH: float = deg_to_rad(79.0)
const ORBIT_SPEED: float = 0.006
const KEYBOARD_ROTATION_SPEED: float = deg_to_rad(75.0)
const BOARD_EXTENT: float = (
	HexCoordinates.BOARD_RADIUS * HexCoordinates.CENTER_PITCH + HexCoordinates.TILE_VERTEX_RADIUS
)
const PAN_LIMIT: float = BOARD_EXTENT - HexCoordinates.TILE_VERTEX_RADIUS
const MIN_ZOOM: float = 5.2
const PLAY_DISTANCE: float = 10.8
const HORIZONTAL_OFFSET_RATIO: float = -0.08
const VERTICAL_OFFSET_RATIO: float = 0.048
const ZOOM_TRANSITION_SECONDS: float = 0.22
const VIEW_TRANSITION_SECONDS: float = 0.42

@export var frame_offset_ratio := Vector2(HORIZONTAL_OFFSET_RATIO, VERTICAL_OFFSET_RATIO)
@export var rectangular_frame_margin := 1.20
@export var top_down_frame_scale := 1.0

var _top_down: bool = false
var _oblique_pitch: float = DEFAULT_PITCH
var _pitch_tween: Tween
var _zoom_tween: Tween
var _zoom_target: float
var _board_extent: float = BOARD_EXTENT
var _frame_margin: float = 1.105
var _terrain_bounds: AABB

@onready var _pitch_pivot: Node3D = $Pitch
@onready var camera: Camera3D = $Pitch/Camera3D


func set_terrain_bounds(bounds: AABB, radius: int = HexCoordinates.BOARD_RADIUS, dimensions: Vector2i = Vector2i.ZERO) -> void:
	_terrain_bounds = bounds
	_frame_margin = rectangular_frame_margin if dimensions != Vector2i.ZERO else 1.105
	_board_extent = radius * HexCoordinates.CENTER_PITCH + HexCoordinates.TILE_VERTEX_RADIUS
	if dimensions != Vector2i.ZERO:
		_board_extent = Vector2(bounds.size.x, bounds.size.z).length() * 0.5
	camera.far = maxf(80.0, _board_extent * 9.0)
	_ensure_clearance()


func _process(_delta: float) -> void:
	if _pitch_tween != null and _pitch_tween.is_running():
		_ensure_clearance()


func frame_board() -> void:
	_cancel_zoom()
	_cancel_pitch_transition()
	position = Vector3.ZERO
	rotation.y = DEFAULT_YAW
	_oblique_pitch = DEFAULT_PITCH
	_pitch_pivot.rotation.x = _target_pitch()
	_set_distance(_frame_distance())


func focus_play(center: Vector3) -> void:
	set_framing(center, minf(camera.position.z, PLAY_DISTANCE))


func set_framing(center: Vector3, distance: float) -> void:
	_cancel_zoom()
	position = Vector3(center.x, 0.0, center.z).limit_length(_board_extent - HexCoordinates.TILE_VERTEX_RADIUS)
	_set_distance(maxf(_minimum_distance(), distance))


func orbit(motion: Vector2) -> void:
	_rotate_yaw(-motion.x * ORBIT_SPEED)
	if not _top_down and (_pitch_tween == null or not _pitch_tween.is_running()):
		_oblique_pitch = clampf(_oblique_pitch + motion.y * ORBIT_SPEED, MIN_PITCH, MAX_PITCH)
		_pitch_pivot.rotation.x = _target_pitch()
		_ensure_clearance()


func rotate_with_keys(direction: float, delta: float) -> void:
	_rotate_yaw(-direction * KEYBOARD_ROTATION_SPEED * delta)


func toggle_top_down() -> void:
	_top_down = not _top_down
	_cancel_pitch_transition()
	_pitch_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_pitch_tween.tween_property(_pitch_pivot, "rotation:x", _target_pitch(), VIEW_TRANSITION_SECONDS)


func _cancel_pitch_transition() -> void:
	if _pitch_tween != null:
		_pitch_tween.kill()
		_pitch_tween = null


func _target_pitch() -> float:
	return -PI * 0.5 if _top_down else -_oblique_pitch


func _rotate_yaw(radians: float) -> void:
	rotation.y = wrapf(rotation.y + radians, -PI, PI)


func pan(direction: Vector2, delta: float) -> void:
	var world_motion := basis * Vector3(direction.x, 0.0, direction.y)
	position = (position + world_motion * camera.position.z * 0.5 * delta).limit_length(_board_extent - HexCoordinates.TILE_VERTEX_RADIUS)


func zoom(steps: float, smooth: bool = false) -> void:
	var start := camera.position.z
	var base := _zoom_target if smooth and _zoom_tween != null and _zoom_tween.is_running() else start
	var target := clampf(base * pow(1.14, steps), _minimum_distance(), _frame_distance() * 1.5)
	if smooth and _zoom_tween != null and _zoom_tween.is_running() and is_equal_approx(target, _zoom_target):
		return
	_cancel_zoom()
	if not smooth or is_equal_approx(start, target):
		_set_distance(target)
		return
	_zoom_target = target
	_zoom_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_zoom_tween.tween_method(_set_zoom_distance, start, target, ZOOM_TRANSITION_SECONDS)


func _cancel_zoom() -> void:
	if _zoom_tween != null:
		_zoom_tween.kill()
		_zoom_tween = null


func _set_zoom_distance(distance: float) -> void:
	_set_distance(clampf(distance, _minimum_distance(), _frame_distance() * 1.5))


func _minimum_distance() -> float:
	var vertical_fraction := sin(-_pitch_pivot.rotation.x)
	return maxf(MIN_ZOOM, (_terrain_bounds.end.y + 0.45) / maxf(vertical_fraction, 0.5))


func _ensure_clearance() -> void:
	if camera.position.z < _minimum_distance():
		_set_distance(_minimum_distance())


func _set_distance(distance: float) -> void:
	camera.position.z = distance
	camera.h_offset = distance * frame_offset_ratio.x
	camera.v_offset = distance * frame_offset_ratio.y


func _frame_distance() -> float:
	var size := get_viewport().get_visible_rect().size
	var aspect := size.x / maxf(size.y, 1.0)
	var half_angle := deg_to_rad(camera.fov * 0.5)
	var limiting_angle := minf(half_angle, atan(tan(half_angle) * aspect))
	var view_scale := top_down_frame_scale if _top_down else 1.0
	return Vector2(_board_extent, _terrain_bounds.end.y).length() / sin(limiting_angle) * _frame_margin * view_scale
