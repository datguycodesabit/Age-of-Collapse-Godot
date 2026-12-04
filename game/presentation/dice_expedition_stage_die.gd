extends Node3D
## The animation follows an authored path to an already committed result.

const EDGE := 0.40
const FLOOR := -0.13
const NORMALS := [Vector3.UP, Vector3.FORWARD, Vector3.RIGHT,
	Vector3.LEFT, Vector3.BACK, Vector3.DOWN]
const PIPS := [
	[Vector2i(0, 0)],
	[Vector2i(-1, -1), Vector2i(1, 1)],
	[Vector2i(-1, -1), Vector2i(0, 0), Vector2i(1, 1)],
	[Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1)],
	[Vector2i(-1, -1), Vector2i(1, -1), Vector2i(0, 0), Vector2i(-1, 1), Vector2i(1, 1)],
	[Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 0), Vector2i(1, 0),
		Vector2i(-1, 1), Vector2i(1, 1)],
]

var face := 0
var _top_face: MeshInstance3D


func build(body_color: Color) -> void:
	var cube := BoxMesh.new()
	cube.size = Vector3.ONE * EDGE
	_part(cube, _material(body_color))
	var dot := CylinderMesh.new()
	dot.top_radius = 0.026
	dot.bottom_radius = 0.026
	dot.height = 0.004
	dot.radial_segments = 12
	dot.rings = 1
	var ink := _material(Color("291e32"))
	for index: int in range(NORMALS.size()):
		var normal: Vector3 = NORMALS[index]
		var plane := Basis(Quaternion(Vector3.UP, normal))
		for point: Vector2i in PIPS[index]:
			var pip := _part(dot, ink)
			pip.basis = plane
			pip.position = plane * Vector3(point.x * 0.103, EDGE * 0.5 + 0.001, point.y * 0.103)
	var highlight := PlaneMesh.new()
	highlight.size = Vector2.ONE * (EDGE - 0.026)
	var highlight_ink := _material(Color("ffda7c"))
	highlight_ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_top_face = _part(highlight, highlight_ink)
	_top_face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_top_face.hide()
	hide()


func throw_die(tween: Tween, side: float, result: int) -> void:
	tween.tween_callback(launch.bind(side, result))
	tween.tween_method(tumble.bind(side, result), 0.0, 1.0, 1.04)
	tween.tween_callback(settle.bind(side, result))


func launch(side: float, result: int) -> void:
	face = 0
	_top_face.hide()
	tumble(0.0, side, result)
	show()


func tumble(progress: float, side: float, result: int) -> void:
	var travel := 1.0 - pow(1.0 - progress, 2.0)
	var bounce: float
	if progress < 0.47:
		bounce = 1.02 * (1.0 - pow(progress / 0.47, 2.0))
	elif progress < 0.70:
		bounce = 0.24 * sin(PI * (progress - 0.47) / 0.23)
	elif progress < 0.88:
		bounce = 0.085 * sin(PI * (progress - 0.70) / 0.18)
	else:
		bounce = 0.0
	var settled := _rest_position(side)
	var spin := Vector3(1.0, side * 0.45, -side * 0.75).normalized()
	var angle := (1.0 - pow(1.0 - progress, 1.55)) * TAU * 2.0
	quaternion = (Quaternion(spin, angle) * _rest_rotation(side, result)).normalized()
	# Keep tumbling corners above the stone. The support height shrinks as the die lands flat.
	var support := (absf(basis.x.y) + absf(basis.y.y) + absf(basis.z.y)) * EDGE * 0.5
	position = Vector3(lerpf(side * 0.98, settled.x, travel),
		FLOOR + support + bounce, lerpf(0.14, settled.z, travel))


func settle(side: float, result: int) -> void:
	position = _rest_position(side)
	quaternion = _rest_rotation(side, result)
	face = result
	var normal: Vector3 = NORMALS[result - 1]
	_top_face.basis = Basis(Quaternion(Vector3.UP, normal))
	# The highlight sits above the body and below the tops of the pips.
	_top_face.position = normal * (EDGE * 0.5 + 0.001)
	_top_face.show()


func _rest_position(side: float) -> Vector3:
	return Vector3(side * 0.34, FLOOR + EDGE * 0.5, 0.28)


func _rest_rotation(side: float, result: int) -> Quaternion:
	return (Quaternion(Vector3.UP, side * 0.20) * Quaternion(NORMALS[result - 1], Vector3.UP)).normalized()


func _part(mesh: Mesh, material: Material) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = material
	add_child(part)
	return part


func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.55
	return material
