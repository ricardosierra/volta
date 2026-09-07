class_name ArcTracker
extends RefCounted

## Mantém o Arc de um Runner: ordem de desenho (necessária para o VFX de dissolução e para
## o Overload, TASKS.md TERR-004), comprimento, e escrita/limpeza no PackedByteArray `_arc`
## de um TerritoryGrid compartilhado (docs/architecture/territory-system.md §3-4).
##
## Invariante: toda célula em `_cells` tem grid._arc == runner_id, e nenhuma célula com
## grid._arc == runner_id fica de fora de `_cells` — os dois nunca divergem (TERR-004 DoD).
##
## Overload (limite de comprimento do Arc com decaimento da cauda, TERR-005) NÃO está
## implementado aqui: nenhum dos 3 planos desta fase (01-grid-arc, 02-solver, 03-render)
## cobre TERR-005, e balance.md/territory.tres ainda não têm arc_max_cells/overload_decay.
## É uma lacuna de planejamento real, não um corte silencioso — reportada no SUMMARY deste
## plano para ser agendada.
signal self_intersect(runner_id: int, intersection_cell: Vector2i)

var runner_id: int
var grid: TerritoryGrid
var _cells: PackedInt32Array


func _init(id: int, target_grid: TerritoryGrid) -> void:
	runner_id = id
	grid = target_grid
	_cells = PackedInt32Array()


## Rasteriza from_cell->to_cell (ArcRasterizer, supercover 4-conectado) e marca cada célula
## como Arc deste runner. Uma célula que já é Arc próprio não é duplicada em `_cells`, mas
## dispara self_intersect — exceto quando é simplesmente a ponta atual sendo revisitada
## (o runner parado na mesma célula entre dois ticks não é uma auto-interseção).
func mark(from_cell: Vector2i, to_cell: Vector2i) -> void:
	var path := ArcRasterizer.supercover_line(from_cell, to_cell)
	for cell in path:
		if not grid.is_valid(cell.x, cell.y):
			continue

		var idx := grid.cell_index(cell.x, cell.y)

		if grid._arc[idx] == runner_id:
			var is_current_tip: bool = _cells.size() > 0 and _cells[_cells.size() - 1] == idx
			if not is_current_tip:
				self_intersect.emit(runner_id, cell)
			continue

		grid._arc[idx] = runner_id
		_cells.append(idx)


func clear() -> void:
	for idx in _cells:
		if grid._arc[idx] == runner_id:
			grid._arc[idx] = TerritoryGrid.NO_ARC
	_cells.clear()


func length() -> int:
	return _cells.size()


func contains(idx: int) -> bool:
	return _cells.has(idx)
