class_name BonusDetector
extends RefCounted

## Reconhece as boas jogadas (docs/design/scoring.md §3) e diz quantos pontos valem. Não soma
## nada: quem credita é o ScoreService, ouvindo `awarded` pelo MatchDirector.
##
## O tempo é o da partida, nunca o do sistema: o mesmo input dá os mesmos bônus (R8.5).

signal awarded(runner_id: int, bonus: String, points: int)

var balance: BonusBalance
var _seal_window: float
var _chain: Dictionary = {} # runner id -> [quantos Seals seguidos, instante do último]
var _since_death: Dictionary = {} # runner id -> Seals desde a última morte
var _enemy_near: Dictionary = {} # runner id -> último instante com rival perto do Arc


func _init(bonus_balance: BonusBalance = null, seal_window: float = 8.0) -> void:
	balance = bonus_balance if bonus_balance else BonusBalance.new()
	_seal_window = seal_window


## `fraction` é a parte do campo capturada; `risk` é o multiplicador de risco do Arc.
func on_seal(runner_id: int, fraction: float, risk: float, now: float) -> void:
	if fraction < balance.min_seal_fraction:
		return
	var chain: Array = _chain.get(runner_id, [0, -INF])
	var length: int = int(chain[0]) + 1 if now - float(chain[1]) <= _seal_window else 1
	_chain[runner_id] = [length, now]
	if length == 2:
		awarded.emit(runner_id, "double_seal", balance.double_seal)
	elif length == 3:
		awarded.emit(runner_id, "triple_seal", balance.triple_seal)
	_since_death[runner_id] = int(_since_death.get(runner_id, 0)) + 1
	if int(_since_death[runner_id]) % balance.claim_streak_seals == 0:
		awarded.emit(runner_id, "claim_streak", balance.claim_streak)
	if fraction >= balance.mega_seal_fraction:
		awarded.emit(runner_id, "mega_seal", balance.mega_seal)
	if risk >= balance.risk_threshold:
		awarded.emit(runner_id, "risk", balance.risk)
	if now - float(_enemy_near.get(runner_id, -INF)) <= balance.close_call_sec:
		awarded.emit(runner_id, "close_call", balance.close_call)
	_enemy_near.erase(runner_id)


## Close Call: anota quem tem um rival a `close_call_cells` do Arc aberto neste tick.
func watch(runners: Array[Runner], trackers: Dictionary, grid: TerritoryGrid, now: float) -> void:
	if grid == null or grid.grid_space() == null:
		return
	var reach := float(balance.close_call_cells) * grid.grid_space().cell_size
	for r in runners:
		var tracker: ArcTracker = trackers.get(r.state.id)
		if tracker == null or tracker.length() == 0:
			continue
		for other in runners:
			if other != r and other.state.fsm_state != RunnerState.State.ELIMINATED \
					and grid.has_arc_near(r.state.id, other.state.position, reach):
				on_enemy_near_arc(r.state.id, now)


## Um rival chegou a `close_call_cells` do Arc deste Runner.
func on_enemy_near_arc(runner_id: int, now: float) -> void:
	_enemy_near[runner_id] = now


func on_break(killer: int, streak: int) -> void:
	if streak >= 2:
		awarded.emit(killer, "break_streak", balance.break_streak * (streak - 1))


func on_cut(runner_id: int) -> void:
	awarded.emit(runner_id, "cut", balance.cut)


func on_squeeze(killer: int) -> void:
	awarded.emit(killer, "squeeze", balance.squeeze)


func on_death(victim: int) -> void:
	_chain.erase(victim)
	_since_death.erase(victim)
	_enemy_near.erase(victim)
