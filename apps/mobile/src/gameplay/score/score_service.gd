class_name ScoreService
extends Node

## Pontuacao da partida (docs/design/balance.md §4). Todos os numeros vem do ScoreBalance;
## Surge (balance.md §5) ainda nao entra aqui.

var runner_scores: Dictionary = {}
var balance: ScoreBalance


func _init(score_balance: ScoreBalance = null) -> void:
	balance = score_balance if score_balance else ScoreBalance.new()


func ensure_runner(id: int) -> void:
	if not runner_scores.has(id):
		runner_scores[id] = ScoreState.new()


## Seal: celulas novas valem `cell_value`; as roubadas, `cell_value * stolen_cell_mult`.
## Fechar um Arc longo paga mais: multiplicador de risco 1,0 a (1 + risk_cap).
## `bonus_mult` junta Surge, Amplify e o Final Push (R7.3); quem chama compoe.
func handle_seal(runner_id: int, cells_count: int, stolen: Dictionary, arc_length: int, bonus_mult: float = 1.0) -> void:
	ensure_runner(runner_id)
	var state: ScoreState = runner_scores[runner_id]

	var stolen_count := 0
	for count in stolen.values():
		stolen_count += int(count)
	var fresh := maxi(0, cells_count - stolen_count)

	var base := float(fresh * balance.cell_value) + float(stolen_count * balance.cell_value) * balance.stolen_cell_mult
	var risk := 1.0 + minf(float(arc_length) / balance.risk_divisor, balance.risk_cap)
	state.territory_points += int(round(base * risk * bonus_mult))
	state.largest_seal = maxi(state.largest_seal, cells_count)
	_recalc(runner_id)


## Break: `break_base` mais `break_streak_step` por cada Break seguido dentro da janela,
## ate `break_streak_cap` degraus. `now` e o tempo de partida; `chain_window` vem do Surge.
func handle_break(killer: int, now: float = 0.0, chain_window: float = 10.0) -> void:
	ensure_runner(killer)
	var state: ScoreState = runner_scores[killer]
	if now - state.last_break_time <= chain_window:
		state.break_streak += 1
	else:
		state.break_streak = 1
	state.last_break_time = now
	var steps := mini(state.break_streak - 1, balance.break_streak_cap)
	state.break_points += balance.break_base + steps * balance.break_streak_step
	_recalc(killer)


## Sobrevivencia: `survival_per_second` por segundo vivo, acumulando a fracao entre ticks.
func handle_survival_tick(runners: Array, delta: float) -> void:
	for r in runners:
		if r.state.fsm_state == RunnerState.State.ELIMINATED:
			continue
		ensure_runner(r.state.id)
		var state: ScoreState = runner_scores[r.state.id]
		state.survival_remainder += float(balance.survival_per_second) * delta
		var whole := int(state.survival_remainder)
		if whole > 0:
			state.survival_points += whole
			state.survival_remainder -= float(whole)
			_recalc(r.state.id)


func total_of(runner_id: int) -> int:
	var state: ScoreState = runner_scores.get(runner_id)
	return state.total_score if state else 0


func _recalc(id: int) -> void:
	var state: ScoreState = runner_scores[id]
	state.total_score = state.territory_points + state.break_points + state.survival_points
