extends RefCounted
class_name TerrainRegistry

const TerrainDefinitionType = preload("res://game/simulation/terrain_definition.gd")


static func get_definition(id: StringName) -> TerrainDefinition:
	match id:
		&"farmland":
			return TerrainDefinitionType.new("Farmland", "Food", true)
		&"orchard":
			return TerrainDefinitionType.new("Orchard", "Food", true)
		&"mineral_deposit":
			return TerrainDefinitionType.new("Quarry", "Materials", true)
		&"research_site":
			return TerrainDefinitionType.new("Research Site", "Knowledge", true)
		&"ruins":
			return TerrainDefinitionType.new("Ruins", "None", true)
		&"mountain":
			return TerrainDefinitionType.new("Mountain", "None", false)
		&"lake":
			return TerrainDefinitionType.new("Lake", "None", false)
		_:
			return null


static func all_ids() -> Array[StringName]:
	return [
		&"farmland",
		&"orchard",
		&"mineral_deposit",
		&"research_site",
		&"ruins",
		&"mountain",
		&"lake",
	]
