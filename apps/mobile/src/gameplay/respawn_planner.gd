class_name RespawnPlanner
extends RefCounted

## Quando e onde um Runner eliminado renasce (balance.md §8, R8.4, E10). So decide: quem
## recoloca o Runner e semeia o Claim e o MatchDirector.

var _timers: Dictionary = {} # runner id -> segundos restantes


func reset() -> void:
	_timers.clear()


func schedule(runner_id: int, delay: float) -> void:
	_timers[runner_id] = delay


func is_waiting(runner_id: int) -> bool:
	return _timers.has(runner_id)


func remaining(runner_id: int) -> float:
	return float(_timers.get(runner_id, 0.0))


## Avanca os relogios e devolve os Runners cujo atraso acabou neste tick.
func tick(delta: float) -> Array[int]:
	var ready: Array[int] = []
	for runner_id in _timers.keys():
		_timers[runner_id] = float(_timers[runner_id]) - delta
		if float(_timers[runner_id]) <= 0.0:
			_timers.erase(runner_id)
			ready.append(runner_id)
	return ready


## Ponto de largada mais distante dos Runners vivos. Um ponto cujo bloco de Claim inicial
## cairia sobre territorio alheio so serve se nao houver outro (E10).
func pick_position(runner_id: int, runners: Array[Runner], grid: TerritoryGrid,
		candidates: Array[Vector2], claim_cells: int) -> Vector2:
	var best := candidates[0]
	var best_score := -INF
	for point in candidates:
		var nearest := INF
		for other in runners:
			if other.state.id != runner_id and other.state.fsm_state != RunnerState.State.ELIMINATED:
				nearest = minf(nearest, other.state.position.distance_to(point))
		# Claim alheio no local pesa mais do que qualquer distancia: so como ultimo recurso.
		var score := nearest - (1.0e6 if _claim_area_taken(grid, point, runner_id, claim_cells) else 0.0)
		if score > best_score:
			best_score = score
			best = point
	return best


func _claim_area_taken(grid: TerritoryGrid, point: Vector2, runner_id: int, claim_cells: int) -> bool:
	var center := grid.cell_at(point)
	var half := claim_cells / 2
	for y in range(center.y - half, center.y - half + claim_cells):
		for x in range(center.x - half, center.x - half + claim_cells):
			if not grid.is_valid(x, y):
				continue
			var cell_owner := grid.owner_of(x, y)
			if cell_owner != TerritoryGrid.NEUTRAL_OWNER and cell_owner != runner_id and cell_owner != TerritoryGrid.BLOCKED:
				return true
	return false
