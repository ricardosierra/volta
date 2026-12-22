class_name AIScheduler
extends Node

## Reparte a CPU entre os bots: todos seguem o próprio rumo em todo tick, mas no máximo
## `max_evals_per_tick` montam percepção e decidem (docs/performance/performance-budget.md).
##
## O relógio de cada bot anda em todo tick. Antes ele só andava quando o bot era avaliado, e
## a reação ficava mais lenta quanto mais bots houvesse na partida.

var bots: Array = []
var current_idx: int = 0
var max_evals_per_tick: int = 2
var all_runners: Array[Runner] = []
var arena_definition: ArenaDefinition
var match_seed: int = 0
## Orbes coletáveis agora, em unidades da simulação; preenchido pelo MatchDirector.
var orbs: PackedVector2Array = PackedVector2Array()
var _perception := Perception.new()


func configure(arena: ArenaDefinition, runners: Array[Runner]) -> void:
	arena_definition = arena
	all_runners = runners
	current_idx = 0
	for entry in bots:
		_place(entry["brain"], entry["runner"])


func register_bot(runner: Runner, brain: BotBrain) -> void:
	if arena_definition:
		_place(brain, runner)
	bots.append({"runner": runner, "brain": brain})


func unregister(runner: Runner) -> void:
	bots = bots.filter(func(entry: Dictionary) -> bool: return entry["runner"] != runner)
	current_idx = 0


## O bot renasceu noutro lugar: a casa dele agora é ali.
func rehome(runner: Runner) -> void:
	for entry in bots:
		if entry["runner"] == runner:
			_place(entry["brain"], runner)


func tick(delta: float, grid: TerritoryGrid) -> void:
	if bots.is_empty() or not grid:
		return
	var evals := 0
	for offset in range(bots.size()):
		var entry: Dictionary = bots[(current_idx + offset) % bots.size()]
		var runner: Runner = entry["runner"]
		if runner.state.fsm_state == RunnerState.State.ELIMINATED:
			continue
		var brain: BotBrain = entry["brain"]
		var direction := Vector2.ZERO
		if brain.is_due(delta) and evals < max_evals_per_tick:
			evals += 1
			var context := _perception.gather(runner, all_runners, grid, brain.awareness_radius(), orbs)
			direction = brain.decide(context, delta)
		else:
			direction = brain.steer(runner)
		if direction.length_squared() > 0.01:
			runner.set_desired_direction(direction)
	current_idx = (current_idx + 1) % bots.size()


func _place(brain: BotBrain, runner: Runner) -> void:
	brain.configure(runner.state.id, runner.state.position, arena_definition, match_seed)
