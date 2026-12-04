class_name GameSession
extends RefCounted

enum Phase { PLACEMENT, ACTIVE, FINISHED }

const PLAYER: StringName = &"blue"
const ACTIONS_PER_ROUND: int = 2
const ROUND_LIMIT: int = 15
const STARTING_POPULATION: int = 2
const STARTING_UNITS: int = 2

var _map: MapData
var _expedition: ExpeditionState
var _tiles: Dictionary[String, MapTile] = {}
var _traversable: Dictionary[String, bool] = {}
var _starts: PackedStringArray
var _phase: Phase = Phase.PLACEMENT
var _revision: int = 0
var _round: int = 0
var _actions: int = 0
var _settlement: String = ""
var _army_tile: String = ""
var _owned: Dictionary[String, StringName] = {}
var _population: int = 0
var _army_size: int = 0
var _resources := EconomyRules.empty_balances()
var _combat_rng := RandomNumberGenerator.new()
var _remnants: Dictionary[String, Dictionary] = {}
var _buildings: Dictionary[String, Dictionary] = {}



func _init(map: MapData, civilization_count: int = 0, expedition: bool = false, deal_seed: int = -1) -> void:
	_map = map
	if expedition:
		_expedition = ExpeditionState.new(map.seed if deal_seed < 0 else deal_seed)
	for tile: MapTile in _map.tiles:
		_tiles[tile.id] = tile
		var definition := TerrainRegistry.get_definition(tile.terrain_id)
		_traversable[tile.id] = definition != null and definition.traversable
	_starts = _find_starts()
	_combat_rng.seed = map.seed * 3 + 6
	if not expedition:
		_remnants = RemnantSites.place(map, _starts, civilization_count)
	for id: String in _remnants:
		_owned[id] = RemnantSites.FACTION
		var index := _starts.find(id)
		if index >= 0:
			_starts.remove_at(index)


func snapshot() -> Dictionary:
	var state := {
		"phase": _phase, "revision": _revision, "round": _round, "actions": _actions,
		"population": _population,
		"settlement": _settlement, "army_tile": _army_tile,
		"army_size": _army_size,
		"ownership": _owned.duplicate(),
		"remnants": _remnants.duplicate(true),
		"combat_rng_state": _combat_rng.state,
		"resources": _resources.duplicate(),
		"buildings": _buildings.duplicate(true),
		"production": _income(_expedition == null and _phase == Phase.ACTIVE and _round < ROUND_LIMIT),
	}

	if _expedition != null:
		state.merge({
			"expedition": true, "energy": _expedition.energy, "energy_cap": ExpeditionRules.MAX_ENERGY,
			"equipment": _expedition.equipment.duplicate(), "searched_sites": _expedition.visited_sites.duplicate(),
			"can_extract": extraction_reason() == &"", "extracted": _expedition.extracted,
			"character": _expedition.character.duplicate(), "outcome": _expedition.outcome,
			"boss_row": _expedition.boss_row, "boss_health": _expedition.boss_health,
			"boss_tile": _boss_tile_id(), "can_attack_boss": boss_attack_reason() == &"",
			"shop_reason": shop_reason(),
		})
		if _expedition.extracted or _expedition.outcome == &"boss_defeated":
			state["treasure_score"] = _expedition.treasure_score()
	return state


func private_expedition_snapshot() -> Dictionary:
	return _expedition.private_snapshot() if _expedition != null else {}


func private_treasure_cards() -> Array[Dictionary]:
	if _expedition != null:
		return _expedition.treasure_cards()
	var empty: Array[Dictionary] = []
	return empty


func _boss_tile_id() -> String:
	if _expedition == null or _expedition.boss_row < 0 or _map.dimensions == Vector2i.ZERO:
		return ""
	var column := mini(ExpeditionRules.BOSS_ROUTE_COLUMN, _map.dimensions.x - 1)
	var tile := _map.tiles_by_coord.get(Vector2i(column, _expedition.boss_row)) as MapTile
	return tile.id if tile != null else ""


func boss_attack_reason() -> StringName:
	if _phase != Phase.ACTIVE or _expedition == null or _expedition.boss_health <= 0:
		return &"boss_unavailable"
	var target := _boss_tile_id()
	if target.is_empty() or (target != _army_tile and target not in _land_neighbors(_army_tile)):
		return &"boss_out_of_range"
	if _expedition.energy < ExpeditionRules.BOSS_ATTACK_COST:
		return &"insufficient_energy"
	return &""


func shop_reason() -> StringName:
	if _expedition == null or _phase != Phase.ACTIVE or not _map.gateways.has(_tiles[_army_tile].coord):
		return &"not_at_shop"
	if _is_surface(_tiles[_army_tile]):
		return &"not_at_shop"
	return _expedition.shop_reason(_army_tile)


func extraction_reason() -> StringName:
	if _expedition == null or _phase != Phase.ACTIVE:
		return &"wrong_phase"
	if not _expedition.entered_cave or not _is_surface(_tiles[_army_tile]):
		return &"requires_surface_return"
	return &""


func _is_surface(tile: MapTile) -> bool:
	return _map.depth_zone(tile.coord) == MapData.DepthZone.SURFACE if _map.surface_to_depth else tile.id == _settlement


func eligible_starts() -> PackedStringArray:
	return _starts.duplicate() if _phase == Phase.PLACEMENT else PackedStringArray()


func legal_destinations() -> PackedStringArray:
	var destinations := PackedStringArray()
	if _phase == Phase.ACTIVE and _army_size > 0:
		for id: String in _land_neighbors(_army_tile):
			if movement_reason(id) == &"":
				destinations.append(id)
	return destinations


func attack_reason(target: String) -> StringName:
	var reason := _army_target_reason(target)
	if reason != &"":
		return reason
	if _owned.get(target) != RemnantSites.FACTION:
		return &"no_remnant_garrison"
	return &""


func movement_reason(target: String) -> StringName:
	var reason := _army_target_reason(target)
	if reason != &"":
		return reason
	if _owned.get(target) == RemnantSites.FACTION:
		return &"requires_attack"
	if _expedition != null:
		if _expedition.boss_row >= 0 and _tiles[target].coord.y > _expedition.boss_row:
			return &"collapsed_tile"
		if _expedition.energy < _expedition.move_cost(_map.depth_zone(_tiles[target].coord)):
			return &"insufficient_energy"
	return &""


func _army_target_reason(target: String) -> StringName:
	if _phase != Phase.ACTIVE:
		return &"wrong_phase"
	if _expedition == null and _actions == 0:
		return &"no_actions"
	if _army_size == 0:
		return &"no_army"
	if not _tiles.has(target):
		return &"unknown_tile"
	if not _traversable[target]:
		return &"blocked_terrain"
	if not _map.neighbors(_tiles[_army_tile].coord).has(_tiles[target].coord):
		return &"not_adjacent"
	if not _map.land_neighbors(_tiles[_army_tile].coord).has(_tiles[target].coord):
		return &"requires_gateway" if not _map.allows_passage(_tiles[_army_tile].coord, _tiles[target].coord) and _map.surface_to_depth else &"blocked_crossing"
	return &""


func economy_reason(kind: StringName, target: String) -> StringName:
	if _expedition != null:
		return &"unavailable_in_expedition"
	if _phase != Phase.ACTIVE:
		return &"wrong_phase"
	if not _tiles.has(target):
		return &"unknown_tile"
	match kind:
		&"build":
			if EconomyRules.building_for(_tiles[target].terrain_id).is_empty():
				return &"unsupported_building"
			if _owned.get(target) != PLAYER:
				return &"unowned_tile"
			if _buildings.has(target):
				return &"building_exists"
		&"grow_population", &"recruit":
			if target != _settlement:
				return &"requires_settlement"
			if kind == &"recruit":
				if _army_size >= EconomyRules.ARMY_CAP:
					return &"army_full"
				if _army_tile != _settlement:
					return &"army_away"
		_:
			return &"malformed"
	if _actions == 0:
		return &"no_actions"
	var resource: StringName = &"food" if kind == &"grow_population" else &"materials"
	if _resources[resource] < _economy_cost(kind):
		return &"insufficient_food" if resource == &"food" else &"insufficient_materials"
	return &""


func _economy_cost(kind: StringName) -> int:
	match kind:
		&"build":
			return EconomyRules.BUILD_COST
		&"grow_population":
			return EconomyRules.GROW_COST
		_:
			return EconomyRules.RECRUIT_COST


func _income(has_payout: bool) -> Dictionary:
	var settlement_income := EconomyRules.empty_balances()
	var building_income := EconomyRules.empty_balances()
	var sources: Array[Dictionary] = []
	if has_payout:
		settlement_income = EconomyRules.SETTLEMENT_YIELD.duplicate()
		sources.append({"kind": &"settlement", "tile": _settlement, "output": settlement_income.duplicate()})
		var sites: Array[String] = []
		sites.assign(_buildings.keys())
		sites.sort()
		for id: String in sites:
			if _owned.get(id) != PLAYER:
				continue
			var building := _buildings[id]
			var resource: StringName = building.resource
			building_income[resource] += EconomyRules.BUILDING_YIELD
			sources.append({
				"kind": building.id, "tile": id, "output": {resource: EconomyRules.BUILDING_YIELD},
			})
	var totals := EconomyRules.empty_balances()
	for resource: StringName in EconomyRules.RESOURCES:
		totals[resource] = settlement_income[resource] + building_income[resource]
	return {"settlement": settlement_income, "buildings": building_income, "totals": totals, "sources": sources}


func _begin_round(events: Array[Dictionary]) -> void:
	_round += 1
	events.append({"kind": &"round_started", "round": _round})
	if _expedition != null:
		_expedition.begin_round(_round)
		_expedition.sweep(_round, _map.dimensions.y - 1)
		if _expedition.boss_row >= 0 and _tiles[_army_tile].coord.y > _expedition.boss_row:
			_finish_collapse(events)
		return
	_actions = ACTIONS_PER_ROUND
	var income := _income(true)
	for resource: StringName in EconomyRules.RESOURCES:
		_resources[resource] += income.totals[resource]
	events.append({"kind": &"production", "round": _round, "totals": income.totals, "sources": income.sources})


func submit(command: Dictionary) -> CommandResult:
	var kind: Variant = command.get("kind")
	var actor: Variant = command.get("actor")
	var revision: Variant = command.get("revision")
	if not (kind is StringName and actor is StringName and revision is int):
		return _reject(&"malformed")
	if actor != PLAYER:
		return _reject(&"wrong_owner")
	if revision != _revision:
		return _reject(&"stale_revision")

	var events: Array[Dictionary] = []
	match kind:
		&"found", &"move":
			var target: Variant = command.get("tile")
			if not target is String:
				return _reject(&"malformed")
			if kind == &"found":
				if _phase != Phase.PLACEMENT:
					return _reject(&"wrong_phase")
				if not _starts.has(target):
					return _reject(&"ineligible_start")
				_settlement = target
				_army_tile = target
				_phase = Phase.ACTIVE
				if _expedition != null:
					_army_size = 1
					events.append({"kind": &"expedition_started", "tile": target})
				else:
					_owned[target] = PLAYER
					_population = STARTING_POPULATION
					_army_size = STARTING_UNITS
					_resources = EconomyRules.STARTING_RESERVES.duplicate()
					events.append({"kind": &"settlement_founded", "tile": target})
					events.append({"kind": &"army_created", "tile": target, "size": _army_size})
					events.append({"kind": &"tile_claimed", "tile": target})
				_begin_round(events)
			else:
				var reason := movement_reason(target)
				if reason != &"":
					return _reject(reason)
				var origin := _army_tile
				_army_tile = target
				events.append({"kind": &"army_moved", "from": origin, "to": target})
				if _expedition != null:
					_enter_expedition_tile(_tiles[target], events)
				else:
					_actions -= 1
				if _expedition == null and not _owned.has(target):
					_owned[target] = PLAYER
					events.append({"kind": &"tile_claimed", "tile": target})
		&"attack":
			var target: Variant = command.get("tile")
			if not target is String:
				return _reject(&"malformed")
			var reason := attack_reason(target)
			if reason != &"":
				return _reject(reason)
			_attack(target, events)
		&"build", &"grow_population", &"recruit":
			var target: Variant = command.get("tile")
			if not target is String:
				return _reject(&"malformed")
			var reason := economy_reason(kind, target)
			if reason != &"":
				return _reject(reason)
			var resource: StringName = &"food" if kind == &"grow_population" else &"materials"
			_resources[resource] -= _economy_cost(kind)
			_actions -= 1
			match kind:
				&"build":
					var building := EconomyRules.building_for(_tiles[target].terrain_id)
					_buildings[target] = building
					events.append({"kind": &"building_completed", "tile": target, "building": building.id})
				&"grow_population":
					_population += 1
					events.append({"kind": &"population_grew", "population": _population})
				&"recruit":
					_army_size += 1
					events.append({"kind": &"soldier_recruited", "army_size": _army_size})
		&"buy_equipment":
			var reason := shop_reason()
			if reason != &"":
				return _reject(reason)
			events.append(_expedition.buy_equipment(_army_tile))
		&"attack_boss":
			var reason := boss_attack_reason()
			if reason != &"":
				return _reject(reason)
			events.append(_expedition.attack_boss())
			if _expedition.outcome == &"boss_defeated":
				_phase = Phase.FINISHED
		&"extract":
			var reason := extraction_reason()
			if reason != &"":
				return _reject(reason)
			_expedition.extracted = true
			_expedition.outcome = &"extracted"
			_phase = Phase.FINISHED
			events.append({"kind": &"expedition_extracted", "score": _expedition.treasure_score()})
		&"end_turn":
			if _phase != Phase.ACTIVE:
				return _reject(&"wrong_phase")
			if _expedition != null and _round >= ExpeditionRules.DEADLINE_ROUND:
				_finish_collapse(events)
			elif _expedition == null and _round == ROUND_LIMIT:
				_phase = Phase.FINISHED
				_actions = 0
				events.append({"kind": &"run_finished", "round": _round})
			else:
				_begin_round(events)
		_:
			return _reject(&"malformed")
	_revision += 1
	return CommandResult.new(true, &"", events, _revision)


func _finish_collapse(events: Array[Dictionary]) -> void:
	_expedition.outcome = &"cave_wins"
	_phase = Phase.FINISHED
	events.append({"kind": &"cave_collapsed"})


func _enter_expedition_tile(tile: MapTile, events: Array[Dictionary]) -> void:
	_expedition.energy -= _expedition.move_cost(_map.depth_zone(tile.coord))
	if not _is_surface(tile):
		_expedition.entered_cave = true
	if tile.terrain_id == &"ruins":
		var discovery := _expedition.discover(tile.id)
		if not discovery.is_empty():
			events.append(discovery)


func _attack(target: String, events: Array[Dictionary]) -> void:
	var site := _remnants[target]
	var attacker_die := _combat_rng.randi_range(1, 6)
	var defender_die := _combat_rng.randi_range(1, 6)
	var attacker_strength := attacker_die + _army_size
	var defender_strength: int = defender_die + site.garrison + int(site.kind == &"stronghold")
	var won := attacker_strength > defender_strength
	_actions -= 1
	events.append({"kind": &"combat_resolved", "tile": target, "won": won,
		"attacker_die": attacker_die, "defender_die": defender_die,
		"attacker_strength": attacker_strength, "defender_strength": defender_strength})
	if won:
		# Static garrisons have no retreat destination in the solo sandbox.
		site.garrison = 0
		_owned[target] = PLAYER
		events.append({"kind": &"army_moved", "from": _army_tile, "to": target})
		_army_tile = target
		events.append({"kind": &"tile_claimed", "tile": target})
	else:
		_army_size -= 1
		if _army_size == 0:
			_army_tile = _settlement


func _reject(reason: StringName) -> CommandResult:
	return CommandResult.new(false, reason, [], _revision)


func _find_starts() -> PackedStringArray:
	if _map.surface_to_depth:
		var starts := PackedStringArray()
		for tile: MapTile in _map.tiles:
			if _map.depth_zone(tile.coord) == MapData.DepthZone.SURFACE and _traversable[tile.id]:
				starts.append(tile.id)
		starts.sort()
		return starts
	if _map.cave != null:
		var starts := PackedStringArray()
		var reachable := _map.cave.reachable_from(_map.cave.landmarks[2], _map)
		for tile: MapTile in _map.tiles:
			if (_map.cave.regions[tile.coord] == 0 and tile.terrain_id in [&"farmland", &"orchard"]
					and _map.land_neighbors(tile.coord).size() >= 2
					and reachable.has(tile.coord)):
				starts.append(tile.id)
		starts.sort()
		return starts
	var ordered: Array[String] = []
	ordered.assign(_tiles.keys())
	ordered.sort()
	var seen: Dictionary[String, bool] = {}
	var largest: Array[String] = []
	# Sorted origins make the region with the smallest tile ID win a size tie.
	for id: String in ordered:
		if seen.has(id) or not _traversable[id]:
			continue
		var region: Array[String] = [id]
		seen[id] = true
		var index := 0
		while index < region.size():
			for neighbor: String in _land_neighbors(region[index]):
				if not seen.has(neighbor):
					seen[neighbor] = true
					region.append(neighbor)
			index += 1
		if region.size() > largest.size():
			largest = region
	largest.sort()
	var starts := PackedStringArray()
	for id: String in largest:
		var terrain := _tiles[id].terrain_id
		var minimum_neighbors := 2
		if _map.dimensions != Vector2i.ZERO:
			minimum_neighbors = mini(2, _map.neighbors(_tiles[id].coord).size())
		if (terrain == &"farmland" or terrain == &"orchard") and _land_neighbors(id).size() >= minimum_neighbors:
			starts.append(id)
	return starts


func _land_neighbors(id: String) -> PackedStringArray:
	var result := PackedStringArray()
	for coord: Vector2i in _map.land_neighbors(_tiles[id].coord):
		result.append(_map.tiles_by_coord[coord].id)
	return result
