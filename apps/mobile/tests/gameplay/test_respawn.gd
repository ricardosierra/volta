extends GutTest

## Respawn (balance.md §8, R8.4, E10). Antes o passo 7 do step() era so um comentario:
## quem morria ficava eliminado ate o fim da partida.

var _director: MatchDirector


func _start(respawn: bool, delay: float = 1.5, bots: int = 1) -> void:
	var definition := ArenaDefinition.new()
	definition.width_cells = 60
	definition.height_cells = 60
	definition.cell_size = 16.0
	definition.spawn_points = [Vector2(160.0, 160.0), Vector2(800.0, 800.0), Vector2(160.0, 800.0)]
	_director = MatchDirector.new()
	add_child_autofree(_director)
	_director.arena = Arena.new(definition)
	var config := Resource.new()
	config.set_meta("bot_count", bots)
	config.set_meta("respawn_enabled", respawn)
	config.set_meta("respawn_delay", delay)
	_director.setup_match(config)
	watch_signals(_director)


func _kill(index: int) -> Runner:
	var victim := _director.runners[index]
	_director._apply_break(victim.state.id, 0)
	assert_eq(victim.state.fsm_state, RunnerState.State.ELIMINATED)
	return victim


func test_runner_respawns_after_the_delay() -> void:
	_start(true, 1.5)
	var victim := _kill(1)
	_director._tick_respawns(1.4)
	assert_eq(victim.state.fsm_state, RunnerState.State.ELIMINATED, "ainda nao passou o atraso")
	_director._tick_respawns(0.2)
	assert_ne(victim.state.fsm_state, RunnerState.State.ELIMINATED, "renasceu")
	assert_signal_emitted(_director, "runner_respawned")


func test_respawned_runner_has_claim_again() -> void:
	_start(true, 0.5)
	var victim := _kill(1)
	assert_eq(_director.grid.claim_percent(victim.state.id), 0.0, "R5.5: morto perde o Claim")
	_director._tick_respawns(0.6)
	assert_gt(_director.grid.claim_percent(victim.state.id), 0.0)


func test_no_respawn_in_modes_without_it() -> void:
	_start(false)
	var victim := _kill(1)
	_director._tick_respawns(60.0)
	assert_eq(victim.state.fsm_state, RunnerState.State.ELIMINATED, "Survival nao renasce")
	assert_signal_not_emitted(_director, "runner_respawned")


func test_respawn_picks_the_spawn_point_farthest_from_living_runners() -> void:
	_start(true, 0.5, 2)
	var victim := _kill(1)
	var others: Array[Vector2] = []
	for r in _director.runners:
		if r.state.id != victim.state.id and r.state.fsm_state != RunnerState.State.ELIMINATED:
			others.append(r.state.position)
	_director._tick_respawns(0.6)
	var chosen := victim.state.position
	for point in _director.arena.definition.spawn_points:
		var chosen_nearest := INF
		var point_nearest := INF
		for o in others:
			chosen_nearest = minf(chosen_nearest, o.distance_to(chosen))
			point_nearest = minf(point_nearest, o.distance_to(point))
		assert_gte(chosen_nearest, point_nearest - 0.01, "R8.4: nenhum ponto melhor que o escolhido")


func test_respawn_avoids_a_spawn_point_on_enemy_claim() -> void:
	_start(true, 0.5, 1)
	var victim := _kill(1)
	# O ponto (800, 800) seria o mais distante do jogador, mas tem Claim dele em cima.
	var far_point := Vector2(800.0, 800.0)
	var cell := _director.grid.cell_at(far_point)
	_director.grid.seed_claim(_director.player_runner.state.id, cell.x, cell.y, 5)
	_director._tick_respawns(0.6)
	assert_ne(victim.state.position, far_point, "E10: nao renasce em cima de Claim alheio")
	assert_eq(victim.state.position, Vector2(160.0, 800.0), "o outro ponto livre")


func test_respawn_uses_the_farthest_point_when_every_spawn_is_taken() -> void:
	_start(true, 0.5, 2)
	var victim := _kill(1)
	_director._tick_respawns(0.6)
	assert_ne(victim.state.fsm_state, RunnerState.State.ELIMINATED, "sem ponto livre ainda renasce")


func test_respawn_resets_speed_effects() -> void:
	_start(true, 0.5)
	var victim := _director.runners[1]
	var speed := victim.stats.get_speed()
	victim.stats.speed_multiplier = 1.45
	_director._apply_break(victim.state.id, 0)
	_director._tick_respawns(0.6)
	assert_eq(victim.stats.get_speed(), speed)


func test_match_does_not_end_by_elimination_while_respawn_is_on() -> void:
	_start(true, 1.5, 2)
	_director.game_state.request_transition(GameState.Id.PLAYING)
	_kill(1)
	_kill(2)
	_director.check_end_conditions(_director.grid)
	assert_signal_not_emitted(_director, "match_ended", "com respawn, eliminado e temporario")
	_director.player_runner.state.fsm_state = RunnerState.State.ELIMINATED
	_director.check_end_conditions(_director.grid)
	assert_signal_not_emitted(_director, "match_ended", "nem a morte do jogador")
