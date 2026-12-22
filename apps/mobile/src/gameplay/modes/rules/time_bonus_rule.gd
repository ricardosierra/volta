class_name TimeBonusRule
extends ModeRule

## Time Attack: cada captura do jogador devolve segundos, na proporção do tamanho.


func on_seal(runner_id: int, cells: PackedInt32Array) -> void:
	if director.player_runner == null or runner_id != director.player_runner.state.id:
		return
	var fraction := float(cells.size()) / float(maxi(1, director.grid.playable_cells()))
	var bonus := bonus_for(fraction)
	if bonus <= 0.0:
		return
	director.time_limit_sec += bonus
	announced.emit("match_tempo_extra", int(round(bonus)))


func bonus_for(fraction: float) -> float:
	if fraction < balance.time_bonus_min_fraction:
		return 0.0
	return minf(balance.time_bonus_base_sec + balance.time_bonus_per_percent_sec * fraction * 100.0,
			balance.time_bonus_cap_sec)
