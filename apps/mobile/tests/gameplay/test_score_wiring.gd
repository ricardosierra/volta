extends GutTest

## Pontuacao (balance.md §4). Antes o ScoreService nunca era instanciado e usava numeros
## proprios (10/15/500) em vez dos do documento (4 × 1,6, risco ate 2,5×, break 600).

var _director: MatchDirector


func _start() -> void:
	var definition := ArenaDefinition.new()
	definition.width_cells = 40
	definition.height_cells = 40
	definition.cell_size = 16.0
	definition.spawn_points = [Vector2(320.0, 320.0), Vector2(160.0, 160.0)]
	_director = MatchDirector.new()
	add_child_autofree(_director)
	_director.arena = Arena.new(definition)
	var config := Resource.new()
	config.set_meta("bot_count", 1)
	_director.setup_match(config)


func test_seal_with_fresh_cells_pays_cell_value_times_risk() -> void:
	var scores := ScoreService.new()
	scores.handle_seal(0, 10, {}, 0)
	assert_eq(scores.total_of(0), 40, "10 celulas × CELL_VALUE 4, sem risco")
	var risky := ScoreService.new()
	risky.handle_seal(0, 10, {}, 150)
	assert_eq(risky.total_of(0), 80, "Arc de 150 celulas dobra: 1 + 150/150")


func test_risk_multiplier_is_capped() -> void:
	var scores := ScoreService.new()
	scores.handle_seal(0, 10, {}, 100000)
	assert_eq(scores.total_of(0), 100, "teto 1 + 1,5 = 2,5×")


func test_stolen_cells_pay_1_6x() -> void:
	var scores := ScoreService.new()
	scores.handle_seal(0, 10, {1: 10}, 0)
	assert_eq(scores.total_of(0), 64, "10 roubadas × 4 × 1,6")


func test_final_push_multiplies_the_seal() -> void:
	var scores := ScoreService.new()
	scores.handle_seal(0, 10, {}, 0, 1.25)
	assert_eq(scores.total_of(0), 50)


func test_break_pays_600_and_chains_within_the_window() -> void:
	var scores := ScoreService.new()
	scores.handle_break(0, 0.0)
	assert_eq(scores.total_of(0), 600)
	scores.handle_break(0, 5.0)
	assert_eq(scores.total_of(0), 600 + 900, "segundo Break na janela: +300")
	scores.handle_break(0, 100.0)
	assert_eq(scores.total_of(0), 600 + 900 + 600, "fora da janela a cadeia recomeca")


func test_break_streak_bonus_is_capped() -> void:
	var scores := ScoreService.new()
	for i in 10:
		scores.handle_break(0, float(i))
	var state: ScoreState = scores.runner_scores[0]
	assert_eq(state.break_points, 600 + 900 + 1200 + 1500 + 1800 + 2100 + 2100 + 2100 + 2100 + 2100)


func test_survival_pays_5_per_second_across_fractional_ticks() -> void:
	var scores := ScoreService.new()
	var runner := Runner.new(0, Vector2.ZERO, Vector2.UP)
	for i in 120:
		scores.handle_survival_tick([runner], 1.0 / 60.0)
	assert_eq(scores.total_of(0), 10, "2 s × 5")


func test_eliminated_runner_earns_no_survival() -> void:
	var scores := ScoreService.new()
	var runner := Runner.new(0, Vector2.ZERO, Vector2.UP)
	runner.state.fsm_state = RunnerState.State.ELIMINATED
	scores.handle_survival_tick([runner], 10.0)
	assert_eq(scores.total_of(0), 0)


func test_director_credits_the_killer_of_a_break() -> void:
	_start()
	_director._apply_break(1, 0)
	assert_eq(_director.score_service.total_of(0), 600)


func test_mutual_break_credits_nobody() -> void:
	_start()
	_director._apply_break(1, -1)
	assert_eq(_director.score_service.total_of(0), 0)


func test_director_credits_a_squeeze_killer() -> void:
	_start()
	# R2.4 protege quem acabou de nascer; aqui a proteção já passou.
	_director.runners[1].state.protection = 0.0
	_director._on_squeezed(1, 0)
	assert_eq(_director.score_service.total_of(0), 600 + 2000, "Break mais o bônus Squeeze (balance.md §6)")


func test_a_freshly_spawned_runner_is_not_squeezed() -> void:
	_start()
	_director.grid.release_claim(1)
	_director._on_squeezed(1, 0)
	assert_ne(_director.runners[1].state.fsm_state, RunnerState.State.ELIMINATED, "R2.4")
	assert_gt(_director.grid.claim_cells(1), 0, "recebe o Claim inicial de volta")


func test_final_score_adds_territory_placement_and_victory() -> void:
	var scores := ScoreService.new()
	scores.handle_seal(0, 100, {}, 0)
	var rows := [{"id": 0, "claim": 0.5, "score": 0}, {"id": 1, "claim": 0.1, "score": 0}]
	scores.finalize(rows, 1000)
	# 400 do Seal + 0,5 × 8000 + (100/1000) × 4000 + 2500 do 1º lugar, tudo × 1,25.
	assert_eq(rows[0]["score"], int(round((400 + 4000 + 400 + 2500) * 1.25)))
	assert_eq(rows[1]["score"], 800 + 1200, "2º lugar não leva o multiplicador de vitória")


func test_director_pays_survival_while_stepping() -> void:
	_start()
	for i in 120:
		_director.step(1.0 / 60.0)
	assert_gte(_director.score_service.total_of(0), 9, "cerca de 2 s × 5")
