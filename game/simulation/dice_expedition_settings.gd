class_name DiceExpeditionSettings
extends RefCounted

const Enemy := preload("res://game/simulation/dice_enemy_combat.gd")

# Field keys are persisted. Restore supplies historical defaults for old saves.
const FIELDS := {
	"seats": ["Total seats", 5, 1, 5],
	"humans": ["Human seats", 5, 0, 5],
	"bot_lookahead": ["Bot difficulty (planning turns)", 2, 1, 4],
	"round_limit": ["Rounds", 15, 1, 30],
	"start_energy": ["Starting Energy", 4, 0, 20],
	"refill": ["Energy per round", 2, 0, 20],
	"energy_cap": ["Energy capacity", 10, 1, 20],
	"move_reach": ["Move range", 2, 1, 6],
	"boots_reach": ["Move range with Boots", 4, 1, 8],
	"mine_cost": ["Mine Energy cost", 1, 1, 20],
	"farm_cost": ["Farm Energy cost", 2, 1, 20],
	"farm_limit": ["Shared farm uses/round (0 = unlimited)", 0, 0, 5],
	"starter_gear_price": ["Starter Sword / Shield gold", 1, 0, 20],
	"upgrade_price": ["Upgrade gold", 2, 0, 20],
	"boots_price": ["Boots gold", 2, 0, 20],
	"sword_bonus": ["Extra damage with Sword", 1, 0, 6],
	"shield_block": ["Energy blocked per Shield level", 1, 0, 6],
	"rolled_enemies": ["Rolled enemies and fightable boss (1 = on)", 1, 0, 1],
	"opposed_rolls": ["Opposed combat rolls (1 = on)", 1, 0, 1],
	"player_duels": ["Player duels (1 = on)", 1, 0, 1],
	"tonic_gain": ["Deep Tonic Energy", 3, 0, 20],
	"boss_arrival": ["Boss arrival (0 = disabled)", 12, 0, 30],
	"boss_advance": ["Boss advance roll", 4, 1, 6],
	"boss_hp": ["Final boss HP", 32, 1, 100],
	"boss_attack": ["Boss damage center", 4, 0, 20],
	"boss_hoard": ["Boss hoard gold", 35, 1, 100],
	"boss_challenge": ["Minimum bot boss win chance (%)", 40, 1, 100],
	"boss_loot_loss": ["Ejection gold loss", 2, 0, 20],
	"boss_energy_loss": ["Ejection Energy loss", 2, 0, 20],
	"monsters_1": ["Z1 Monster cards", 10, 0, 40],
	"monsters_2": ["Z2 Monster cards", 13, 0, 40],
	"monsters_3": ["Z3 Monster cards", 17, 0, 45],
	"treasures_1": ["Z1 Treasure cards", 15, 0, 40],
	"treasures_2": ["Z2 Treasure cards", 23, 0, 40],
	"treasures_3": ["Z3 Treasure cards", 28, 0, 45],
	"treasure_min_1": ["Z1 Treasure minimum", 4, 1, 30],
	"treasure_min_2": ["Z2 Treasure minimum", 3, 1, 30],
	"treasure_min_3": ["Z3 Treasure minimum", 8, 1, 30],
	"treasure_max_1": ["Z1 Treasure maximum", 5, 1, 30],
	"treasure_max_2": ["Z2 Treasure maximum", 6, 1, 30],
	"treasure_max_3": ["Z3 Treasure maximum", 12, 1, 30],
	"attack_1": ["Z1 monster attack", 1, 0, 10],
	"attack_2": ["Z2 monster attack", 2, 0, 10],
	"attack_3": ["Z3 monster attack", 3, 0, 10],
}

var _values: Dictionary[String, int] = {}
var _profiles: Array
var _names: Array = []


static func check(overrides: Dictionary) -> String:
	for key: Variant in overrides:
		if key == "player_names":
			if not overrides[key] is Array or overrides[key].size() > 5:
				return "Provide up to five player names."
			for player_name: Variant in overrides[key]:
				if not player_name is String or player_name.length() > 20:
					return "Player names must be at most 20 characters."
				for index: int in range(player_name.length()):
					if player_name.unicode_at(index) < 32 or player_name.unicode_at(index) == 127:
						return "Player names must use visible characters."
			continue
		if key == "enemy_profiles":
			var reason := Enemy.validate_profiles(overrides[key])
			if not reason.is_empty():
				return reason
			continue
		if not FIELDS.has(key):
			return "Unknown rule: %s" % str(key)
		var value: Variant = overrides[key]
		if not value is int or value < FIELDS[key][2] or value > FIELDS[key][3]:
			return "%s must be a whole number from %d to %d." % [FIELDS[key][0], FIELDS[key][2], FIELDS[key][3]]
	var settings := _read(overrides)
	if settings.value("humans") > settings.value("seats"):
		return "Human seats cannot exceed total seats."
	if settings.value("start_energy") > settings.value("energy_cap"):
		return "Starting Energy cannot exceed capacity."
	if settings.value("boots_reach") < settings.value("move_reach"):
		return "Boots range must be at least the ordinary Move range."
	for zone: int in range(1, 4):
		var slots := 45 if zone == 3 else 40
		if settings.in_zone("monsters", zone) + settings.in_zone("treasures", zone) > slots:
			return "Zone %d has %d slots for Monster and Treasure cards." % [zone, slots]
		if settings.in_zone("treasure_min", zone) > settings.in_zone("treasure_max", zone):
			return "Zone %d Treasure minimum cannot exceed maximum." % zone
	return ""


static func create(overrides: Dictionary = {}) -> DiceExpeditionSettings:
	return _read(overrides) if check(overrides).is_empty() else null


static func _read(overrides: Dictionary) -> DiceExpeditionSettings:
	var settings := DiceExpeditionSettings.new()
	for key: String in FIELDS:
		settings._values[key] = overrides.get(key, FIELDS[key][1])
	var profiles: Array = overrides.get("enemy_profiles", Enemy.PROFILES)
	settings._profiles = profiles.duplicate(true)
	for player_name: String in overrides.get("player_names", []):
		settings._names.append(player_name.strip_edges())
	return settings


func value(key: String) -> int:
	return _values[key]


func in_zone(key: String, zone: int) -> int:
	return value("%s_%d" % [key, zone])


func values() -> Dictionary:
	var result := {"enemy_profiles": _profiles.duplicate(true), "player_names": _names.duplicate()}
	result.merge(_values)
	return result


static func seat_name(values: Dictionary, seat: int) -> String:
	var names: Array = values.get("player_names", [])
	if seat >= 0 and seat < names.size() and not str(names[seat]).strip_edges().is_empty():
		return names[seat]
	return "%s %d" % ["Player" if seat < int(values.get("humans", 5)) else "Bot", seat + 1]


func monster_profile(zone: int, archetype: int) -> Array:
	return _profiles[zone - 1][archetype].duplicate(true)


func shield_block(level: int) -> int:
	return Enemy.SHIELD_BLOCK[level] if value("rolled_enemies") else value("shield_block") * level
