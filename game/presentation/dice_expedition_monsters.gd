extends RefCounted
## Cosmetic identities only. Serialized cards retain their original names and profiles.
const NAMES := [
	["Cave Goblin", "Fang Bat", "Mossback Ogre"],
	["Ember Orc", "Venom Wyvern", "Crystal Golem"],
	["Ashen Minotaur", "Inferno Dragon", "Obsidian Colossus"],
]
const ARCHETYPES := ["Balanced", "Striker", "Tank"]


static func identity(title: String) -> Vector2i:
	for zone: int in range(3):
		for profile: int in range(3):
			if title == NAMES[zone][profile]:
				return Vector2i(zone, profile)
			var prefix := "Z%d %s " % [zone + 1, ARCHETYPES[profile]]
			if title.begins_with(prefix) and title.trim_prefix(prefix).is_valid_int():
				return Vector2i(zone, profile)
	return Vector2i(-1, -1)


static func display_name(title: String) -> String:
	var found := identity(title)
	return NAMES[found.x][found.y] if found.x >= 0 else title
