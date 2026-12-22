class_name MatchEndRules
extends RefCounted

## R7.1: uma partida termina por meta de dominio, tempo esgotado ou ultimo em pe. So decide;
## quem emite `match_ended` e o MatchDirector.
##
## Devolve {} enquanto a partida segue, ou {winner, placements, cause}.

static func evaluate(runners: Array[Runner], grid: TerritoryGrid, scores: ScoreService,
		time_elapsed: float, time_limit_sec: float, domination_target: float,
		respawn_enabled: bool, player: Runner, ends_on_last_standing: bool = true) -> Dictionary:
	var active_count := 0
	var last_alive := -1
	var rows := placements(runners, grid, scores)

	for r in runners:
		var claim: float = grid.claim_percent(r.state.id)
		if r.state.fsm_state != RunnerState.State.ELIMINATED:
			active_count += 1
			last_alive = r.state.id
		if domination_target > 0.0 and claim >= domination_target:
			return _result(r.state.id, rows, "DOMINATION")

	if time_limit_sec > 0.0 and time_elapsed >= time_limit_sec:
		return _result(rows[0].id, rows, "TIME")

	# Com respawn, "eliminado" e temporario: so sem respawn alguem fica de fora de vez.
	if respawn_enabled:
		return {}

	if ends_on_last_standing and active_count <= 1 and runners.size() > 1:
		return _result(last_alive, rows, "LAST_MAN_STANDING")

	# Sem respawn, o jogador eliminado ficaria assistindo uma partida que nunca acaba para
	# ele. O vencedor e quem lidera em Claim no instante final (R7.2).
	if player and player.state.fsm_state == RunnerState.State.ELIMINATED:
		return _result(rows[0].id, rows, "PLAYER_ELIMINATED")
	return {}


## Uma linha por Runner, já na ordem de classificação (R7.2): Claim, pontuação, maior Seal e,
## por último, menos tempo exposto. O id desempata o que sobrar, para a ordem ser estável.
static func placements(runners: Array[Runner], grid: TerritoryGrid, scores: ScoreService) -> Array:
	var rows: Array = []
	for r in runners:
		var state: ScoreState = scores.runner_scores.get(r.state.id) if scores else null
		rows.append({
			"id": r.state.id,
			"claim": grid.claim_percent(r.state.id) if grid else 0.0,
			"score": state.total_score if state else 0,
			"largest": state.largest_seal if state else 0,
			"exposed": state.exposed_sec if state else 0.0,
		})
	rows.sort_custom(_ranks_before)
	return rows


static func _ranks_before(a: Dictionary, b: Dictionary) -> bool:
	if absf(a["claim"] - b["claim"]) > 0.0001:
		return a["claim"] > b["claim"]
	if a["score"] != b["score"]:
		return a["score"] > b["score"]
	if a["largest"] != b["largest"]:
		return a["largest"] > b["largest"]
	if not is_equal_approx(a["exposed"], b["exposed"]):
		return a["exposed"] < b["exposed"]
	return a["id"] < b["id"]


static func _result(winner: int, rows: Array, cause: String) -> Dictionary:
	return {"winner": winner, "placements": rows, "cause": cause}
