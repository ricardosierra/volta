class_name MatchDirector
extends Node

## R7.3: duração do Final Push.
const FINAL_PUSH_SEC: float = 30.0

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

## Entradas remotas alimentam o mesmo pipeline do Runner local.
var _remote := RemoteRoster.new()

var balances := MatchBalances.new()
## Pontuacao da partida (balance.md §4); recriada a cada setup_match().
var score_service: ScoreService
var surge_service: SurgeService
var bonus_detector: BonusDetector
var conditions: RunnerConditions

## Grade de territorio da partida. Simulacao pura: a apresentacao le, nunca escreve.
var grid: TerritoryGrid
var seal_applier: SealApplier
## runner_id -> ArcTracker. Um Arc por Runner, vivo enquanto ele estiver fora do Claim.
var _trackers: Dictionary = {}
## runner_id -> ultima celula ocupada, para marcar o Arc so quando ele muda de celula.
var _last_cells: Dictionary = {}
## runner_id -> donos de Arc cruzados neste tick, anotados antes de o marcador ser sobrescrito.
var _pending_arc_crossings: Dictionary = {}
## runner_id -> true quando reentrou num ponto antigo do proprio Arc neste tick (R6.1).
var _pending_self_intersections: Dictionary = {}

## Um novo Runner passou a existir; a apresentação ouve e cria o corpo dele.
signal runner_spawned(runner: Runner)
signal match_ended(result: MatchResult)
## A grade mudou: `captured` células num Seal, ou 0 quando um Claim foi solto.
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
## Bônus nomeado (balance.md §6). `bonus` é a chave: "mega_seal", "close_call"...
## Aviso de uma regra do modo (onda, tempo extra...): chave de tradução e valor.
signal mode_announced(key: String, value: Variant)
signal bonus_awarded(runner_id: int, bonus: String, points: int)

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
var respawn_planner := RespawnPlanner.new()
var _rules: MatchRules = MatchRules.new()
var modes: ModeRunner
## Semente da partida: o sorteio de orbes e determinístico dado (seed, inputs) (R8.5).
var match_seed: int = 0
var power_ups: PowerUpSpawner
var power_up_service: PowerUpService
var _match_power_ups: MatchPowerUps
var is_final_push: bool = false
var _victory_emitted: bool = false
## Primeira partida: nada anda até o jogador fazer o primeiro gesto (onboarding.md, passo 1).
var waits_for_gesture: bool = false


func _ready() -> void:
	game_state = GameState.new(self)
	add_child(game_state)
	clock = SimulationClock.new(0)
	resolver = CollisionResolver.new()
	elimination = EliminationService.new()
	Engine.max_fps = DisplayServer.screen_get_refresh_rate()
	if Engine.max_fps == -1:
		Engine.max_fps = 60


## Injeção pelo composition root (docs/architecture/overview.md §4), antes de setup_match().
## Sem ela valem os defaults tipados dos balances.
func configure(config: ConfigService, arena_definition: ArenaDefinition, router: InputRouter) -> void:
	balances = MatchBalances.from_service(config)
	if arena_definition:
		arena = Arena.new(arena_definition)
	input_router = router


func step(delta: float) -> void:
	# ORDEM FIXA (CMBT-007): entrada, movimento, respawn, Arcs e Seals, colisões, mortes.
	if player_runner and input_router:
		player_runner.set_desired_direction(input_router.poll_direction(delta))
	_apply_remote_inputs()

	if ai_scheduler and grid:
		ai_scheduler.orbs = power_ups.collectable_points() if power_ups else PackedVector2Array()
		ai_scheduler.tick(delta, grid)

	conditions.tick(delta, runners, grid)
	for r in runners:
		r.tick(delta)
	conditions.separate(runners)
	for r in runners:
		if arena:
			arena.resolve_boundaries(r.state)

	_tick_power_ups(delta)
	_tick_respawns(delta)
	score_service.handle_survival_tick(runners, delta)
	_advance_territory()
	bonus_detector.watch(runners, _trackers, grid, time_elapsed)
	modes.tick(delta)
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


## Semeia o Claim inicial do Runner (balance.md: spawn_claim) e cria o ArcTracker dele.
func _seed_runner_territory(r: Runner) -> void:
	if not grid:
		return
	var cell := grid.cell_at(r.state.position)
	grid.seed_claim(r.state.id, cell.x, cell.y, balances.territory.spawn_claim_cells)
	_trackers[r.state.id] = ArcTracker.new(r.state.id, grid)
	_trackers[r.state.id].grace_cells = balances.backwash.self_touch_grace_cells
	if _match_power_ups:
		_trackers[r.state.id].guard = _match_power_ups.arc_cell_guarded
	_last_cells[r.state.id] = cell
	r.state.fsm_state = RunnerState.State.SAFE


## Marca o Arc de quem esta fora do proprio Claim e resolve, no mesmo tick, o Seal de quem
## voltou para dentro com Arc aberto.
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
		tracker.now = time_elapsed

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
		var id := r.state.id
		seal_applier.apply(result, grid, tracker)
		score_service.handle_seal(id, captured, result.stolen_from_owners, arc_length, _seal_bonus(r))
		surge_service.register(id, SurgeService.Kind.SEAL, time_elapsed)
		bonus_detector.on_seal(id, float(captured) / float(maxi(1, grid.playable_cells())),
				score_service.risk_for(arc_length), time_elapsed)
		territory_changed.emit(r.state.id, captured)
	else:
		tracker.clear()
	r.state.fsm_state = RunnerState.State.SAFE


## Multiplicador de pontos do Seal: Surge (§5) x Amplify (power-ups.md §5) x PUSH_MULT (R7.3,
## ultimos 30 s). O Surge e lido ANTES de registrar este Seal.
func _seal_bonus(r: Runner) -> float:
	var amplify := _match_power_ups.seal_multiplier(r) if _match_power_ups else 1.0
	var push := balances.score.push_mult if is_final_push else 1.0
	return surge_service.multiplier(r.state.id, time_elapsed) * amplify * push


## Detecta todas as colisoes ANTES de aplicar qualquer morte: R5.4 exige simultaneidade.
func _resolve_combat() -> void:
	if not grid or not resolver:
		return

	var outcome := resolver.detect(
		runners,
		grid,
		_pending_arc_crossings,
		_pending_self_intersections
	)
	var boundary_hits := conditions.first_wall_hits(
			resolver.detect_boundary_backwash(runners, grid, arena), runners)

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
	conditions.penalize(runner_id)
	if balances.backwash.reset_surge_on_backwash:
		surge_service.clear_runner(runner_id)
	runner_backwashed.emit(runner_id)


func _on_arc_swallowed(victim: int, by_runner: int) -> void:
	bonus_detector.on_cut(by_runner)
	_apply_backwash(victim)


func _on_squeezed(victim: int, by_runner: int) -> void:
	var victim_runner := _runner_by_id(victim)
	if victim_runner == null or victim_runner.state.fsm_state == RunnerState.State.ELIMINATED:
		return

	# R2.4: quem acabou de nascer e ainda está em casa não é espremido; recebe o Claim de volta.
	if victim_runner.state.is_protected():
		_seed_runner_territory(victim_runner)
		return

	victim_runner.state.fsm_state = RunnerState.State.ELIMINATED
	_credit_break(by_runner)
	bonus_detector.on_squeeze(by_runner)
	_note_death(victim)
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
		_credit_break(killer)
	_note_death(victim)
	elimination.eliminate(victim, killer, cause, grid, _trackers.get(victim))
	territory_changed.emit(victim, 0)
	runner_died.emit(victim, killer, cause)
	_schedule_respawn(victim)


func _credit_break(killer: int) -> void:
	score_service.handle_break(killer, time_elapsed, balances.surge.break_chain_window)
	surge_service.register(killer, SurgeService.Kind.BREAK, time_elapsed)
	bonus_detector.on_break(killer, score_service.streak_of(killer))


## Surge zera ao morrer (scoring.md §2) e as sequências recomeçam.
func _note_death(victim: int) -> void:
	score_service.handle_death(victim)
	surge_service.clear_runner(victim)
	bonus_detector.on_death(victim)
	conditions.forget(victim)


func _runner_by_id(runner_id: int) -> Runner:
	for r in runners:
		if r.state.id == runner_id:
			return r
	return null


func _check_player_victory() -> void:
	if respawn_enabled or not _rules.ends_on_last_standing or _victory_emitted or not player_runner or player_runner.state.fsm_state == RunnerState.State.ELIMINATED:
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


## Jogador remoto entra no mundo já em andamento (mesma lista, grade e relógio).
func add_remote_player(peer_id: int) -> Runner:
	if _remote.has_peer(peer_id):
		return _runner_by_id(_remote.runner_id_of(peer_id))
	var runner := player_runner if _remote.is_empty() else null
	if runner == null:
		runner = Runner.new(next_runner_id(), _spawn_position(runners.size(), runners.size() + 1), Vector2.UP, balances.runner)
		runners.append(runner)
		_seed_runner_territory(runner)
		runner_spawned.emit(runner)
	_remote.bind(peer_id, runner.state.id)
	if ai_scheduler:
		ai_scheduler.all_runners = runners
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


func next_runner_id() -> int:
	var candidate := 0
	while _runner_by_id(candidate) != null:
		candidate += 1
	return candidate


func _spawn_position(index: int, total: int) -> Vector2:
	return arena.spawn_position(index, total) if arena else Vector2.ZERO


func setup_match(mode_config: Resource) -> void:
	_read_mode_rules(mode_config)
	respawn_planner.reset()
	if is_instance_valid(score_service):
		score_service.queue_free()
	score_service = ScoreService.new(balances.score)
	surge_service = SurgeService.new(balances.surge)
	conditions = RunnerConditions.new(balances.backwash, balances.runner)
	bonus_detector = BonusDetector.new(balances.bonus, balances.surge.seal_chain_window)
	bonus_detector.awarded.connect(_on_bonus_awarded)
	add_child(score_service)
	runners.clear()
	player_runner = null
	_victory_emitted = false
	simulation_tick = 0
	_remote = RemoteRoster.new()
	if is_instance_valid(ai_scheduler):
		ai_scheduler.queue_free()
	ai_scheduler = AIScheduler.new()
	ai_scheduler.match_seed = match_seed
	add_child(ai_scheduler)

	var bot_count := _rules.bot_count
	var total_runners := bot_count + 1

	_setup_grid()
	_setup_power_ups()

	var spawn_pos: Vector2 = _spawn_position(0, total_runners) if arena else Vector2(540, 960)
	player_runner = Runner.new(0, spawn_pos, Vector2.UP, balances.runner)
	runners.append(player_runner)
	_seed_runner_territory(player_runner)
	runner_spawned.emit(player_runner)

	for i in range(bot_count):
		_spawn_bot(i, total_runners)

	ai_scheduler.configure(arena.definition if arena else null, runners)

	for runner in runners:
		conditions.protect(runner)
	modes = ModeRunner.new()
	modes.announced.connect(func(key: String, value: Variant) -> void: mode_announced.emit(key, value))
	modes.begin(self, _rules)
	if game_state:
		game_state.advance_to_countdown()


func _on_bonus_awarded(runner_id: int, bonus: String, points: int) -> void:
	score_service.handle_bonus(runner_id, points)
	bonus_awarded.emit(runner_id, bonus, points)


func _schedule_respawn(runner_id: int) -> void:
	if respawn_enabled:
		respawn_planner.schedule(runner_id, respawn_delay)


func _tick_respawns(delta: float) -> void:
	for runner_id in respawn_planner.tick(delta):
		respawn_now(runner_id)


## Renasce no ponto de largada mais distante dos vivos (R8.4), sem cair em Claim alheio (E10).
func respawn_now(runner_id: int) -> void:
	var runner := _runner_by_id(runner_id)
	if runner == null or runner.state.fsm_state != RunnerState.State.ELIMINATED or grid == null:
		return
	var candidates: Array[Vector2] = []
	if arena and arena.definition:
		candidates.assign(arena.definition.spawn_points)
	if candidates.is_empty():
		candidates.append(_spawn_position(runner_id, runners.size()))
	runner.state.position = respawn_planner.pick_position(runner_id, runners, grid, candidates,
			balances.territory.spawn_claim_cells)
	runner.state.direction = Vector2.UP
	runner.state.desired_direction = Vector2.UP
	runner.stats.speed_multiplier = 1.0
	_seed_runner_territory(runner)
	conditions.protect(runner)
	ai_scheduler.rehome(runner)
	territory_changed.emit(runner_id, 0)
	runner_respawned.emit(runner_id)


func _setup_power_ups() -> void:
	if is_instance_valid(_match_power_ups):
		_match_power_ups.queue_free()
	_match_power_ups = MatchPowerUps.new() if powerups_enabled else null
	if _match_power_ups:
		add_child(_match_power_ups)
		_match_power_ups.setup(match_seed, runners, _trackers,
				grid.grid_space().cell_size if grid else balances.territory.cell_size)
	power_ups = _match_power_ups.spawner if _match_power_ups else null
	power_up_service = _match_power_ups.service if _match_power_ups else null


## Drag Fields no chao, para a apresentacao desenhar.
func power_up_fields() -> Array[DragField]:
	return _match_power_ups.fields if _match_power_ups else []


func _tick_power_ups(delta: float) -> void:
	if _match_power_ups:
		_match_power_ups.tick(delta, runners, grid)


func _spawn_bot(index: int, total_runners: int) -> void:
	var runner := Runner.new(index + 1, _spawn_position(index + 1, total_runners), Vector2.UP, balances.runner)
	runners.append(runner)
	ai_scheduler.register_bot(runner, BotBrain.new(BotRoster.profile_for(index, _rules.bot_archetypes)))
	_seed_runner_territory(runner)
	runner_spawned.emit(runner)


## Le do modo tempo, meta de dominio, power-ups e respawn (game-modes.md).
func _read_mode_rules(mode_config: Resource) -> void:
	time_elapsed = 0.0
	is_final_push = false
	_rules = MatchRules.from_config(mode_config)
	time_limit_sec = _rules.time_limit_sec
	domination_target = _rules.domination_target
	powerups_enabled = _rules.powerups_enabled
	respawn_enabled = _rules.player_respawn
	respawn_delay = _rules.respawn_delay_sec


func update_time(delta: float) -> void:
	if game_state.current_state() == GameState.Id.PLAYING:
		time_elapsed += delta
		var remaining: float = time_limit_sec - time_elapsed

		if _rules.final_push_enabled and time_limit_sec > 0.0 and remaining <= FINAL_PUSH_SEC and not is_final_push:
			is_final_push = true
			final_push_started.emit()


func check_end_conditions(grid_to_check: TerritoryGrid, scores: ScoreService = null) -> void:
	if game_state.current_state() != GameState.Id.PLAYING:
		return
	var verdict := MatchEndRules.evaluate(runners, grid_to_check, scores, time_elapsed, time_limit_sec,
			domination_target, respawn_enabled, player_runner, _rules.ends_on_last_standing)
	if not verdict.is_empty():
		_end_match(verdict.winner, verdict.placements, verdict.cause)


func _end_match(winner: int, placements: Array, cause: String) -> void:
	game_state.request_transition(GameState.Id.RESULTS)
	if score_service and grid:
		score_service.finalize(placements, grid.playable_cells())
	var res := MatchResult.new(winner, placements, time_elapsed, cause)
	if player_runner and score_service:
		res.player_id = player_runner.state.id
		res.player_score = score_service.state_of(res.player_id)
		res.player_claim = grid.claim_percent(res.player_id) if grid else 0.0
	match_ended.emit(res)


func _physics_process(delta: float) -> void:
	if not game_state or not game_state.fsm:
		return

	game_state.fsm.tick(delta)
	var held := waits_for_gesture and input_router != null and not input_router.engaged
	if game_state.current_state() == GameState.Id.PLAYING and not held:
		step(delta)
		update_time(delta)
		if game_state.current_state() == GameState.Id.PLAYING:
			check_end_conditions(grid, score_service)
