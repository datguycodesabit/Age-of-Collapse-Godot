extends SceneTree
func _initialize() -> void:
	var settings := DiceExpeditionSettings.create({"seats": 1, "humans": 1, "start_energy": 10,
		"monsters_1": 40, "treasures_1": 0})
	var board := DiceExpeditionBoard.create(DiceExpeditionRules.ROWS, DiceExpeditionRules.GATES)
	for seed_value: int in range(1, 100):
		var match_game := DiceExpeditionMatch.new(seed_value, board, settings)
		var result := match_game.submit({"actor": 0, "revision": 0, "action": {"kind": "move", "tile": 12}})
		if result.accepted and match_game.serialize().decks[1][0].kind == "Monster":
			var serialized := match_game.serialize()
			assert(DiceExpeditionMatch.restore(serialized) != null)
			assert(DiceExpeditionMatchFile.write("/tmp/aoc-startup-fixture.json", match_game) == OK)
			assert(DiceExpeditionMatchFile.read("/tmp/aoc-startup-fixture.json") != null)
			print("PASS: replay-validated browser combat fixture seed ", seed_value)
			quit()
			return
	quit(1)
