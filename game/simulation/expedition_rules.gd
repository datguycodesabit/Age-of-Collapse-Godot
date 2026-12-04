class_name ExpeditionRules
extends RefCounted

## Solo playtest tuning. Round one starts at START_ENERGY.
const START_ENERGY := 4
const MAX_ENERGY := 12
const ENERGY_PER_ROUND := 2
const MOVE_COST := 1
const DARK_MOVE_COST := 2
const FLASHLIGHT_DISCOUNT := 1
const MONSTER_ROLL_TO_ESCAPE := 4
const MONSTER_ENERGY_LOSS := 1

const FLASHLIGHT: StringName = &"Flashlight"

## One entry per card in a seeded deck cycle.
const DISCOVERY_CARDS: Array[Dictionary] = [
	{"kind": &"treasure"},
	{"kind": &"treasure"},
	{"kind": &"equipment"},
	{"kind": &"monster"},
	{"kind": &"nothing"},
]

const TREASURE_CARDS: Array[Dictionary] = [
	{"name": "Silver Cache", "min": 1, "max": 3},
	{"name": "Old Crown", "min": 3, "max": 6},
]

const EQUIPMENT_CARDS: Array[Dictionary] = [
	{"name": FLASHLIGHT, "perk": "Dark moves cost 1 less Energy.", "art": &"lantern"},
	{"name": &"Iron Blade", "perk": "+1 on boss attack rolls.", "art": &"blade", "attack_bonus": 1},
	{"name": &"Cave Helm", "perk": "+1 on monster encounter rolls.", "art": &"helm", "escape_bonus": 1},
]


static func equipment_card(name: String) -> Dictionary:
	for card: Dictionary in EQUIPMENT_CARDS:
		if card.name == name:
			return card
	return {}

const BOSS_ARRIVAL_ROUND := 10
const DEADLINE_ROUND := 15
const BOSS_HEALTH := 2
const BOSS_ATTACK_COST := 2
const BOSS_HIT_THRESHOLD := 5
const BOSS_TREASURE := 12

const CHARACTERS: Array[Dictionary] = [
	{"name": "Guide", "perk": "Dark moves cost 1 less Energy.", "dark_discount": 1},
	{"name": "Guard", "perk": "+1 on boss attack rolls.", "attack_bonus": 1},
	{"name": "Scout", "perk": "+1 on monster encounter rolls.", "escape_bonus": 1},
]

## Surface first. F field, O orchard, R ruin, L lake, S survey site.
const BOARD_VERSION := 12
const BOARD_ROWS: PackedStringArray = [
	"OFFOFO",
	"FORFOL",
	"RFSFRO",
	"LOFSFR",
	"OFRFSL",
	"RLSFOR",
	"FRFFRO",
	"LORFSR",
	"ROSFOL",
	"ORRFSR",
]
const BOSS_ROUTE_COLUMN := 3
const ENTRANCE_COLUMNS: Array[int] = [1, BOSS_ROUTE_COLUMN]
