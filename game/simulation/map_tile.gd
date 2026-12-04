extends RefCounted
class_name MapTile

var id: String = ""
var coord: Vector2i = Vector2i.ZERO
var surface: TerrainSurface
var terrain_id: StringName = &""


func _init(
	p_id: String = "",
	p_coord: Vector2i = Vector2i.ZERO,
	p_terrain_id: StringName = &""
) -> void:
	id = p_id
	coord = p_coord
	terrain_id = p_terrain_id
