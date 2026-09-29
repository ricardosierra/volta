extends GutTest

## R7.1: a partida termina por tempo, meta de dominio ou ultimo em pe. Antes deste teste
## check_end_conditions() nao tinha chamador e a partida nunca acabava por nenhum dos tres.

var _director: MatchDirector


func _start(bots: int, time_limit: float, target: float) -> void:
	var definition := ArenaDefinition.new()
	definition.width_cells = 40
	definition.height_cells = 40
	definition.cell_size = 16.0
	definition.spawn_points = [Vector2(320.0, 320.0), Vector2(160.0, 160.0)]
	_director = MatchDirector.new()
	add_child_autofree(_director)
	_director.arena = Arena.new(definition)
	var config := Resource.new()
	config.set_meta("bot_count", bots)
	config.set_meta("time_limit_sec", time_limit)
	config.set_meta("domination_target", target)
	_director.setup_match(config)
	_director.game_state.request_transition(GameState.Id.PLAYING)
	watch_signals(_director)
	assert_eq(_director.game_state.current_state(), GameState.Id.PLAYING, "precisa estar em PLAYING")


func test_time_limit_ends_the_match() -> void:
	_start(1, 10.0, 0.0)
	_director.time_elapsed = 10.0
	_director.check_end_conditions(_director.grid)
	assert_signal_emitted(_director, "match_ended")


func test_zero_time_limit_never_ends_by_time() -> void:
	_start(1, 0.0, 0.0)
	_director.time_elapsed = 9999.0
	_director.check_end_conditions(_director.grid)
	assert_signal_not_emitted(_director, "match_ended", "Endless/Survival nao tem tempo")


func test_zero_domination_target_means_no_target() -> void:
	_start(1, 180.0, 0.0)
	_director.check_end_conditions(_director.grid)
	assert_signal_not_emitted(_director, "match_ended")


func test_domination_target_ends_the_match_for_the_leader() -> void:
	_start(1, 180.0, 0.0001)
	_director.check_end_conditions(_director.grid)
	assert_signal_emitted(_director, "match_ended", "o Claim inicial ja passa de 0,01 %")


func test_player_elimination_ends_the_match() -> void:
	_start(2, 180.0, 0.0)
	_director.player_runner.state.fsm_state = RunnerState.State.ELIMINATED
	_director.check_end_conditions(_director.grid)
	assert_signal_emitted(_director, "match_ended")


func test_match_rules_resource_is_the_source_of_the_targets() -> void:
	_director = MatchDirector.new()
	add_child_autofree(_director)
	_director.arena = Arena.new(ArenaDefinition.new())
	var rules := load("res://resources/config/modes/classic.tres") as MatchRules
	rules.bot_count = 1
	_director.setup_match(rules)
	assert_eq(_director.time_limit_sec, 180.0)
	assert_almost_eq(_director.domination_target, 0.6, 0.0001, "balance.md §8: Classic 60 %")
