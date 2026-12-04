extends Node

const CONFIG := "user://dice_expedition_audio.cfg"
const AMBIENCE := preload("res://assets/dice_expedition_audio/ambience.wav")
const SOUNDS := {
	&"mine": preload("res://assets/dice_expedition_audio/mine.wav"),
	&"pull": preload("res://assets/dice_expedition_audio/pull.wav"),
	&"flip": preload("res://assets/dice_expedition_audio/flip.wav"),
	&"dice": preload("res://assets/dice_expedition_audio/dice.wav"),
	&"hit": preload("res://assets/dice_expedition_audio/hit.wav"),
	&"block": preload("res://assets/dice_expedition_audio/block.wav"),
	&"treasure": preload("res://assets/dice_expedition_audio/treasure.wav"),
	&"bank": preload("res://assets/dice_expedition_audio/bank.wav"),
	&"collapse": preload("res://assets/dice_expedition_audio/collapse.wav"),
}

var ambience_level := 0.62
var effects_level := 0.72
var _ambience := AudioStreamPlayer.new()
var _effects := AudioStreamPlayer.new()


func _ready() -> void:
	var config := ConfigFile.new()
	if config.load(CONFIG) == OK:
		ambience_level = clampf(float(config.get_value("Audio", "Ambience", ambience_level)), 0.0, 1.0)
		effects_level = clampf(float(config.get_value("Audio", "Effects", effects_level)), 0.0, 1.0)
	var loop := AMBIENCE.duplicate() as AudioStreamWAV
	loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
	loop.loop_end = roundi(loop.get_length() * loop.mix_rate)
	_ambience.stream = loop
	add_child(_ambience)
	add_child(_effects)
	_update_volume()


func set_board_visible(visible: bool) -> void:
	if AudioServer.get_driver_name() == "Dummy":
		return
	if visible and not _ambience.playing:
		_ambience.play()
	elif not visible:
		_ambience.stop()


func play(cue: StringName) -> void:
	if AudioServer.get_driver_name() == "Dummy":
		return
	_effects.stream = SOUNDS[cue]
	_effects.play()


func stop_effects() -> void:
	_effects.stop()


func set_levels(ambience: float, effects: float) -> void:
	ambience_level = ambience
	effects_level = effects
	_update_volume()


func save_levels() -> void:
	var config := ConfigFile.new()
	config.set_value("Audio", "Ambience", ambience_level)
	config.set_value("Audio", "Effects", effects_level)
	if config.save(CONFIG) != OK:
		push_warning("Dice Expedition could not save audio preferences.")


func _update_volume() -> void:
	_ambience.volume_linear = ambience_level
	_effects.volume_linear = effects_level
