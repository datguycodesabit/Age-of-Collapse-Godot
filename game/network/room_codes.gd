extends RefCounted
## Short invitations are public locators; private resume tokens identify seats.
const ALPHABET := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
const LENGTH := 5
static func generate(existing: Dictionary, random_bytes: Callable = Callable()) -> String:
	for attempt: int in range(128):
		var bytes: PackedByteArray = random_bytes.call() if random_bytes.is_valid() else Crypto.new().generate_random_bytes(LENGTH)
		var code := ""
		for index: int in range(LENGTH):
			code += ALPHABET[int(bytes[index]) % ALPHABET.length()]
		if not existing.has(code):
			return code
	return ""
