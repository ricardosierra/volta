extends GutTest

## Casos de mesa do TERR-006 (`.gsd/phases/03-territory-engine/TASKS.md`) em que o Claim —
## próprio, alheio, ou a parede da arena — participa do fechamento. Os casos que dependem só
## da forma do Arc estão em `test_seal_solver_topology.gd`.
##
## É o grupo que mais importa para o jogo real: na partida o Runner quase nunca fecha um anel
## no vazio, ele **sai do próprio Claim, dá a volta e volta pro Claim** — quem fecha a região
## é o Claim, não o Arc.

const GRID_SIZE: int = 12

var grid: TerritoryGrid


func before_each() -> void:
	grid = TerritoryGrid.new()
	grid.setup(GRID_SIZE, GRID_SIZE, [])


# ─────────────────────────────────────────────────────────────────────────────
# Fechando contra o próprio Claim
# ─────────────────────────────────────────────────────────────────────────────

## Caso "Arc colado no próprio Claim". Encostar no próprio Claim e correr paralelo a ele não
## fecha nada: não sobra nenhuma célula entre os dois.
func test_caso_arc_colado_no_proprio_claim_nao_fecha_regiao() -> void:
	SealCaseBuilder.fill_claim(grid, 0, Rect2i(1, 1, 2, 8))
	var tracker := SealCaseBuilder.trace_arc(grid, 0, [Vector2i(3, 2), Vector2i(3, 6)])

	var result := SealSolver.solve(0, grid, tracker)

	assert_eq(result.captured_cells.size(), tracker.length(),
		"correr colado ao proprio Claim nao fecha area nenhuma")


## Caso "Arc que toca o Claim em dois pontos". O Arc sai do Claim, dá a volta e volta —
## a parede esquerda da região é o próprio Claim.
func test_caso_arc_que_toca_o_claim_em_dois_pontos_fecha_a_regiao() -> void:
	SealCaseBuilder.fill_claim(grid, 0, Rect2i(1, 1, 2, 8))
	var tracker := SealCaseBuilder.trace_arc(grid, 0,
		[Vector2i(3, 2), Vector2i(5, 2), Vector2i(5, 6), Vector2i(3, 6)])

	var result := SealSolver.solve(0, grid, tracker)
	var coords := SealCaseBuilder.captured_coords(result, grid)

	assert_eq(tracker.length(), 9, "3 no topo + 4 na direita + 2 na base")
	assert_eq(result.captured_cells.size(), 15, "9 de arco + 6 de interior")
	assert_true(coords.has(Vector2i(4, 4)), "o centro da regiao fechada pelo Claim")
	assert_false(coords.has(Vector2i(2, 4)), "recapturou celula do proprio Claim")


## Caso "região adjacente a outra região própria". Duas faixas de Claim próprio, uma de cada
## lado; o Arc só põe a tampa em cima e embaixo. A região entre elas fecha, e nenhuma célula
## já nossa é recapturada.
func test_caso_regiao_adjacente_a_outra_regiao_propria() -> void:
	SealCaseBuilder.fill_claim(grid, 0, Rect2i(1, 1, 2, 8))
	SealCaseBuilder.fill_claim(grid, 0, Rect2i(6, 1, 2, 8))
	var tracker := SealCaseBuilder.trace_arc(grid, 0, [Vector2i(3, 2), Vector2i(5, 2)])
	tracker.mark(Vector2i(3, 6), Vector2i(5, 6))

	var result := SealSolver.solve(0, grid, tracker)

	assert_eq(tracker.length(), 6, "duas tampas de 3 celulas")
	assert_eq(result.captured_cells.size(), 15, "6 de arco + 9 de interior (x 3..5, y 3..5)")
	assert_eq(SealCaseBuilder.captured_inside(result, grid, Rect2i(6, 1, 2, 8)), 0,
		"recapturou a segunda faixa de Claim proprio")


## Caso "Claim desconectado". Um segundo pedaço de Claim próprio longe da ação não pode ser
## puxado para dentro do resultado nem alterar a captura.
func test_caso_claim_desconectado_nao_afeta_o_seal() -> void:
	SealCaseBuilder.fill_claim(grid, 0, Rect2i(1, 1, 2, 6))
	SealCaseBuilder.fill_claim(grid, 0, Rect2i(9, 9, 2, 2))
	var tracker := SealCaseBuilder.trace_arc(grid, 0,
		[Vector2i(3, 2), Vector2i(5, 2), Vector2i(5, 5), Vector2i(3, 5)])

	var result := SealSolver.solve(0, grid, tracker)

	assert_eq(result.captured_cells.size(), 12, "8 de arco + 4 de interior")
	assert_eq(SealCaseBuilder.captured_inside(result, grid, Rect2i(9, 9, 2, 2)), 0,
		"o pedaco de Claim desconectado entrou na captura")


# ─────────────────────────────────────────────────────────────────────────────
# Fechando contra a parede da arena
# ─────────────────────────────────────────────────────────────────────────────

## Caso "contra a borda". Faixa de Claim colada na coluna x=0; o Arc fecha contra ela.
func test_caso_contra_a_borda_fecha_contra_o_claim_da_parede() -> void:
	SealCaseBuilder.fill_claim(grid, 0, Rect2i(0, 2, 1, 7))
	var tracker := SealCaseBuilder.trace_arc(grid, 0,
		[Vector2i(1, 2), Vector2i(4, 2), Vector2i(4, 8), Vector2i(1, 8)])

	var result := SealSolver.solve(0, grid, tracker)
	var coords := SealCaseBuilder.captured_coords(result, grid)

	assert_eq(tracker.length(), 13, "4 no topo + 6 na direita + 3 na base")
	assert_eq(result.captured_cells.size(), 28, "13 de arco + 15 de interior (x 1..3, y 3..7)")
	assert_true(coords.has(Vector2i(2, 5)), "o miolo colado na parede nao foi capturado")


## Caso "contra o canto". Claim em L cobrindo a linha 0 e a coluna 0; o Arc fecha o quadrado
## contra as duas pernas do L.
func test_caso_contra_o_canto() -> void:
	SealCaseBuilder.fill_claim(grid, 0, Rect2i(0, 0, 1, 6))
	SealCaseBuilder.fill_claim(grid, 0, Rect2i(0, 0, 6, 1))
	var tracker := SealCaseBuilder.trace_arc(grid, 0,
		[Vector2i(1, 5), Vector2i(5, 5), Vector2i(5, 1)])

	var result := SealSolver.solve(0, grid, tracker)
	var coords := SealCaseBuilder.captured_coords(result, grid)

	assert_eq(tracker.length(), 9, "5 na base + 4 na lateral")
	assert_eq(result.captured_cells.size(), 25, "9 de arco + 16 de interior (x 1..4, y 1..4)")
	assert_true(coords.has(Vector2i(2, 2)), "o miolo do canto nao foi capturado")


## Caso "Arc que toca a borda em dois pontos" (B01: "borda conta como barreira: cercar contra
## a parede funciona"). O Claim ocupa as duas últimas linhas; o Runner sai dele encostado na
## parede esquerda, atravessa a arena inteira e volta ao Claim encostado na parede direita.
##
## A faixa em y=9 fica cercada por Arc em cima, Claim embaixo e as duas paredes nos lados. Não
## existe caminho dela para fora, então ela é capturada inteira — incluindo as pontas coladas
## nas paredes.
##
## O Arc começa e termina GRUDADO no próprio Claim de propósito: é o único jeito de o estado
## existir na partida (o Arc só nasce quando o Runner sai do Claim). É também o que faz a
## região de busca englobar a linha do Claim, sem a qual a borda inferior da busca cairia
## dentro da própria faixa cercada e o flood fill começaria do lado errado.
func test_caso_arc_que_toca_a_borda_em_dois_pontos_captura_a_faixa() -> void:
	SealCaseBuilder.fill_claim(grid, 0, Rect2i(0, 10, GRID_SIZE, 2))
	var tracker := SealCaseBuilder.trace_arc(grid, 0,
		[Vector2i(0, 9), Vector2i(0, 8), Vector2i(11, 8), Vector2i(11, 9)])

	var result := SealSolver.solve(0, grid, tracker)
	var coords := SealCaseBuilder.captured_coords(result, grid)

	assert_eq(tracker.length(), 14, "2 na subida + 11 na travessia + 1 na descida")
	assert_eq(result.captured_cells.size(), 24,
		"14 de arco + as 10 celulas de y=9 entre as pontas, cercadas pelo Claim e pelas paredes")
	assert_true(coords.has(Vector2i(1, 9)), "a faixa colada na parede esquerda foi cercada")
	assert_true(coords.has(Vector2i(10, 9)), "a faixa colada na parede direita foi cercada")
	assert_eq(SealCaseBuilder.captured_inside(result, grid, Rect2i(0, 10, GRID_SIZE, 2)), 0,
		"recapturou o proprio Claim")


# ─────────────────────────────────────────────────────────────────────────────
# Claim alheio
# ─────────────────────────────────────────────────────────────────────────────

## Caso "região com dois inimigos". `stolen_from_owners` tem de separar o que foi tomado de
## cada dono — é o dado que alimenta o placar e o sinal `squeezed`.
func test_caso_regiao_com_dois_inimigos_contabiliza_cada_dono() -> void:
	grid.set_owner(3, 3, 1)
	grid.set_owner(4, 3, 1)
	grid.set_owner(5, 5, 2)
	var tracker := SealCaseBuilder.trace_arc(grid, 0,
		[Vector2i(2, 2), Vector2i(6, 2), Vector2i(6, 6), Vector2i(2, 6), Vector2i(2, 2)])

	var result := SealSolver.solve(0, grid, tracker)

	assert_eq(result.captured_cells.size(), 25, "o anel inteiro, dono nenhum muda a contagem")
	assert_eq(result.stolen_from_owners.get(1, 0), 2, "2 celulas tomadas do runner 1")
	assert_eq(result.stolen_from_owners.get(2, 0), 1, "1 celula tomada do runner 2")


## Caso "captura que zera o Claim de um inimigo" (Squeeze, R4.6). Todo o Claim do inimigo
## está dentro da região: o roubo tem de bater com o total dele, senão o `SealApplier` nunca
## dispara `squeezed`.
func test_caso_captura_que_zera_o_claim_de_um_inimigo() -> void:
	SealCaseBuilder.fill_claim(grid, 1, Rect2i(3, 3, 3, 3))
	var antes := grid.claim_cells(1)
	var tracker := SealCaseBuilder.trace_arc(grid, 0,
		[Vector2i(2, 2), Vector2i(6, 2), Vector2i(6, 6), Vector2i(2, 6), Vector2i(2, 2)])

	var result := SealSolver.solve(0, grid, tracker)

	assert_eq(antes, 9, "o inimigo comeca com 9 celulas")
	assert_eq(result.stolen_from_owners.get(1, 0), 9,
		"o roubo tem de cobrir o Claim inteiro do inimigo, senao o Squeeze nunca dispara")


## Caso "Arc atravessando o Claim inimigo". O Arc é desenhado POR CIMA de células do inimigo.
## Essas células mudam de dono no `SealApplier` (entram em `captured_cells`), então precisam
## aparecer em `stolen_from_owners` também — senão o placar e o Squeeze perdem a conta
## exatamente das células que o Arc pisou.
func test_caso_arc_atravessando_o_claim_inimigo_contabiliza_o_roubo() -> void:
	SealCaseBuilder.fill_claim(grid, 1, Rect2i(4, 2, 1, 5))
	SealCaseBuilder.fill_claim(grid, 0, Rect2i(1, 1, 2, 8))
	var tracker := SealCaseBuilder.trace_arc(grid, 0,
		[Vector2i(3, 2), Vector2i(5, 2), Vector2i(5, 6), Vector2i(3, 6)])

	var result := SealSolver.solve(0, grid, tracker)
	var coords := SealCaseBuilder.captured_coords(result, grid)

	assert_true(coords.has(Vector2i(4, 2)), "a celula inimiga pisada pelo Arc entra na captura")
	assert_true(coords.has(Vector2i(4, 6)), "a celula inimiga pisada pelo Arc entra na captura")
	assert_eq(result.stolen_from_owners.get(1, 0), 5,
		"3 celulas inimigas no interior + 2 pisadas pelo Arc")
