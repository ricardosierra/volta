class_name ScoreService
extends Node

## Pontuacao da partida (docs/design/scoring.md). Todos os numeros vem do ScoreBalance; Surge,
## Amplify e Final Push chegam prontos em `bonus_mult`.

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
	var risk := risk_for(arc_length)
	state.territory_points += int(round(base * risk * bonus_mult))
	state.largest_seal = maxi(state.largest_seal, cells_count)
	state.longest_arc = maxi(state.longest_arc, arc_length)
	state.seals += 1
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
	state.breaks += 1
	_recalc(killer)


## Sobrevivencia: `survival_per_second` por segundo vivo, acumulando a fracao entre ticks.
func handle_survival_tick(runners: Array, delta: float) -> void:
	for r in runners:
		if r.state.fsm_state == RunnerState.State.ELIMINATED:
			continue
		ensure_runner(r.state.id)
		var state: ScoreState = runner_scores[r.state.id]
		if r.state.fsm_state == RunnerState.State.DRAWING_TRAIL:
			state.exposed_sec += delta
		state.survival_remainder += float(balance.survival_per_second) * delta
		var whole := int(state.survival_remainder)
		if whole > 0:
			state.survival_points += whole
			state.survival_remainder -= float(whole)
			_recalc(r.state.id)


func handle_bonus(runner_id: int, points: int) -> void:
	ensure_runner(runner_id)
	runner_scores[runner_id].bonus_points += points
	_recalc(runner_id)


## Morrer encerra a sequência de Breaks (scoring.md §1.3).
func handle_death(victim: int) -> void:
	ensure_runner(victim)
	var state: ScoreState = runner_scores[victim]
	state.deaths += 1
	state.break_streak = 0
	state.last_break_time = -INF


## Fecha o placar (scoring.md §1.4). `rows` já vem na ordem de classificação; a pontuação de
## cada linha é reescrita com o total final.
func finalize(rows: Array, playable_cells: int) -> void:
	var placement: Array[int] = [balance.placement_bonus_1st, balance.placement_bonus_2nd, balance.placement_bonus_3rd]
	for index in range(rows.size()):
		var row: Dictionary = rows[index]
		ensure_runner(row["id"])
		var state: ScoreState = runner_scores[row["id"]]
		var largest := float(state.largest_seal) / float(maxi(1, playable_cells))
		state.final_points = int(round(float(row["claim"]) * float(balance.territory_weight)
				+ largest * float(balance.largest_seal_weight)))
		state.final_points += placement[index] if index < placement.size() else balance.placement_bonus_other
		state.victory_multiplier = balance.victory_mult if index == 0 else 1.0
		_recalc(row["id"])
		row["score"] = state.total_score


func state_of(runner_id: int) -> ScoreState:
	ensure_runner(runner_id)
	return runner_scores[runner_id]


## Multiplicador de risco de um Arc com `arc_length` células (scoring.md §1.2). A HUD mostra
## este número ao vivo.
func risk_for(arc_length: int) -> float:
	return 1.0 + minf(float(arc_length) / balance.risk_divisor, balance.risk_cap)


func streak_of(runner_id: int) -> int:
	var state: ScoreState = runner_scores.get(runner_id)
	return state.break_streak if state else 0


func total_of(runner_id: int) -> int:
	var state: ScoreState = runner_scores.get(runner_id)
	return state.total_score if state else 0


func _recalc(id: int) -> void:
	var state: ScoreState = runner_scores[id]
	var raw := state.territory_points + state.break_points + state.survival_points + state.bonus_points + state.final_points
	state.total_score = int(round(float(raw) * state.victory_multiplier))
