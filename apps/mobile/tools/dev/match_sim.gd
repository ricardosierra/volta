extends Node

## Simulador de partidas REAIS, sem janela: instancia o MatchDirector, troca o jogador por um
## bot e roda step() o mais rápido que a máquina permite. Serve para medir balanceamento e
## custo de tick (docs/gameplay/bots.md, docs/performance/performance-budget.md).
##
## Substitui o antigo simulate.gd, que imprimia "All simulations passed" sem rodar partida.
##
## Uso:
##   godot --headless --path apps/mobile --script tools/dev/launch.gd -- \
##       tools/dev/match_sim.gd [partidas] [modo] [seed]
##
## Imprime uma linha JSON por partida e um resumo no fim (SIM_SUMMARY).

const TICK: float = 1.0 / 60.0
const DEFAULT_MATCHES: int = 4
const HARD_CAP_SEC: float = 420.0
const STUCK_SEC: float = 3.0

var _seals: int = 0
var _breaks: int = 0
var _squeezes: int = 0
var _mutuals: int = 0
var _backwashes: int = 0
var _first_seal: float = -1.0
var _captured_total: int = 0
var _largest: int = 0
var _tick_us: PackedInt64Array = PackedInt64Array()


func run(argv: PackedStringArray) -> void:
	var matches: int = int(argv[0]) if argv.size() > 0 else DEFAULT_MATCHES
	var mode: String = argv[1] if argv.size() > 1 else "classic"
	var seed_base: int = int(argv[2]) if argv.size() > 2 else 1
	var rows: Array[Dictionary] = []
	for index in range(matches):
		var row := _run_match(mode, seed_base + index)
		rows.append(row)
		print("SIM_MATCH ", JSON.stringify(row))
	_print_summary(mode, rows)
	get_tree().quit(0)


func _run_match(mode: String, match_seed: int) -> Dictionary:
	_reset_counters()
	var director := MatchDirector.new()
	add_child(director)
	director.set_physics_process(false)
	var config_service := ConfigService.new()
	config_service.load_all()
	director.configure(config_service, load("res://resources/arenas/open_field.tres") as ArenaDefinition, null)
	director.match_seed = match_seed
	_connect(director)
	var rules := load("res://resources/config/modes/%s.tres" % mode) as MatchRules
	rules.set_meta("bot_count", rules.bot_count)
	director.setup_match(rules)
	_add_player_brain(director, match_seed)
	director.game_state.request_transition(GameState.Id.PLAYING)
	var ended: Array[MatchResult] = []
	director.match_ended.connect(func(result: MatchResult) -> void: ended.append(result))

	var leader_changes := 0
	var leader := -1
	var idle: Dictionary = {}
	var worst_idle := 0.0
	var next_sample := 0.0
	while ended.is_empty() and director.time_elapsed < HARD_CAP_SEC:
		var started := Time.get_ticks_usec()
		director.step(TICK)
		_tick_us.append(Time.get_ticks_usec() - started)
		director.update_time(TICK)
		director.check_end_conditions(director.grid, director.score_service)
		worst_idle = maxf(worst_idle, _track_idle(director, idle))
		if director.time_elapsed >= next_sample:
			next_sample += 1.0
			var now_leader := _leader_of(director)
			if now_leader != leader:
				leader_changes += 1
				leader = now_leader
	var row := _row(director, ended, match_seed, leader_changes, worst_idle)
	director.queue_free()
	return row


func _reset_counters() -> void:
	_seals = 0
	_breaks = 0
	_squeezes = 0
	_mutuals = 0
	_backwashes = 0
	_first_seal = -1.0
	_captured_total = 0
	_largest = 0
	_tick_us = PackedInt64Array()


func _connect(director: MatchDirector) -> void:
	director.territory_changed.connect(func(_id: int, captured: int) -> void:
		if captured <= 0:
			return
		_seals += 1
		_captured_total += captured
		_largest = maxi(_largest, captured)
		if _first_seal < 0.0:
			_first_seal = director.time_elapsed)
	director.runner_backwashed.connect(func(_id: int) -> void: _backwashes += 1)
	director.runner_died.connect(_on_runner_died)


func _on_runner_died(_victim: int, _killer: int, cause: EliminationService.Cause) -> void:
	if cause == EliminationService.Cause.SQUEEZE:
		_squeezes += 1
	elif cause == EliminationService.Cause.MUTUAL:
		_mutuals += 1
	else:
		_breaks += 1


## O jogador vira mais um bot, para a partida ter quatro competidores ativos.
func _add_player_brain(director: MatchDirector, match_seed: int) -> void:
	var names: Array[String] = ["grazer", "raider", "warden", "hunter"]
	var profile := load("res://resources/config/bots/archetypes/%s.tres" % names[match_seed % names.size()]) as BotProfile
	director.ai_scheduler.register_bot(director.player_runner, BotBrain.new(profile))


func _track_idle(director: MatchDirector, idle: Dictionary) -> float:
	var worst := 0.0
	for runner in director.runners:
		var id := runner.state.id
		var entry: Dictionary = idle.get(id, {"pos": runner.state.position, "t": 0.0})
		var dead := runner.state.fsm_state == RunnerState.State.ELIMINATED
		if dead or runner.state.position.distance_to(entry["pos"]) > 16.0:
			entry = {"pos": runner.state.position, "t": 0.0}
		else:
			entry["t"] = float(entry["t"]) + TICK
		idle[id] = entry
		worst = maxf(worst, float(entry["t"]))
	return worst


func _leader_of(director: MatchDirector) -> int:
	var best := -1
	var best_claim := -1.0
	for runner in director.runners:
		var claim := director.grid.claim_percent(runner.state.id)
		if claim > best_claim:
			best_claim = claim
			best = runner.state.id
	return best


func _row(director: MatchDirector, ended: Array[MatchResult], match_seed: int, leader_changes: int, worst_idle: float) -> Dictionary:
	var claims: Array[float] = []
	var total := 0.0
	for runner in director.runners:
		var claim := director.grid.claim_percent(runner.state.id)
		claims.append(snappedf(claim * 100.0, 0.1))
		total += claim
	_tick_us.sort()
	var count := _tick_us.size()
	var sum := 0
	for value in _tick_us:
		sum += value
	return {
		"seed": match_seed,
		"cause": ended[0].cause if not ended.is_empty() else "CAP",
		"winner": ended[0].winner_id if not ended.is_empty() else -1,
		"time": snappedf(director.time_elapsed, 0.1),
		"claims": claims,
		"score": _score_parts(director),
		"field_used": snappedf(total * 100.0, 0.1),
		"seals": _seals,
		"seal_avg": snappedf(float(_captured_total) / maxf(1.0, float(_seals)), 0.1),
		"seal_max": _largest,
		"breaks": _breaks, "squeezes": _squeezes, "mutuals": _mutuals,
		"backwashes": _backwashes,
		"first_seal": snappedf(_first_seal, 0.1),
		"leader_changes": leader_changes,
		"worst_idle": snappedf(worst_idle, 0.1),
		"tick_avg_us": sum / maxi(1, count),
		"tick_p50_us": _tick_us[count / 2] if count > 0 else 0,
		"tick_p99_us": _tick_us[int(count * 0.99)] if count > 0 else 0,
		"tick_max_us": _tick_us[count - 1] if count > 0 else 0,
	}


## De onde vem a pontuação do jogador, já com o fechamento da partida.
func _score_parts(director: MatchDirector) -> Dictionary:
	var state := director.score_service.state_of(director.player_runner.state.id)
	return {"total": state.total_score, "territory": state.territory_points, "breaks": state.break_points,
		"survival": state.survival_points, "bonus": state.bonus_points, "final": state.final_points,
		"seals": state.seals, "kills": state.breaks, "deaths": state.deaths}


func _print_summary(mode: String, rows: Array[Dictionary]) -> void:
	var keys: Array[String] = ["time", "field_used", "seals", "seal_avg", "seal_max", "breaks", "squeezes",
		"mutuals", "backwashes", "first_seal", "leader_changes", "worst_idle", "tick_avg_us", "tick_p50_us", "tick_p99_us", "tick_max_us"]
	var summary: Dictionary = {"mode": mode, "matches": rows.size()}
	for key in keys:
		var sum := 0.0
		for row in rows:
			sum += float(row[key])
		summary[key] = snappedf(sum / maxf(1.0, float(rows.size())), 0.1)
	var wins: Dictionary = {}
	var causes: Dictionary = {}
	for row in rows:
		wins[row["winner"]] = int(wins.get(row["winner"], 0)) + 1
		causes[row["cause"]] = int(causes.get(row["cause"], 0)) + 1
	summary["wins"] = wins
	summary["causes"] = causes
	print("SIM_SUMMARY ", JSON.stringify(summary))
