extends CanvasLayer
class_name MapHud

signal generate_requested(seed: int, radius: int, dimensions: Vector2i, square: bool)
signal camera_reset_requested
signal found_requested
signal extract_requested
signal equipment_purchase_requested
signal boss_attack_requested
signal army_selection_requested
signal end_turn_requested
signal restart_requested
signal reset_confirmed
signal reset_canceled
signal economy_requested(kind: StringName)
signal tile_card_closed

const MAX_SEED: int = 2147483647

@onready var _command_bar: PanelContainer = %CommandBar
@onready var _treasury: VBoxContainer = %Treasury
@onready var _economy_title: Label = %EconomyTitle
@onready var _hud_panel: PanelContainer = %HudPanel
@onready var _seed_section: VBoxContainer = %SeedSection
@onready var _seed_toggle: Button = %SeedToggle
@onready var _close_tile: Button = %CloseTileButton
@onready var _inspector_panel: PanelContainer = %InspectorPanel
@onready var _square_tiles: CheckButton = %SquareTiles
@onready var _width: LineEdit = %Width
@onready var _length: LineEdit = %Length
@onready var _dimensions: Control = %Dimensions
@onready var _tile_count: OptionButton = %TileCount
@onready var _seed_input: LineEdit = %SeedInput
@onready var _generate_button: Button = %GenerateButton
@onready var _random_seed_button: Button = %RandomSeedButton
@onready var _reset_camera_button: Button = %ResetCameraButton
@onready var _seed_error: Label = %SeedError
@onready var _map_info: Label = %MapInfo
@onready var _tile_details: Label = %TileDetails

@onready var _run_status: Label = %RunStatus
@onready var _run_hint: Label = %RunHint
@onready var _expedition_panel: PanelContainer = %ExpeditionPanel
@onready var _energy_dial: EnergyDial = %EnergyDial
@onready var _equipment_cards: Button = %EquipmentCards
@onready var _treasure_toggle: Button = %TreasureToggle
@onready var _buy_equipment: Button = %BuyEquipment
var card_desk := ExpeditionCardDesk.new()
var _character_hand: Array[Dictionary] = []
var _equipment_hand: Array[Dictionary] = []
var _treasure_hand: Array[Dictionary] = []
var _expedition_styled := false
@onready var _character_card: Button = %CharacterCard
@onready var _boss_attack: Button = %BossAttackButton
@onready var _extract: Button = %ExtractButton
@onready var _found: Button = %FoundButton
@onready var _select_army: Button = %SelectArmyButton
@onready var _end_turn: Button = %EndTurnButton
@onready var _restart: Button = %RestartButton
@onready var _confirm: ConfirmationDialog = %ConfirmReset

@onready var _economy: PanelContainer = %EconomyPanel
@onready var _reserves: Label = %Reserves
@onready var _income: Label = %IncomeBreakdown
@onready var _notice: Label = %ProductionNotice
@onready var _income_timer: Timer = %IncomeTimer
@onready var _action_cards: HBoxContainer = %ActionCards
@onready var _turn_info: Label = %TurnInfo
@onready var _build: Button = %BuildButton
@onready var _grow: Button = %GrowButton
@onready var _recruit: Button = %RecruitButton
@onready var _build_info: Label = %BuildInfo
@onready var _grow_info: Label = %GrowInfo
@onready var _recruit_info: Label = %RecruitInfo

var _tile_count_enabled: bool = true
var _seed_rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_square_tiles.toggled.connect(func(_pressed: bool) -> void: _show_dimension_inputs())
	_tile_count.item_selected.connect(func(_index: int) -> void: _show_dimension_inputs())
	_tile_count.add_item("Custom width × length", 0)
	for radius: int in MapGenerator.MAP_RADII:
		_tile_count.add_item("%d tiles" % HexCoordinates.coordinates(radius).size(), radius)
	_seed_rng.randomize()
	_generate_button.pressed.connect(_on_generate_pressed)
	_random_seed_button.pressed.connect(_on_random_seed_pressed)
	_reset_camera_button.pressed.connect(_on_reset_camera_pressed)
	_seed_input.text_submitted.connect(_on_seed_submitted)
	_seed_input.caret_column = _seed_input.text.length()

	_boss_attack.pressed.connect(func() -> void: boss_attack_requested.emit())
	_extract.pressed.connect(func() -> void: extract_requested.emit())
	$HudRoot.add_child(card_desk)
	_treasure_toggle.pressed.connect(func() -> void: card_desk.show_cards(_treasure_hand, false))
	_equipment_cards.pressed.connect(func() -> void: card_desk.show_cards(_equipment_hand, false))
	_character_card.pressed.connect(func() -> void: card_desk.show_cards(_character_hand, false))
	_buy_equipment.pressed.connect(func() -> void: equipment_purchase_requested.emit())
	_found.pressed.connect(func() -> void: found_requested.emit())
	_select_army.pressed.connect(func() -> void: army_selection_requested.emit())
	_end_turn.pressed.connect(func() -> void: end_turn_requested.emit())
	_restart.pressed.connect(func() -> void: restart_requested.emit())
	_confirm.confirmed.connect(func() -> void: reset_confirmed.emit())
	_confirm.canceled.connect(func() -> void: reset_canceled.emit())

	_build.pressed.connect(func() -> void: economy_requested.emit(&"build"))
	_grow.pressed.connect(func() -> void: economy_requested.emit(&"grow_population"))
	_recruit.pressed.connect(func() -> void: economy_requested.emit(&"recruit"))
	_income_timer.timeout.connect(_hide_production_notice)
	_seed_toggle.toggled.connect(_set_seed_visible)
	_close_tile.pressed.connect(func() -> void: tile_card_closed.emit())


func _set_seed_visible(shown: bool) -> void:
	_seed_section.visible = shown
	_seed_toggle.text = "^" if shown else "v"
	_seed_toggle.tooltip_text = "Hide world seed" if shown else "Show world seed"
	_fit_map_controls.call_deferred()


func _fit_map_controls() -> void:
	_hud_panel.size.y = _hud_panel.get_combined_minimum_size().y


func show_production(events: Array[Dictionary]) -> void:
	for event: Dictionary in events:
		if event.kind == &"production":
			_notice.text = "Round %d income: %s" % [event.round, _yield_text(event.totals)]
			_notice.show()
			_income_timer.start()
			_fit_economy.call_deferred()


func _hide_production_notice() -> void:
	_notice.hide()
	_fit_economy.call_deferred()


func _fit_economy() -> void:
	_economy.size.y = _economy.get_combined_minimum_size().y


func show_economy(state: Dictionary, tile: MapTile, reasons: Dictionary, locked: bool) -> void:
	_economy.visible = state.phase != GameSession.Phase.PLACEMENT and not state.get("expedition", false)
	_treasury.visible = _economy.visible
	var active: bool = state.phase == GameSession.Phase.ACTIVE
	if not active:
		_notice.hide()
		_income_timer.stop()
	if not _economy.visible:
		_show_action_card(_build, false)
		_show_action_card(_grow, false)
		_show_action_card(_recruit, false)
		return

	var reserves: Dictionary = state.resources
	_reserves.text = "Food %d   ·   Materials %d   ·   Knowledge %d" % [reserves.food, reserves.materials, reserves.knowledge]
	_economy_title.text = "PRODUCTION" if active else "RUN SUMMARY"
	var production: Dictionary = state.production
	if active and state.round < GameSession.ROUND_LIMIT:
		_income.text = "Next round: %s\nSettlement: %s\nBuildings: %s" % [
			_yield_text(production.totals), _yield_text(production.settlement), _yield_text(production.buildings),
		]
	else:
		_income.text = "Final reserves" if not active else "Final round"
	var building := EconomyRules.building_for(tile.terrain_id) if tile != null else {}
	var show_build: bool = active and not building.is_empty()
	var show_settlement: bool = active and tile != null and tile.id == state.settlement
	_show_action_card(_build, show_build)
	_build_info.visible = show_build
	if show_build:
		var reason: StringName = reasons.build
		_build.disabled = locked or reason != &""
		_build.text = "%s" % building.name if reason == &"building_exists" else "Build %s" % building.name
		_build_info.text = _option_text(
			"%d Materials · 1 action · +%d %s/round" % [
				EconomyRules.BUILD_COST, EconomyRules.BUILDING_YIELD, String(building.resource).capitalize(),
			], &"build", reason, locked)
	_show_action_card(_grow, show_settlement)
	_grow_info.visible = show_settlement
	_show_action_card(_recruit, show_settlement)
	_recruit_info.visible = show_settlement
	if show_settlement:
		var grow_reason: StringName = reasons.grow_population
		var recruit_reason: StringName = reasons.recruit
		_grow.disabled = locked or grow_reason != &""
		_recruit.disabled = locked or recruit_reason != &""
		_recruit.text = "Recruit (%d / %d)" % [state.army_size, EconomyRules.ARMY_CAP]
		_grow_info.text = _option_text("%d Food · 1 action" % EconomyRules.GROW_COST, &"grow_population", grow_reason, locked)
		_recruit_info.text = _option_text("%d Materials · 1 action" % EconomyRules.RECRUIT_COST, &"recruit", recruit_reason, locked)
	_fit_economy.call_deferred()


static func economy_message(reason: StringName, kind: StringName) -> String:
	match reason:
		&"unowned_tile":
			return "Tile not owned."
		&"building_exists":
			return "Already built."
		&"army_away":
			return "Army must be at the settlement."
		&"army_full":
			return "Army is at its unit cap."
		&"requires_settlement":
			return "Select the settlement."
		&"unsupported_building":
			return "This terrain has no building option."
		&"insufficient_food":
			return "Requires %d Food." % EconomyRules.GROW_COST
		&"insufficient_materials":
			return "Requires %d Materials." % (EconomyRules.BUILD_COST if kind == &"build" else EconomyRules.RECRUIT_COST)
		&"no_actions":
			return "No actions left."
	return ""


func _option_text(price: String, kind: StringName, reason: StringName, locked: bool) -> String:
	var message := "Army moving…" if locked else economy_message(reason, kind)
	return price if message.is_empty() else price + "\n" + message


func _yield_text(amount: Dictionary) -> String:
	var parts := PackedStringArray()
	for resource: StringName in EconomyRules.RESOURCES:
		if amount[resource] > 0:
			parts.append("+%d %s" % [amount[resource], String(resource).capitalize()])
	return "None" if parts.is_empty() else " · ".join(parts)


func confirm_reset(message: String) -> void:
	_confirm.dialog_text = message
	_confirm.popup_centered()


func show_run(state: Dictionary, can_found: bool, inspecting_army: bool, locked: bool, hint: String) -> void:
	var phase: int = state.phase
	var expedition: bool = state.get("expedition", false)
	var shop: StringName = state.get("shop_reason", &"not_at_shop")
	_buy_equipment.visible = expedition and shop != &"not_at_shop"
	_buy_equipment.disabled = locked or shop != &""
	match shop:
		&"needs_treasure":
			_buy_equipment.text = "Buy Gear · 1 Treasure"
		&"shop_used", &"shop_empty":
			_buy_equipment.text = "Sold Out"
		_:
			_buy_equipment.text = "Buy Gear · 1 Treasure"
	_found.text = "Begin Expedition" if expedition else "Found Settlement"
	_extract.visible = expedition and state.get("can_extract", false)
	_extract.disabled = locked
	_boss_attack.visible = expedition and state.get("can_attack_boss", false)
	_boss_attack.disabled = locked
	_boss_attack.text = "Attack Boss · %d Energy" % ExpeditionRules.BOSS_ATTACK_COST
	_found.visible = phase == GameSession.Phase.PLACEMENT
	_found.disabled = not can_found or locked
	_show_action_card(_select_army, not expedition and inspecting_army and phase == GameSession.Phase.ACTIVE)
	_select_army.disabled = locked
	_show_action_card(_end_turn, phase == GameSession.Phase.ACTIVE)
	_end_turn.disabled = locked
	_end_turn.modulate = Color("ffdea0") if state.actions == 0 else Color.WHITE
	_turn_info.text = "No actions left" if state.actions == 0 else "%d actions left" % state.actions
	_restart.visible = phase != GameSession.Phase.PLACEMENT
	_restart.disabled = locked
	_generate_button.disabled = locked
	_square_tiles.disabled = locked or not _tile_count_enabled
	_width.editable = not locked
	_length.editable = not locked
	_tile_count.disabled = locked or not _tile_count_enabled
	_run_hint.text = hint
	_fit_map_controls.call_deferred()
	if expedition:
		match phase:
			GameSession.Phase.PLACEMENT:
				_run_status.text = "Choose an expedition start"
			GameSession.Phase.ACTIVE:
				var boss_status := "Boss arrives round %d" % ExpeditionRules.BOSS_ARRIVAL_ROUND
				if state.boss_health > 0:
					boss_status = "Boss approaching · %d HP" % state.boss_health
				_run_status.text = "Round %d / %d   ·   %s" % [state.round, ExpeditionRules.DEADLINE_ROUND, boss_status]
				_end_turn.modulate = Color("ffdea0") if state.energy == 0 else Color.WHITE
				_turn_info.text = "+%d Energy next round" % ExpeditionRules.ENERGY_PER_ROUND
			GameSession.Phase.FINISHED:
				match state.outcome:
					&"boss_defeated":
						_run_status.text = "Boss defeated   ·   Treasure score %d" % state.treasure_score
					&"extracted":
						_run_status.text = "Expedition extracted   ·   Treasure score %d" % state.treasure_score
					_:
						_run_status.text = "Dungeon collapsed   ·   The cave wins"
		return
	match phase:
		GameSession.Phase.PLACEMENT:
			_run_status.text = "Found a civilization"
		GameSession.Phase.ACTIVE:
			_run_status.text = "Round %d / %d   ·   Actions %d / %d\nPopulation %d   ·   Territory %d" % [
				state.round, GameSession.ROUND_LIMIT, state.actions, GameSession.ACTIONS_PER_ROUND,
				state.population, state.ownership.values().count(GameSession.PLAYER),
			]
		GameSession.Phase.FINISHED:
			_run_status.text = "Exploration complete\n%d rounds · %d territories · Population %d\nArmy %d / %d · Buildings %d" % [
				state.round, state.ownership.values().count(GameSession.PLAYER), state.population, state.army_size, EconomyRules.ARMY_CAP, state.buildings.size(),
			]


func show_expedition_cards(state: Dictionary, treasure: Array[Dictionary]) -> void:
	if state.has("expedition") and not _expedition_styled:
		_style_expedition()
	var active: bool = state.has("expedition") and state.phase != GameSession.Phase.PLACEMENT
	_expedition_panel.visible = active
	if not active:
		card_desk.close()
		return
	_energy_dial.show_energy(state.energy, state.energy_cap)
	var character: Dictionary = state.character
	_character_hand = [_character_face(character)]
	_character_card.text = character.name
	_character_card.tooltip_text = character.perk
	_equipment_hand.clear()
	for name: String in state.equipment:
		_equipment_hand.append(_equipment_face(name))
	_equipment_cards.text = "Equipment (%d)" % _equipment_hand.size()
	_equipment_cards.disabled = _equipment_hand.is_empty()
	_treasure_hand = treasure
	_treasure_toggle.text = "Private Treasure (%d)" % treasure.size()
	_treasure_toggle.disabled = treasure.is_empty()


func reveal_character(character: Dictionary) -> void:
	var face := _character_face(character)
	face["source"] = "Character"
	face["remaining"] = ExpeditionRules.CHARACTERS.size() - 1
	card_desk.show_cards([face], true)


func reveal_equipment(name: String, remaining: int) -> void:
	card_desk.show_cards([_draw_face(_equipment_face(name), "Equipment", remaining)], true)


func reveal_discovery(event: Dictionary, treasure: Dictionary) -> void:
	var kind: StringName = event.outcome
	var face := {"kind": &"discovery", "name": "Empty Ruin", "art": &"empty", "perk": "Nothing was found here."}
	var faces: Array[Dictionary] = [face]
	match kind:
		&"treasure":
			face.merge({"name": "A Hidden Cache", "art": &"gem", "perk": "Draw from the Treasure deck."}, true)
			if not treasure.is_empty():
				faces.append(_draw_face(treasure, "Treasure", int(event.get("reward_remaining", 0))))
		&"equipment":
			face.merge({"name": "Abandoned Gear", "art": &"lantern", "perk": "Draw from the Equipment deck."}, true)
			faces.append(_draw_face(_equipment_face(event.equipment), "Equipment", int(event.reward_remaining)))
		&"monster":
			face.merge({"name": "Cave Ambush", "art": &"monster",
				"perk": "Rolled %d. Lost %d Energy." % [event.roll, event.energy_lost]}, true)
	face["source"] = "Discovery"
	face["remaining"] = int(event.get("discovery_remaining", 0))
	card_desk.show_cards(faces, true)


func _draw_face(card: Dictionary, source: String, remaining: int) -> Dictionary:
	var face := card.duplicate()
	face["source"] = source
	face["remaining"] = remaining
	return face


func _character_face(character: Dictionary) -> Dictionary:
	return {"kind": &"character", "name": character.name, "art": StringName(character.name), "perk": character.perk}


func _equipment_face(name: String) -> Dictionary:
	var card := ExpeditionRules.equipment_card(name).duplicate()
	card["kind"] = &"equipment"
	return card


func _style_expedition() -> void:
	_expedition_styled = true
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color("241d19")
	panel.border_color = Color("785c40")
	panel.set_border_width_all(1)
	panel.content_margin_left = 10
	panel.content_margin_right = 10
	panel.content_margin_top = 7
	panel.content_margin_bottom = 7
	for item: PanelContainer in [_command_bar, _hud_panel, _inspector_panel, _expedition_panel]:
		item.add_theme_stylebox_override("panel", panel)
	(_end_turn.get_parent().get_parent() as PanelContainer).add_theme_stylebox_override("panel", panel)
	var serif := SystemFont.new()
	serif.font_names = PackedStringArray(["Georgia", "Times New Roman"])
	for button: Button in [_found, _extract, _boss_attack, _buy_equipment, _character_card,
			_equipment_cards, _treasure_toggle, _end_turn]:
		button.add_theme_font_override("font", serif)
		var normal := panel.duplicate() as StyleBoxFlat
		normal.bg_color = Color("382c22")
		if button in [_found, _extract]:
			normal.bg_color = Color("c59d62")
		var hover := normal.duplicate() as StyleBoxFlat
		hover.bg_color = normal.bg_color.lightened(0.16)
		button.add_theme_stylebox_override("normal", normal)
		button.add_theme_stylebox_override("hover", hover)
		button.add_theme_stylebox_override("pressed", normal)
	_command_bar.offset_bottom = 62.0
	_hud_panel.offset_top = 73.0
	_hud_panel.offset_right = 222.0
	($HudRoot/HudPanel/Content/SeedHeader/Title as Label).text = "EXPEDITION MAP"
	_seed_toggle.set_pressed_no_signal(false)
	_set_seed_visible(false)
	($HudRoot/HudPanel/Content/SeedSection/ActionRow/RandomSeedButton as Button).text = "Roll Seed"
	_run_status.add_theme_color_override("font_color", Color("e4cda3"))


func _show_dimension_inputs() -> void:
	_tile_count.visible = _tile_count_enabled and not _square_tiles.button_pressed
	_square_tiles.visible = _tile_count_enabled
	_dimensions.visible = _tile_count_enabled and (_square_tiles.button_pressed or _tile_count.get_selected_id() == 0)
	_fit_map_controls.call_deferred()


func set_tile_count_enabled(enabled: bool) -> void:
	_tile_count_enabled = enabled
	_show_dimension_inputs()


func show_map(map: MapData) -> void:
	_square_tiles.set_pressed_no_signal(map.square_tiles)
	_tile_count.select(_tile_count.get_item_index(0 if map.dimensions != Vector2i.ZERO else map.radius))
	_show_dimension_inputs()
	if map.dimensions != Vector2i.ZERO:
		_width.text = str(map.dimensions.x)
		_length.text = str(map.dimensions.y)
	_seed_input.text = str(map.seed)
	_seed_error.visible = false
	_map_info.text = "Seed %d  ·  Generator v%d" % [map.seed, map.generator_version]
	if map.generator_version == ExpeditionRules.BOARD_VERSION:
		_map_info.text = "%d × %d cave · Fixed entrances" % [map.dimensions.x, map.dimensions.y]
		_generate_button.tooltip_text = "Use the entered seed, or generate a new layout if the seed is unchanged."
		return
	_generate_button.tooltip_text = ""
	var counts := map.terrain_counts
	_map_info.text += "\nFarmland %d · Orchard %d · Quarries %d\nResearch %d · Ruins %d · Mountain %d\nLake tiles %d" % [
		counts[&"farmland"], counts[&"orchard"], counts[&"mineral_deposit"],
		counts[&"research_site"], counts[&"ruins"], counts[&"mountain"], counts[&"lake"],
	]


func show_tile(tile: MapTile, state: Dictionary = {}, cave: CaveLayout = null) -> void:
	if tile == null:
		_inspector_panel.hide()
		_tile_details.text = "No tile selected.\nClick a tile to inspect it."
		return

	var definition: TerrainDefinition = TerrainRegistry.get_definition(tile.terrain_id)
	if definition == null:
		_tile_details.text = "Coordinates: (%d, %d)\nUnknown terrain: %s" % [tile.coord.x, tile.coord.y, str(tile.terrain_id)]
		return

	var resource_category: String = definition.resource_category
	if resource_category.is_empty():
		resource_category = "None"
	var traversable_text: String = "Yes" if definition.traversable else "No"
	_tile_details.text = "Coordinates: (%d, %d)\nTerrain: %s%s\nTraversable: %s\nElevation: %.2f" % [
		tile.coord.x,
		tile.coord.y,
		definition.display_name,
		"" if state.get("expedition", false) else "\nPotential resource: " + resource_category,
		traversable_text,
		tile.surface.center_height,
	]
	if state.has("depth_zone"):
		var depth_names := ["Surface", "Entrance Zone", "Twilight Zone", "Deep Zone"]
		_tile_details.text += "\nZone: %s" % depth_names[state.depth_zone]
	if state.get("expedition", false) and tile.terrain_id == &"ruins":
		_tile_details.text += "\nPoint of interest · " + ("Explored" if state.searched_sites.has(tile.id) else "Draws a card on entry")
	if state.get("cave_entrance", false):
		_tile_details.text += "\nCave Entrance · Surface passage"
	elif state.get("gateway", false):
		_tile_details.text += "\nProspector’s Gateway\nPassage between cave zones"
	if cave != null:
		var region_names := ["Entrance", "Inner Cavern", "Depths"]
		_tile_details.text += "\nRegion: " + region_names[cave.regions[tile.coord]]

	if not state.is_empty():
		if state.ownership.get(tile.id) == RemnantSites.FACTION:
			_tile_details.text += "\nControlled by Remnants"
		elif state.ownership.has(tile.id):
			_tile_details.text += "\nControlled by Blue"
		var site: Dictionary = state.get("remnants", {}).get(tile.id, {})
		if not site.is_empty():
			var title := "Remnant Stronghold" if site.kind == &"stronghold" else "Remnant Outpost"
			_tile_details.text += "\n%s · %d defenders" % [title, site.garrison]
		if state.settlement == tile.id:
			_tile_details.text += "\nStarting Camp" if state.get("expedition", false) else " · Settlement"
		if state.army_tile == tile.id and state.army_size > 0:
			_tile_details.text += "\nExpedition party" if state.get("expedition", false) else "\nArmy: %d units (%d max)" % [state.army_size, EconomyRules.ARMY_CAP]


func _show_action_card(button: Button, shown: bool) -> void:
	button.visible = shown
	var card := button.get_parent().get_parent() as Control
	card.visible = shown


func position_tile_card(anchor: Vector2, nearby: PackedVector2Array) -> void:
	var viewport := get_viewport().get_visible_rect()
	if not viewport.has_point(anchor):
		_inspector_panel.hide()
		return

	_inspector_panel.show()
	_inspector_panel.size = Vector2(258.0, _inspector_panel.get_combined_minimum_size().y)
	var card_size := _inspector_panel.size
	var top := _command_bar.get_global_rect().end.y + 10.0
	var minimum := Vector2(viewport.position.x + 12.0, top)
	var maximum := (viewport.end - card_size - Vector2(12.0, 12.0)).max(minimum)
	var candidates: Array[Vector2] = []
	for gap: float in [84.0, 127.0, 167.0]:
		for vertical_offset: float in [-card_size.y * 0.43, 20.0, -card_size.y - 20.0]:
			candidates.append(anchor + Vector2(gap, vertical_offset))
			candidates.append(anchor + Vector2(-gap - card_size.x, vertical_offset))
		candidates.append_array([
			anchor + Vector2(-card_size.x * 0.5, gap),
			anchor + Vector2(-card_size.x * 0.5, -gap - card_size.y),
		])
	var best := INF
	var placement := minimum
	for candidate: Vector2 in candidates:
		var position := candidate.clamp(minimum, maximum)
		var rect := Rect2(position, card_size)
		var score := position.distance_to(candidate) + candidate.distance_to(anchor) * 0.2
		score += rect.intersection(_hud_panel.get_global_rect()).get_area()
		if _economy.visible:
			score += rect.intersection(_economy.get_global_rect()).get_area()
		if _expedition_panel.visible:
			score += rect.intersection(_expedition_panel.get_global_rect()).get_area()
		for card: Control in _action_cards.get_children():
			if card.visible:
				score += rect.intersection(card.get_global_rect()).get_area()
		if rect.grow(9.0).has_point(anchor):
			score += 150_000.0
		for point: Vector2 in nearby:
			if rect.grow(8.0).has_point(point):
				score += 25_000.0
		if score < best:
			best = score
			placement = position
	_inspector_panel.global_position = placement.round()


func blocks_board_at(screen_position: Vector2) -> bool:
	if card_desk.visible:
		return true
	if _command_bar.get_global_rect().has_point(screen_position):
		return true
	if _hud_panel.is_visible_in_tree() and _hud_panel.get_global_rect().has_point(screen_position):
		return true
	if _inspector_panel.is_visible_in_tree() and _inspector_panel.get_global_rect().has_point(screen_position):
		return true
	if _economy.is_visible_in_tree() and _economy.get_global_rect().has_point(screen_position):
		return true
	if _expedition_panel.is_visible_in_tree() and _expedition_panel.get_global_rect().has_point(screen_position):
		return true
	for card: Control in _action_cards.get_children():
		if card.is_visible_in_tree() and card.get_global_rect().has_point(screen_position):
			return true
	return false


func _on_generate_pressed() -> void:
	var parsed_seed: int = _parse_seed(_seed_input.text)
	if parsed_seed < 0:
		_seed_error.text = "Enter a seed from 0 to 2,147,483,647."
		_seed_error.visible = true
		_seed_input.grab_focus()
		_seed_input.select_all()
		return

	_seed_error.visible = false
	var dimensions := Vector2i.ZERO
	var radius := _tile_count.get_selected_id()
	if _dimensions.visible:
		var width := _parse_seed(_width.text)
		var length := _parse_seed(_length.text)
		if not MapGenerator.valid_dimensions(width, length):
			_seed_error.text = "Enter positive whole numbers for width and length, up to %d tiles total." % MapGenerator.MAX_TILES
			_seed_error.show()
			return
		dimensions = Vector2i(width, length)
		radius = HexCoordinates.BOARD_RADIUS
	generate_requested.emit(parsed_seed, radius, dimensions, _square_tiles.button_pressed)


func _on_seed_submitted(_submitted_text: String) -> void:
	_on_generate_pressed()


func _on_random_seed_pressed() -> void:
	_seed_input.text = str(_seed_rng.randi_range(0, MAX_SEED))
	_seed_input.caret_column = _seed_input.text.length()
	_seed_error.visible = false


func _on_reset_camera_pressed() -> void:
	camera_reset_requested.emit()


func _parse_seed(seed_text: String) -> int:
	var digits: String = seed_text.strip_edges()
	if digits.is_empty():
		return -1

	var significant_start: int = digits.length()
	for index: int in range(digits.length()):
		var character_code: int = digits.unicode_at(index)
		if character_code < 48 or character_code > 57:
			return -1
		if significant_start == digits.length() and character_code != 48:
			significant_start = index

	if significant_start == digits.length():
		return 0
	if digits.length() - significant_start > 10:
		return -1

	var parsed_seed: int = int(digits.substr(significant_start))
	if parsed_seed > MAX_SEED:
		return -1
	return parsed_seed
