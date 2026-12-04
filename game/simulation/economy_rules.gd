class_name EconomyRules
extends RefCounted

# Prototype economy values used by both command validation and the HUD.
const BUILD_COST: int = 2
const GROW_COST: int = 2
const RECRUIT_COST: int = 2
const ARMY_CAP: int = 3
const BUILDING_YIELD: int = 1
const RESOURCES: Array[StringName] = [&"food", &"materials", &"knowledge"]
const STARTING_RESERVES: Dictionary[StringName, int] = {&"food": 2, &"materials": 2, &"knowledge": 1}
const SETTLEMENT_YIELD: Dictionary[StringName, int] = {&"food": 1, &"materials": 1, &"knowledge": 1}
const BUILDINGS: Dictionary[StringName, Dictionary] = {
	&"farmland": {"id": &"farm", "name": "Farm", "resource": &"food"},
	&"orchard": {"id": &"orchard_facility", "name": "Orchard Facility", "resource": &"food"},
	&"mineral_deposit": {"id": &"quarry_works", "name": "Quarry Works", "resource": &"materials"},
	&"research_site": {"id": &"research_post", "name": "Research Post", "resource": &"knowledge"},
}


static func building_for(terrain: StringName) -> Dictionary:
	return BUILDINGS.get(terrain, {}).duplicate()


static func empty_balances() -> Dictionary[StringName, int]:
	return {&"food": 0, &"materials": 0, &"knowledge": 0}
