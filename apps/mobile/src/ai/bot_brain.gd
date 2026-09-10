class_name BotBrain
extends RefCounted

var profile: BotProfile
var actions: Array[BotAction] = []
var current_action: BotAction
var hysteresis_bonus: float = 0.2

var last_decision_time: float = -INF
var _clock: float = 0.0
var _runner_id: int = -1
var _home_position: Vector2 = Vector2.ZERO
var _arena: ArenaDefinition
var _route: Array[Vector2] = []
var _route_index: int = 0
var _last_direction: Vector2 = Vector2.UP
var _target_enemy_id: int = -1
var _steering := BotSteering.new()
var _rng := RandomNumberGenerator.new()
var _expansion_target := Vector2(-1.0, -1.0)
var _last_position := Vector2.ZERO
var _stuck_time: float = 0.0


func _init(prof: BotProfile) -> void:
	profile = prof if prof else BotProfile.new()
	for action_name in [
		"expand_frontier", "expand_deep", "steal_from", "intercept",
		"flee_home", "seal_now", "patrol_border", "bait"
	]:
		var action := BotAction.new()
		action.action_name = action_name
		actions.append(action)


func configure(runner_id: int, home_position: Vector2, arena: ArenaDefinition) -> void:
	_runner_id = runner_id
	_home_position = home_position
	_arena = arena
	_route_index = 0
	_rng.seed = runner_id + 1
	_last_position = home_position
	_expansion_target = Vector2(-1.0, -1.0)
	_stuck_time = 0.0
	if not arena:
		_route = [home_position]
		return
	var radius := float(profile.patrol_radius_cells) * arena.cell_size
	var east := Vector2.RIGHT * radius
	var south := Vector2.DOWN * radius
	_route = [home_position + east, home_position + east + south, home_position + south, home_position]


func decide(ctx: Dictionary, delta: float) -> Vector2:
	_clock += delta
	_update_stuck(ctx["me"].state.position, delta)
	if _stuck_time > 1.5:
		_stuck_time = 0.0
		current_action = null
		_last_direction = _emergency_direction()
		return _last_direction
	if current_action and _clock - last_decision_time < profile.reaction_delay_ms / 1000.0:
		return _last_direction

	_choose_action(ctx)
	_last_direction = _direction_for_action(ctx)
	return _last_direction


func _choose_action(ctx: Dictionary) -> void:
	var route_target := _next_route_target(ctx["me"].state.position)
	var arc_targets: Dictionary = ctx.get("arc_targets", {})
	var best_action: BotAction
	var second_action: BotAction
	var best_score := -INF
	var second_score := -INF
	for action in actions:
		var score := _score_action(action.action_name, ctx, route_target, arc_targets)
		if action == current_action:
			score += hysteresis_bonus
		if score > best_score:
			second_score = best_score
			second_action = best_action
			best_score = score
			best_action = action
		elif score > second_score:
			second_score = score
			second_action = action

	if second_action and _rng.randf() < profile.error_rate:
		best_action = second_action
	current_action = best_action
	last_decision_time = _clock
	_target_enemy_id = _target_for_intercept(arc_targets, ctx["me"].state.position, ctx)


func _score_action(action_name: String, ctx: Dictionary, _route_target: Vector2, arc_targets: Dictionary) -> float:
	var runner: Runner = ctx["me"]
	var drawing := runner.state.fsm_state == RunnerState.State.DRAWING_TRAIL
	var home_distance := runner.state.position.distance_to(_home_position)
	var radius := maxf(_arena.cell_size * float(profile.patrol_radius_cells), _arena.cell_size) if _arena else 1.0
	var nearest_threat := _nearest_threat(ctx)
	match action_name:
		"flee_home":
			if not drawing:
				return 0.0
			var distance_pressure := clampf(home_distance / radius, 0.0, 2.0)
			var threat_pressure := clampf((radius - nearest_threat) / radius, 0.0, 1.0) if nearest_threat < INF else 0.0
			return profile.weight_flee_home * maxf(distance_pressure, threat_pressure)
		"intercept":
			return _intercept_score(ctx, arc_targets)
		"seal_now":
			if not drawing or home_distance > radius * 1.8:
				return 0.0
			return profile.weight_seal_now * (1.0 + clampf(home_distance / radius, 0.0, 1.0))
		"steal_from":
			return profile.weight_steal_from * (1.0 + profile.aggression) if ctx.get("opportunity_target", Vector2(-1.0, -1.0)).x >= 0.0 else 0.0
		"expand_deep":
			var deep_bonus := 1.25 if profile.expansion_preference == "deep" else 0.75
			return profile.weight_expand_deep * deep_bonus * (1.0 - ctx.get("claim_percent", 0.0))
		"patrol_border":
			var border_bonus := 1.25 if profile.expansion_preference == "frontier" else 0.75
			return profile.weight_patrol_border * border_bonus if nearest_threat < radius else 0.0
		"bait":
			return 0.0
		_:
			var frontier_bonus := 1.25 if profile.expansion_preference == "frontier" else 0.9
			return profile.weight_expand_frontier * frontier_bonus * (1.0 - ctx.get("claim_percent", 0.0))


func _intercept_score(ctx: Dictionary, arc_targets: Dictionary) -> float:
	if arc_targets.is_empty() or profile.aggression <= 0.0:
		return 0.0
	var distances: Dictionary = ctx.get("arc_distances", {})
	var nearest := INF
	for distance in distances.values():
		nearest = minf(nearest, float(distance))
	var awareness := maxf(awareness_radius(), 1.0)
	if nearest > awareness:
		return 0.0
	var urgency := 1.0 - clampf(nearest / awareness, 0.0, 1.0)
	return profile.weight_intercept * (1.0 + profile.aggression) * (1.0 + urgency)


func _direction_for_action(ctx: Dictionary) -> Vector2:
	var runner: Runner = ctx["me"]
	var drawing := runner.state.fsm_state == RunnerState.State.DRAWING_TRAIL
	var target := _next_route_target(runner.state.position)
	if current_action and current_action.action_name in ["flee_home", "seal_now"]:
		target = _home_position
	elif current_action and current_action.action_name == "intercept":
		var arc_targets: Dictionary = ctx.get("arc_targets", {})
		if arc_targets.has(_target_enemy_id):
			target = arc_targets[_target_enemy_id]
		elif drawing:
			target = _home_position
	elif current_action and current_action.action_name == "steal_from":
		var opportunity: Vector2 = ctx.get("opportunity_target", Vector2(-1.0, -1.0))
		target = opportunity if opportunity.x >= 0.0 and not drawing else _home_position
	elif current_action and current_action.action_name in ["expand_frontier", "expand_deep"]:
		if drawing:
			target = _home_position
		else:
			target = _ensure_expansion_target(ctx)
	var direction := _steering.get_desired_direction(ctx["me"].state.position, target, _arena)
	return direction if direction.length_squared() > 0.01 else _last_direction


func _target_for_intercept(arc_targets: Dictionary, origin: Vector2, ctx: Dictionary) -> int:
	if arc_targets.is_empty():
		return -1
	var selected := -1
	var best_value := -INF if profile.target_selection == "leader" else INF
	var claims: Dictionary = ctx.get("enemy_claims", {})
	for enemy_id in arc_targets.keys():
		var point: Vector2 = arc_targets[enemy_id]
		var distance := origin.distance_to(point)
		var value := distance
		if profile.target_selection == "weakest":
			value = float(claims.get(enemy_id, 0.0))
		elif profile.target_selection == "leader":
			value = float(claims.get(enemy_id, 0.0))
		if profile.target_selection == "leader":
			if value > best_value:
				best_value = value
				selected = enemy_id
		elif value < best_value:
			best_value = value
			selected = enemy_id
	return selected


func _next_route_target(position: Vector2) -> Vector2:
	if _route.is_empty():
		return _home_position
	var target := _route[_route_index]
	var reach := _arena.cell_size if _arena else 1.0
	if position.distance_to(target) <= reach:
		_route_index = (_route_index + 1) % _route.size()
		target = _route[_route_index]
	return target


func awareness_radius() -> float:
	if not _arena:
		return 0.0
	var arena_size := _arena.get_pixel_size()
	return maxf(arena_size.x, arena_size.y) * profile.enemy_awareness


func _ensure_expansion_target(ctx: Dictionary) -> Vector2:
	var grid: TerritoryGrid = ctx["grid"]
	if _expansion_target.x >= 0.0:
		var target_cell := grid.cell_at(_expansion_target)
		if grid.owner_of(target_cell.x, target_cell.y) != _runner_id:
			return _expansion_target
	var route_target := _next_route_target(_home_position)
	var route_cell := grid.cell_at(route_target)
	if grid.owner_of(route_cell.x, route_cell.y) != _runner_id:
		_expansion_target = route_target
		return _expansion_target
	var frontier: Vector2 = ctx.get("opportunity_target", Vector2(-1.0, -1.0))
	if frontier.x < 0.0:
		return _next_route_target(_home_position)
	var away := _home_position.direction_to(frontier)
	if away.length_squared() <= 0.01:
		away = Vector2.RIGHT
	var reach := _arena.cell_size * float(profile.patrol_radius_cells) if _arena else 1.0
	_expansion_target = frontier + away * reach
	return _expansion_target


func _nearest_threat(ctx: Dictionary) -> float:
	var nearest := INF
	for value in ctx.get("threats", {}).values():
		nearest = minf(nearest, float(value))
	return nearest


func _update_stuck(position: Vector2, delta: float) -> void:
	var moved := position.distance_to(_last_position)
	if moved < 0.1:
		_stuck_time += delta
	else:
		_stuck_time = 0.0
	_last_position = position


func _emergency_direction() -> Vector2:
	var direction := Vector2.RIGHT.rotated(_rng.randf_range(0.0, TAU))
	return direction.normalized()
