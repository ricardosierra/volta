class_name PowerUpSpawner
extends Node

## Orbes coletáveis (power-ups.md, balance.md §9): 1 a cada `spawn_interval_sec`, no máximo
## `max_orbs`, nunca a menos de `spawn_min_distance_cells` de um Runner ou de outro orbe.
## O sorteio usa um RNG semeado — a simulação é determinística dado (seed, inputs) (R8.5).

signal orb_spawned(orb: PowerUpOrb)
signal orb_collected(orb: PowerUpOrb, runner_id: int)

## Os seis do documento (power-ups.md).
const KINDS: Array[String] = ["bulwark", "overdrive", "arc_guard", "pulse", "amplify", "drag_field"]
const PLACEMENT_TRIES := 32

var orbs: Array[PowerUpOrb] = []
var time_to_spawn: float = 0.0

var _balance: PowerUpBalance
var _rng := RandomNumberGenerator.new()


func setup(balance: PowerUpBalance, match_seed: int) -> void:
	_balance = balance if balance else PowerUpBalance.new()
	_rng.seed = match_seed
	orbs.clear()
	time_to_spawn = _balance.spawn_interval_sec


func tick(delta: float, runners: Array[Runner], grid: TerritoryGrid) -> void:
	if _balance == null:
		return
	time_to_spawn -= delta
	if time_to_spawn <= 0.0:
		time_to_spawn = _balance.spawn_interval_sec
		_spawn_orb(runners, grid)
	for orb in orbs:
		orb.warning_left = maxf(0.0, orb.warning_left - delta)
	_check_collection(runners)


func _spawn_orb(runners: Array[Runner], grid: TerritoryGrid) -> void:
	if grid == null or orbs.size() >= _balance.max_orbs:
		return
	var space := grid.grid_space()
	var min_distance := float(_balance.spawn_min_distance_cells) * space.cell_size
	for _attempt in PLACEMENT_TRIES:
		var cell := Vector2i(_rng.randi_range(0, grid.width - 1), _rng.randi_range(0, grid.height - 1))
		if grid.owner_of(cell.x, cell.y) == TerritoryGrid.BLOCKED:
			continue
		var position := space.cell_to_world_center(cell)
		if _too_close(position, min_distance, runners):
			continue
		var orb := PowerUpOrb.new(position, KINDS[_rng.randi_range(0, KINDS.size() - 1)], _balance.spawn_warning_sec)
		orbs.append(orb)
		orb_spawned.emit(orb)
		return


func _too_close(position: Vector2, min_distance: float, runners: Array[Runner]) -> bool:
	for r in runners:
		if r.state.fsm_state != RunnerState.State.ELIMINATED and r.state.position.distance_to(position) < min_distance:
			return true
	for orb in orbs:
		if orb.position.distance_to(position) < min_distance:
			return true
	return false


func _check_collection(runners: Array[Runner]) -> void:
	for i in range(orbs.size() - 1, -1, -1):
		if not orbs[i].is_armed():
			continue
		for r in runners:
			if r.state.fsm_state == RunnerState.State.ELIMINATED:
				continue
			if r.state.position.distance_to(orbs[i].position) <= _balance.pickup_radius:
				var orb := orbs[i]
				orbs.remove_at(i)
				orb_collected.emit(orb, r.state.id)
				break


## Posição dos orbes que já podem ser coletados.
func collectable_points() -> PackedVector2Array:
	var out := PackedVector2Array()
	for orb in orbs:
		if orb.is_armed():
			out.append(orb.position)
	return out
