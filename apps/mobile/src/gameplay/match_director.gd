class_name MatchDirector
extends Node

var game_state: GameState
var clock: SimulationClock
var resolver: CollisionResolver
var elimination: EliminationService
var ai_scheduler: AIScheduler
var runners: Array[Runner] = []
var player_runner: Runner
var arena: Arena
var input_router: InputRouter

var _runner_balance: RunnerBalance = RunnerBalance.new()
var _territory_balance: TerritoryBalance = TerritoryBalance.new()

## Grade de territorio da partida. Simulacao pura: a apresentacao le, nunca escreve.
var grid: TerritoryGrid
var seal_applier: SealApplier
## runner_id -> ArcTracker. Um Arc por Runner, vivo enquanto ele estiver fora do Claim.
var _trackers: Dictionary = {}
## runner_id -> ultima celula ocupada, para marcar o Arc so quando ele muda de celula.
var _last_cells: Dictionary = {}

## Emitido quando um novo Runner passa a existir na partida. gameplay/ não conhece a
## camada de apresentação (CLAUDE.md §5, docs/architecture/overview.md §1) — quem cria a
## RunnerView é RunnerViewSpawner, ouvindo este sinal (ver runner_view_spawner.gd).
signal runner_spawned(runner: Runner)
signal match_ended(result: MatchResult)
## Emitido quando um Seal fecha e a grade muda. A camada de apresentacao redesenha ouvindo
## isto; a simulacao segue sem conhecer quem desenha (CLAUDE.md regra 5).
signal territory_changed(runner_id: int, captured: int)
## Emitido quando um Runner e' eliminado (R5). A camada de apresentacao reage ouvindo isto.
signal runner_died(victim: int, killer: int, cause: EliminationService.Cause)
## Emitido quando um Runner sofre Backwash (R6): o Arc dele foi descartado e reiniciou.
signal runner_backwashed(runner_id: int)
signal final_push_started

var time_limit_sec: float = 180.0
var time_elapsed: float = 0.0
var is_final_push: bool = false


func _ready() -> void:
	game_state = GameState.new(self)
	add_child(game_state)
	clock = SimulationClock.new(0)
	resolver = CollisionResolver.new()
	elimination = EliminationService.new()
	Engine.max_fps = DisplayServer.screen_get_refresh_rate()
	if Engine.max_fps == -1:
		Engine.max_fps = 60


## Injeção de dependência do composition root (root.gd) — nunca resolvida internamente
## por um service locator global (docs/architecture/overview.md §4). Chame antes de
## setup_match(). Sem chamar, os defaults abaixo mantêm o comportamento anterior a este
## plano (compatibilidade com testes que só chamam setup_match() direto).
func configure(config: ConfigService, arena_definition: ArenaDefinition, router: InputRouter) -> void:
	# So substitui o default quando o ConfigService devolve algo: um servico nao carregado
	# devolve null, e sobrescrever com null apagaria os defaults tipados (que SAO os valores
	# de balance.md) e quebraria a partida com "Invalid access on a base object of type Nil".
	if config:
		var runner_balance := config.runner()
		if runner_balance:
			_runner_balance = runner_balance
		var territory_balance := config.territory()
		if territory_balance:
			_territory_balance = territory_balance
	if arena_definition:
		arena = Arena.new(arena_definition)
	input_router = router


func step(delta: float) -> void:
	# FIXED RESOLUTION ORDER (CMBT-007)
	# 1. input
	# 2. movement
	# 3. mark arcs        (Fase 3)
	# 4. detect collisions (Fase 4)
	# 5. resolve seals     (Fase 3)
	# 6. process eliminations (Fase 4)
	# 7. respawn           (Fase 4)
	# 8. events

	if player_runner and input_router:
		player_runner.set_desired_direction(input_router.poll_direction(delta))

	for r in runners:
		r.tick(delta)
		if arena:
			arena.resolve_boundaries(r.state)

	_advance_territory()
	_resolve_combat()

	clock.advance()


## Cria a grade da partida a partir da Arena e prepara o aplicador de Seal. A grade e a
## fonte de verdade do territorio; a apresentacao so le.
func _setup_grid() -> void:
	if not arena or not arena.definition:
		return
	grid = TerritoryGrid.new()
	grid.setup(arena.definition.width_cells, arena.definition.height_cells, [])
	grid.configure_grid_space(arena.definition.cell_size)
	seal_applier = SealApplier.new()
	_trackers.clear()


## Semeia o Claim inicial do Runner (balance.md secao 3: spawn_claim de 5x5 celulas) e cria o
## ArcTracker dele. Sem isto o Runner nasce sem territorio e nunca sai do Claim, entao nunca
## desenha Arc e nunca captura nada.
func _seed_runner_territory(r: Runner) -> void:
	if not grid:
		return
	var cell := grid.cell_at(r.state.position)
	grid.seed_claim(r.state.id, cell.x, cell.y, _territory_balance.spawn_claim_cells)
	_trackers[r.state.id] = ArcTracker.new(r.state.id, grid)
	r.state.fsm_state = RunnerState.State.SAFE


## Passo 3 do step(): marca o Arc de cada Runner que esta fora do proprio Claim, e passo 5:
## resolve o Seal de quem voltou para dentro com Arc aberto. Os dois no mesmo tick, como
## exige o criterio 7 da Fase 3 (o Seal resolve no mesmo tick, sem bloquear input).
func _advance_territory() -> void:
	if not grid:
		return
	for r in runners:
		if r.state.fsm_state == RunnerState.State.ELIMINATED:
			continue
		var tracker: ArcTracker = _trackers.get(r.state.id)
		if tracker == null:
			continue

		var cell := grid.cell_at(r.state.position)
		if not grid.is_valid(cell.x, cell.y):
			continue

		var inside_own_claim := grid.owner_of(cell.x, cell.y) == r.state.id
		var last: Vector2i = _last_cells.get(r.state.id, cell)

		if inside_own_claim:
			if tracker.length() > 0:
				_resolve_seal(r, tracker)
			else:
				r.state.fsm_state = RunnerState.State.SAFE
		else:
			r.state.fsm_state = RunnerState.State.DRAWING_TRAIL
			if last != cell:
				tracker.mark(last, cell)

		_last_cells[r.state.id] = cell


## Resolve e aplica o Seal. SealSolver e funcao pura; quem escreve na grade e o SealApplier.
func _resolve_seal(r: Runner, tracker: ArcTracker) -> void:
	r.state.fsm_state = RunnerState.State.SEALING
	var result := SealSolver.solve(r.state.id, grid, tracker)
	var captured := result.captured_cells.size()
	if captured > 0:
		seal_applier.apply(result, grid, tracker)
		territory_changed.emit(r.state.id, captured)
	else:
		tracker.clear()
	r.state.fsm_state = RunnerState.State.SAFE


## Passos 4 e 6 do step(): detecta as colisoes de combate e aplica as mortes. A deteccao
## acontece inteira ANTES de qualquer aplicacao porque R5.4 exige simultaneidade — resolver
## um de cada vez faria o primeiro morrer e o segundo escapar por ordem de lista.
func _resolve_combat() -> void:
	if not grid or not resolver:
		return

	var outcome := resolver.detect(runners, grid)

	for runner_id in outcome.backwashes:
		_apply_backwash(runner_id)

	for runner_id in resolver.detect_boundary_backwash(runners, grid):
		_apply_backwash(runner_id)

	for brk in outcome.breaks:
		_apply_break(brk.victim, brk.killer)


## R6.3: o Arc inteiro e' apagado, nada e' capturado, e um NOVO Arc comeca na posicao atual —
## o Runner continua vulneravel. E' penalidade, nao rota de fuga (ADR-0007).
func _apply_backwash(runner_id: int) -> void:
	var tracker: ArcTracker = _trackers.get(runner_id)
	if tracker == null:
		return
	tracker.clear()
	runner_backwashed.emit(runner_id)


func _apply_break(victim: int, killer: int) -> void:
	var victim_runner := _runner_by_id(victim)
	if victim_runner == null or victim_runner.state.fsm_state == RunnerState.State.ELIMINATED:
		return

	var cause := EliminationService.Cause.MUTUAL if killer == -1 else EliminationService.Cause.BREAK
	victim_runner.state.fsm_state = RunnerState.State.ELIMINATED
	elimination.eliminate(victim, killer, cause, grid, _trackers.get(victim))
	territory_changed.emit(victim, 0)
	runner_died.emit(victim, killer, cause)


func _runner_by_id(runner_id: int) -> Runner:
	for r in runners:
		if r.state.id == runner_id:
			return r
	return null


## Posição de nascimento do runner `index`, vinda dos spawn_points da ArenaDefinition —
## nunca de literal no código (CLAUDE.md regra 4). Antes disto os bots nasciam todos em
## Vector2(100 + i*50, 100): empilhados no canto da arena, a 1300 unidades do jogador, que
## nasce no centro. Se faltarem pontos para todos, distribui os que sobram num círculo em
## volta do centro, para nunca empilhar dois runners no mesmo lugar.
func _spawn_position(index: int, total: int) -> Vector2:
	if arena and arena.definition:
		var points: Array[Vector2] = arena.definition.spawn_points
		if index < points.size():
			return points[index]

	if not arena:
		return Vector2.ZERO

	var spawn_count := arena.definition.spawn_points.size() if arena.definition else 0
	var center := arena.limits.get_center()
	var radius := minf(arena.limits.size.x, arena.limits.size.y) * 0.25
	var placed := maxi(spawn_count, 1)
	var extra := index - placed
	var remaining := maxi(1, total - placed)
	var angle := TAU * float(extra) / float(remaining)
	return center + Vector2.RIGHT.rotated(angle) * radius


func setup_match(mode_config: Resource) -> void:
	ai_scheduler = AIScheduler.new()
	add_child(ai_scheduler)

	var bot_count: int = mode_config.get_meta("bot_count", 0)
	var total_runners := bot_count + 1

	_setup_grid()

	var spawn_pos: Vector2 = _spawn_position(0, total_runners) if arena else Vector2(540, 960)
	player_runner = Runner.new(0, spawn_pos, Vector2.UP, _runner_balance)
	runners.append(player_runner)
	_seed_runner_territory(player_runner)
	runner_spawned.emit(player_runner)

	for i in range(bot_count):
		var r := Runner.new(i + 1, _spawn_position(i + 1, total_runners), Vector2.UP, _runner_balance)
		runners.append(r)

		# Load archetype based on config
		var profile := BotProfile.new() # Default for now
		var brain := BotBrain.new(profile)
		ai_scheduler.register_bot(r, brain)

		_seed_runner_territory(r)
		runner_spawned.emit(r)

	# A match is created from the menu, so advance the gameplay FSM through its
	# loading/countdown states before the fixed-step simulation starts.
	if game_state and game_state.fsm:
		if game_state.current_state() == GameState.Id.BOOT:
			game_state.request_transition(GameState.Id.MENU)
		if game_state.current_state() == GameState.Id.MENU:
			game_state.request_transition(GameState.Id.LOADING)
		if game_state.current_state() == GameState.Id.LOADING:
			game_state.request_transition(GameState.Id.COUNTDOWN)


func update_time(delta: float) -> void:
	if game_state.current_state() == GameState.Id.PLAYING:
		time_elapsed += delta
		var remaining: float = time_limit_sec - time_elapsed

		if remaining <= 30.0 and not is_final_push:
			is_final_push = true
			final_push_started.emit()


func check_end_conditions(grid: TerritoryGrid, score_service: ScoreService) -> void:
	if game_state.current_state() != GameState.Id.PLAYING:
		return

	var active_count: int = 0
	var last_alive: int = -1
	var placements: Array = []

	for r in runners:
		var claim: float = grid.claim_percent(r.state.id)
		var s: Variant = score_service.runner_scores.get(r.state.id)
		var total_score: int = s.total_score if s else 0

		placements.append({"id": r.state.id, "claim": claim, "score": total_score})

		if r.state.fsm_state != RunnerState.State.ELIMINATED:
			active_count += 1
			last_alive = r.state.id

		if claim >= 0.8: # Domination
			_end_match(r.state.id, placements, "DOMINATION")
			return

	if time_elapsed >= time_limit_sec:
		# Sort placements: claim desc, then score desc
		placements.sort_custom(func(a, b):
			if abs(a.claim - b.claim) > 0.001: return a.claim > b.claim
			return a.score > b.score
		)
		_end_match(placements[0].id, placements, "TIME")
		return

	if active_count <= 1 and runners.size() > 1:
		_end_match(last_alive, placements, "LAST_MAN_STANDING")


func _end_match(winner: int, placements: Array, cause: String) -> void:
	game_state.request_transition(GameState.Id.PAUSED) # Or RESULTS state
	var res := MatchResult.new(winner, placements, time_elapsed, cause)
	match_ended.emit(res)


func _physics_process(delta: float) -> void:
	if not game_state or not game_state.fsm:
		return

	game_state.fsm.tick(delta)
	if game_state.current_state() == GameState.Id.PLAYING:
		step(delta)
		update_time(delta)
