class_name MatchResult
extends RefCounted

var winner_id: int
var placements: Array # Array of dictionaries: {id: int, claim: float, score: int}
var match_time: float
## Placar detalhado do jogador humano; null em testes que montam o resultado à mão.
var player_id: int = 0
var player_score: ScoreState
var player_claim: float = 0.0
var cause: String # "TIME", "DOMINATION", "LAST_MAN_STANDING", "ABANDON"

func _init(w_id: int, pl: Array, t: float, c: String) -> void:
	winner_id = w_id
	placements = pl
	match_time = t
	cause = c


## Colocação do jogador, a partir de 1; 0 quando ele não está na lista.
func player_rank() -> int:
	for index in range(placements.size()):
		if int(placements[index]["id"]) == player_id:
			return index + 1
	return 0
