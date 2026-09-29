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
var simulation_tick: int = 0

## O servidor mantém um único MatchDirector por mundo. Entradas remotas alimentam o mesmo
## pipeline do Runner local; não existe uma segunda cópia da grade para quem entra depois.
var _remote := RemoteRoster.new()

var _runner_balance: RunnerBalance = RunnerBalance.new()
var _score_balance: ScoreBalance = ScoreBalance.new()
var _surge_balance: SurgeBalance = SurgeBalance.new()
## Pontuacao da partida (balance.md §4); recriada a cada setup_match().
var score_service: ScoreService
var _territory_balance: TerritoryBalance = TerritoryBalance.new()

## Grade de territorio da partida. Simulacao pura: a apresentacao le, nunca escreve.
var grid: TerritoryGrid
var seal_applier: SealApplier
## runner_id -> ArcTracker. Um Arc por Runner, vivo enquanto ele estiver fora do Claim.
var _trackers: Dictionary = {}
## runner_id -> ultima celula ocupada, para marcar o Arc so quando ele muda de celula.
var _last_cells: Dictionary = {}
## runner_id -> donos de Arc encontrados antes de o Arc do Runner ser escrito neste tick.
## Necessario porque uma passagem rapida pode atravessar varias celulas e sobrescrever o
## marcador antigo antes da fase de combate.
var _pending_arc_crossings: Dictionary = {}
## runner_id -> true quando o Runner reentra num ponto antigo do proprio Arc neste tick.
## A ponta criada pelo proprio movimento nao conta como auto-colisao (R6.1).
var _pending_self_intersections: Dictionary = {}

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
signal player_won
signal final_push_started
signal remote_runner_joined(peer_id: int, runner: Runner)
## Um Bulwark absorveu um Break (power-ups.md §1). A apresentacao quebra a casca do escudo.
signal shield_absorbed(runner_id: int, killer: int)
## Um Runner eliminado renasceu (R7 / balance.md §8). A apresentacao volta a mostra-lo.
signal runner_respawned(runner_id: int)

var time_limit_sec: float = 180.0
## Meta de dominio (R7.1): fracao de Claim que encerra a partida. Vem do MatchRules do modo
## (balance.md §8); 0.0 significa "sem meta" ate setup_match() ler o modo.
var domination_target: float = 0.0
var time_elapsed: float = 0.0
## Power-ups so existem nos modos que os habilitam (game-modes.md); comeca desligado.
var powerups_enabled: bool = false
## Respawn por modo (balance.md §8): Survival nao tem; os demais renascem apos o atraso.
var respawn_enabled: bool = false
var respawn_delay: float = 1.5
var _respawn_planner := RespawnPlanner.new()
## Semente da partida: o sorteio de orbes e determinístico dado (seed, inputs) (R8.5).
var match_seed: int = 0
var power_ups: PowerUpSpawner
var power_up_service: PowerUpService
var _match_power_ups: MatchPowerUps
var is_final_push: bool = false
var _victory_emitted: bool = false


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
		var score_balance := config.score()
		if score_balance:
			_score_balance = score_balance
		var surge_balance := config.surge()
		if surge_balance:
			_surge_balance = surge_balance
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
	_apply_remote_inputs()

	if ai_scheduler and grid:
		ai_scheduler.tick(delta, grid)

	for r in runners:
		r.tick(delta)
		if arena:
			arena.resolve_boundaries(r.state)

	_tick_power_ups(delta)
	_tick_respawns(delta)
	score_service.handle_survival_tick(runners, delta)
	_advance_territory()
	_resolve_combat()

	clock.advance()
	simulation_tick += 1


## Cria a grade da partida a partir da Arena e prepara o aplicador de Seal. A grade e a
## fonte de verdade do territorio; a apresentacao so le.
func _setup_grid() -> void:
	if not arena or not arena.definition:
		return
	grid = TerritoryGrid.new()
	grid.setup(
		arena.definition.width_cells,
		arena.definition.height_cells,
		arena.definition.blocked_cells()
	)
	grid.configure_grid_space(arena.definition.cell_size)
	seal_applier = SealApplier.new()
	seal_applier.arc_swallowed.connect(_on_arc_swallowed)
	seal_applier.squeezed.connect(_on_squeezed)
	_trackers.clear()
	_last_cells.clear()
	_pending_arc_crossings.clear()
	_pending_self_intersections.clear()


## Semeia o Claim inicial do Runner (balance.md secao 3: spawn_claim de 5x5 celulas) e cria o
## ArcTracker dele. Sem isto o Runner nasce sem territorio e nunca sai do Claim, entao nunca
## desenha Arc e nunca captura nada.
func _seed_runner_territory(r: Runner) -> void:
	if not grid:
		return
	var cell := grid.cell_at(r.state.position)
	grid.seed_claim(r.state.id, cell.x, cell.y, _territory_balance.spawn_claim_cells)
	_trackers[r.state.id] = ArcTracker.new(r.state.id, grid)
	_last_cells[r.state.id] = cell
	r.state.fsm_state = RunnerState.State.SAFE


## Passo 3 do step(): marca o Arc de cada Runner que esta fora do proprio Claim, e passo 5:
## resolve o Seal de quem voltou para dentro com Arc aberto. Os dois no mesmo tick, como
## exige o criterio 7 da Fase 3 (o Seal resolve no mesmo tick, sem bloquear input).
func _advance_territory() -> void:
	if not grid:
		return
	_pending_arc_crossings.clear()
	_pending_self_intersections.clear()
	for r in runners:
		if r.state.fsm_state == RunnerState.State.ELIMINATED:
			continue
		var tracker: ArcTracker = _trackers.get(r.state.id)
		if tracker == null:
			continue

		var cell := grid.cell_at(r.state.position)
		if not grid.is_valid(cell.x, cell.y):
			continue
		# Mesmo sem trocar de célula, o Runner pode continuar sobre a ponta do próprio Arc.
		# Registrar a ausência de travessia impede que CollisionResolver use a célula atual
		# como fallback e transforme essa ponta legítima em Backwash.
		var no_crossings: Array[int] = []
		_pending_arc_crossings[r.state.id] = no_crossings

		var inside_own_claim := grid.owner_of(cell.x, cell.y) == r.state.id
		var last: Vector2i = _last_cells.get(r.state.id, cell)

		if inside_own_claim:
			if tracker.length() > 0:
				if last != cell:
					tracker.mark(last, cell)
					var crossed := tracker.crossed_arc_owners()
					_pending_arc_crossings[r.state.id] = crossed
				_resolve_seal(r, tracker)
			else:
				r.state.fsm_state = RunnerState.State.SAFE
		else:
			r.state.fsm_state = RunnerState.State.DRAWING_TRAIL
			if last != cell:
				tracker.mark(last, cell)
				if tracker.self_intersected():
					_pending_self_intersections[r.state.id] = true
				var crossed := tracker.crossed_arc_owners()
				# A chave existe mesmo quando crossed esta vazio: ela informa ao resolver que a
				# celula atual foi criada pelo proprio movimento e nao e uma auto-colisao.
				_pending_arc_crossings[r.state.id] = crossed

		_last_cells[r.state.id] = cell


## Resolve e aplica o Seal. SealSolver e funcao pura; quem escreve na grade e o SealApplier.
func _resolve_seal(r: Runner, tracker: ArcTracker) -> void:
	r.state.fsm_state = RunnerState.State.SEALING
	var result := SealSolver.solve(r.state.id, grid, tracker)
	var captured := result.captured_cells.size()
	if captured > 0:
		var arc_length := tracker.length()
		seal_applier.apply(result, grid, tracker)
		score_service.handle_seal(r.state.id, captured, result.stolen_from_owners, arc_length,
				_surge_push_multiplier())
		territory_changed.emit(r.state.id, captured)
	else:
		tracker.clear()
	r.state.fsm_state = RunnerState.State.SAFE


## Passos 4 e 6 do step(): detecta as colisoes de combate e aplica as mortes. A deteccao
## acontece inteira ANTES de qualquer aplicacao porque R5.4 exige simultaneidade — resolver
## um de cada vez faria o primeiro morrer e o segundo escapar por ordem de lista.
## PUSH_MULT (R7.3): bonus de pontuacao nos ultimos 30 s.
func _surge_push_multiplier() -> float:
	return _score_balance.push_mult if is_final_push else 1.0


func _resolve_combat() -> void:
	if not grid or not resolver:
		return

	var outcome := resolver.detect(
		runners,
		grid,
		_pending_arc_crossings,
		_pending_self_intersections
	)
	var boundary_hits := resolver.detect_boundary_backwash(runners, grid, arena)

	for runner_id in outcome.backwashes:
		_apply_backwash(runner_id)

	for runner_id in boundary_hits:
		_apply_backwash(runner_id)

	for brk in outcome.breaks:
		_apply_break(brk.victim, brk.killer)

	_check_player_victory()


## R6.3: o Arc inteiro e' apagado, nada e' capturado, e um NOVO Arc comeca na posicao atual —
## o Runner continua vulneravel. E' penalidade, nao rota de fuga (ADR-0007).
func _apply_backwash(runner_id: int) -> void:
	var tracker: ArcTracker = _trackers.get(runner_id)
	if tracker == null:
		return
	tracker.clear()
	runner_backwashed.emit(runner_id)


func _on_arc_swallowed(victim: int, _by_runner: int) -> void:
	_apply_backwash(victim)


func _on_squeezed(victim: int, by_runner: int) -> void:
	var victim_runner := _runner_by_id(victim)
	if victim_runner == null or victim_runner.state.fsm_state == RunnerState.State.ELIMINATED:
		return

	victim_runner.state.fsm_state = RunnerState.State.ELIMINATED
	score_service.handle_break(by_runner, time_elapsed, _surge_balance.break_chain_window)
	elimination.squeeze(victim, by_runner, grid, _trackers.get(victim))
	territory_changed.emit(victim, 0)
	runner_died.emit(victim, by_runner, EliminationService.Cause.SQUEEZE)
	_schedule_respawn(victim)
	_check_player_victory()


func _apply_break(victim: int, killer: int) -> void:
	var victim_runner := _runner_by_id(victim)
	if victim_runner == null or victim_runner.state.fsm_state == RunnerState.State.ELIMINATED:
		return

	# Bulwark absorve UM Break; nao protege de Squeeze (por isso so aqui, nunca em _on_squeezed).
	if power_up_service and power_up_service.consume_bulwark(victim, victim_runner.stats):
		shield_absorbed.emit(victim, killer)
		return

	var cause := EliminationService.Cause.MUTUAL if killer == -1 else EliminationService.Cause.BREAK
	if power_up_service:
		power_up_service.clear_runner(victim, victim_runner.stats)
	victim_runner.state.fsm_state = RunnerState.State.ELIMINATED
	if killer != -1:
		score_service.handle_break(killer, time_elapsed, _surge_balance.break_chain_window)
	elimination.eliminate(victim, killer, cause, grid, _trackers.get(victim))
	territory_changed.emit(victim, 0)
	runner_died.emit(victim, killer, cause)
	_schedule_respawn(victim)


func _runner_by_id(runner_id: int) -> Runner:
	for r in runners:
		if r.state.id == runner_id:
			return r
	return null


func _check_player_victory() -> void:
	if respawn_enabled or _victory_emitted or not player_runner or player_runner.state.fsm_state == RunnerState.State.ELIMINATED:
		return
	if runners.size() <= 1:
		return
	for runner in runners:
		if runner.state.id != player_runner.state.id and runner.state.fsm_state != RunnerState.State.ELIMINATED:
			return
	_victory_emitted = true
	if game_state and game_state.current_state() == GameState.Id.PLAYING:
		_end_match(player_runner.state.id, MatchEndRules.placements(runners, grid, score_service), "LAST_MAN_STANDING")
	player_won.emit()


func arc_tracker_for(runner_id: int) -> ArcTracker:
	return _trackers.get(runner_id)


## Adiciona um jogador ao mundo já em andamento. O Runner entra na mesma lista, grade e
## relógio dos participantes atuais; portanto um Seal ou Break visto por ele é exatamente o
## mesmo evento que os demais recebem.
func add_remote_player(peer_id: int) -> Runner:
	if _remote.has_peer(peer_id):
		return _runner_by_id(_remote.runner_id_of(peer_id))
	if _remote.is_empty() and player_runner:
		_remote.bind(peer_id, player_runner.state.id)
		if ai_scheduler:
			ai_scheduler.all_runners = runners
		remote_runner_joined.emit(peer_id, player_runner)
		return player_runner
	var runner_id := _next_runner_id()
	var spawn_pos := _spawn_position(runners.size(), runners.size() + 1) if arena else Vector2.ZERO
	var runner := Runner.new(runner_id, spawn_pos, Vector2.UP, _runner_balance)
	runners.append(runner)
	_seed_runner_territory(runner)
	_remote.bind(peer_id, runner_id)
	if ai_scheduler:
		ai_scheduler.all_runners = runners
	runner_spawned.emit(runner)
	remote_runner_joined.emit(peer_id, runner)
	return runner


func set_remote_input(peer_id: int, direction: Vector2) -> bool:
	return _remote.set_input(peer_id, direction)


func remove_remote_player(peer_id: int) -> bool:
	if not _remote.has_peer(peer_id):
		return false
	var runner_id := _remote.runner_id_of(peer_id)
	var runner := _runner_by_id(runner_id)
	if runner:
		runner.state.fsm_state = RunnerState.State.ELIMINATED
		elimination.eliminate(runner_id, -1, EliminationService.Cause.BREAK, grid, _trackers.get(runner_id))
	_remote.unbind(peer_id)
	return true


func world_snapshot() -> Dictionary:
	return WorldSnapshot.build(runners, grid, simulation_tick, time_elapsed)


func _apply_remote_inputs() -> void:
	for peer_id in _remote.peers():
		var runner := _runner_by_id(_remote.runner_id_of(peer_id))
		if runner and runner.state.fsm_state != RunnerState.State.ELIMINATED:
			runner.set_desired_direction(_remote.input_of(peer_id))


func _next_runner_id() -> int:
	var candidate := 0
	while _runner_by_id(candidate) != null:
		candidate += 1
	return candidate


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
	_read_mode_rules(mode_config)
	_respawn_planner.reset()
	if is_instance_valid(score_service):
		score_service.queue_free()
	score_service = ScoreService.new(_score_balance)
	add_child(score_service)
	runners.clear()
	player_runner = null
	_victory_emitted = false
	simulation_tick = 0
	_remote = RemoteRoster.new()
	if is_instance_valid(ai_scheduler):
		ai_scheduler.queue_free()
	ai_scheduler = AIScheduler.new()
	add_child(ai_scheduler)

	var bot_count: int = mode_config.get_meta("bot_count", 0)
	var total_runners := bot_count + 1

	_setup_grid()
	_setup_power_ups()

	var spawn_pos: Vector2 = _spawn_position(0, total_runners) if arena else Vector2(540, 960)
	player_runner = Runner.new(0, spawn_pos, Vector2.UP, _runner_balance)
	runners.append(player_runner)
	_seed_runner_territory(player_runner)
	runner_spawned.emit(player_runner)

	for i in range(bot_count):
		_spawn_bot(i, total_runners)

	ai_scheduler.configure(arena.definition if arena else null, runners)

	# A match is created from the menu, so advance the gameplay FSM through its
	# loading/countdown states before the fixed-step simulation starts.
	if game_state and game_state.fsm:
		if game_state.current_state() == GameState.Id.BOOT:
			game_state.request_transition(GameState.Id.MENU)
		if game_state.current_state() == GameState.Id.MENU:
			game_state.request_transition(GameState.Id.LOADING)
		if game_state.current_state() == GameState.Id.LOADING:
			game_state.request_transition(GameState.Id.COUNTDOWN)


func _schedule_respawn(runner_id: int) -> void:
	if respawn_enabled:
		_respawn_planner.schedule(runner_id, respawn_delay)


func _tick_respawns(delta: float) -> void:
	for runner_id in _respawn_planner.tick(delta):
		_respawn(runner_id)


## Renasce no ponto de largada mais distante dos vivos (R8.4), sem cair em Claim alheio (E10).
func _respawn(runner_id: int) -> void:
	var runner := _runner_by_id(runner_id)
	if runner == null or runner.state.fsm_state != RunnerState.State.ELIMINATED or grid == null:
		return
	var candidates: Array[Vector2] = []
	if arena and arena.definition:
		candidates.assign(arena.definition.spawn_points)
	if candidates.is_empty():
		candidates.append(_spawn_position(runner_id, runners.size()))
	runner.state.position = _respawn_planner.pick_position(runner_id, runners, grid, candidates,
			_territory_balance.spawn_claim_cells)
	runner.state.direction = Vector2.UP
	runner.state.desired_direction = Vector2.UP
	runner.stats.speed_multiplier = 1.0
	_seed_runner_territory(runner)
	territory_changed.emit(runner_id, 0)
	runner_respawned.emit(runner_id)


func _setup_power_ups() -> void:
	if is_instance_valid(_match_power_ups):
		_match_power_ups.queue_free()
	_match_power_ups = MatchPowerUps.new() if powerups_enabled else null
	if _match_power_ups:
		add_child(_match_power_ups)
		_match_power_ups.setup(match_seed, runners)
	power_ups = _match_power_ups.spawner if _match_power_ups else null
	power_up_service = _match_power_ups.service if _match_power_ups else null


func _tick_power_ups(delta: float) -> void:
	if _match_power_ups:
		_match_power_ups.tick(delta, runners, grid)


func _spawn_bot(index: int, total_runners: int) -> void:
	var runner := Runner.new(index + 1, _spawn_position(index + 1, total_runners), Vector2.UP, _runner_balance)
	runners.append(runner)
	var archetypes: Array[String] = ["grazer", "raider", "warden", "hunter"]
	var archetype := archetypes[index % archetypes.size()]
	var profile := load("res://resources/config/bots/archetypes/%s.tres" % archetype) as BotProfile
	if not profile:
		profile = BotProfile.new()
	ai_scheduler.register_bot(runner, BotBrain.new(profile))
	_seed_runner_territory(runner)
	runner_spawned.emit(runner)


## Le do modo tempo, meta de dominio, power-ups e respawn. MatchRules e a fonte; um Resource
## generico so pode traze-los como metadado (root.gd e o matchmaker do servidor).
func _read_mode_rules(mode_config: Resource) -> void:
	time_elapsed = 0.0
	is_final_push = false
	if mode_config is MatchRules:
		var rules := mode_config as MatchRules
		time_limit_sec = rules.time_limit_sec
		domination_target = rules.domination_target
		powerups_enabled = rules.powerups_enabled
		respawn_enabled = rules.player_respawn
		respawn_delay = rules.respawn_delay_sec
		return
	time_limit_sec = float(mode_config.get_meta("time_limit_sec", time_limit_sec))
	domination_target = float(mode_config.get_meta("domination_target", domination_target))
	powerups_enabled = bool(mode_config.get_meta("powerups_enabled", powerups_enabled))
	respawn_enabled = bool(mode_config.get_meta("respawn_enabled", respawn_enabled))
	respawn_delay = float(mode_config.get_meta("respawn_delay", respawn_delay))


func update_time(delta: float) -> void:
	if game_state.current_state() == GameState.Id.PLAYING:
		time_elapsed += delta
		var remaining: float = time_limit_sec - time_elapsed

		if time_limit_sec > 0.0 and remaining <= 30.0 and not is_final_push:
			is_final_push = true
			final_push_started.emit()


func check_end_conditions(grid_to_check: TerritoryGrid, scores: ScoreService = null) -> void:
	if game_state.current_state() != GameState.Id.PLAYING:
		return
	var verdict := MatchEndRules.evaluate(runners, grid_to_check, scores, time_elapsed, time_limit_sec,
			domination_target, respawn_enabled, player_runner)
	if not verdict.is_empty():
		_end_match(verdict.winner, verdict.placements, verdict.cause)


func _end_match(winner: int, placements: Array, cause: String) -> void:
	game_state.request_transition(GameState.Id.RESULTS)
	var res := MatchResult.new(winner, placements, time_elapsed, cause)
	match_ended.emit(res)


func _physics_process(delta: float) -> void:
	if not game_state or not game_state.fsm:
		return

	game_state.fsm.tick(delta)
	if game_state.current_state() == GameState.Id.PLAYING:
		step(delta)
		update_time(delta)
		if game_state.current_state() == GameState.Id.PLAYING:
			check_end_conditions(grid, score_service)
