extends GutTest

## R6.2 e R6.3: errar custa velocidade e Surge, e a parede cobra uma vez só. Antes a
## penalidade não existia e encostar na borda apagava o Arc a cada tick.

const TICK: float = 1.0 / 60.0

var _director: MatchDirector


func before_each() -> void:
	var definition := ArenaDefinition.new()
	definition.width_cells = 40
	definition.height_cells = 40
	definition.cell_size = 16.0
	definition.spawn_points = [Vector2(320.0, 320.0), Vector2(160.0, 160.0)]
	_director = add_child_autofree(MatchDirector.new())
	_director.set_physics_process(false)
	_director.arena = Arena.new(definition)
	_director.setup_match(Resource.new())


func _run(seconds: float) -> void:
	for tick in range(int(seconds / TICK)):
		_director.step(TICK)


func test_backwash_slows_the_runner_and_then_wears_off() -> void:
	var player := _director.player_runner
	var normal := player.stats.get_speed()
	_director._apply_backwash(player.state.id)
	_director.step(TICK)
	assert_almost_eq(player.stats.get_speed(), normal * 0.6, 0.01, "balance.md §3: -40 %")
	_run(1.3)
	assert_almost_eq(player.stats.get_speed(), normal, 0.01, "a penalidade dura 1,2 s")


func test_backwash_clears_the_surge() -> void:
	var id := _director.player_runner.state.id
	_director.surge_service.register(id, SurgeService.Kind.SEAL, 0.0)
	assert_eq(_director.surge_service.level_at(id, 0.0), 1)
	_director._apply_backwash(id)
	assert_eq(_director.surge_service.level_at(id, 0.0), 0, "R6.3: o Surge cai a zero")


func test_sliding_along_a_wall_costs_the_arc_only_once() -> void:
	watch_signals(_director)
	var player := _director.player_runner
	player.state.position = Vector2(620.0, 320.0)
	_director._last_cells[player.state.id] = _director.grid.cell_at(player.state.position)
	player.state.direction = Vector2.RIGHT
	player.state.desired_direction = Vector2.RIGHT
	_run(0.8)
	assert_signal_emit_count(_director, "runner_backwashed", 1, "R6.2: um contato, um Backwash")
	assert_true(player.state.touching_wall)


func test_hitting_a_wall_head_on_slides_instead_of_stopping() -> void:
	var player := _director.player_runner
	player.state.position = Vector2(630.0, 200.0)
	player.state.direction = Vector2.RIGHT
	player.state.desired_direction = Vector2.RIGHT
	var start := player.state.position.y
	_run(0.5)
	assert_gt(absf(player.state.position.y - start), 40.0, "de frente para a parede, o Runner desliza")


func test_blocked_rect_is_solid() -> void:
	_director.arena.definition.blocked_rects = [Rect2(400.0, 280.0, 64.0, 80.0)]
	var player := _director.player_runner
	player.state.position = Vector2(390.0, 320.0)
	player.state.direction = Vector2.RIGHT
	player.state.desired_direction = Vector2.RIGHT
	_run(0.4)
	assert_false(_director.arena.definition.blocked_rects[0].has_point(player.state.position))


func test_bodies_push_each_other_apart_without_dying() -> void:
	var definition := _director.arena.definition
	_director.arena = Arena.new(definition)
	var mode := Resource.new()
	mode.set_meta("bot_count", 1)
	_director.setup_match(mode)
	var a := _director.runners[0]
	var b := _director.runners[1]
	b.state.position = a.state.position + Vector2(4.0, 0.0)
	_director.conditions.separate(_director.runners)
	var reach := _director.balances.runner.collision_radius * 2.0
	assert_gte(a.state.position.distance_to(b.state.position), reach - 0.1, "R5.3: a soma dos dois raios")
	assert_ne(a.state.fsm_state, RunnerState.State.ELIMINATED)


func test_spawn_protection_ends_when_leaving_the_claim() -> void:
	var player := _director.player_runner
	assert_true(player.state.is_protected(), "R2.4: nasce protegido")
	player.state.position = Vector2(480.0, 320.0)
	_director.conditions.tick(TICK, _director.runners, _director.grid)
	assert_false(player.state.is_protected(), "R2.4: cai ao sair do próprio Claim")
