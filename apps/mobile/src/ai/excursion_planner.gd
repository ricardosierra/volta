class_name ExcursionPlanner
extends RefCounted

## Planeja a volta que um bot vai desenhar: por onde sair do Claim, até onde ir e para que
## lado contornar. Só lê a grade e devolve pontos; não conhece Runner nem nó de cena.
##
## Custo: um leque de raios a partir da posição atual e algumas amostras por candidato. Roda
## uma vez por excursão, não por tick.

const RAYS: int = 12
const HOME_RAYS: int = 16
const SAMPLES: int = 4
const MARGIN_CELLS: float = 1.5
const TIP_SKIP_CELLS: float = 2.0
const WALK_COST: float = 0.05
const NOISE: float = 0.35
const CROWD_CELLS: float = 9.0

var _grid: TerritoryGrid
var _rng: RandomNumberGenerator


func _init(rng: RandomNumberGenerator) -> void:
	_rng = rng


## Melhor volta a partir de `from` (células). `steal` pesa células de rival contra neutras;
## `caution` afasta de rivais (`enemies`, em células). Devolve [] quando não há por onde sair.
func plan(grid: TerritoryGrid, owner_id: int, from: Vector2, depth: float, width: float,
		steal: float, caution: float, enemies: PackedVector2Array) -> PackedVector2Array:
	_grid = grid
	var best := PackedVector2Array()
	var best_score := -INF
	var phase := _rng.randf() * TAU / float(RAYS)
	for ray in range(RAYS):
		var direction := Vector2.RIGHT.rotated(phase + TAU * float(ray) / float(RAYS))
		var exit := _exit_point(owner_id, from, direction)
		if exit.x < 0.0:
			continue
		for side in [-1.0, 1.0]:
			var far := _inside(exit + direction * depth)
			var corner := _inside(far + direction.orthogonal() * width * side)
			var score := _value(owner_id, exit, far, corner, steal) - from.distance_to(exit) * WALK_COST
			score -= _crowding(far, corner, enemies) * caution
			score += _rng.randf() * NOISE
			if score > best_score:
				best_score = score
				best = PackedVector2Array([far, corner])
	return best


## Ponto do próprio Claim mais fácil de alcançar sem cruzar o próprio Arc; (-1, -1) se
## nenhum raio chega lá.
func nearest_home(grid: TerritoryGrid, owner_id: int, from: Vector2, reach: int) -> Vector2:
	_grid = grid
	var best := Vector2(-1.0, -1.0)
	var best_distance := INF
	for ray in range(HOME_RAYS):
		var direction := Vector2.RIGHT.rotated(TAU * float(ray) / float(HOME_RAYS))
		var limit := mini(reach, int(minf(best_distance, float(reach))))
		for step in range(1, limit + 1):
			var at := from + direction * float(step)
			var x := int(at.x)
			var y := int(at.y)
			if not grid.is_valid(x, y) or grid.is_blocked(x, y):
				break
			if grid.owner_of(x, y) == owner_id:
				if float(step) < best_distance:
					best_distance = float(step)
					# Um passo para dentro: encostar na fronteira de raspão não fecha.
					best = at + direction
				break
			if float(step) > TIP_SKIP_CELLS and grid.arc_owner_of(x, y) == owner_id:
				break
	return best


## Primeira célula fora do Claim ao longo do raio.
func _exit_point(owner_id: int, from: Vector2, direction: Vector2) -> Vector2:
	var limit := maxi(_grid.width, _grid.height)
	for step in range(limit):
		var at := from + direction * float(step)
		var x := int(at.x)
		var y := int(at.y)
		if not _grid.is_valid(x, y) or _grid.is_blocked(x, y):
			return Vector2(-1.0, -1.0)
		if _grid.owner_of(x, y) != owner_id:
			return at
	return Vector2(-1.0, -1.0)


## Quanto vale a área cercada, por amostragem do quadrilátero.
func _value(owner_id: int, exit: Vector2, far: Vector2, corner: Vector2, steal: float) -> float:
	var near_side := exit + (corner - far)
	var total := 0.0
	for i in range(SAMPLES):
		for j in range(SAMPLES):
			var u := (float(i) + 0.5) / float(SAMPLES)
			var v := (float(j) + 0.5) / float(SAMPLES)
			var at := exit.lerp(far, u).lerp(near_side.lerp(corner, u), v)
			var owner := _grid.owner_of(int(at.x), int(at.y))
			if owner == TerritoryGrid.NEUTRAL_OWNER:
				total += 1.0
			elif owner == TerritoryGrid.BLOCKED:
				total -= 0.5
			elif owner != owner_id:
				total += steal
	var area := exit.distance_to(far) * far.distance_to(corner)
	return total / float(SAMPLES * SAMPLES) * sqrt(maxf(area, 1.0)) * 0.35


func _crowding(far: Vector2, corner: Vector2, enemies: PackedVector2Array) -> float:
	var worst := 0.0
	for enemy in enemies:
		var gap := minf(enemy.distance_to(far), enemy.distance_to(corner))
		worst = maxf(worst, 1.0 - gap / CROWD_CELLS)
	return worst


func _inside(at: Vector2) -> Vector2:
	return at.clamp(Vector2(MARGIN_CELLS, MARGIN_CELLS),
			Vector2(_grid.width - MARGIN_CELLS, _grid.height - MARGIN_CELLS))
