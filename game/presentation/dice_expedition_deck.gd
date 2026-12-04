class_name DiceExpeditionDeck
extends Node3D

signal pressed
signal sound_requested(cue: StringName)

const Style := preload("res://game/presentation/dice_expedition_style.gd")
const PICK_LAYER := 1 << 5
const CARD_WIDTH := 0.82
const STACK_POSITION := Vector3(0, 0.32, 1.13)

var zone: int
var cards: int
var disabled := true
var action_label := ""
var _label := Label3D.new()
var _stack := Node3D.new()
var _halo: MeshInstance3D
var _halo_material: StandardMaterial3D
var _drawn := Node3D.new()
var _current: Sprite3D
var _caption: Label3D
var _pulse := 0.0


func _ready() -> void:
	var stone := _box(Vector3(1.65, 0.26, 4.0), Color("413741"))
	stone.position.y = 0.13
	add_child(stone)
	_halo = _box(Vector3(1.08, 0.035, 1.43), Color("ad7430"))
	_halo.position = STACK_POSITION - Vector3.UP * 0.04
	_halo_material = _halo.material_override as StandardMaterial3D
	_halo_material.emission_enabled = true
	_halo_material.emission = Color("f6ab43")
	add_child(_halo)
	_halo.hide()
	_stack.position = STACK_POSITION
	add_child(_stack)
	for layer: int in range(4):
		var paper := _box(Vector3(CARD_WIDTH, 0.026, CARD_WIDTH * 96.0 / 68.0), Color("ac9577"))
		paper.position.y = layer * 0.028
		paper.rotation.y = (layer - 1.5) * 0.04
		_stack.add_child(paper)
		var card := _card(Style.deck_back(zone))
		card.position.y = 0.014
		paper.add_child(card)
	_label.font_size = 36
	_label.outline_size = 10
	_label.pixel_size = 0.010
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.position = Vector3(0, 1.22, 1.42)
	add_child(_label)
	add_child(_drawn)
	var pick_area := Area3D.new()
	pick_area.collision_layer = PICK_LAYER
	pick_area.collision_mask = 0
	pick_area.monitoring = false
	pick_area.monitorable = false
	pick_area.set_meta(&"deck_zone", zone)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.32, 0.66, 1.56)
	collision.shape = shape
	pick_area.position = STACK_POSITION + Vector3.UP * 0.07
	add_child(pick_area)
	pick_area.add_child(collision)


func update_deck(count: int, inaccessible: bool, action: String) -> void:
	cards = count
	disabled = inaccessible or cards == 0 or action.is_empty()
	action_label = action
	_stack.visible = cards > 0
	for layer: int in range(_stack.get_child_count()):
		(_stack.get_child(layer) as Node3D).visible = layer < cards
	_halo.visible = not disabled
	_label.text = "Zone %d · %s" % [zone, "Closed" if inaccessible else "%d left" % cards]
	if not disabled:
		_label.text += "\n" + action
	_label.modulate = Color("ffe0a2") if not disabled else Color("c4b6cb")
	set_process(not disabled)


func _process(delta: float) -> void:
	_pulse += delta * 5.0
	_halo_material.emission_energy_multiplier = 0.35 + 0.2 * sin(_pulse)


func queue_draw(tween: Tween, card: Dictionary, title: String, private_face: bool, pace: float) -> void:
	tween.tween_callback(_start_draw.bind(title if private_face else "Card drawn"))
	tween.tween_method(_fly.bind(private_face), 0.0, 0.5, 0.27 * pace).set_trans(Tween.TRANS_CUBIC)
	if private_face:
		tween.tween_callback(_reveal.bind(card))
	tween.tween_method(_fly.bind(private_face), 0.5, 1.0, 0.28 * pace).set_trans(Tween.TRANS_CUBIC)
	tween.tween_interval((0.58 if private_face else 0.28) * pace)


func clear_draws() -> void:
	for child: Node in _drawn.get_children():
		_drawn.remove_child(child)
		child.queue_free()
	_current = null
	_caption = null


func _start_draw(title: String) -> void:
	update_deck(maxi(0, cards - 1), false, "")
	_current = _card(Style.deck_back(zone))
	_drawn.add_child(_current)
	_caption = Label3D.new()
	_caption.text = title
	_caption.font_size = 42
	_caption.pixel_size = 0.008
	_caption.outline_size = 12
	_caption.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_caption.hide()
	_drawn.add_child(_caption)
	_fly(0.0, false)
	sound_requested.emit(&"pull")


func _fly(progress: float, flip: bool) -> void:
	var second := _drawn.get_child_count() > 2
	var target := Vector3(0, 0.46, -1.25 if second else -0.04)
	_current.position = (STACK_POSITION + Vector3.UP * 0.13).lerp(target, progress)
	_current.position.y += sin(progress * PI) * 0.88
	_current.rotation.x = -PI * 0.5 + sin(progress * PI) * 0.95 + progress * 0.27
	var scale_x := maxf(0.035, absf(cos(PI * progress))) if flip else 1.0
	_current.scale.x = scale_x
	_caption.position = _current.position + Vector3.UP * 0.60
	_caption.visible = progress > 0.72


func _reveal(card: Dictionary) -> void:
	_current.texture = Style.card_face(card, zone)
	sound_requested.emit(&"treasure" if card.kind == "Treasure" else &"flip")


func _card(texture: Texture2D) -> Sprite3D:
	var card := Sprite3D.new()
	card.texture = texture
	card.pixel_size = CARD_WIDTH / texture.get_width()
	card.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	card.rotation.x = -PI * 0.5
	return card


func _box(dimensions: Vector3, tint: Color) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = dimensions
	instance.mesh = box
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	instance.material_override = material
	return instance
