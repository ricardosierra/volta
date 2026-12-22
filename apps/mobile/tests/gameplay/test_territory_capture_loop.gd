extends GutTest

## O laço completo de território dentro de uma partida real: sair do Claim desenha o Arc,
## voltar fecha a volta e captura (TER-04/TER-05, Fase 3, Plano 02-solver).
##
## Este é o teste que a queixa do usuário pede — "não está criando os círculos". Antes deste
## plano, `MatchDirector.step()` tinha só os comentários `# 3. mark arcs` e `# 5. resolve
## seals`, sem implementação: `SealSolver` e `SealApplier` existiam com ZERO chamadores em
## todo o projeto. Nenhum teste de unidade do solver pegava isso, porque todos o chamavam
## diretamente em vez de jogar uma partida.

const CELL: float = 16.0

var director: MatchDirector


func before_each() -> void:
	var definition := ArenaDefinition.new()
	definition.width_cells = 40
	definition.height_cells = 40
	definition.cell_size = CELL
	definition.spawn_points = [Vector2(320.0, 320.0), Vector2(160.0, 160.0)]

	director = MatchDirector.new()
	add_child_autofree(director)
	director.arena = Arena.new(definition)

	var mode := Resource.new()
	mode.set_meta("bot_count", 1)
	director.setup_match(mode)


func _cell_center(cx: int, cy: int) -> Vector2:
	return Vector2(float(cx) * CELL + CELL * 0.5, float(cy) * CELL + CELL * 0.5)


## Move o Runner por teletransporte célula a célula e roda só o passo de território, sem
## depender de velocidade nem de quantos ticks um trajeto levaria.
func _walk(runner: Runner, path: Array) -> void:
	for cell in path:
		runner.state.position = _cell_center(cell.x, cell.y)
		director._advance_territory()


func test_a_grade_existe_e_o_runner_nasce_com_claim() -> void:
	assert_not_null(director.grid, "setup_match() precisa criar a TerritoryGrid")
	var claimed := director.grid.claim_cells(0)
	assert_gt(claimed, 0, "o Runner nasceu sem Claim — nunca teria de onde sair")


func test_sair_do_claim_coloca_o_runner_em_drawing_trail() -> void:
	var runner := director.player_runner
	_walk(runner, [Vector2i(20, 20), Vector2i(20, 14)])
	assert_eq(
		runner.state.fsm_state,
		RunnerState.State.DRAWING_TRAIL,
		"fora do proprio Claim o Runner tem que estar desenhando o Arc"
	)


func test_step_completo_mantem_o_arc_novo_sem_backwash_imediato() -> void:
	var runner := director.player_runner
	runner.state.desired_direction = Vector2.UP
	director.step(0.5)

	assert_eq(runner.state.fsm_state, RunnerState.State.DRAWING_TRAIL, "sair do Claim deve manter DrawingTrail")
	assert_gt(director.arc_tracker_for(runner.state.id).length(), 0, "o Arc criado pelo movimento nao pode ser apagado no mesmo tick")


func test_runner_parado_na_ponta_do_arc_nao_sofre_backwash_falso() -> void:
	var runner := director.player_runner
	director.step(0.3)
	var tracker := director.arc_tracker_for(runner.state.id)
	var length_after_leaving := tracker.length()

	# Este segundo tick ainda esta na mesma célula: a ponta do Arc continua sob o Runner,
	# mas isso não é uma auto-interseção.
	director.step(0.01)

	assert_gt(length_after_leaving, 0, "o primeiro tick deveria criar um Arc")
	assert_eq(tracker.length(), length_after_leaving, "a ponta do Arc não pode causar Backwash sozinha")


func test_a_volta_fechada_captura_territorio() -> void:
	var runner := director.player_runner
	var antes := director.grid.claim_cells(0)

	# Sai do Claim, faz um retângulo largo em volta e volta para dentro.
	_walk(runner, [
		Vector2i(20, 20),
		Vector2i(20, 12), Vector2i(28, 12), Vector2i(28, 28),
		Vector2i(12, 28), Vector2i(12, 12), Vector2i(20, 12),
		Vector2i(20, 20),
	])

	var depois := director.grid.claim_cells(0)
	assert_gt(depois, antes, "fechar a volta nao capturou nada — o Seal nao rodou")
	assert_eq(runner.state.fsm_state, RunnerState.State.SAFE, "de volta ao Claim, o Runner esta seguro")


func test_captura_emite_territory_changed_para_a_apresentacao() -> void:
	watch_signals(director)
	var runner := director.player_runner
	_walk(runner, [
		Vector2i(20, 20),
		Vector2i(20, 12), Vector2i(28, 12), Vector2i(28, 28),
		Vector2i(12, 28), Vector2i(12, 12), Vector2i(20, 12),
		Vector2i(20, 20),
	])
	assert_signal_emitted(
		director,
		"territory_changed",
		"sem este sinal a apresentacao nunca sabe que precisa redesenhar"
	)


func test_andar_dentro_do_proprio_claim_nao_captura_nada() -> void:
	var runner := director.player_runner
	var antes := director.grid.claim_cells(0)
	_walk(runner, [Vector2i(20, 20), Vector2i(21, 20), Vector2i(20, 20)])
	assert_eq(director.grid.claim_cells(0), antes, "andar dentro de casa nao pode capturar")


func test_atravessar_arc_inimigo_em_um_tick_mata_o_dono() -> void:
	var runner := director.player_runner
	var enemy := director.runners[1]
	var enemy_tracker := director.arc_tracker_for(enemy.state.id)
	enemy_tracker.mark(Vector2i(10, 10), Vector2i(10, 14))
	enemy.state.position = _cell_center(30, 30)
	director._last_cells[enemy.state.id] = Vector2i(30, 30)

	# O jogador salta quatro células em um único tick e cruza (10, 12), que já era Arc inimigo.
	runner.state.position = _cell_center(12, 12)
	director._last_cells[runner.state.id] = Vector2i(8, 12)
	director._advance_territory()
	director._resolve_combat()

	assert_eq(
		enemy.state.fsm_state,
		RunnerState.State.ELIMINATED,
		"cruzar um Arc em alta velocidade precisa eliminar o dono do Arc"
	)


func test_squeeze_elimina_runner_que_perdeu_o_ultimo_claim() -> void:
	var enemy := director.runners[1]
	enemy.state.protection = 0.0 # a proteção de nascimento (R2.4) já passou
	var enemy_cells := PackedInt32Array()
	for idx in range(director.grid.cell_count):
		var x := idx % director.grid.width
		var y := idx / director.grid.width
		if director.grid.owner_of(x, y) == enemy.state.id:
			enemy_cells.append(idx)

	var result := SealResult.new()
	result.runner_id = director.player_runner.state.id
	result.captured_cells = enemy_cells
	result.stolen_from_owners[enemy.state.id] = enemy_cells.size()
	director.seal_applier.apply(result, director.grid, director.arc_tracker_for(0))

	assert_eq(enemy.state.fsm_state, RunnerState.State.ELIMINATED, "Squeeze precisa eliminar o Runner sem Claim")
	assert_eq(director.grid.claim_cells(enemy.state.id), 0, "o Claim do Runner espremido precisa ser liberado")


func test_vitoria_emite_quando_o_jogador_elimina_todos_os_rivais() -> void:
	watch_signals(director)
	for runner in director.runners:
		if runner.state.id != director.player_runner.state.id:
			runner.state.fsm_state = RunnerState.State.ELIMINATED

	director._resolve_combat()

	assert_signal_emitted(director, "player_won", "eliminar o ultimo rival precisa declarar a vitoria")


func test_vitoria_emite_apos_squeeze_do_ultimo_rival() -> void:
	watch_signals(director)
	var enemy := director.runners[1]
	enemy.state.protection = 0.0 # a proteção de nascimento (R2.4) já passou
	director.grid.release_claim(enemy.state.id)
	director._on_squeezed(enemy.state.id, director.player_runner.state.id)

	assert_signal_emitted(director, "player_won", "zerar o ultimo Claim inimigo tambem precisa vencer")
