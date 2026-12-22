class_name Perception
extends RefCounted

## O que um bot percebe do campo, limitado ao raio dele (docs/gameplay/bots.md, "Percepção").
## Nada aqui lê intenção de outro Runner: só o que um jogador veria na tela.

const SPEED_AHEAD_CELLS: float = 2.0
const PREY_HOME_REACH: int = 40

var _planner := ExcursionPlanner.new(RandomNumberGenerator.new())


func gather(runner: Runner, all_runners: Array[Runner], grid: TerritoryGrid, awareness: float, orbs: PackedVector2Array = PackedVector2Array()) -> Dictionary:
	var out := {
		"me": runner, "grid": grid, "visible_enemies": [], "arc_targets": {}, "arc_distances": {},
		"claim_percent": grid.claim_percent(runner.state.id),
		"danger_distance": INF, "nearest_enemy_distance": INF, "prey": {},
	}
	for other in all_runners:
		if other != runner and other.state.fsm_state != RunnerState.State.ELIMINATED:
			_look_at(other, runner, grid, awareness, out)
	_look_for_orb(runner, orbs, awareness, out)
	return out


func _look_at(other: Runner, me: Runner, grid: TerritoryGrid, awareness: float, out: Dictionary) -> void:
	var here := me.state.position
	var distance := here.distance_to(other.state.position)
	if distance <= awareness:
		(out["visible_enemies"] as Array).append(other)
		if distance < float(out["nearest_enemy_distance"]):
			out["nearest_enemy_distance"] = distance
			out["nearest_enemy_point"] = other.state.position
		# Quão perto ELE está do meu Arc: é o relógio que decide se eu corro para casa.
		var reach := grid.nearest_arc_point(me.state.id, other.state.position, awareness)
		if reach.x >= 0.0:
			out["danger_distance"] = minf(float(out["danger_distance"]), reach.distance_to(other.state.position))
	var arc_point := grid.nearest_arc_point(other.state.id, here, awareness)
	if arc_point.x < 0.0:
		return
	var id := other.state.id
	out["arc_targets"][id] = arc_point
	out["arc_distances"][id] = here.distance_to(arc_point)
	_consider_prey(other, arc_point, here.distance_to(arc_point), grid, out)


## Entre os Arcs abertos à vista, guarda o que dá mais folga para cortar.
func _consider_prey(other: Runner, point: Vector2, distance: float, grid: TerritoryGrid, out: Dictionary) -> void:
	var cell := grid.grid_space().cell_size
	var home := _planner.nearest_home(grid, other.state.id, other.state.position / cell, PREY_HOME_REACH)
	var home_distance := home.distance_to(other.state.position / cell) * cell if home.x >= 0.0 else float(PREY_HOME_REACH) * cell
	var best: Dictionary = out["prey"]
	if best.is_empty() or home_distance / maxf(distance, 1.0) > best["home_distance"] / maxf(best["distance"], 1.0):
		out["prey"] = {"id": other.state.id, "point": point, "distance": distance, "home_distance": home_distance}


func _look_for_orb(runner: Runner, orbs: PackedVector2Array, awareness: float, out: Dictionary) -> void:
	var nearest := awareness
	for orb in orbs:
		var distance := runner.state.position.distance_to(orb)
		if distance < nearest:
			nearest = distance
			out["orb_distance"] = distance
			out["orb_point"] = orb
