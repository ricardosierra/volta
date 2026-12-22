class_name ModeRunner
extends RefCounted

## Mantém as regras extras do modo em andamento (MatchRules.rules) e o que elas precisam
## fazer no elenco: contar rivais vivos e trazer mais um.

signal announced(key: String, value: Variant)

const MAX_RUNNERS: int = 8

var rules: Array[ModeRule] = []
var _director: MatchDirector


func begin(director: MatchDirector, mode: MatchRules) -> void:
	_director = director
	rules.clear()
	if director.grid == null:
		return
	for script in mode.rules:
		var rule := script.new() as ModeRule
		rule.announced.connect(func(key: String, value: Variant) -> void: announced.emit(key, value))
		rules.append(rule)
		rule.begin(director)
	if not rules.is_empty():
		director.seal_applier.seal_completed.connect(_on_seal)


func tick(delta: float) -> void:
	for rule in rules:
		rule.tick(delta)


func alive_bots() -> int:
	return _director.runners.filter(func(r: Runner) -> bool:
		return r != _director.player_runner and r.state.fsm_state != RunnerState.State.ELIMINATED).size()


## Põe mais um rival no campo: reaproveita a vaga de quem caiu ou cria outra. Falso quando o
## campo já está cheio.
func bring_bot(archetype: String) -> bool:
	var composition: Array[String] = [archetype]
	var brain := BotBrain.new(BotRoster.profile_for(0, composition))
	for runner in _director.runners:
		if runner != _director.player_runner and runner.state.fsm_state == RunnerState.State.ELIMINATED:
			_director.ai_scheduler.unregister(runner)
			_director.ai_scheduler.register_bot(runner, brain)
			_director.respawn_now(runner.state.id)
			return true
	if _director.runners.size() >= MAX_RUNNERS:
		return false
	var runner := Runner.new(_director.next_runner_id(), Vector2.ZERO, Vector2.UP, _director.balances.runner)
	runner.state.fsm_state = RunnerState.State.ELIMINATED
	_director.runners.append(runner)
	_director.ai_scheduler.register_bot(runner, brain)
	_director.runner_spawned.emit(runner)
	_director.respawn_now(runner.state.id)
	return true


func _on_seal(runner_id: int, cells: PackedInt32Array, _stolen: Dictionary, _box: Rect2i) -> void:
	for rule in rules:
		rule.on_seal(runner_id, cells)
