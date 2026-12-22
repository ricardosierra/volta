class_name ResetPulseRule
extends ModeRule

## Endless: de tempos em tempos o campo se renova. Quem passou do limite perde as células
## mais antigas até voltar a ele, com aviso antes.

var _left: float = 0.0
var _warned: bool = false
var _order: PackedInt32Array = PackedInt32Array()
var _next_order: int = 1


func _begin() -> void:
	_left = balance.pulse_interval_sec
	_order.resize(director.grid.cell_count)


func on_seal(_runner_id: int, cells: PackedInt32Array) -> void:
	for index in cells:
		_order[index] = _next_order
	_next_order += 1


func tick(delta: float) -> void:
	_left -= delta
	if not _warned and _left <= balance.pulse_warning_sec and _over_limit().size() > 0:
		_warned = true
		announced.emit("match_pulso_aviso", null)
	if _left <= 0.0:
		_left = balance.pulse_interval_sec
		_warned = false
		for runner in _over_limit():
			_renew(runner.state.id)


func _over_limit() -> Array[Runner]:
	return director.runners.filter(func(runner: Runner) -> bool:
		return director.grid.claim_percent(runner.state.id) > balance.pulse_threshold)


func _renew(runner_id: int) -> void:
	var grid := director.grid
	var owned: Array[int] = []
	for index in range(grid.cell_count):
		if grid._owner[index] == runner_id:
			owned.append(index)
	owned.sort_custom(func(a: int, b: int) -> bool:
		return _order[a] < _order[b] if _order[a] != _order[b] else a < b)
	var excess := owned.size() - int(balance.pulse_threshold * float(grid.playable_cells()))
	for i in range(mini(excess, owned.size())):
		grid.release_cell(owned[i])
	director.territory_changed.emit(runner_id, 0)
