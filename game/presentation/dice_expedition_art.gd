extends RefCounted
## Original voxel-style expedition pieces. The board positions each model by its ground contact.

const WOOD := Color("604031")
const END_GRAIN := Color("bc8051")
const IRON := Color("3d4151")
const STONE := Color("726579")
const BRASS := Color("f0be70")
const EMBER := Color("ff9b52")
const LAMP := Color("fff1ba")
const ORE := Color("b99afa")
const MOSS := Color("7de5bd")
const CLOTH := Color("34394b")
const LEATHER := Color("8f593b")
const SKIN := [Color("cb8c62"), Color("e6b289"), Color("9b5c49"), Color("c88e68"), Color("f0bf96")]
const Monsters := preload("res://game/presentation/dice_expedition_monsters.gd")
const TerrainArt := preload("res://game/presentation/dice_expedition_terrain.gd")

static var _materials: Dictionary[Vector2i, StandardMaterial3D] = {}
static var _model_cache: Dictionary[String, Dictionary] = {}
static var _cube := BoxMesh.new()
static var _prism := _make_prism()


static func prospector(seat: int, color: Color) -> Node3D:
	var model := Node3D.new()
	model.name = "Prospector%d" % (seat + 1)
	_box(model, Vector3(0, 0.024, 0), Vector3(0.29, 0.048, 0.28), CLOTH)
	_box(model, Vector3(0, 0.052, 0), Vector3(0.26, 0.021, 0.25), color)
	for side: float in [-1.0, 1.0]:
		_box(model, Vector3(side * 0.061, 0.102, -0.014), Vector3(0.090, 0.080, 0.124), LEATHER)
		_box(model, Vector3(side * 0.122, 0.243, 0), Vector3(0.070, 0.122, 0.085), color.darkened(0.24))
		_box(model, Vector3(side * 0.122, 0.164, -0.009), Vector3(0.058, 0.045, 0.062), SKIN[seat])
	_box(model, Vector3(0, 0.209, 0), Vector3(0.174, 0.160, 0.132), color)
	_box(model, Vector3(0, 0.155, -0.070), Vector3(0.177, 0.032, 0.018), CLOTH)
	_box(model, Vector3(0, 0.155, -0.082), Vector3(0.042, 0.027, 0.015), BRASS)
	_box(model, Vector3(0, 0.225, 0.089), Vector3(0.144, 0.133, 0.085), LEATHER)
	_box(model, Vector3(0, 0.293, 0.099), Vector3(0.165, 0.042, 0.065), IRON)
	_box(model, Vector3(0, 0.352, 0), Vector3(0.177, 0.144, 0.155), SKIN[seat])
	for side: float in [-1.0, 1.0]:
		_box(model, Vector3(side * 0.039, 0.361, -0.082), Vector3(0.020, 0.024, 0.013), CLOTH)
	var brims: Array[Vector2] = [
		Vector2(0.22, 0.22), Vector2(0.29, 0.24), Vector2(0.18, 0.18),
		Vector2(0.22, 0.27), Vector2(0.25, 0.18),
	]
	var crowns: Array[float] = [0.074, 0.049, 0.121, 0.091, 0.058]
	_box(model, Vector3(0, 0.424, -0.016), Vector3(brims[seat].x, 0.029, brims[seat].y), color.darkened(0.24))
	_box(model, Vector3(0, 0.436 + crowns[seat] * 0.5, 0), Vector3(0.165, crowns[seat], 0.158), color)
	_box(model, Vector3(0, 0.442, -0.102), Vector3(0.052, 0.038, 0.036), IRON)
	_box(model, Vector3(0, 0.442, -0.122), Vector3(0.029, 0.024, 0.014), LAMP, true)
	return _batch_model(model)


static func boss() -> Node3D:
	var model := Node3D.new()
	model.name = "Boss"
	var basalt := Color("403448")
	var armor := Color("794355")
	_box(model, Vector3(0, 0.39, 0.035), Vector3(0.50, 0.47, 0.34), basalt)
	_box(model, Vector3(0, 0.42, -0.156), Vector3(0.36, 0.25, 0.08), armor)
	_box(model, Vector3(0, 0.44, -0.208), Vector3(0.12, 0.12, 0.032), EMBER, true)
	_box(model, Vector3(0, 0.72, -0.067), Vector3(0.33, 0.24, 0.26), basalt)
	_box(model, Vector3(0, 0.76, -0.208), Vector3(0.31, 0.069, 0.046), armor)
	for side: float in [-1.0, 1.0]:
		_box(model, Vector3(side * 0.16, 0.10, -0.016), Vector3(0.19, 0.20, 0.28), basalt)
		_box(model, Vector3(side * 0.33, 0.48, 0.04), Vector3(0.23, 0.25, 0.28), armor)
		_box(model, Vector3(side * 0.40, 0.275, 0.0), Vector3(0.19, 0.23, 0.25), basalt)
		_box(model, Vector3(side * 0.16, 0.85, -0.058), Vector3(0.11, 0.13, 0.16), armor)
		_box(model, Vector3(side * 0.218, 0.92, -0.058), Vector3(0.08, 0.13, 0.10), Color("ad745d"))
		_box(model, Vector3(side * 0.075, 0.718, -0.211), Vector3(0.052, 0.032, 0.025), LAMP, true)
	return _batch_model(model)


static func encounter_dungeon() -> Node3D:
	var grotto := Node3D.new()
	_box(grotto, Vector3(0, -0.19, 0), Vector3(10, 0.12, 7), Color("2d2533"))
	for row: int in range(6):
		for column: int in range(12):
			var x := (column - 5.5 + (row % 2) * 0.5) * 0.54
			_box(grotto, Vector3(x, row * 0.31, -1.64), Vector3(0.525, 0.29, 0.31),
				Color("312638").lightened(0.014 * ((column * 3 + row * 4) % 7)))
	for x: float in [-2.18, 2.18]:
		_box(grotto, Vector3(x, 0.41, -1.39), Vector3(0.09, 0.46, 0.12), IRON)
		_box(grotto, Vector3(x, 0.66, -1.32), Vector3(0.11, 0.14, 0.10), LAMP, true)
		var light := OmniLight3D.new()
		light.position = Vector3(x, 0.75, -1.0)
		light.light_color = Color("ff995c")
		light.light_energy = 0.81
		light.omni_range = 1.84
		grotto.add_child(light)
	return grotto


static func monster(title: String) -> Node3D:
	var identity := Monsters.identity(title)
	if identity.x < 0:
		return _unknown_monster(title)
	var key := "monster/%d/%d" % [identity.x, identity.y]
	if _model_cache.has(key):
		return _instantiate_model(key)
	var model := Node3D.new()
	model.name = Monsters.NAMES[identity.x][identity.y].replace(" ", "")
	match identity.x * 3 + identity.y:
		0: _goblin(model)
		1: _bat(model)
		2: _ogre(model)
		3: _orc(model)
		4: _drake(model, false)
		5: _golem(model, false)
		6: _minotaur(model)
		7: _drake(model, true)
		8: _golem(model, true)
	return _batch_model(model, key)


# All creatures face -Z and stand at Y=0, so existing lunges and portraits work.
static func _eyes(model: Node3D, y: float, z: float, spread: float, color: Color) -> void:
	for side: float in [-1.0, 1.0]:
		_box(model, Vector3(side * spread, y, z), Vector3(0.043, 0.034, 0.022), color, true)


static func _biped(model: Node3D, hide: Color, width: float, height: float) -> void:
	_box(model, Vector3(0, height * 0.51, 0.02), Vector3(width, height * 0.42, 0.29), hide)
	_box(model, Vector3(0, height * 0.83, -0.025), Vector3(width * 0.72, height * 0.25, 0.28), hide.lightened(0.10))
	for side: float in [-1.0, 1.0]:
		_box(model, Vector3(side * width * 0.27, height * 0.16, 0.01), Vector3(width * 0.34, height * 0.32, 0.21), hide.darkened(0.18))
		_box(model, Vector3(side * width * 0.27, 0.05, -0.055), Vector3(width * 0.40, 0.10, 0.30), hide.darkened(0.28))
		_box(model, Vector3(side * (width * 0.5 + 0.07), height * 0.49, 0), Vector3(0.15, height * 0.40, 0.20), hide)
	_eyes(model, height * 0.85, -0.175, width * 0.19, LAMP)


static func _goblin(model: Node3D) -> void:
	var hide := Color("77a762")
	_biped(model, hide, 0.30, 0.73)
	for side: float in [-1.0, 1.0]:
		_box(model, Vector3(side * 0.18, 0.64, -0.01), Vector3(0.17, 0.075, 0.10), hide).rotation.z = side * 0.40
	_box(model, Vector3(0, 0.57, -0.20), Vector3(0.075, 0.09, 0.13), hide.lightened(0.18))
	_box(model, Vector3(0, 0.33, -0.15), Vector3(0.32, 0.07, 0.025), LEATHER)
	_box(model, Vector3(-0.21, 0.49, 0), Vector3(0.19, 0.095, 0.25), IRON)
	_box(model, Vector3(0.23, 0.33, -0.15), Vector3(0.045, 0.18, 0.045), WOOD)
	_box(model, Vector3(0.23, 0.47, -0.15), Vector3(0.055, 0.19, 0.026), Color("c8d5d6"))
	_box(model, Vector3(0.23, 0.38, -0.15), Vector3(0.13, 0.025, 0.055), BRASS)


static func _wings(model: Node3D, y: float, skin: Color, bone: Color, span: float) -> void:
	# Stepped membranes and swept fingers give a readable voxel wing outline.
	for side: float in [-1.0, 1.0]:
		for feather: int in range(4):
			var reach := 0.23 + feather * 0.12
			var rise := y + 0.19 - feather * 0.065
			_box(model, Vector3(side * reach * span, rise, 0.09 + feather * 0.07),
				Vector3(0.15 * span, 0.19 - feather * 0.03, 0.39 - feather * 0.045), skin)
		_box(model, Vector3(side * 0.43 * span, y + 0.21, 0.03), Vector3(0.60 * span, 0.055, 0.055), bone).rotation.z = side * 0.22
		_box(model, Vector3(side * 0.69 * span, y + 0.26, 0.025), Vector3(0.07, 0.13, 0.055), bone)


static func _bat(model: Node3D) -> void:
	var hide := Color("6b527f")
	_box(model, Vector3(0, 0.38, 0.02), Vector3(0.23, 0.39, 0.23), hide)
	_box(model, Vector3(0, 0.61, -0.04), Vector3(0.28, 0.22, 0.24), hide.lightened(0.13))
	_wings(model, 0.42, Color("8c456c"), Color("c394a5"), 0.95)
	for side: float in [-1.0, 1.0]:
		_box(model, Vector3(side * 0.095, 0.79, -0.015), Vector3(0.075, 0.22, 0.09), hide).rotation.z = -side * 0.2
		_box(model, Vector3(side * 0.07, 0.54, -0.19), Vector3(0.033, 0.13, 0.04), LAMP)
		_box(model, Vector3(side * 0.075, 0.13, 0), Vector3(0.06, 0.20, 0.06), hide.darkened(0.22))
		_box(model, Vector3(side * 0.075, 0.035, -0.04), Vector3(0.10, 0.07, 0.15), IRON)
	_eyes(model, 0.64, -0.17, 0.075, EMBER)


static func _ogre(model: Node3D) -> void:
	var hide := Color("71865b")
	_biped(model, hide, 0.62, 0.92)
	_box(model, Vector3(0, 0.39, -0.08), Vector3(0.57, 0.28, 0.32), hide.lightened(0.14))
	_box(model, Vector3(0, 0.66, -0.19), Vector3(0.28, 0.09, 0.09), hide.darkened(0.30))
	for side: float in [-1.0, 1.0]:
		_box(model, Vector3(side * 0.12, 0.72, -0.23), Vector3(0.06, 0.15, 0.06), LAMP).rotation.z = side * 0.22
		_box(model, Vector3(side * 0.29, 0.70, 0.07), Vector3(0.24, 0.10, 0.26), MOSS.darkened(0.32))
	for x: float in [-0.12, 0.08]:
		_box(model, Vector3(x, 0.92, 0.04), Vector3(0.11, 0.09, 0.12), MOSS.darkened(0.25))
	_box(model, Vector3(0, 0.27, -0.145), Vector3(0.59, 0.10, 0.04), LEATHER)


static func _orc(model: Node3D) -> void:
	_biped(model, Color("a56e50"), 0.43, 0.91)
	_box(model, Vector3(0, 0.48, -0.15), Vector3(0.36, 0.28, 0.07), IRON)
	_box(model, Vector3(0, 0.48, -0.194), Vector3(0.055, 0.25, 0.025), EMBER, true)
	for side: float in [-1.0, 1.0]:
		_box(model, Vector3(side * 0.28, 0.68, 0.015), Vector3(0.24, 0.12, 0.27), IRON)
		_box(model, Vector3(side * 0.085, 0.71, -0.20), Vector3(0.04, 0.11, 0.05), LAMP)
	_box(model, Vector3(0.38, 0.37, -0.17), Vector3(0.045, 0.66, 0.045), WOOD)
	_box(model, Vector3(0.43, 0.64, -0.17), Vector3(0.23, 0.20, 0.055), IRON)
	_box(model, Vector3(0.53, 0.64, -0.17), Vector3(0.055, 0.24, 0.07), EMBER)


static func _drake(model: Node3D, dragon: bool) -> void:
	var hide := Color("b14737") if dragon else Color("548579")
	var membrane := Color("ef9855") if dragon else Color("8b58a1")
	_box(model, Vector3(0, 0.40, 0.06), Vector3(0.32, 0.40, 0.43), hide)
	_box(model, Vector3(0, 0.64, -0.10), Vector3(0.22, 0.33, 0.22), hide)
	_box(model, Vector3(0, 0.79, -0.24), Vector3(0.28, 0.20, 0.28), hide.lightened(0.12))
	_box(model, Vector3(0, 0.73, -0.39), Vector3(0.23, 0.11, 0.25), hide)
	_box(model, Vector3(0, 0.42, -0.17), Vector3(0.20, 0.29, 0.04), membrane)
	_wings(model, 0.48, membrane.darkened(0.15), hide.lightened(0.18), 1.0)
	_eyes(model, 0.82, -0.39, 0.09, EMBER if dragon else MOSS)
	for side: float in [-1.0, 1.0]:
		_box(model, Vector3(side * 0.12, 0.94, -0.16), Vector3(0.065, 0.18, 0.065), LAMP).rotation.x = -0.4
		_box(model, Vector3(side * 0.19, 0.15, 0.07), Vector3(0.13, 0.28, 0.17), hide)
		for claw: int in range(3):
			_box(model, Vector3(side * 0.19 + (claw - 1) * 0.045, 0.04, -0.06), Vector3(0.035, 0.07, 0.18), LAMP)
		if dragon:
			_box(model, Vector3(side * 0.22, 0.43, -0.17), Vector3(0.10, 0.21, 0.12), hide)
	for segment: int in range(4):
		_box(model, Vector3(0.045 * segment, 0.27 - segment * 0.035, 0.33 + segment * 0.14),
			Vector3(0.16 - segment * 0.025, 0.13 - segment * 0.02, 0.19), hide)
		if dragon:
			_box(model, Vector3(0.045 * segment, 0.36 - segment * 0.035, 0.33 + segment * 0.14), Vector3(0.04, 0.10, 0.07), EMBER)
	if not dragon:
		_box(model, Vector3(0.15, 0.18, 0.82), Vector3(0.17, 0.16, 0.13), MOSS)


static func _golem(model: Node3D, obsidian: bool) -> void:
	var rock := Color("39364c") if obsidian else Color("657c92")
	var glow := EMBER if obsidian else Color("92e7ef")
	_biped(model, rock, 0.60 if obsidian else 0.50, 0.96)
	for side: float in [-1.0, 1.0]:
		_box(model, Vector3(side * 0.32, 0.69, 0.02), Vector3(0.29, 0.22, 0.35), rock.lightened(0.13))
		_box(model, Vector3(side * 0.37, 0.28, -0.06), Vector3(0.24, 0.25, 0.28), rock.darkened(0.17))
		for shard: int in range(2):
			_box(model, Vector3(side * (0.24 + shard * 0.11), 0.85 + shard * 0.035, 0.06),
				Vector3(0.09, 0.27 - shard * 0.04, 0.11), glow if not obsidian else rock).rotation.z = -side * 0.25
	_box(model, Vector3(0, 0.52, -0.16), Vector3(0.10, 0.22, 0.04), glow, true)
	_box(model, Vector3(0, 0.56, -0.18), Vector3(0.27, 0.05, 0.03), glow, true)
	_eyes(model, 0.83, -0.18, 0.10, glow)
	if obsidian:
		_box(model, Vector3(0, 0.96, 0.015), Vector3(0.25, 0.12, 0.23), rock.lightened(0.10))
		_box(model, Vector3(0, 0.72, -0.18), Vector3(0.16, 0.035, 0.025), glow, true)


static func _minotaur(model: Node3D) -> void:
	var hide := Color("78605c")
	_biped(model, hide, 0.48, 0.94)
	_box(model, Vector3(0, 0.77, -0.22), Vector3(0.28, 0.15, 0.23), hide.darkened(0.22))
	_box(model, Vector3(0, 0.51, -0.15), Vector3(0.41, 0.24, 0.07), IRON)
	_box(model, Vector3(0, 0.29, -0.15), Vector3(0.46, 0.08, 0.05), BRASS)
	for side: float in [-1.0, 1.0]:
		_box(model, Vector3(side * 0.25, 0.87, -0.02), Vector3(0.23, 0.09, 0.10), LAMP).rotation.z = side * 0.32
		_box(model, Vector3(side * 0.34, 0.97, -0.02), Vector3(0.07, 0.19, 0.08), LAMP).rotation.z = -side * 0.22
		_box(model, Vector3(side * 0.13, 0.065, -0.06), Vector3(0.19, 0.13, 0.30), IRON)
		_box(model, Vector3(side * 0.14, 0.07, -0.215), Vector3(0.018, 0.12, 0.01), hide)
	_box(model, Vector3(-0.32, 0.66, 0.02), Vector3(0.23, 0.14, 0.31), IRON)


static func _unknown_monster(title: String) -> Node3D:
	var model := Node3D.new()
	var hide_color := Color("665c8c")
	if "Striker" in title:
		hide_color = Color("8f5c67")
	elif "Tank" in title:
		hide_color = Color("528174")
	var tall := 1.0 if "Striker" in title else 0.80
	var wide := 1.22 if "Tank" in title else 1.0
	_box(model, Vector3(0, tall * 0.45, 0), Vector3(0.49 * wide, tall * 0.43, 0.33), hide_color)
	_box(model, Vector3(0, tall * 0.74, -0.09), Vector3(0.36, 0.24, 0.31), hide_color.lightened(0.18))
	_box(model, Vector3(0, tall * 0.57, -0.239), Vector3(0.24, 0.08, 0.036), CLOTH)
	for side: float in [-1, 1]:
		_box(model, Vector3(side * 0.11, tall * 0.76, -0.255), Vector3(0.055, 0.043, 0.03), LAMP, true)
		_box(model, Vector3(side * 0.15, tall * 0.93, -0.07), Vector3(0.07, 0.17, 0.06), BRASS)
		_box(model, Vector3(side * 0.16, 0.12, -0.03), Vector3(0.18, 0.24, 0.29), hide_color.darkened(0.32))
		_box(model, Vector3(side * 0.31 * wide, tall * 0.42, -0.02),
			Vector3(0.17, tall * 0.44, 0.23), hide_color.darkened(0.19))
		_box(model, Vector3(side * 0.31 * wide, tall * 0.22, -0.11), Vector3(0.15, 0.09, 0.22), BRASS)
	return _batch_model(model)


static func mine() -> Node3D:
	var cache_key := "mine"
	if _model_cache.has(cache_key):
		return _instantiate_model(cache_key)
	var model := Node3D.new()
	model.name = "OreCart"
	for side: float in [-1.0, 1.0]:
		_box(model, Vector3(side * 0.105, 0.038, 0), Vector3(0.036, 0.03, 0.48), IRON)
	for tie: float in [-0.17, 0.0, 0.17]:
		_box(model, Vector3(0, 0.015, tie), Vector3(0.33, 0.036, 0.078), WOOD)
	for side: float in [-1.0, 1.0]:
		for axle: float in [-0.085, 0.085]:
			_prism_part(model, Vector3(side * 0.127, 0.091, axle), Vector3(0.103, 0.036, 0.103), IRON).rotation.z = PI / 2
	_box(model, Vector3(0, 0.152, 0), Vector3(0.30, 0.115, 0.270), WOOD)
	_box(model, Vector3(0, 0.209, 0), Vector3(0.325, 0.044, 0.297), IRON)
	_box(model, Vector3(-0.065, 0.234, -0.044), Vector3(0.11, 0.15, 0.12), ORE)
	_box(model, Vector3(0.062, 0.245, 0.032), Vector3(0.13, 0.20, 0.11), Color("8d70e2"))
	_box(model, Vector3(0.12, 0.118, -0.25), Vector3(0.15, 0.25, 0.13), ORE.lightened(0.24))
	return _batch_model(model, cache_key)


static func farm(zone: int) -> Node3D:
	var cache_key := "farm" + str(zone)
	if _model_cache.has(cache_key):
		return _instantiate_model(cache_key)
	var model := Node3D.new()
	model.name = "MushroomBeds"
	var cap_colors: Array[Color] = [Color("ecbc72"), MOSS, Color("e999b7")]
	var cap := cap_colors[zone - 1]
	for bed: float in [-0.146, 0.146]:
		_box(model, Vector3(bed, 0.043, 0), Vector3(0.25, 0.085, 0.39), END_GRAIN)
		_box(model, Vector3(bed, 0.086, 0), Vector3(0.20, 0.016, 0.34), WOOD.darkened(0.35))
		for index: int in range(3):
			var x := bed + 0.032 * (-1.0 if index % 2 else 1.0)
			var z := (index - 1) * 0.115
			var height := 0.095 + 0.027 * float((index + (1 if bed > 0 else 0)) % 3)
			_box(model, Vector3(x, 0.087 + height / 2.0, z), Vector3(0.045, height, 0.044), LAMP)
			_box(model, Vector3(x, 0.085 + height, z), Vector3(0.125, 0.042, 0.113), cap)
			_box(model, Vector3(x, 0.112 + height, z), Vector3(0.084, 0.025, 0.078), cap.lightened(0.24))
	return _batch_model(model, cache_key)


static func shop() -> Node3D:
	var cache_key := "shop"
	if _model_cache.has(cache_key):
		return _instantiate_model(cache_key)
	var model := Node3D.new()
	model.name = "TradingStall"
	_box(model, Vector3(0, 0.036, 0), Vector3(0.48, 0.072, 0.32), WOOD)
	_box(model, Vector3(0, 0.163, -0.08), Vector3(0.41, 0.20, 0.125), END_GRAIN)
	_box(model, Vector3(0, 0.267, -0.081), Vector3(0.46, 0.044, 0.153), WOOD)
	for side: float in [-1.0, 1.0]:
		_box(model, Vector3(side * 0.205, 0.278, 0.099), Vector3(0.049, 0.51, 0.052), WOOD)
	for stripe: int in range(5):
		var hue := Color("53bab1") if stripe % 2 == 0 else LAMP
		_box(model, Vector3((stripe - 2) * 0.10, 0.496, 0.065), Vector3(0.101, 0.047, 0.23), hue)
		_box(model, Vector3((stripe - 2) * 0.10, 0.529, -0.087), Vector3(0.101, 0.048, 0.13), hue.lightened(0.12))
	_box(model, Vector3(-0.097, 0.310, -0.076), Vector3(0.093, 0.051, 0.076), BRASS)
	_box(model, Vector3(0.085, 0.311, -0.085), Vector3(0.098, 0.057, 0.084), IRON)
	return _batch_model(model, cache_key)


static func smith() -> Node3D:
	var cache_key := "smith"
	if _model_cache.has(cache_key):
		return _instantiate_model(cache_key)
	var model := Node3D.new()
	model.name = "Forge"
	_box(model, Vector3(0.051, 0.071, 0.04), Vector3(0.43, 0.142, 0.39), STONE)
	_box(model, Vector3(0.04, 0.194, 0.10), Vector3(0.37, 0.196, 0.26), IRON)
	_box(model, Vector3(0.04, 0.188, -0.04), Vector3(0.24, 0.107, 0.057), EMBER, true)
	_box(model, Vector3(0.05, 0.333, 0.121), Vector3(0.277, 0.109, 0.20), STONE)
	_box(model, Vector3(0.086, 0.45, 0.133), Vector3(0.144, 0.184, 0.133), IRON)
	_box(model, Vector3(0.086, 0.55, 0.133), Vector3(0.181, 0.032, 0.167), STONE)
	_prism_part(model, Vector3(-0.20, 0.076, -0.15), Vector3(0.18, 0.15, 0.18), WOOD)
	_box(model, Vector3(-0.20, 0.178, -0.15), Vector3(0.20, 0.066, 0.092), IRON)
	_box(model, Vector3(-0.20, 0.207, -0.15), Vector3(0.25, 0.035, 0.105), Color("a3aab9"))
	return _batch_model(model, cache_key)


static func exit_cache() -> Node3D:
	var cache_key := "exit_cache"
	if _model_cache.has(cache_key):
		return _instantiate_model(cache_key)
	var model := Node3D.new()
	model.name = "BankChest"
	_box(model, Vector3(0, 0.079, 0), Vector3(0.42, 0.158, 0.29), WOOD)
	_box(model, Vector3(0, 0.17, 0), Vector3(0.437, 0.075, 0.309), END_GRAIN)
	for side: float in [-1.0, 1.0]:
		_box(model, Vector3(side * 0.15, 0.188, 0), Vector3(0.045, 0.045, 0.322), BRASS)
	_box(model, Vector3(0, 0.127, -0.155), Vector3(0.093, 0.089, 0.023), BRASS)
	_box(model, Vector3(0, 0.123, -0.170), Vector3(0.027, 0.037, 0.012), IRON)
	return _batch_model(model, cache_key)


static func blockage() -> Node3D:
	var cache_key := "blockage"
	if _model_cache.has(cache_key):
		return _instantiate_model(cache_key)
	var model := Node3D.new()
	model.name = "Rubble"
	_box(model, Vector3(-0.15, 0.14, 0.05), Vector3(0.46, 0.28, 0.42), STONE)
	_box(model, Vector3(0.17, 0.145, 0.02), Vector3(0.38, 0.29, 0.43), IRON)
	_box(model, Vector3(0.06, 0.36, 0.07), Vector3(0.38, 0.17, 0.30), STONE.lightened(0.12))
	_box(model, Vector3(-0.17, 0.061, -0.24), Vector3(0.25, 0.12, 0.24), IRON)
	_box(model, Vector3(0.17, 0.11, -0.206), Vector3(0.19, 0.09, 0.15), STONE)
	return _batch_model(model, cache_key)


static func floor_detail(zone: int) -> Node3D:
	var cache_key := "floor_detail" + str(zone)
	if _model_cache.has(cache_key):
		return _instantiate_model(cache_key)
	var model := Node3D.new()
	model.name = "CaveScatter"
	var colors: Array[Color] = [Color("799b55"), Color("b69851"), Color("62ac9b"), Color("af78c9")]
	var accent := colors[zone]
	_box(model, Vector3(-0.07, 0.036, 0), Vector3(0.21, 0.073, 0.13), STONE)
	for index: int in range(3):
		var height := 0.077 + 0.045 * (2 - index)
		var x := -0.09 + index * 0.074
		var z := -0.06 + index * 0.06
		_box(model, Vector3(x, height * 0.5, z), Vector3(0.062, height, 0.060), accent.darkened(0.15))
		_box(model, Vector3(x, height + 0.013, z), Vector3(0.042, 0.026, 0.041), accent)
	return _batch_model(model, cache_key)


static func gateway(frame: Node3D, outer: bool) -> void:
	var post := Color("9a7759") if outer else STONE
	for side: float in [-1.0, 1.0]:
		_box(frame, Vector3(side * 0.43, 0.045, 0), Vector3(0.24, 0.17, 0.32), IRON)
		for course: int in range(3):
			var width := 0.23 - course * 0.027
			_box(frame, Vector3(side * (0.425 - course * 0.034), 0.185 + course * 0.15, 0),
				Vector3(width, 0.145, 0.27), post.lightened(course * 0.09))
		for face: float in [-1.0, 1.0]:
			_box(frame, Vector3(side * 0.408, 0.335, face * 0.151), Vector3(0.113, 0.122, 0.08), IRON)
			_box(frame, Vector3(side * 0.408, 0.344, face * 0.198), Vector3(0.065, 0.071, 0.026), LAMP, true)
	_box(frame, Vector3(0, 0.57, 0), Vector3(0.86, 0.125, 0.27), post.lightened(0.13))
	_box(frame, Vector3(0, 0.654, 0), Vector3(0.61, 0.047, 0.29), IRON)
	_box(frame, Vector3(0, 0.606, 0), Vector3(0.15, 0.145, 0.29), BRASS if outer else MOSS)
	var lamplight := OmniLight3D.new()
	lamplight.position = Vector3(0, 0.58, 0.10)
	lamplight.light_color = Color("ffbb79")
	lamplight.light_energy = 0.75
	lamplight.omni_range = 1.75
	frame.add_child(lamplight)


static func boundary_wall(frame: Node3D, span: float, zone: int) -> void:
	var stone := TerrainArt.STRATA[zone]
	_box(frame, Vector3(0, -0.04, 0.012), Vector3(span - 0.018, 0.15, 0.26), stone.darkened(0.23))
	var width := span / 3.0
	for block: int in range(3):
		var x := (block - 1) * width
		var shade := stone.lightened(0.06 + 0.07 * block)
		_box(frame, Vector3(x, 0.075, 0.012), Vector3(width - 0.026, 0.132, 0.22), shade)
	for side: float in [-1.0, 1.0]:
		_box(frame, Vector3(side * span * 0.25, 0.163, 0.015),
			Vector3(span * 0.50 - 0.024, 0.048, 0.24), stone.lightened(0.29))


static func _box(parent: Node3D, at: Vector3, size: Vector3, color: Color, glow: bool = false) -> MeshInstance3D:
	return _part(parent, _cube, at, size, color, glow)


static func _prism_part(parent: Node3D, at: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	return _part(parent, _prism, at, size, color)


static func _part(parent: Node3D, mesh: Mesh, at: Vector3, size: Vector3, color: Color,
		glow: bool = false) -> MeshInstance3D:
	var key := Vector2i(color.to_rgba32() >> 8, int(glow))
	if not _materials.has(key):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.roughness = 0.88
		if glow:
			material.emission_enabled = true
			material.emission = color
			material.emission_energy_multiplier = 0.7
		_materials[key] = material
	var piece := MeshInstance3D.new()
	piece.mesh = mesh
	piece.material_override = _materials[key]
	piece.position = at
	piece.scale = size
	parent.add_child(piece)
	return piece


static func _make_prism() -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.height = 1.0
	mesh.top_radius = 0.5
	mesh.bottom_radius = 0.5
	mesh.radial_segments = 8
	mesh.rings = 0
	return mesh



## Merge repeated pieces within a miniature; animation still moves its root.
static func _batch_model(model: Node3D, cache_key: String = "") -> Node3D:
	var groups := {}
	for child: Node in model.get_children():
		if child is MeshInstance3D and child.material_override != null:
			var key := str(child.mesh.get_instance_id()) + "/" + str(child.material_override.get_instance_id()) + "/" + str(child.cast_shadow)
			if not groups.has(key):
				groups[key] = []
			groups[key].append(child)
	for pieces: Array in groups.values():
		if pieces.size() < 2:
			continue
		var source: MeshInstance3D = pieces[0]
		var instances := MultiMesh.new()
		instances.transform_format = MultiMesh.TRANSFORM_3D
		instances.mesh = source.mesh
		instances.instance_count = pieces.size()
		var batch := MultiMeshInstance3D.new()
		batch.multimesh = instances
		batch.material_override = source.material_override
		batch.cast_shadow = source.cast_shadow
		for index: int in range(pieces.size()):
			instances.set_instance_transform(index, pieces[index].transform)
		model.add_child(batch)
		for piece: MeshInstance3D in pieces:
			model.remove_child(piece)
			piece.free()
	if not cache_key.is_empty():
		var parts: Array[Dictionary] = []
		for child: GeometryInstance3D in model.get_children():
			parts.append({"mesh": child.mesh if child is MeshInstance3D else child.multimesh,
				"material": child.material_override, "shadow": child.cast_shadow, "transform": child.transform})
		_model_cache[cache_key] = {"name": model.name, "parts": parts}

	return model


# Cache resources, never live nodes: each tile keeps independent collapse/visibility.
static func _instantiate_model(key: String) -> Node3D:
	var model := Node3D.new()
	model.name = _model_cache[key].name
	for part: Dictionary in _model_cache[key].parts:
		var piece: GeometryInstance3D
		if part.mesh is MultiMesh:
			var batch := MultiMeshInstance3D.new()
			batch.multimesh = part.mesh
			piece = batch
		else:
			var single := MeshInstance3D.new()
			single.mesh = part.mesh
			piece = single
		piece.material_override = part.material
		piece.cast_shadow = part.shadow
		piece.transform = part.transform
		model.add_child(piece)
	return model


# Boundaries collapse by row. Batch only within that shared visibility unit;
# keep light nodes and frame transforms intact, and leave fading cave rocks alone.
static func batch_boundaries(boundaries: Node3D) -> void:
	var rows: Dictionary[int, Node3D] = {}
	for frame: Node3D in boundaries.get_children():
		var row: int = frame.get_meta("row")
		if not rows.has(row):
			var root := Node3D.new()
			root.set_meta("row", row)
			boundaries.add_child(root)
			rows[row] = root
		boundaries.remove_child(frame)
		rows[row].add_child(frame)
	for row: Node3D in rows.values():
		for frame: Node3D in row.get_children():
			for piece: Node in frame.get_children():
				if piece is MeshInstance3D:
					var local: Transform3D = frame.transform * piece.transform
					frame.remove_child(piece)
					row.add_child(piece)
					piece.transform = local
		_batch_model(row)
