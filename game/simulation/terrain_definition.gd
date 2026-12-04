extends RefCounted
class_name TerrainDefinition

var display_name: String = ""
var resource_category: String = "None"
var traversable: bool = true


func _init(
	p_display_name: String = "",
	p_resource_category: String = "None",
	p_traversable: bool = true
) -> void:
	display_name = p_display_name
	resource_category = p_resource_category
	traversable = p_traversable
