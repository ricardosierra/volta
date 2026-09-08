class_name CollisionResolver
extends RefCounted

## Detecta as colisões de combate lendo a grade de território, nunca `Area2D`
## (docs/gameplay/rules.md §5, ADR-0007). Não aplica nada: só coleta o que aconteceu no tick
## e devolve. Quem mata é o `EliminationService`; quem reinicia o Arc é o `MatchDirector`.
##
## A coleta acontece ANTES de qualquer aplicação porque R5.4 exige simultaneidade: se A entra
## no Arc de B e B no de A no mesmo tick, os dois morrem e ninguém leva crédito. Resolver um
## de cada vez faria o primeiro morrer e o segundo escapar, dependendo da ordem da lista.

## Um Break pedido neste tick. `killer` é -1 na morte mútua (R5.4: ninguém recebe crédito).
class Break:
	var victim: int
	var killer: int

	func _init(victim_id: int, killer_id: int) -> void:
		victim = victim_id
		killer = killer_id


## O que aconteceu no tick. Devolvido por valor; o resolver não guarda estado entre ticks.
class Outcome:
	var breaks: Array[Break] = []
	var backwashes: Array[int] = []


func detect(runners: Array, grid: TerritoryGrid) -> Outcome:
	var outcome := Outcome.new()
	if not grid:
		return outcome

	# runner_id -> id do dono do Arc que ele pisou neste tick. Serve para achar o par mútuo
	# de R5.4 sem varrer a lista duas vezes.
	var stepped_on: Dictionary = {}

	for r in runners:
		if not _is_alive(r):
			continue

		var cell := grid.cell_at(r.state.position)
		if not grid.is_valid(cell.x, cell.y):
			continue

		var arc_owner := grid.arc_owner_of(cell.x, cell.y)
		if arc_owner == TerritoryGrid.NO_ARC:
			continue

		if arc_owner == r.state.id:
			# R5.2 / R6.1: pisar no próprio Arc não mata, dá Backwash — e só faz sentido
			# enquanto se está desenhando.
			if r.state.fsm_state == RunnerState.State.DRAWING_TRAIL:
				outcome.backwashes.append(r.state.id)
		else:
			# R5.1: quem morre é o DONO do Arc pisado, não quem pisou.
			stepped_on[r.state.id] = arc_owner

	_collect_breaks(stepped_on, outcome)
	return outcome


## R5.4: quando dois Runners pisam no Arc um do outro no mesmo tick, os dois sofrem Break e
## nenhum recebe crédito (killer = -1). Fora desse par, o dono do Arc morre e quem pisou leva
## o crédito (R5.6).
func _collect_breaks(stepped_on: Dictionary, outcome: Outcome) -> void:
	var already_mutual: Dictionary = {}

	for cutter in stepped_on:
		var victim: int = stepped_on[cutter]
		if already_mutual.has(cutter):
			continue

		if stepped_on.has(victim) and stepped_on[victim] == cutter:
			outcome.breaks.append(Break.new(cutter, -1))
			outcome.breaks.append(Break.new(victim, -1))
			already_mutual[cutter] = true
			already_mutual[victim] = true
		else:
			outcome.breaks.append(Break.new(victim, cutter))


## R6.2: bater na borda ou em obstáculo sólido enquanto desenha também dá Backwash. A
## deflexão do vetor de movimento é da Arena (`resolve_boundaries`), aqui só a penalidade.
func detect_boundary_backwash(runners: Array, grid: TerritoryGrid) -> Array[int]:
	var hits: Array[int] = []
	if not grid:
		return hits

	for r in runners:
		if not _is_alive(r) or r.state.fsm_state != RunnerState.State.DRAWING_TRAIL:
			continue
		var cell := grid.cell_at(r.state.position)
		if not grid.is_valid(cell.x, cell.y) or grid.is_blocked(cell.x, cell.y):
			hits.append(r.state.id)

	return hits


func _is_alive(r: Runner) -> bool:
	return r.state.fsm_state != RunnerState.State.ELIMINATED
