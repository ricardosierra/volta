class_name WorldSnapshot
extends RefCounted

## Foto do mundo da simulacao para o servidor mandar aos clientes (docs/architecture).

static func build(runners: Array[Runner], grid: TerritoryGrid, tick: int, time: float) -> Dictionary:
	var runner_states: Array[Dictionary] = []
	for runner in runners:
		runner_states.append({
			"id": runner.state.id,
			"position": runner.state.position,
			"direction": runner.state.direction,
			"state": runner.state.fsm_state
		})
	return {
		"tick": tick,
		"time": time,
		"width": grid.width if grid else 0,
		"height": grid.height if grid else 0,
		"owners": grid.owner_snapshot() if grid else PackedByteArray(),
		"arcs": grid.arc_snapshot() if grid else PackedByteArray(),
		"runners": runner_states
	}
