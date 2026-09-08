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
	definition.spawn_points = [Vector2(320.0, 320.0)]

	director = MatchDirector.new()
	add_child_autofree(director)
	director.arena = Arena.new(definition)

	var mode := Resource.new()
	mode.set_meta("bot_count", 0)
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
