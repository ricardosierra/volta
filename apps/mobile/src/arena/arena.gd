class_name Arena
extends RefCounted

var definition: ArenaDefinition
var limits: Rect2

func _init(def: ArenaDefinition) -> void:
	definition = def
	limits = Rect2(Vector2.ZERO, def.get_pixel_size())

## Mantém o Runner dentro do campo e fora dos obstáculos. Bater de frente não o prende: a
## direção é projetada na parede e ele desliza (R6.2 `deflection`, R6.5).
func resolve_boundaries(runner_state: RunnerState) -> void:
	var pos := runner_state.position
	var clamped := pos.clamp(limits.position, limits.end)
	runner_state.touching_wall = false
	if clamped != pos:
		runner_state.position = clamped
		_slide(runner_state, (clamped - pos).sign())
	for rect in definition.blocked_rects:
		if rect.has_point(runner_state.position):
			_push_out(runner_state, rect)


## Empurra para fora do lado mais próximo do obstáculo.
func _push_out(runner_state: RunnerState, rect: Rect2) -> void:
	var pos := runner_state.position
	var left := pos.x - rect.position.x
	var right := rect.end.x - pos.x
	var top := pos.y - rect.position.y
	var bottom := rect.end.y - pos.y
	var least := minf(minf(left, right), minf(top, bottom))
	var normal := Vector2.DOWN
	if least == left:
		normal = Vector2.LEFT
	elif least == right:
		normal = Vector2.RIGHT
	elif least == top:
		normal = Vector2.UP
	runner_state.position = (pos + normal * (least + 0.01)).clamp(limits.position, limits.end)
	_slide(runner_state, normal)


## Tira da direção a parte que empurra contra a parede. De frente não sobra lado: escolhe o
## que leva ao centro do campo.
func _slide(runner_state: RunnerState, normal: Vector2) -> void:
	runner_state.touching_wall = true
	var direction := runner_state.direction
	for axis_normal in [Vector2(normal.x, 0.0), Vector2(0.0, normal.y)]:
		var into := direction.dot(axis_normal)
		if into < 0.0:
			direction -= axis_normal * into
		# Só some a parte que empurra a parede; a tangente continua como estava.
		runner_state.velocity -= axis_normal * minf(0.0, runner_state.velocity.dot(axis_normal))
	if direction.length_squared() < 0.0025:
		var tangent := normal.orthogonal()
		var inward := limits.get_center() - runner_state.position
		direction = tangent if tangent.dot(inward) >= 0.0 else -tangent
	runner_state.direction = direction.normalized()


## Posição de nascimento do runner `index`, vinda dos spawn_points da ArenaDefinition —
## nunca de literal no código (CLAUDE.md regra 4). Antes disto os bots nasciam todos em
## Vector2(100 + i*50, 100): empilhados no canto da arena, a 1300 unidades do jogador, que
## nasce no centro. Se faltarem pontos para todos, distribui os que sobram num círculo em
## volta do centro, para nunca empilhar dois runners no mesmo lugar.
func spawn_position(index: int, total: int) -> Vector2:
	var points: Array[Vector2] = definition.spawn_points
	if index < points.size():
		return points[index]

	var placed := maxi(points.size(), 1)
	var extra := index - placed
	var remaining := maxi(1, total - placed)
	var angle := TAU * float(extra) / float(remaining)
	var radius := minf(limits.size.x, limits.size.y) * 0.25
	return limits.get_center() + Vector2.RIGHT.rotated(angle) * radius
