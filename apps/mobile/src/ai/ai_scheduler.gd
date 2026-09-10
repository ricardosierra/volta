class_name AIScheduler
extends Node

var bots: Array = []
var current_idx: int = 0
var max_evals_per_tick: int = 2
var all_runners: Array[Runner] = []
var arena_definition: ArenaDefinition
var _perception := Perception.new()


func configure(arena: ArenaDefinition, runners: Array[Runner]) -> void:
	arena_definition = arena
	all_runners = runners
	current_idx = 0
	for entry in bots:
		var runner: Runner = entry["runner"]
		var brain: BotBrain = entry["brain"]
		brain.configure(runner.state.id, runner.state.position, arena_definition)


func register_bot(runner: Runner, brain: BotBrain) -> void:
	if arena_definition:
		brain.configure(runner.state.id, runner.state.position, arena_definition)
	bots.append({"runner": runner, "brain": brain})


func tick(delta: float, grid: TerritoryGrid) -> void:
	if bots.is_empty() or not grid:
		return

	var evals := 0
	while evals < max_evals_per_tick and evals < bots.size():
		var entry: Dictionary = bots[current_idx]
		var runner: Runner = entry["runner"]
		var brain: BotBrain = entry["brain"]
		if runner.state.fsm_state != RunnerState.State.ELIMINATED:
			var context := _perception.gather(runner, all_runners, grid, brain.awareness_radius())
			var direction := brain.decide(context, delta)
			if direction.length_squared() > 0.01:
				runner.set_desired_direction(direction)

		current_idx = (current_idx + 1) % bots.size()
		evals += 1
