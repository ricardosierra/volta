extends GutTest

## O que acontece quando dois Runners se encontram, e o rastro que não pode sumir sozinho.

const CELL: float = 16.0
const TICK: float = 1.0 / 60.0

var _director: MatchDirector
var _a: Runner
var _b: Runner


func before_each() -> void:
	var definition := ArenaDefinition.new()
	definition.width_cells = 80
	definition.height_cells = 80
	definition.cell_size = CELL
	definition.spawn_points = [Vector2(100.0, 100.0), Vector2(1180.0, 1180.0)]
	_director = add_child_autofree(MatchDirector.new())
	_director.set_physics_process(false)
	_director.arena = Arena.new(definition)
	var mode := Resource.new()
	mode.set_meta("bot_count", 1)
	_director.setup_match(mode)
	_director.ai_scheduler.bots.clear()
	_a = _director.runners[0]
	_b = _director.runners[1]


func _center(cell: Vector2i) -> Vector2:
	return (Vector2(cell) + Vector2(0.5, 0.5)) * CELL


func _place(runner: Runner, at: Vector2, direction: Vector2) -> void:
	runner.state.position = at
	runner.state.direction = direction
	runner.state.desired_direction = direction
	_director._last_cells[runner.state.id] = _director.grid.cell_at(at)


## Move sem passar pela repulsão, para testar só o território e o combate.
func _enter(moves: Dictionary) -> void:
	for runner in moves:
		(runner as Runner).state.position = _center(moves[runner])
	_director._advance_territory()
	_director._resolve_combat()


func _draw(runner: Runner, cells: Array[Vector2i]) -> void:
	_director._last_cells[runner.state.id] = cells[0]
	for cell in cells:
		_enter({runner: cell})


func _dead(runner: Runner) -> bool:
	return runner.state.fsm_state == RunnerState.State.ELIMINATED


func test_wobbling_on_a_cell_edge_keeps_the_arc() -> void:
	watch_signals(_director)
	_place(_a, Vector2(640.0, 1100.0), Vector2.UP)
	for tick in range(150):
		_a.set_desired_direction(Vector2.UP.rotated(0.4 if tick / 6 % 2 == 0 else -0.4))
		_director.step(TICK)
	assert_signal_not_emitted(_director, "runner_backwashed", "tremer o dedo não é cruzar o próprio rastro")
	assert_gt(_director.arc_tracker_for(_a.state.id).length(), 20)


func test_a_real_loop_still_costs_the_arc() -> void:
	watch_signals(_director)
	_place(_a, Vector2(640.0, 640.0), Vector2.UP)
	for tick in range(90):
		_a.set_desired_direction(_a.state.direction.rotated(1.0))
		_director.step(TICK)
	assert_signal_emitted(_director, "runner_backwashed", "R6.1 continua valendo para uma volta de verdade")


func test_cutting_the_tip_kills_only_the_one_who_was_there() -> void:
	for swapped in [false, true]:
		before_each()
		var hunter := _b if swapped else _a
		var prey := _a if swapped else _b
		_draw(prey, [Vector2i(40, 40), Vector2i(41, 40), Vector2i(42, 40)])
		_draw(hunter, [Vector2i(42, 43), Vector2i(42, 42), Vector2i(42, 41)])
		_enter({hunter: Vector2i(42, 40)})
		assert_true(_dead(prey), "R5.1: a ponta também é Arc")
		assert_false(_dead(hunter), "quem entrou cortou, não foi cortado (trocado=%s)" % swapped)


func test_leaving_a_cell_the_rival_just_entered_is_not_a_cut() -> void:
	for swapped in [false, true]:
		before_each()
		var hunter := _b if swapped else _a
		var prey := _a if swapped else _b
		_draw(prey, [Vector2i(40, 40), Vector2i(41, 40), Vector2i(42, 40)])
		_draw(hunter, [Vector2i(42, 43), Vector2i(42, 42), Vector2i(42, 41)])
		_enter({hunter: Vector2i(42, 40), prey: Vector2i(43, 40)})
		assert_true(_dead(prey))
		assert_false(_dead(hunter), "o resultado não depende do runner_id (trocado=%s)" % swapped)


func test_head_on_runners_slide_past_each_other() -> void:
	_place(_a, Vector2(560.0, 640.0), Vector2.RIGHT)
	_place(_b, Vector2(720.0, 640.0), Vector2.LEFT)
	for tick in range(75):
		_director.step(TICK)
		if _dead(_a) or _dead(_b):
			break
	assert_true(_dead(_a) or _dead(_b) or _a.state.position.x > _b.state.position.x, "não travam cabeça com cabeça")


func test_an_arc_overwritten_by_a_rival_still_closes() -> void:
	var grid := TerritoryGrid.new()
	grid.setup(20, 20)
	grid.seed_claim(1, 5, 10, 5)
	var arc := ArcTracker.new(1, grid)
	arc.mark(Vector2i(8, 9), Vector2i(12, 9))
	arc.mark(Vector2i(12, 9), Vector2i(12, 5))
	arc.mark(Vector2i(12, 5), Vector2i(5, 5))
	arc.mark(Vector2i(5, 5), Vector2i(5, 7))
	var whole := SealSolver.solve(1, grid, arc).captured_cells.size()
	ArcTracker.new(2, grid).mark(Vector2i(14, 7), Vector2i(10, 7))
	assert_eq(SealSolver.solve(1, grid, arc).captured_cells.size(), whole, "o furo não deixa a captura vazar")


func test_bot_goes_around_its_own_arc() -> void:
	var brain := BotBrain.new(BotProfile.new())
	brain.configure(_a.state.id, _a.state.position, _director.arena.definition)
	brain._grid = _director.grid
	_director.arc_tracker_for(_a.state.id).mark(Vector2i(43, 36), Vector2i(43, 44))
	var from := _center(Vector2i(40, 40))
	var chosen := brain._around_own_arc(from, Vector2.RIGHT)
	assert_false(brain._own_arc_ahead(from, chosen), "desvia do próprio rastro")
	assert_eq(brain._around_own_arc(from, Vector2.LEFT), Vector2.LEFT, "caminho livre não muda")
