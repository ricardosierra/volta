class_name SealCaseBuilder
extends RefCounted

## Montagem dos casos de mesa do TERR-006 (`.gsd/phases/03-territory-engine/TASKS.md`).
##
## Os 30 casos exigem "grid montado à mão e resultado esperado explícito". Escrever o
## traçado do Arc célula a célula em cada teste tornaria os arquivos ilegíveis e passaria
## do limite de 600 linhas (regra 9 do CLAUDE.md), então o que se repete mora aqui: ligar
## uma lista de vértices num `ArcTracker` e converter o `SealResult` num conjunto de
## `Vector2i` que dá para comparar de olho.
##
## Não contém regra de jogo nenhuma — é andaime de teste. A verdade continua em
## `SealSolver`, e cada teste declara o próprio resultado esperado.


## Liga os vértices em sequência num único Arc. `ArcTracker.mark()` rasteriza cada trecho
## com o supercover 4-conectado e escreve em `grid._arc`, que é justamente o que o solver
## lê como barreira.
##
## Fechar a volta (repetir o primeiro vértice no fim) é opcional: `mark()` ignora célula
## que já é Arc próprio, então o vértice repetido não duplica nada — só dispara
## `self_intersect`, que aqui não interessa.
static func trace_arc(grid: TerritoryGrid, runner_id: int, vertices: Array[Vector2i]) -> ArcTracker:
	var tracker := ArcTracker.new(runner_id, grid)
	for i in range(vertices.size() - 1):
		tracker.mark(vertices[i], vertices[i + 1])
	return tracker


## Células capturadas como conjunto de coordenadas. Comparar `Vector2i` é muito mais
## legível num teste do que comparar índices lineares `y * width + x`.
static func captured_coords(result: SealResult, grid: TerritoryGrid) -> Dictionary:
	var coords: Dictionary = {}
	for idx in result.captured_cells:
		coords[Vector2i(idx % grid.width, idx / grid.width)] = true
	return coords


## Pinta um retângulo cheio de Claim de um dono. `TerritoryGrid.seed_claim()` só faz
## quadrado ímpar centrado; vários casos precisam de faixa, canto ou forma côncava.
static func fill_claim(grid: TerritoryGrid, runner_id: int, rect: Rect2i) -> void:
	for y in range(rect.position.y, rect.position.y + rect.size.y):
		for x in range(rect.position.x, rect.position.x + rect.size.x):
			if grid.is_valid(x, y):
				grid.set_owner(x, y, runner_id)


## Quantas das células capturadas caem dentro de `rect`. Usado pelos casos que só precisam
## afirmar "não vazou para esta região", sem enumerar o conjunto inteiro.
static func captured_inside(result: SealResult, grid: TerritoryGrid, rect: Rect2i) -> int:
	var total: int = 0
	for idx in result.captured_cells:
		if rect.has_point(Vector2i(idx % grid.width, idx / grid.width)):
			total += 1
	return total
