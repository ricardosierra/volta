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
var _crossed_arc_owners: Array[int] = []
var _self_intersected: bool = false
## Relogio da partida, atualizado pelo MatchDirector antes de cada `mark`. Da a idade das celulas.
var now: float = 0.0
## Arc Guard: Callable(owner_id: int, cell_index: int) -> bool. Devolve true quando a celula do
## Arc de `owner_id` esta incortavel; atravessa-la nao conta como corte. Vazio = sem protecao.
var guard: Callable = Callable()
## Quantas células a partir da ponta podem ser revisitadas sem contar como auto-colisão (R3.4).
## O MatchDirector preenche com BackwashBalance.self_touch_grace_cells; 1 = só a própria ponta.
var grace_cells: int = 1
var _born: Dictionary = {} # cell index -> instante em que entrou no Arc


func _init(id: int, target_grid: TerritoryGrid) -> void:
	runner_id = id
	grid = target_grid
	_cells = PackedInt32Array()


## Rasteriza from_cell->to_cell (ArcRasterizer, supercover 4-conectado) e marca cada célula
## como Arc deste runner. Uma célula que já é Arc próprio não é duplicada em `_cells`, mas
## dispara self_intersect — exceto quando é simplesmente a ponta atual sendo revisitada
## (o runner parado na mesma célula entre dois ticks não é uma auto-interseção) ou uma das
## `grace_cells` últimas: oscilar na divisa entre duas células não é cruzar o próprio rastro.
##
## A célula de partida não conta como travessia de Arc alheio: quem estava nela já era o
## Runner, e um rival que acabou de entrar ali é quem cortou, não quem foi cortado.
func mark(from_cell: Vector2i, to_cell: Vector2i) -> void:
	_crossed_arc_owners.clear()
	_self_intersected = false
	var path := ArcRasterizer.supercover_line(from_cell, to_cell)
	for step in range(path.size()):
		var cell := path[step]
		if not grid.is_valid(cell.x, cell.y):
			continue

		var idx := grid.cell_index(cell.x, cell.y)
		var existing_arc_owner: int = grid._arc[idx]
		if existing_arc_owner != TerritoryGrid.NO_ARC and existing_arc_owner != runner_id:
			var guarded: bool = guard.is_valid() and bool(guard.call(existing_arc_owner, idx))
			var departing := step == 0 and path.size() > 1
			if not departing and not guarded and not _crossed_arc_owners.has(existing_arc_owner):
				_crossed_arc_owners.append(existing_arc_owner)

		if existing_arc_owner == runner_id:
			if not _is_near_tip(idx):
				_self_intersected = true
				self_intersect.emit(runner_id, cell)
			continue

		grid._arc[idx] = runner_id
		grid.register_arc_cell(runner_id, idx)
		_cells.append(idx)
		_born[idx] = now


## Donos de Arc encontrados antes de a célula ser sobrescrita. O MatchDirector consome isto
## no mesmo tick para que atravessar um Arc longo não apague a evidência do Break.
## Idade (s) de uma celula do Arc; 0.0 se a celula nao e deste Arc.
func cell_age(cell_index: int) -> float:
	return now - float(_born[cell_index]) if _born.has(cell_index) else 0.0


func crossed_arc_owners() -> Array[int]:
	return _crossed_arc_owners.duplicate()


func self_intersected() -> bool:
	return _self_intersected


func clear() -> void:
	for idx in _cells:
		if grid._arc[idx] == runner_id:
			grid._arc[idx] = TerritoryGrid.NO_ARC
		grid.unregister_arc_cell(runner_id, idx)
	_cells.clear()
	_born.clear()
	_crossed_arc_owners.clear()
	_self_intersected = false


func _is_near_tip(idx: int) -> bool:
	for back in range(1, mini(grace_cells, _cells.size()) + 1):
		if _cells[_cells.size() - back] == idx:
			return true
	return false


func length() -> int:
	return _cells.size()


func contains(idx: int) -> bool:
	return _cells.has(idx)
