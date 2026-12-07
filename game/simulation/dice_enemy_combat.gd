class_name DiceEnemyCombat
extends RefCounted

const ARCHETYPES := ["Balanced", "Striker", "Tank"]
## Historical profiles are needed when restoring saves with missing settings.
const LEGACY_PROFILES := [
	[[9, [0, 1, 1, 1, 3, 5]], [7, [1, 1, 2, 2, 3, 4]], [13, [0, 0, 0, 0, 1, 4]]],
	[[9, [0, 0, 1, 4, 4, 6]], [8, [0, 1, 3, 3, 4, 6]], [12, [0, 0, 1, 1, 1, 6]]],
	[[10, [0, 0, 1, 5, 6, 8]], [9, [0, 0, 4, 5, 5, 8]], [12, [0, 0, 0, 1, 6, 7]]],
]
## User's photographed setup values (IMG_1332/1333, December 6, 2026).
const PROFILES := [
	[[5, [0, 1, 1, 1, 3, 7]], [3, [0, 1, 2, 3, 5, 6]], [8, [0, 0, 0, 1, 3, 8]]],
	[[7, [1, 2, 3, 4, 6, 6]], [4, [1, 3, 4, 5, 5, 7]], [9, [0, 0, 0, 4, 6, 8]]],
	[[8, [1, 3, 4, 4, 6, 8]], [6, [2, 3, 4, 5, 6, 9]], [10, [0, 0, 0, 5, 8, 9]]],
]
const BOSS_DAMAGE := [1, 1, 2, 4, 7, 9]
const SHIELD_BLOCK := [0, 2, 3, 5]

var _odds: Dictionary = {}
var _opposed: Dictionary = {}


static func validate_profiles(profiles: Variant) -> String:
	if not profiles is Array or profiles.size() != 3:
		return "Enemy profiles must cover the three zones."
	for zone: Variant in profiles:
		if not zone is Array or zone.size() != ARCHETYPES.size():
			return "Each zone needs one profile per monster type."
		for profile: Variant in zone:
			if not profile is Array or profile.size() != 2 or not profile[0] is int \
					or profile[0] < 1 or profile[0] > 100:
				return "Monster HP must be a whole number from 1 to 100."
			if not profile[1] is Array or profile[1].size() != 6:
				return "Every monster needs six damage faces."
			for hit: Variant in profile[1]:
				if not hit is int or hit < 0 or hit > 20:
					return "Damage faces must be whole numbers from 0 to 20."
	return ""


static func boss_faces(attack: int) -> Array:
	var faces: Array = []
	for hit: int in BOSS_DAMAGE:
		faces.append(maxi(0, hit + attack - 4))
	return faces


static func blocked(settings: Dictionary, level: int) -> int:
	return SHIELD_BLOCK[level] if settings.rolled_enemies else settings.shield_block * level


## X is win probability. Y is expected Energy lost.
func odds(hp: int, energy: int, bonus: int, grenade: int, faces: Array, block: int) -> Vector2:
	var hits := PackedInt32Array()
	for raw: int in faces:
		hits.append(maxi(0, raw - block))
	var key := str(hits)
	if not _odds.has(key):
		_odds[key] = {}
	var cache: Dictionary = _odds[key]
	return _evaluate(hp, energy, bonus, grenade, hits, cache)


func _evaluate(hp: int, energy: int, bonus: int, grenade: int, hits: PackedInt32Array, cache: Dictionary) -> Vector2:
	var key := Vector4i(hp, energy, bonus, grenade)
	if cache.has(key):
		return cache[key]
	var result := Vector2.ZERO
	for die: int in range(1, 7):
		var remaining := hp - die - bonus - grenade
		if remaining <= 0:
			result.x += 1.0
			continue
		for hit: int in hits:
			result.y += mini(energy, hit) / 6.0
			if hit == 0 or hit < energy:
				result += _evaluate(remaining, energy - hit, bonus, 0, hits, cache) / 6.0
	result /= 6.0
	cache[key] = result
	return result


## Positive means the left side won. A Shield can reduce a winning gap to one.
static func resolve_gap(left_total: int, right_total: int, left_shield: int, right_shield: int) -> Vector2i:
	var gap := left_total - right_total
	if gap == 0:
		return Vector2i.ZERO
	var block := mini(absi(gap) - 1, right_shield if gap > 0 else left_shield)
	return Vector2i(gap - (block if gap > 0 else -block), block)


## Exact odds for opposed fights, including ties and one-use opening bonuses.
func opposed_odds(hp: int, energy: int, bonus: int, grenade: int, faces: Array,
		left_shield: int, right_shield: int = 0) -> Vector2:
	var key := str([bonus, faces, left_shield, right_shield])
	if not _opposed.has(key):
		_opposed[key] = {
			"gaps": _gaps(bonus, faces, left_shield, right_shield),
			"odds": {},
		}
	var model: Dictionary = _opposed[key]
	if grenade == 0:
		return _opposed_steady(hp, energy, model.gaps, model.odds)
	var opening := _gaps(bonus + grenade, faces, left_shield, right_shield)
	var result := Vector2.ZERO
	for gap: int in opening:
		result += opening[gap] * _opposed_branch(hp, energy, gap, model.gaps, model.odds)
	return result / 36.0


func _gaps(bonus: int, faces: Array, left_shield: int, right_shield: int) -> Dictionary[int, int]:
	var gaps: Dictionary[int, int] = {}
	for roll: int in range(1, 7):
		for response: int in faces:
			var gap := resolve_gap(roll + bonus, response, left_shield, right_shield).x
			gaps[gap] = gaps.get(gap, 0) + 1
	return gaps


func _opposed_steady(hp: int, energy: int, gaps: Dictionary, cache: Dictionary) -> Vector2:
	var key := Vector2i(hp, energy)
	if cache.has(key):
		return cache[key]
	var result := Vector2.ZERO
	for gap: int in gaps:
		if gap != 0:
			result += gaps[gap] * _opposed_branch(hp, energy, gap, gaps, cache)
	result /= 36.0 - int(gaps.get(0, 0))
	cache[key] = result
	return result


func _opposed_branch(hp: int, energy: int, gap: int, gaps: Dictionary, cache: Dictionary) -> Vector2:
	if gap >= hp:
		return Vector2(1.0, 0.0)
	if gap < 0 and -gap >= energy:
		return Vector2(0.0, energy)
	var loss := maxi(0, -gap)
	return Vector2(0.0, loss) + _opposed_steady(hp - maxi(0, gap), energy - loss, gaps, cache)
