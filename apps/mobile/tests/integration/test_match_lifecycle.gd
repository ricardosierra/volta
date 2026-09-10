extends GutTest

## FSM do jogo através do MatchDirector real (MOVE-001/002, ACCEPTANCE A02-08, ROADMAP
## Fase 2 critério de sucesso #6). A cobertura da StateMachine isolada já está em
## test_game_state.gd (Plano 02-02) — este teste prova o mesmo ciclo através do
## MatchDirector de verdade, do jeito que root.gd o usa.

func _new_director_in_countdown(bot_count: int = 0) -> MatchDirector:
	var director: MatchDirector = add_child_autofree(MatchDirector.new())
	var definition := ArenaDefinition.new()
	definition.spawn_points = [Vector2(320.0, 320.0), Vector2(160.0, 160.0)]
	director.arena = Arena.new(definition)
	var config := Resource.new()
	config.set_meta("bot_count", bot_count)
	director.setup_match(config)
	return director

func test_setup_match_advances_from_boot_to_countdown() -> void:
	var director := _new_director_in_countdown()
	assert_eq(director.game_state.current_state(), GameState.Id.COUNTDOWN)

func test_full_cycle_reaches_results_and_can_restart() -> void:
	var director := _new_director_in_countdown()

	director.game_state.request_transition(GameState.Id.PLAYING)
	assert_eq(director.game_state.current_state(), GameState.Id.PLAYING)

	director.game_state.request_transition(GameState.Id.PAUSED)
	assert_eq(director.game_state.current_state(), GameState.Id.PAUSED)

	director.game_state.request_transition(GameState.Id.PLAYING)
	assert_eq(director.game_state.current_state(), GameState.Id.PLAYING)

	director.game_state.request_transition(GameState.Id.RESULTS)
	assert_eq(director.game_state.current_state(), GameState.Id.RESULTS)

	director.game_state.request_transition(GameState.Id.LOADING)
	assert_eq(director.game_state.current_state(), GameState.Id.LOADING, "Results -> Loading (jogar de novo)")


func test_player_victory_ends_match_and_emits_result() -> void:
	var director := _new_director_in_countdown(1)
	director.game_state.request_transition(GameState.Id.PLAYING)
	watch_signals(director)

	director.runners[1].state.fsm_state = RunnerState.State.ELIMINATED
	director.step(1.0 / 60.0)

	assert_eq(director.game_state.current_state(), GameState.Id.RESULTS,
		"eliminar o ultimo rival precisa sair de PLAYING")
	assert_signal_emitted(director, "match_ended",
		"a vitoria precisa produzir o resultado consumido pela tela final")
	var result: MatchResult = get_signal_parameters(director, "match_ended", 0)[0]
	assert_eq(result.winner_id, director.player_runner.state.id)
	assert_eq(result.cause, "LAST_MAN_STANDING")
