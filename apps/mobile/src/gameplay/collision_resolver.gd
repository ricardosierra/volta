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


func detect(runners: Array[Runner], grid: TerritoryGrid, crossed_arc_owners: Dictionary = {}, self_intersections: Dictionary = {}) -> Outcome:
	var outcome := Outcome.new()
	if not grid:
		return outcome

	# victim_id -> ids dos Runners que cruzaram o Arc da vítima. A lista permite escolher o
	# menor id no caso de dois Runners cortarem o mesmo Arc no mesmo tick (E05).
	var stepped_on: Dictionary = {}

	for r in runners:
		if not _is_alive(r):
			continue
		if self_intersections.has(r.state.id):
			outcome.backwashes.append(r.state.id)

		var owners := _find_contacted_arc_owners(r, grid, crossed_arc_owners)

		for arc_owner in owners:
			if arc_owner == r.state.id:
				# R5.2 / R6.1: pisar no próprio Arc não mata, dá Backwash — e só faz sentido
				# enquanto se está desenhando.
				if r.state.fsm_state == RunnerState.State.DRAWING_TRAIL and not outcome.backwashes.has(r.state.id):
					outcome.backwashes.append(r.state.id)
			else:
				# R5.1: quem morre é o DONO do Arc pisado, não quem pisou.
				_add_cut(stepped_on, arc_owner, r.state.id)

	_collect_breaks(stepped_on, outcome)
	return outcome


## R5.4: quando dois Runners pisam no Arc um do outro no mesmo tick, os dois sofrem Break e
## nenhum recebe crédito (killer = -1). Fora desse par, o dono do Arc morre e quem pisou leva
## o crédito (R5.6).
func _collect_breaks(stepped_on: Dictionary, outcome: Outcome) -> void:
	var already_mutual: Dictionary = {}
	var victims: Array[int] = []
	for victim in stepped_on.keys():
		victims.append(victim)
	victims.sort()

	for victim in victims:
		var killers: Array = stepped_on[victim]
		killers.sort()
		for killer in killers:
			if stepped_on.has(killer):
				var killer_targets: Array = stepped_on[killer]
				if not killer_targets.has(victim):
					continue
				already_mutual[victim] = true
				already_mutual[killer] = true

	for runner_id in already_mutual.keys():
		if not _has_break(outcome.breaks, runner_id):
			outcome.breaks.append(Break.new(runner_id, -1))

	for victim in victims:
		if already_mutual.has(victim):
			continue
		var killers: Array = stepped_on[victim]
		killers.sort()
		if not killers.is_empty():
			outcome.breaks.append(Break.new(victim, killers[0]))


func _add_cut(cuts: Dictionary, victim: int, killer: int) -> void:
	if not cuts.has(victim):
		cuts[victim] = []
	var killers: Array = cuts[victim]
	if not killers.has(killer):
		killers.append(killer)


func _has_break(breaks: Array[Break], victim: int) -> bool:
	for brk in breaks:
		if brk.victim == victim:
			return true
	return false


## R6.2: bater na borda ou em obstáculo sólido enquanto desenha também dá Backwash. A
## deflexão do vetor de movimento é da Arena (`resolve_boundaries`), aqui só a penalidade.
func detect_boundary_backwash(runners: Array, grid: TerritoryGrid, arena: Arena = null) -> Array[int]:
	var hits: Array[int] = []
	if not grid:
		return hits

	for r in runners:
		if not _is_alive(r) or r.state.fsm_state != RunnerState.State.DRAWING_TRAIL:
			continue
		var cell := grid.cell_at(r.state.position)
		var at_boundary: bool = r.state.touching_wall or (arena != null and _at_arena_boundary(r.state.position, arena.limits))
		if at_boundary or not grid.is_valid(cell.x, cell.y) or grid.is_blocked(cell.x, cell.y):
			hits.append(r.state.id)

	return hits


func _is_alive(r: Runner) -> bool:
	return r.state.fsm_state != RunnerState.State.ELIMINATED


func _at_arena_boundary(position: Vector2, limits: Rect2) -> bool:
	return (
		is_equal_approx(position.x, limits.position.x)
		or is_equal_approx(position.x, limits.end.x)
		or is_equal_approx(position.y, limits.position.y)
		or is_equal_approx(position.y, limits.end.y)
	)


## O rival entrou neste tick na célula onde `r` desenhava e deixou ali o marcador dele. Quem
## cortou foi o rival: contar também o contrário transformava todo corte perto da ponta em
## morte mútua.
func _was_just_cut_by(r: Runner, rival: int, crossed_arc_owners: Dictionary) -> bool:
	if r.state.fsm_state != RunnerState.State.DRAWING_TRAIL:
		return false
	var rival_crossed: Array = crossed_arc_owners.get(rival, [])
	return rival_crossed.has(r.state.id)


func _find_contacted_arc_owners(r: Runner, grid: TerritoryGrid, crossed_arc_owners: Dictionary) -> Array[int]:
	var owners: Array[int] = []
	if crossed_arc_owners.has(r.state.id):
		var crossed: Array = crossed_arc_owners[r.state.id]
		for o in crossed:
			owners.append(int(o))
	else:
		var cell := grid.cell_at(r.state.position)
		if grid.is_valid(cell.x, cell.y):
			var arc_owner := grid.arc_owner_of(cell.x, cell.y)
			if arc_owner != TerritoryGrid.NO_ARC:
				owners.append(arc_owner)

	var cur_cell := grid.cell_at(r.state.position)
	if grid.is_valid(cur_cell.x, cur_cell.y):
		var cur_arc_owner := grid.arc_owner_of(cur_cell.x, cur_cell.y)
		if cur_arc_owner != TerritoryGrid.NO_ARC and cur_arc_owner != r.state.id:
			if not owners.has(cur_arc_owner) and not _was_just_cut_by(r, cur_arc_owner, crossed_arc_owners):
				owners.append(cur_arc_owner)
	return owners

