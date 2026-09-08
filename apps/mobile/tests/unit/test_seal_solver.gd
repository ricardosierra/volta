extends GutTest

## Caracterização de SealSolver.solve() antes/depois da extração das funções internas
## (Regra 8 do CLAUDE.md — territory/seal_solver.gd:5 tinha 102 linhas). SealSolver é
## simulação pura (docs/architecture/overview.md §1): estes testes travam o comportamento
## exato para provar que a refatoração da Task 2 deste plano não mudou resultado nenhum.

var grid: TerritoryGrid


func before_each() -> void:
	grid = TerritoryGrid.new()
	grid.setup(10, 10, [])


func _ring_tracker(runner_id: int) -> ArcTracker:
	var tracker := ArcTracker.new(runner_id, grid)
	tracker.mark(Vector2i(1, 2), Vector2i(1, 3))
	tracker.mark(Vector2i(1, 3), Vector2i(3, 3))
	tracker.mark(Vector2i(3, 3), Vector2i(3, 1))
	tracker.mark(Vector2i(3, 1), Vector2i(2, 1))
	return tracker


func test_rectangle_capture_seals_interior_and_arc_cells() -> void:
	grid.seed_claim(0, 1, 1, 1) # claim em (1,1), fecha o canto do anel
	var tracker := _ring_tracker(0)

	var result := SealSolver.solve(0, grid, tracker)

	assert_eq(result.captured_cells.size(), 8, "7 células de arc + a célula interior (2,2)")
	assert_eq(result.bounding_box, Rect2i(0, 0, 5, 5))
	assert_true(result.stolen_from_owners.is_empty())
	assert_true(result.swallowed_arcs.is_empty())


func test_seal_steals_enemy_claim_inside_capture() -> void:
	grid.seed_claim(0, 1, 1, 1)
	grid.set_owner(2, 2, 1) # (2,2) é claim do runner 1 antes do Seal do runner 0
	var tracker := _ring_tracker(0)

	var result := SealSolver.solve(0, grid, tracker)

	assert_eq(result.captured_cells.size(), 8)
	assert_eq(result.stolen_from_owners.get(1, 0), 1, "capturar (2,2) deveria roubar 1 célula do runner 1")


func test_seal_records_swallowed_enemy_arc() -> void:
	grid.seed_claim(0, 1, 1, 1)
	var tracker := _ring_tracker(0)
	var enemy_tracker := ArcTracker.new(2, grid)
	enemy_tracker.mark(Vector2i(2, 2), Vector2i(2, 2)) # arc de 1 célula do runner 2 dentro do anel

	var result := SealSolver.solve(0, grid, tracker)

	assert_eq(result.captured_cells.size(), 8)
	assert_true(result.swallowed_arcs.has(2), "o arc do runner 2 em (2,2) deveria ser engolido")


func test_seal_with_empty_arc_returns_empty_result() -> void:
	var empty_tracker := ArcTracker.new(0, grid)

	var result := SealSolver.solve(0, grid, empty_tracker)

	assert_true(result.captured_cells.is_empty())
	assert_eq(result.bounding_box, Rect2i())


## Casos topológicos adversos exigidos pelo criterio 2 da Fase 3 no ROADMAP. Escritos no
## Plano 03-02; os quatro testes acima sao de caracterizacao da Fase 26.1 e cobrem o caminho
## feliz.

func test_claim_maior_que_a_bbox_do_arc_nao_captura_fora_do_arco() -> void:
	# O caso que o ROADMAP chama de "Claim concavo maior que a bbox do Arc". O flood fill
	# exterior parte da borda da bounding box do Arc; se o Claim do proprio runner se estende
	# alem dessa caixa, a borda da caixa pode cair DENTRO da regiao fechada e o fill comeca do
	# lado errado.
	for x in range(0, 10):
		for y in range(7, 10):
			grid.set_owner(x, y, 1)   # faixa larga de claim, bem fora da bbox do arco

	var tracker := _ring_tracker(1)
	var result := SealSolver.solve(1, grid, tracker)

	for idx in result.captured_cells:
		var y: int = idx / grid.width
		assert_lt(y, 7, "capturou celula da faixa de claim distante, fora do arco fechado")


func test_arco_encostado_na_borda_da_arena_nao_vaza() -> void:
	# "Contra a borda": o arco toca x=0, entao a bbox nao tem anel externo daquele lado e o
	# flood fill nao tem por onde entrar. Se vazar, captura o mapa inteiro.
	var tracker := ArcTracker.new(1, grid)
	tracker.mark(Vector2i(0, 2), Vector2i(3, 2))
	tracker.mark(Vector2i(3, 2), Vector2i(3, 5))
	tracker.mark(Vector2i(3, 5), Vector2i(0, 5))
	var result := SealSolver.solve(1, grid, tracker)

	assert_lt(result.captured_cells.size(), grid.cell_count / 2,
		"vazou: capturou metade ou mais do mapa a partir de um arco pequeno na borda")
	assert_gt(result.captured_cells.size(), 0, "nao capturou nada num arco fechado contra a borda")


func test_solver_nao_escreve_na_grade() -> void:
	# SealSolver e funcao pura (ADR-0002 / criterio 3 do ROADMAP): resolve e devolve, nunca
	# muta. Quem escreve e o SealApplier.
	var antes := grid._owner.duplicate()
	var tracker := _ring_tracker(1)
	SealSolver.solve(1, grid, tracker)
	assert_eq(grid._owner, antes, "SealSolver mutou a grade — deveria ser funcao pura")
