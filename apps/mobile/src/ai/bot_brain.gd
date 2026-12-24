class_name BotBrain
extends RefCounted

## IA por utilidade (ADR-0008, docs/gameplay/bots.md). A cada ciclo de decisão pontua as
## ações candidatas e executa a melhor; entre um ciclo e outro só segue o rumo escolhido.
##
## O que o bot sabe vem de Perception, limitada ao raio dele. A conta central é a mesma que o
## jogador faz: dá tempo de voltar antes de alguém chegar no meu Arc?

const HYSTERESIS: float = 0.25
## Compromisso com a volta em andamento: só ameaça ou presa boa a interrompem.
const PLAN_COMMITMENT: float = 1.2
const REACH_CELLS: float = 1.4
## Desvio do próprio Arc: até onde olha à frente e que ângulos tenta, do menor para o maior.
const OWN_ARC_LOOK_CELLS: int = 4
const OWN_ARC_DODGES_DEG: Array[float] = [0.0, 30.0, -30.0, 60.0, -60.0, 90.0, -90.0, 130.0, -130.0]
const STUCK_SEC: float = 1.5
const STUCK_STEP: float = 0.1
const HOME_REACH_CELLS: int = 96
## Folga mínima e extra (por escape_threshold) entre "meu tempo de volta" e "tempo do rival".
const SLACK_BASE: float = 0.9
const SLACK_RANGE: float = 1.1
## Orçamento de Arc em células: base mais o que risk_tolerance libera.
const ARC_BUDGET_BASE: float = 34.0
const ARC_BUDGET_RISK: float = 100.0
const PLAN_ACTIONS: Array[String] = ["expand_frontier", "expand_deep", "steal_from"]
const ACTIONS: Array[String] = [
	"expand_frontier", "expand_deep", "steal_from", "intercept", "flee_home", "seal_now", "patrol_border", "collect",
]

var profile: BotProfile
var actions: Array[BotAction] = []
var current_action: BotAction

var _runner_id: int = -1
var _arena: ArenaDefinition
var _home: Vector2 = Vector2.ZERO
var _target: Vector2 = Vector2.ZERO
var _plan: PackedVector2Array = PackedVector2Array()
var _plan_step: int = 0
var _wait: float = 0.0
var _last_direction: Vector2 = Vector2.UP
var _last_position: Vector2 = Vector2.ZERO
var _stuck: float = 0.0
var _rng := RandomNumberGenerator.new()
var _planner := ExcursionPlanner.new(_rng)
var _steering := BotSteering.new()
var _grid: TerritoryGrid


func _init(prof: BotProfile) -> void:
	profile = prof if prof else BotProfile.new()
	for action_name in ACTIONS:
		var action := BotAction.new()
		action.action_name = action_name
		actions.append(action)


func configure(runner_id: int, home_position: Vector2, arena: ArenaDefinition, match_seed: int = 0) -> void:
	_runner_id = runner_id
	_home = home_position
	_arena = arena
	_target = home_position
	_last_position = home_position
	_plan.clear()
	_stuck = 0.0
	_wait = 0.0
	current_action = null
	_rng.seed = hash([match_seed, runner_id, int(home_position.x), int(home_position.y)])


func awareness_radius() -> float:
	if _arena == null:
		return 0.0
	var size := _arena.get_pixel_size()
	return maxf(size.x, size.y) * profile.enemy_awareness


## A hora da próxima decisão chegou? Só então vale a pena montar a percepção.
func is_due(delta: float) -> bool:
	_wait -= delta
	return current_action == null or _wait <= 0.0


## Decide com o que percebe e devolve a direção desejada.
func decide(ctx: Dictionary, _delta: float) -> Vector2:
	_wait = profile.reaction_delay_ms / 1000.0
	_grid = ctx["grid"]
	_choose(ctx)
	return steer(ctx["me"])


## Entre decisões: segue o alvo, avança no plano e desiste do que o deixou parado.
func steer(runner: Runner) -> Vector2:
	var position := runner.state.position
	var cell := _cell_size()
	if _follows_plan() and position.distance_to(_target) <= REACH_CELLS * cell:
		_plan_step += 1
		if _plan_step < _plan.size():
			_target = _plan[_plan_step] * cell
		else:
			# Contorno completo: volta para casa já, sem esperar o próximo ciclo.
			_plan.clear()
			_wait = 0.0
	if _is_stuck(position):
		_last_direction = Vector2.RIGHT.rotated(_rng.randf() * TAU)
		_plan.clear()
		_wait = 0.0
		return _last_direction
	var direction := _steering.get_desired_direction(position, _target, _arena)
	if direction.length_squared() > 0.01:
		_last_direction = _around_own_arc(position, direction)
	return _last_direction


## Cruzar o próprio rastro custa a volta inteira (R6.1). Escolhe o rumo mais próximo do
## desejado que não o atravessa; sem saída, mantém o desejado.
func _around_own_arc(position: Vector2, direction: Vector2) -> Vector2:
	if _grid == null or _grid.arc_length_of(_runner_id) == 0:
		return direction
	for degrees in OWN_ARC_DODGES_DEG:
		var candidate := direction.rotated(deg_to_rad(degrees))
		if not _own_arc_ahead(position, candidate):
			return candidate
	return direction


func _own_arc_ahead(position: Vector2, direction: Vector2) -> bool:
	var here := _grid.cell_at(position)
	for step in range(1, OWN_ARC_LOOK_CELLS * 2 + 1):
		var cell := _grid.cell_at(position + direction * _cell_size() * 0.5 * float(step))
		if cell == here:
			continue
		if _grid.owner_of(cell.x, cell.y) == _runner_id:
			return false
		if _grid.arc_owner_of(cell.x, cell.y) == _runner_id:
			return true
	return false


func _choose(ctx: Dictionary) -> void:
	var facts := _read_facts(ctx)
	var best: BotAction
	var second: BotAction
	var best_score := -INF
	var second_score := -INF
	for action in actions:
		var score := _score(action.action_name, facts)
		if action == current_action and score > 0.0:
			score += PLAN_COMMITMENT if _follows_plan() else HYSTERESIS
		if score > best_score:
			second = best
			second_score = best_score
			best = action
			best_score = score
		elif score > second_score:
			second = action
			second_score = score
	# Erro humano: às vezes a segunda melhor opção, desde que ela exista de verdade. Não vale
	# no meio de uma volta: trocar de ideia a cada decisão só picota a captura.
	if not _follows_plan() and second != null and second_score > 0.0 and _rng.randf() < profile.error_rate:
		best = second
	var changed := best != current_action
	current_action = best
	_aim(ctx, facts, changed)


## Tudo que as notas usam, calculado uma vez por decisão.
func _read_facts(ctx: Dictionary) -> Dictionary:
	var runner: Runner = ctx["me"]
	var grid: TerritoryGrid = ctx["grid"]
	var cell := _cell_size()
	var at := runner.state.position / cell
	var drawing := runner.state.fsm_state == RunnerState.State.DRAWING_TRAIL
	var facts := {"runner": runner, "grid": grid, "at": at, "drawing": drawing, "ctx": ctx}
	var home := Vector2(-1.0, -1.0)
	if drawing:
		home = _planner.nearest_home(grid, _runner_id, at, HOME_REACH_CELLS)
	facts["home"] = home if home.x >= 0.0 else _home / cell
	facts["home_time"] = at.distance_to(facts["home"])
	facts["arc"] = grid.arc_length_of(_runner_id)
	facts["danger_time"] = float(ctx.get("danger_distance", INF)) / cell
	facts["claim"] = float(ctx.get("claim_percent", 0.0))
	return facts


func _score(action_name: String, facts: Dictionary) -> float:
	match action_name:
		"flee_home":
			return _score_flee(facts)
		"seal_now":
			return _score_seal(facts)
		"intercept":
			return _score_intercept(facts)
		"collect":
			return _score_collect(facts)
		"patrol_border":
			return _score_patrol(facts)
	return _score_expand(action_name, facts)


## Razão entre o meu tempo de volta (com folga) e o tempo do rival até o meu Arc.
func _score_flee(facts: Dictionary) -> float:
	if not facts["drawing"] or facts["danger_time"] == INF:
		return 0.0
	var slack := SLACK_BASE + SLACK_RANGE * profile.escape_threshold
	var pressure: float = facts["home_time"] * slack / maxf(facts["danger_time"], 0.5)
	if pressure < 0.5:
		return 0.0
	return profile.weight_flee_home * minf(pressure * pressure, 4.0) * 1.6


func _score_seal(facts: Dictionary) -> float:
	if not facts["drawing"]:
		return 0.0
	if _plan.is_empty():
		return 3.0 + profile.weight_seal_now
	var budget := ARC_BUDGET_BASE + ARC_BUDGET_RISK * profile.risk_tolerance
	# O que já andei mais o que falta para voltar: é isso que fica exposto.
	var used: float = (float(facts["arc"]) + facts["home_time"]) / budget
	return profile.weight_seal_now * pow(used, 3.0) * 2.0


func _score_intercept(facts: Dictionary) -> float:
	var prey: Dictionary = (facts["ctx"] as Dictionary).get("prey", {})
	if prey.is_empty() or profile.aggression <= 0.0:
		return 0.0
	# Só vale correr se chego no Arc antes de o dono fechar.
	var edge: float = prey["home_distance"] / maxf(prey["distance"], 1.0)
	if edge < 0.9:
		return 0.0
	var exposure := clampf(float(facts["arc"]) / ARC_BUDGET_RISK, 0.0, 1.0)
	return profile.weight_intercept * (1.0 + profile.aggression) * minf(edge, 1.8) * (1.0 - exposure * 0.6)


func _score_collect(facts: Dictionary) -> float:
	var distance: float = (facts["ctx"] as Dictionary).get("orb_distance", INF)
	if distance == INF:
		return 0.0
	var cells := distance / _cell_size()
	return profile.weight_collect * clampf(1.4 - cells / 22.0, 0.0, 1.0)


func _score_patrol(facts: Dictionary) -> float:
	if facts["drawing"]:
		return 0.0
	var nearest: float = (facts["ctx"] as Dictionary).get("nearest_enemy_distance", INF)
	var reach := float(profile.patrol_radius_cells) * _cell_size() * 2.0
	return profile.weight_patrol_border * clampf(1.2 - nearest / reach, 0.0, 1.0) if nearest < INF else 0.0


func _score_expand(action_name: String, facts: Dictionary) -> float:
	# No meio de uma volta, "expandir" quer dizer seguir o plano que já existe.
	if facts["drawing"] and (_plan.is_empty() or current_action == null or current_action.action_name != action_name):
		return 0.0
	var room: float = 1.0 - float(facts["claim"]) * 0.5
	match action_name:
		"expand_deep":
			return profile.weight_expand_deep * (1.2 if profile.expansion_preference == "deep" else 0.8) * room
		"steal_from":
			var has_target: bool = not (facts["ctx"]["visible_enemies"] as Array).is_empty()
			return profile.weight_steal_from * (0.5 + profile.aggression) * (1.0 if has_target else 0.3) * 0.6
	return profile.weight_expand_frontier * (1.2 if profile.expansion_preference == "frontier" else 0.9) * room


func _aim(ctx: Dictionary, facts: Dictionary, changed: bool) -> void:
	var cell := _cell_size()
	match current_action.action_name:
		"flee_home", "seal_now":
			_plan.clear()
			_target = facts["home"] * cell
		"intercept":
			_plan.clear()
			_target = ctx["prey"]["point"]
		"collect":
			_plan.clear()
			_target = ctx["orb_point"]
		"patrol_border":
			_plan.clear()
			_target = _guard_point(facts, ctx)
		_:
			if changed or _plan.is_empty():
				_make_plan(ctx, facts)


func _make_plan(ctx: Dictionary, facts: Dictionary) -> void:
	var cell := _cell_size()
	var depth := 8.0
	var width := 10.0
	var steal := 0.6 + profile.aggression
	match current_action.action_name:
		"expand_deep":
			depth = 12.0 + 18.0 * profile.risk_tolerance
			width = 14.0 + 20.0 * profile.risk_tolerance
		"steal_from":
			depth = 9.0 + 12.0 * profile.risk_tolerance
			width = 11.0 + 12.0 * profile.risk_tolerance
			steal = 1.4 + profile.aggression
		_:
			depth += float(profile.patrol_radius_cells) * 0.5
			width += float(profile.patrol_radius_cells)
	var jitter := _rng.randf_range(0.75, 1.3)
	var enemies := PackedVector2Array()
	for enemy in ctx["visible_enemies"]:
		enemies.append((enemy as Runner).state.position / cell)
	_plan = _planner.plan(facts["grid"], _runner_id, facts["at"], depth * jitter, width * jitter,
			steal, 2.0 * (1.0 - profile.aggression), enemies)
	_plan_step = 0
	_target = _plan[0] * cell if not _plan.is_empty() else _home


## Fica entre o rival mais próximo e o miolo do próprio Claim, sem sair dele.
func _guard_point(facts: Dictionary, ctx: Dictionary) -> Vector2:
	var cell := _cell_size()
	var enemy: Vector2 = ctx.get("nearest_enemy_point", _home) / cell
	var at: Vector2 = facts["at"]
	var grid: TerritoryGrid = facts["grid"]
	var direction := at.direction_to(enemy)
	var guard := at
	for step in range(1, profile.patrol_radius_cells * 3):
		var next := at + direction * float(step)
		if grid.owner_of(int(next.x), int(next.y)) != _runner_id:
			break
		guard = next
	return guard * cell


func _follows_plan() -> bool:
	return current_action != null and PLAN_ACTIONS.has(current_action.action_name) and not _plan.is_empty()


func _is_stuck(position: Vector2) -> bool:
	var tick := 1.0 / float(Engine.physics_ticks_per_second)
	_stuck = _stuck + tick if position.distance_to(_last_position) < STUCK_STEP else 0.0
	_last_position = position
	if _stuck < STUCK_SEC:
		return false
	_stuck = 0.0
	return true


func _cell_size() -> float:
	return _arena.cell_size if _arena else 1.0
