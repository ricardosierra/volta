class_name EliminationService
extends RefCounted

## Aplica as mortes que o `CollisionResolver` detectou (docs/gameplay/rules.md §5).
##
## R5.5 é a regra que mais se erra aqui: ao morrer, o Claim inteiro do morto vira **neutro**,
## não passa para o matador. Território só se conquista selando; quem mata leva pontos e
## Surge (R5.6), nunca o mapa do outro.
##
## R5.7 fecha a lista de causas: corte de Arc, morte mútua, Squeeze e perigo de arena
## telegrafado. Nada mais mata. Por isso `cause` é um enum, não uma string livre — uma string
## deixaria qualquer chamador inventar uma causa nova sem passar pelo documento.

enum Cause {
	## R5.1 — outro Runner ocupou uma célula do Arc da vítima.
	BREAK,
	## R5.4 — os dois cortaram o Arc um do outro no mesmo tick; ninguém leva crédito.
	MUTUAL,
	## R4.6 — a vítima ficou sem nenhuma célula de Claim depois de um Seal alheio.
	SQUEEZE,
}

signal runner_eliminated(victim: int, killer: int, cause: Cause)


## Mata a vítima. `killer` é -1 quando ninguém recebe crédito (morte mútua).
## `tracker` é o ArcTracker da VÍTIMA — o Arc dela morre junto, senão fica um rastro fantasma
## capaz de matar outro Runner depois que a dona já saiu da partida.
func eliminate(victim: int, killer: int, cause: Cause, grid: TerritoryGrid, tracker: ArcTracker) -> void:
	if grid:
		grid.release_claim(victim)
	if tracker:
		tracker.clear()
	runner_eliminated.emit(victim, killer, cause)


## R4.6 — Squeeze: quem perdeu a última célula de Claim por causa de um Seal alheio.
func squeeze(victim: int, killer: int, grid: TerritoryGrid, tracker: ArcTracker) -> void:
	eliminate(victim, killer, Cause.SQUEEZE, grid, tracker)
