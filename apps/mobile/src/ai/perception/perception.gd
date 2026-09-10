class_name Perception
extends RefCounted

func gather(runner: Runner, all_runners: Array[Runner], grid: TerritoryGrid, awareness_radius: float) -> Dictionary:
	var visible_enemies: Array = []
	var arc_targets: Dictionary = {}
	var arc_distances: Dictionary = {}
	var threat_map: Dictionary = {}
	var opportunity_map: Dictionary = {}
	var nearest_frontier := grid.nearest_claim_frontier(runner.state.id, runner.state.position, awareness_radius)
	var own_arc_target := grid.nearest_arc_point(runner.state.id, runner.state.position, awareness_radius)
	var enemy_data := _inspect_enemies(runner, all_runners, grid, awareness_radius)
	visible_enemies = enemy_data["visible"]
	arc_targets = enemy_data["arcs"]
	arc_distances = enemy_data["arc_distances"]
	threat_map = enemy_data["threats"]

	var claim_percent := grid.claim_percent(runner.state.id)

	return {
		"me": runner,
		"visible_enemies": visible_enemies,
		"arc_targets": arc_targets,
		"arc_distances": arc_distances,
		"threats": threat_map,
		"opportunities": opportunity_map,
		"opportunity_target": nearest_frontier,
		"nearest_enemy_id": enemy_data["nearest_enemy_id"],
		"nearest_enemy_distance": enemy_data["nearest_enemy_distance"],
		"enemy_claims": enemy_data["claims"],
		"own_arc_target": own_arc_target,
		"claim_percent": claim_percent,
		"grid": grid
	}


func _inspect_enemies(runner: Runner, all_runners: Array[Runner], grid: TerritoryGrid, awareness_radius: float) -> Dictionary:
	var data := {"visible": [], "arcs": {}, "arc_distances": {}, "threats": {}, "claims": {}}
	var nearest_enemy_distance := INF
	var nearest_enemy_id := -1
	for other in all_runners:
		if other == runner or other.state.fsm_state == RunnerState.State.ELIMINATED:
			continue
		var distance := runner.state.position.distance_to(other.state.position)
		if distance <= awareness_radius:
			data["visible"].append(other)
			if distance < nearest_enemy_distance:
				nearest_enemy_distance = distance
				nearest_enemy_id = other.state.id
		data["claims"][other.state.id] = grid.claim_percent(other.state.id)
		var arc_point := grid.nearest_arc_point(other.state.id, runner.state.position, awareness_radius)
		if arc_point.x >= 0.0:
			data["arcs"][other.state.id] = arc_point
			data["arc_distances"][other.state.id] = runner.state.position.distance_to(arc_point)
			data["threats"][other.state.id] = data["arc_distances"][other.state.id]
		elif distance <= awareness_radius:
			data["threats"][other.state.id] = distance
	data["nearest_enemy_id"] = nearest_enemy_id
	data["nearest_enemy_distance"] = nearest_enemy_distance
	return data
