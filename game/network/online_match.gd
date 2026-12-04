extends DiceExpeditionMatch
## A presentation-only projection. Authoritative rules stay on the server.
var view: Dictionary = {}

func snapshot() -> Dictionary:
	return view.state.duplicate(true)

func private_snapshot(actor: int) -> Dictionary:
	if actor != int(view.seat):
		return {}
	var hand: Dictionary = view.hand.duplicate(true)
	# JSON arrays lose GDScript's element type. Rebuild the owner-only card pools
	# before passing them to typed totals and other presentation helpers.
	for key: String in ["carried", "banked"]:
		var cards: Array[int] = []
		for value: Variant in hand.get(key, []):
			cards.append(int(value))
		hand[key] = cards
	return hand

func legal_actions(actor: int) -> Array[Dictionary]:
	var actions: Array[Dictionary] = []
	if actor == int(view.seat):
		for action: Dictionary in view.actions:
			actions.append(action)
	return actions

func board_layout() -> Dictionary:
	return view.layout.duplicate(true)

func settings_values() -> Dictionary:
	return view.settings.duplicate(true)

func shop_price(_actor: int, item: String) -> int:
	return int(view.prices.get(item, 0))

func open_mining_sites(_actor: int) -> Array[int]:
	var sites: Array[int] = []
	for tile: Variant in view.sites:
		sites.append(int(tile))
	return sites

func serialize() -> Dictionary:
	return {"seed": "0", "layout": board_layout()}
