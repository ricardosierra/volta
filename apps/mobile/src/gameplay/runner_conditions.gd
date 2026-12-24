class_name RunnerConditions
extends RefCounted

## Condições passageiras dos Runners que não são power-up: a penalidade do Backwash (R6.3), a
## proteção de nascimento (R2.4), o contato com a parede (R6.2) e a repulsão entre corpos
## (R5.3). Os números vêm de BackwashBalance e RunnerBalance.

var _backwash: BackwashBalance
var _runner: RunnerBalance
var _penalty: Dictionary = {} # runner id -> segundos restantes
var _on_wall: Dictionary = {} # runner id -> true enquanto encosta


func _init(backwash: BackwashBalance = null, runner: RunnerBalance = null) -> void:
	_backwash = backwash if backwash else BackwashBalance.new()
	_runner = runner if runner else RunnerBalance.new()


func tick(delta: float, runners: Array[Runner], grid: TerritoryGrid) -> void:
	for r in runners:
		var id := r.state.id
		if _penalty.has(id):
			_penalty[id] = float(_penalty[id]) - delta
			if float(_penalty[id]) <= 0.0:
				_penalty.erase(id)
		r.stats.condition_multiplier = 1.0 + _backwash.speed_penalty if _penalty.has(id) else 1.0
		if r.state.protection > 0.0:
			r.state.protection = maxf(0.0, r.state.protection - delta)
			if grid and not _inside_own_claim(r, grid):
				r.state.protection = 0.0


func is_penalized(runner_id: int) -> bool:
	return _penalty.has(runner_id)


func penalize(runner_id: int) -> void:
	_penalty[runner_id] = _backwash.penalty_duration


func protect(runner: Runner) -> void:
	runner.state.protection = _runner.spawn_invuln


func forget(runner_id: int) -> void:
	_penalty.erase(runner_id)
	_on_wall.erase(runner_id)


## Só o PRIMEIRO contato com a parede custa o Arc. Sem esta trava, deslizar junto à borda
## apagava o rastro a cada tick e cercar contra a parede (E03) era impossível.
func first_wall_hits(hits: Array[int], runners: Array[Runner]) -> Array[int]:
	var fresh: Array[int] = []
	for r in runners:
		var id := r.state.id
		if hits.has(id):
			if not _on_wall.has(id):
				fresh.append(id)
			_on_wall[id] = true
		else:
			_on_wall.erase(id)
	return fresh


## R5.3: corpos não se atravessam nem se matam. Cada um cede metade da sobreposição, na
## ordem da lista, então o resultado é o mesmo em qualquer máquina. De frente, os dois também
## escorregam para lados opostos: só empurrar para trás deixava a dupla travada cabeça com cabeça.
func separate(runners: Array[Runner]) -> void:
	var reach := _runner.collision_radius * 2.0
	for i in range(runners.size()):
		var a := runners[i]
		if a.state.fsm_state == RunnerState.State.ELIMINATED:
			continue
		for j in range(i + 1, runners.size()):
			var b := runners[j]
			if b.state.fsm_state == RunnerState.State.ELIMINATED:
				continue
			var gap := b.state.position - a.state.position
			var distance := gap.length()
			if distance >= reach:
				continue
			var push := gap / distance if distance > 0.001 else Vector2.RIGHT.rotated(float(a.state.id))
			var amount := (reach - distance) * 0.5
			a.state.position -= push * amount
			b.state.position += push * amount
			var facing := minf(a.state.direction.dot(push), -b.state.direction.dot(push))
			if facing > 0.0:
				var aside := push.orthogonal() * amount * facing
				a.state.position += aside
				b.state.position -= aside


func _inside_own_claim(r: Runner, grid: TerritoryGrid) -> bool:
	var cell := grid.cell_at(r.state.position)
	return grid.owner_of(cell.x, cell.y) == r.state.id
