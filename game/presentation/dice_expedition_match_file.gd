class_name DiceExpeditionMatchFile
extends RefCounted

# Native JSON metadata preserves command integers on decode. Object decoding stays disabled.
static func write(path: String, game: DiceExpeditionMatch) -> Error:
	var temporary := path + ".tmp"
	var handle := FileAccess.open(temporary, FileAccess.WRITE)
	if handle == null:
		return FileAccess.get_open_error()
	if not handle.store_string(JSON.stringify(JSON.from_native(game.serialize()))):
		return handle.get_error()
	handle.close()
	return DirAccess.rename_absolute(temporary, path)


static func read(path: String) -> DiceExpeditionMatch:
	var handle := FileAccess.open(path, FileAccess.READ)
	if handle == null:
		return null
	var encoded: Variant = JSON.parse_string(handle.get_as_text())
	if not encoded is Dictionary:
		return null
	var data: Variant = JSON.to_native(encoded)
	return DiceExpeditionMatch.restore(data) if data is Dictionary else null
