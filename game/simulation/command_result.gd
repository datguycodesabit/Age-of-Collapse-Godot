class_name CommandResult
extends RefCounted

var accepted: bool
var reason: StringName
var events: Array[Dictionary]
var revision: int


func _init(ok: bool, reason_code: StringName, ordered_events: Array[Dictionary], state_revision: int) -> void:
	accepted = ok
	reason = reason_code
	events = ordered_events
	revision = state_revision
