class_name DiceExpeditionStudy
extends RefCounted

const MAX_COMMANDS := 20000
const SEED_STRIDE := 104729

enum Progress { RUNNING, PAIR_COMPLETE, FAILED }

var _board: DiceExpeditionBoard
var _baseline: DiceExpeditionSettings
var _candidate: DiceExpeditionSettings
var _seed: int
var _completed := 0
var _totals: Array[Dictionary] = []
var _game: DiceExpeditionMatch
var _policy: DiceExpeditionBot
var _running_values: Dictionary
var _commands := 0
var _boss_attempts := 0
var _duels := 0
var _baseline_result: Dictionary = {}


func _init(board: DiceExpeditionBoard, candidate: DiceExpeditionSettings, seed_value: int) -> void:
	_board = board
	_policy = DiceExpeditionBot.new(_board)
	var values := candidate.values()
	values["humans"] = 0
	_candidate = DiceExpeditionSettings.create(values)
	_baseline = DiceExpeditionSettings.create({"seats": values.seats, "humans": 0,
		"bot_lookahead": values.bot_lookahead})
	_seed = seed_value
	for side: int in range(2):
		_totals.append({"qualifiers": 0, "bank": 0, "matches_without_winner": 0,
			"collapsed_zones": 0, "cards": 0, "cards_by_zone": [0, 0, 0],
			"boss_attempts": 0, "boss_kills": 0, "duels": 0})


func run_pair() -> bool:
	var progress := step(128)
	while progress == Progress.RUNNING:
		progress = step(128)
	return progress == Progress.PAIR_COMPLETE


## A bounded batch keeps the setup window responsive during a longer study.
func step(command_budget: int) -> Progress:
	if _game == null:
		var settings := _baseline if _baseline_result.is_empty() else _candidate
		_game = DiceExpeditionMatch.new(_seed + _completed * SEED_STRIDE, _board, settings)
		_running_values = settings.values()
		_commands = 0
		_boss_attempts = 0
		_duels = 0
	for index: int in range(command_budget):
		var state := _game.snapshot()
		if state.complete:
			state["boss_attempts"] = _boss_attempts
			state["duels"] = _duels
			_game = null
			if _baseline_result.is_empty():
				_baseline_result = state
				return Progress.RUNNING
			_accumulate(0, _baseline_result)
			_accumulate(1, state)
			_baseline_result = {}
			_completed += 1
			return Progress.PAIR_COMPLETE
		if _commands >= MAX_COMMANDS:
			return Progress.FAILED
		var action := _policy.choose(_game, state, _running_values)
		var result := _game.submit({"actor": state.actor, "revision": state.revision, "action": action})
		if not result.accepted:
			return Progress.FAILED
		_commands += 1
		_boss_attempts += int(action.kind == "attack_boss")
		_duels += int(action.kind == "attack_player")
	return Progress.RUNNING


func report() -> Dictionary:
	return {"pairs": _completed, "seats": _candidate.value("seats"),
		"baseline": _totals[0].duplicate(true), "candidate": _totals[1].duplicate(true)}


func _accumulate(side: int, state: Dictionary) -> void:
	var total := _totals[side]
	total.qualifiers += state.standings.size()
	total.matches_without_winner += int(state.winners.is_empty())
	total.collapsed_zones += 4 - state.first_closed_zone
	total.boss_attempts += state.boss_attempts
	total.boss_kills += int(state.boss_defeated_by >= 0)
	total.duels += state.duels
	for zone: int in range(3):
		var drawn: int = 50 - state.deck_remaining[zone]
		total.cards += drawn
		total.cards_by_zone[zone] += drawn
	for seat: int in state.standings:
		total.bank += state.players[seat].bank
