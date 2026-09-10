extends GutTest

## Casos de mesa do TERR-006 (`.gsd/phases/03-territory-engine/TASKS.md`) que dependem só da
## FORMA do Arc — sem inimigo e sem Claim alheio envolvido. Os que envolvem Claim e outros
## Runners estão em `test_seal_solver_claims.gd`; os quatro de caracterização originais
## seguem em `test_seal_solver.gd`.
##
## Critério 2 da Fase 3 no ROADMAP: "SealSolver passa nos 30 casos de mesa". Cada teste aqui
## monta a grade à mão e declara o resultado esperado explícito — contagem e, onde cabe, o
## conjunto exato de células. Um teste que só afirma "capturou alguma coisa" não fecha caso
## nenhum: foi assim que `test_arco_encostado_na_borda_da_arena_nao_vaza` passava com um
## `assert_gt(size, 0)` que as 10 células do próprio Arc satisfaziam sozinhas.
##
## Regra do algoritmo que orienta todos os números abaixo (TASKS.md TERR-006 passo 3):
## **barreira é Claim próprio ∪ Arc próprio, e nada mais.** A borda da arena NÃO é barreira,
## células bloqueadas NÃO são barreira (só ficam de fora da captura, passo 4). Por isso um
## Arc aberto — U, ∩, linha — não fecha nada, mesmo encostado na parede.

const GRID_SIZE: int = 12

var grid: TerritoryGrid


func before_each() -> void:
	grid = TerritoryGrid.new()
	grid.setup(GRID_SIZE, GRID_SIZE, [])


# ─────────────────────────────────────────────────────────────────────────────
# Anel e variações
# ─────────────────────────────────────────────────────────────────────────────

## Caso "anel". Retângulo fechado de (2,2) a (6,6): 16 células de perímetro e 9 de interior.
func test_caso_anel_captura_perimetro_e_interior() -> void:
	var tracker := SealCaseBuilder.trace_arc(grid, 0,
		[Vector2i(2, 2), Vector2i(6, 2), Vector2i(6, 6), Vector2i(2, 6), Vector2i(2, 2)])

	var result := SealSolver.solve(0, grid, tracker)
	var coords := SealCaseBuilder.captured_coords(result, grid)

	assert_eq(tracker.length(), 16, "o perimetro 5x5 tem 16 celulas")
	assert_eq(result.captured_cells.size(), 25, "16 de arco + 9 de interior")
	assert_true(coords.has(Vector2i(4, 4)), "o centro do anel tem de ser capturado")
	assert_false(coords.has(Vector2i(7, 4)), "vazou para fora do anel")


## Caso "anel com ilha". Uma célula de Claim PRÓPRIO no meio do anel não é recapturada —
## já é nossa. O interior cai de 9 para 8; o total de 25 para 24.
func test_caso_anel_com_ilha_de_claim_proprio_nao_recaptura_a_ilha() -> void:
	grid.set_owner(4, 4, 0)
	var tracker := SealCaseBuilder.trace_arc(grid, 0,
		[Vector2i(2, 2), Vector2i(6, 2), Vector2i(6, 6), Vector2i(2, 6), Vector2i(2, 2)])

	var result := SealSolver.solve(0, grid, tracker)
	var coords := SealCaseBuilder.captured_coords(result, grid)

	assert_eq(result.captured_cells.size(), 24, "a ilha de claim proprio nao entra de novo")
	assert_false(coords.has(Vector2i(4, 4)), "recapturou a propria ilha")
	assert_eq(grid.owner_of(4, 4), 0, "a ilha continua nossa")


## Caso "com buraco". Mesmo princípio da ilha, com um buraco 2x2 de Claim próprio.
func test_caso_regiao_com_buraco_de_claim_proprio() -> void:
	SealCaseBuilder.fill_claim(grid, 0, Rect2i(3, 3, 2, 2))
	var tracker := SealCaseBuilder.trace_arc(grid, 0,
		[Vector2i(2, 2), Vector2i(6, 2), Vector2i(6, 6), Vector2i(2, 6), Vector2i(2, 2)])

	var result := SealSolver.solve(0, grid, tracker)

	assert_eq(result.captured_cells.size(), 21, "25 menos as 4 celulas do buraco proprio")
	assert_eq(SealCaseBuilder.captured_inside(result, grid, Rect2i(3, 3, 2, 2)), 0,
		"o buraco de claim proprio nao pode ser recapturado")


## Caso "com célula bloqueada dentro". Bloqueada não é barreira para o flood fill, mas o
## passo 4 do TERR-006 manda excluí-la da captura.
func test_caso_celula_bloqueada_dentro_nao_e_capturada() -> void:
	grid.setup(GRID_SIZE, GRID_SIZE, [Vector2i(4, 4)] as Array[Vector2i])
	var tracker := SealCaseBuilder.trace_arc(grid, 0,
		[Vector2i(2, 2), Vector2i(6, 2), Vector2i(6, 6), Vector2i(2, 6), Vector2i(2, 2)])

	var result := SealSolver.solve(0, grid, tracker)
	var coords := SealCaseBuilder.captured_coords(result, grid)

	assert_true(grid.is_blocked(4, 4), "a celula deveria estar bloqueada")
	assert_false(coords.has(Vector2i(4, 4)), "capturou uma celula bloqueada")
	assert_eq(result.captured_cells.size(), 24, "25 menos a celula bloqueada")


## Caso "região de 1 célula". Anel 3x3: 8 de arco, 1 de interior.
func test_caso_regiao_de_uma_unica_celula() -> void:
	var tracker := SealCaseBuilder.trace_arc(grid, 0,
		[Vector2i(3, 3), Vector2i(5, 3), Vector2i(5, 5), Vector2i(3, 5), Vector2i(3, 3)])

	var result := SealSolver.solve(0, grid, tracker)
	var coords := SealCaseBuilder.captured_coords(result, grid)

	assert_eq(result.captured_cells.size(), 9, "8 de arco + a unica celula interior")
	assert_true(coords.has(Vector2i(4, 4)), "a celula unica interior nao foi capturada")


# ─────────────────────────────────────────────────────────────────────────────
# Formas côncavas
# ─────────────────────────────────────────────────────────────────────────────

## Caso "forma em L". Região interna em L, sem nenhuma célula do braço que falta.
func test_caso_forma_em_l() -> void:
	var tracker := SealCaseBuilder.trace_arc(grid, 0, [
		Vector2i(2, 2), Vector2i(4, 2), Vector2i(4, 5),
		Vector2i(7, 5), Vector2i(7, 7), Vector2i(2, 7), Vector2i(2, 2),
	])

	var result := SealSolver.solve(0, grid, tracker)
	var coords := SealCaseBuilder.captured_coords(result, grid)

	assert_true(coords.has(Vector2i(3, 3)), "o braco vertical do L tem de ser capturado")
	assert_true(coords.has(Vector2i(6, 6)), "o braco horizontal do L tem de ser capturado")
	assert_false(coords.has(Vector2i(6, 3)), "a falta do L nao pode ser capturada")
	assert_false(coords.has(Vector2i(8, 6)), "vazou para fora do L")


## Caso "côncavo": um U preenchido e FECHADO por cima — a reentrância fica de fora.
func test_caso_concavo_deixa_a_reentrancia_de_fora() -> void:
	var tracker := SealCaseBuilder.trace_arc(grid, 0, [
		Vector2i(2, 2), Vector2i(2, 8), Vector2i(8, 8), Vector2i(8, 2),
		Vector2i(6, 2), Vector2i(6, 6), Vector2i(4, 6), Vector2i(4, 2), Vector2i(2, 2),
	])

	var result := SealSolver.solve(0, grid, tracker)
	var coords := SealCaseBuilder.captured_coords(result, grid)

	assert_true(coords.has(Vector2i(3, 4)), "a perna esquerda do U e' interna")
	assert_true(coords.has(Vector2i(7, 4)), "a perna direita do U e' interna")
	assert_true(coords.has(Vector2i(5, 7)), "a base do U e' interna")
	assert_false(coords.has(Vector2i(5, 3)), "a boca do U esta aberta para o exterior")


## Caso "formato de U": Arc ABERTO em cima. Não fecha nada — só as próprias células entram.
func test_caso_u_aberto_nao_captura_area() -> void:
	var tracker := SealCaseBuilder.trace_arc(grid, 0,
		[Vector2i(3, 2), Vector2i(3, 7), Vector2i(7, 7), Vector2i(7, 2)])

	var result := SealSolver.solve(0, grid, tracker)

	assert_eq(result.captured_cells.size(), tracker.length(),
		"um U aberto nao fecha regiao: so as celulas do proprio arco entram")


## Caso "U invertido": mesma coisa virada, aberto para baixo.
func test_caso_u_invertido_aberto_nao_captura_area() -> void:
	var tracker := SealCaseBuilder.trace_arc(grid, 0,
		[Vector2i(3, 7), Vector2i(3, 2), Vector2i(7, 2), Vector2i(7, 7)])

	var result := SealSolver.solve(0, grid, tracker)

	assert_eq(result.captured_cells.size(), tracker.length(),
		"um U invertido aberto nao fecha regiao")


# ─────────────────────────────────────────────────────────────────────────────
# Arcos degenerados
# ─────────────────────────────────────────────────────────────────────────────

## Caso "Arc de 2 células". Sem área interna possível.
func test_caso_arc_de_duas_celulas() -> void:
	var tracker := SealCaseBuilder.trace_arc(grid, 0, [Vector2i(4, 4), Vector2i(5, 4)])

	var result := SealSolver.solve(0, grid, tracker)

	assert_eq(tracker.length(), 2, "o arco tem exatamente 2 celulas")
	assert_eq(result.captured_cells.size(), 2, "um arco de 2 celulas nao fecha area")


## Caso "sem área interna": linha reta, ida e volta pela mesma fileira.
func test_caso_sem_area_interna() -> void:
	var tracker := SealCaseBuilder.trace_arc(grid, 0,
		[Vector2i(2, 4), Vector2i(6, 4), Vector2i(2, 4)])

	var result := SealSolver.solve(0, grid, tracker)

	assert_eq(tracker.length(), 5, "a volta pela mesma fileira nao acrescenta celula")
	assert_eq(result.captured_cells.size(), 5, "uma linha nao fecha area")


## Caso "Arc que sai e volta pela mesma célula". A revisita dispara `self_intersect` e não
## duplica a célula em `_cells` — o resultado não pode contar a mesma célula duas vezes.
func test_caso_arc_que_sai_e_volta_pela_mesma_celula() -> void:
	var tracker := SealCaseBuilder.trace_arc(grid, 0, [
		Vector2i(4, 4), Vector2i(4, 7), Vector2i(6, 7), Vector2i(6, 4), Vector2i(4, 4),
	])

	var result := SealSolver.solve(0, grid, tracker)
	var coords := SealCaseBuilder.captured_coords(result, grid)

	assert_eq(coords.size(), result.captured_cells.size(),
		"celula capturada duas vezes: captured_cells tem indice repetido")
	assert_true(coords.has(Vector2i(5, 5)), "o interior do anel estreito tem de ser capturado")


# ─────────────────────────────────────────────────────────────────────────────
# Casos grandes
# ─────────────────────────────────────────────────────────────────────────────

## Caso "região do mapa inteiro". O Arc corre pela borda toda: a bbox não tem anel externo,
## o flood fill não tem por onde começar e tudo lá dentro é capturado.
func test_caso_regiao_do_mapa_inteiro() -> void:
	var last: int = GRID_SIZE - 1
	var tracker := SealCaseBuilder.trace_arc(grid, 0, [
		Vector2i(0, 0), Vector2i(last, 0), Vector2i(last, last),
		Vector2i(0, last), Vector2i(0, 0),
	])

	var result := SealSolver.solve(0, grid, tracker)

	assert_eq(result.captured_cells.size(), grid.cell_count,
		"o arco na borda inteira captura o mapa todo")


## Caso "Arc no comprimento máximo": serpentina longa e aberta. Não fecha nada, e o custo
## não pode explodir em captura falsa.
func test_caso_arc_no_comprimento_maximo_aberto_nao_captura() -> void:
	var vertices: Array[Vector2i] = []
	for row in range(1, GRID_SIZE - 1, 2):
		vertices.append(Vector2i(1, row))
		vertices.append(Vector2i(GRID_SIZE - 2, row))
		vertices.append(Vector2i(GRID_SIZE - 2, row + 1))
		vertices.append(Vector2i(1, row + 1))

	var tracker := SealCaseBuilder.trace_arc(grid, 0, vertices)
	var result := SealSolver.solve(0, grid, tracker)

	assert_gt(tracker.length(), 40, "a serpentina precisa ser mesmo longa")
	assert_eq(result.captured_cells.size(), tracker.length(),
		"serpentina aberta nao fecha regiao nenhuma")


## Caso "duas regiões fechadas pelo mesmo Arc": um oito. Os DOIS interiores entram.
func test_caso_duas_regioes_fechadas_pelo_mesmo_arc() -> void:
	var tracker := SealCaseBuilder.trace_arc(grid, 0, [
		Vector2i(2, 2), Vector2i(6, 2), Vector2i(6, 4), Vector2i(2, 4), Vector2i(2, 2),
	])
	tracker.mark(Vector2i(2, 6), Vector2i(6, 6))
	tracker.mark(Vector2i(6, 6), Vector2i(6, 8))
	tracker.mark(Vector2i(6, 8), Vector2i(2, 8))
	tracker.mark(Vector2i(2, 8), Vector2i(2, 6))

	var result := SealSolver.solve(0, grid, tracker)
	var coords := SealCaseBuilder.captured_coords(result, grid)

	assert_true(coords.has(Vector2i(4, 3)), "o interior do primeiro anel nao foi capturado")
	assert_true(coords.has(Vector2i(4, 7)), "o interior do segundo anel nao foi capturado")
	assert_false(coords.has(Vector2i(4, 5)), "a faixa entre os dois aneis e' exterior")


## Caso "espiral". Espiral ABERTA: a volta externa deixa um vão em (1,2) e o braço termina
## solto em (5,5), então o exterior consegue entrar e percorrer o corredor inteiro, dando
## uma volta e meia até o miolo. Nada é capturado além do próprio Arc.
##
## É o caso mais severo da lista, e por isso vale mais aberto do que fechado: um solver que
## decidisse "não alcancei, logo é interior" — ou que limitasse o alcance do fill por
## distância em vez de por conectividade — capturaria o miolo da espiral, que na verdade tem
## saída. O teste falha exatamente nesse erro. As asserções são por célula conhecida no
## fundo do corredor; enumerar a espiral inteira à mão não acrescentaria confiança.
func test_caso_espiral_aberta_o_fill_percorre_o_corredor_inteiro() -> void:
	var tracker := SealCaseBuilder.trace_arc(grid, 0, [
		Vector2i(1, 1), Vector2i(9, 1), Vector2i(9, 9), Vector2i(1, 9), Vector2i(1, 3),
		Vector2i(7, 3), Vector2i(7, 7), Vector2i(3, 7), Vector2i(3, 5), Vector2i(5, 5),
	])

	var result := SealSolver.solve(0, grid, tracker)
	var coords := SealCaseBuilder.captured_coords(result, grid)

	assert_eq(result.captured_cells.size(), tracker.length(),
		"a espiral esta aberta em (1,2): nao pode fechar regiao nenhuma")
	assert_false(coords.has(Vector2i(8, 5)), "capturou o corredor externo, que tem saida")
	assert_false(coords.has(Vector2i(4, 6)), "capturou o miolo, que tem saida pelo corredor")
