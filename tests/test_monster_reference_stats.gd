extends SceneTree

const Match := preload("res://game/simulation/dice_expedition_match.gd")
const Settings := preload("res://game/simulation/dice_expedition_settings.gd")
const Enemy := preload("res://game/simulation/dice_enemy_combat.gd")
const Rules := preload("res://game/simulation/dice_expedition_rules.gd")
var failures := 0

func _initialize() -> void:
	var settings := Settings.create()
	var reference: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(
		"res://tests/fixtures/monster_reference_20261206.json"))
	var model := Enemy.new()
	var report: Array[Dictionary] = []
	for zone: int in range(1, 4):
		for profile: int in range(3):
			var old: Array = Enemy.LEGACY_PROFILES[zone - 1][profile]
			var current := settings.monster_profile(zone, profile)
			var expected: Array = reference.profiles[zone - 1][profile]
			check(current[0] == int(expected[0]), "default HP matches the photographed setup")
			for face: int in range(6):
				check(current[1][face] == int(expected[1][face]),
					"all six attacks match the photographed setup")
			var old_odds := model.opposed_odds(old[0], 6, zone, 0, old[1], Enemy.SHIELD_BLOCK[zone]).x
			var new_odds := model.opposed_odds(current[0], 6, zone, 0, current[1], Enemy.SHIELD_BLOCK[zone]).x
			var displayed: Array = reference.visible_rounded_odds_at_two_energy[zone - 1][profile]
			for kit: int in range(displayed.size()):
				var bonus := zone if kit in [1, 3] else 0
				var shield: int = Enemy.SHIELD_BLOCK[zone] if kit in [2, 3] else 0
				var probability := model.opposed_odds(current[0], 2, bonus, 0, current[1], shield).x
				check(roundi(100.0 * probability) == int(displayed[kit]),
					"visible photo win percentages agree with the transcribed combat values")
			report.append({"zone": zone, "profile": Enemy.ARCHETYPES[profile],
				"hp": current[0], "faces": current[1], "reward": Rules.BOUNTY[zone - 1],
				"old_win": old_odds, "new_win": new_odds})
			var game := Match.new(29 + profile)
			var player := game._players[0]
			player.tile = [15, 28, 49][zone - 1]
			player.energy = 6
			player.sword = zone
			player.shield = zone
			game._decks[zone][0] = {"kind": "Monster", "name": "Reference profile",
				"value": current[0], "attack_faces": current[1].duplicate()}
			var before := game.serialize()
			check(not game.submit({"actor": 0, "revision": -1, "action": {"kind": "mine"}}).accepted
				and game.serialize() == before, "rejected action preserves the complete state and RNG")
			var result := game.submit({"actor": 0, "revision": 0, "action": {"kind": "mine"}})
			check(result.accepted, "reference-profile encounter is a legal command")
			if not result.accepted:
				continue
			var combat: Dictionary = result.events[1]
			for exchange: Dictionary in combat.exchanges:
				check(exchange.right.total == current[1][exchange.right.die - 1],
					"authoritative combat uses the exact printed face-to-attack lookup")
			var bounty: int = 0 if combat.lost else Rules.BOUNTY[zone - 1]
			check(combat.bounty == bounty and (player.carried.is_empty() if combat.lost
				else player.carried == [bounty]), "reward is carried gold only on victory")
	check(Enemy.boss_faces(settings.value("boss_attack")) == [5, 5, 6, 8, 11, 13],
		"new boss adds four to every attack face")
	var old_boss := model.opposed_odds(32, 9, 4, 0, Enemy.boss_faces(4), 5).x
	var new_boss := model.opposed_odds(settings.value("boss_hp"), 9, 4, 0, Enemy.boss_faces(8), 5).x
	check(new_boss < old_boss - 0.5 and new_boss > 0.0, "boss is much harder but still beatable")
	check(settings.value("boss_hp") == 28 and settings.value("boss_hoard") == 35 and Rules.BOUNTY == [1, 2, 3],
		"reward amounts do not change")
	for historical: bool in [false, true]:
		var overrides := {"enemy_profiles": Enemy.LEGACY_PROFILES.duplicate(true), "boss_attack": 4, "boss_hp": 32} if historical else {}
		var game := Match.new(842, null, Settings.create(overrides))
		for action: Dictionary in [{"kind": "move", "tile": 12}, {"kind": "mine"}]:
			var state := game.snapshot()
			check(game.submit({"actor": state.actor, "revision": state.revision, "action": action}).accepted,
				"save fixture follows accepted commands")
		var saved := game.serialize()
		if historical:
			# Older default saves may omit these fields; replay must retain their old tables.
			saved.settings.erase("enemy_profiles")
			saved.settings.erase("boss_attack")
			saved.settings.erase("boss_hp")
		var restored := Match.restore(saved)
		check(restored != null, "new and missing-setting historical saves restore")
		if restored != null:
			check(restored.serialize() == game.serialize(), "save restores exact deck order, state and RNG")
			var state := game.snapshot()
			var command := {"actor": state.actor, "revision": state.revision, "action": {"kind": "end_turn"}}
			check(restored.submit(command).events == game.submit(command).events
				and restored.serialize() == game.serialize(), "saved matches continue deterministically")
	var custom_profiles: Array = Enemy.LEGACY_PROFILES.duplicate(true)
	custom_profiles[0][0] = [15, [1, 2, 3, 4, 5, 6]]
	var custom := Match.new(51, null, Settings.create({"enemy_profiles": custom_profiles, "boss_attack": 6}))
	var copy := Match.restore(custom.serialize())
	check(copy != null and copy.settings_values().enemy_profiles == custom_profiles
		and copy.settings_values().boss_attack == 6, "explicit custom profiles and boss values override historical fallbacks")
	if failures == 0:
		print("REFERENCE_MONSTER_ODDS " + JSON.stringify({"regular": report,
			"boss": {"old_win": old_boss, "new_win": new_boss, "faces": Enemy.boss_faces(8)}}))
		print("PASS: reference monster defaults, rewards and save compatibility")
	quit(1 if failures else 0)

func check(ok: bool, reason: String) -> void:
	if not ok:
		failures += 1
		push_error(reason)
