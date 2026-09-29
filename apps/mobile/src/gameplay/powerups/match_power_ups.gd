class_name MatchPowerUps
extends Node

## Os power-ups de UMA partida: orbes, efeitos por Runner e Drag Fields, ligados entre si.
## O MatchDirector so instancia isto quando o modo habilita power-ups (game-modes.md).

const BALANCE_PATH := "res://resources/config/balance/powerups.tres"

var spawner: PowerUpSpawner
var service: PowerUpService
var fields: Array[DragField] = []
var balance: PowerUpBalance
var _runners: Array[Runner] = []
var _trackers: Dictionary = {}
var _cell_size: float = 1.0


## `runners` e `trackers` sao os objetos vivos do MatchDirector (alterados no lugar), nao copias.
func setup(match_seed: int, runners: Array[Runner], trackers: Dictionary, cell_size: float) -> void:
	_runners = runners
	_trackers = trackers
	_cell_size = cell_size
	balance = ResourceLoader.load(BALANCE_PATH) as PowerUpBalance
	if balance == null:
		balance = PowerUpBalance.new()
	fields.clear()
	spawner = PowerUpSpawner.new()
	service = PowerUpService.new()
	add_child(spawner)
	add_child(service)
	spawner.setup(balance, match_seed)
	spawner.orb_collected.connect(_on_orb_collected)


func tick(delta: float, runners: Array[Runner], grid: TerritoryGrid) -> void:
	spawner.tick(delta, runners, grid)
	service.tick(delta, runners)
	_tick_fields(delta)


## Arc Guard: a celula esta incortavel quando o dono tem o efeito e ela e mais velha que o
## minimo. A ponta do Arc, perto do Runner, e sempre nova, entao continua vulneravel.
func arc_cell_guarded(owner_id: int, cell_index: int) -> bool:
	if service.active_id(owner_id) != "arc_guard":
		return false
	var tracker: ArcTracker = _trackers.get(owner_id)
	return tracker != null and tracker.cell_age(cell_index) > balance.arc_guard_min_age_sec


## Multiplicador de pontos do Seal que acabou de fechar (Amplify, gasto aqui).
func seal_multiplier(runner: Runner) -> float:
	return service.consume_amplify(runner.state.id, runner.stats)


func _tick_fields(delta: float) -> void:
	for i in range(fields.size() - 1, -1, -1):
		fields[i].remaining -= delta
		if fields[i].remaining <= 0.0:
			fields.remove_at(i)
	for r in _runners:
		r.stats.zone_multiplier = 1.0
		for field in fields:
			if field.contains(r.state.position):
				r.stats.zone_multiplier = 1.0 - balance.drag_field_slow


func _on_orb_collected(orb: PowerUpOrb, runner_id: int) -> void:
	var collector: Runner = null
	for r in _runners:
		if r.state.id == runner_id:
			collector = r
	if collector == null:
		return
	if orb.kind == "drag_field":
		# Nao e um efeito do Runner: fica no chao e vale para todos, inclusive quem soltou.
		fields.append(DragField.new(collector.state.position,
				float(balance.drag_field_radius_cells) * _cell_size, balance.drag_field_sec))
		return
	var effect := _make_effect(orb.kind, runner_id)
	if effect:
		service.apply_effect(runner_id, effect, collector.stats)


func _make_effect(kind: String, runner_id: int) -> PowerUpEffect:
	match kind:
		"bulwark":
			return BulwarkEffect.new(runner_id, balance)
		"overdrive":
			return OverdriveEffect.new(runner_id, balance)
		"arc_guard":
			return ArcGuardEffect.new(runner_id, balance)
		"pulse":
			return PulseEffect.new(runner_id, balance)
		"amplify":
			return AmplifyEffect.new(runner_id, balance)
	return null
