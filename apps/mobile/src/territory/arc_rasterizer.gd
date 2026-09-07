class_name ArcRasterizer
extends RefCounted

## Traçado supercover (Bresenham com inserção ortogonal a cada passo diagonal) entre duas
## células do grid: garante que o conjunto resultante é sempre 4-conectado. Sem isso o
## flood fill do Seal vaza pela diagonal e captura o mapa inteiro — o bug clássico do gênero
## (RISK-002, docs/architecture/territory-system.md §3, TASKS.md TERR-003 ⚠️). Caminho
## típico (0 ou 1 célula, runner andando devagar) é O(1); o caso geral cobre saltos longos
## (Overdrive, hitch de frame) em O(max(dx,dy)).
static func supercover_line(p0: Vector2i, p1: Vector2i) -> Array[Vector2i]:
	var points: Array[Vector2i] = [p0]

	if p0 == p1:
		return points

	var dx := p1.x - p0.x
	var dy := p1.y - p0.y

	var step_x := 1 if dx >= 0 else -1
	var step_y := 1 if dy >= 0 else -1

	dx = absi(dx)
	dy = absi(dy)

	var x := p0.x
	var y := p0.y
	var err := dx - dy

	while x != p1.x or y != p1.y:
		var e2 := 2 * err
		var moved_x := false
		var moved_y := false

		if e2 > -dy:
			err -= dy
			x += step_x
			moved_x = true

		if e2 < dx:
			err += dx
			y += step_y
			moved_y = true

		# Passo diagonal: sem a célula ortogonal intermediária o Arc "corta a quina" e deixa
		# de ser 4-conectado — a defesa central desta tarefa contra RISK-002.
		if moved_x and moved_y:
			points.append(Vector2i(x - step_x, y))

		points.append(Vector2i(x, y))

	return points
