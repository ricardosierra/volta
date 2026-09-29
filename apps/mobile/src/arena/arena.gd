class_name Arena
extends RefCounted

var definition: ArenaDefinition
var limits: Rect2

func _init(def: ArenaDefinition) -> void:
	definition = def
	limits = Rect2(Vector2.ZERO, def.get_pixel_size())

func resolve_boundaries(runner_state: RunnerState) -> void:
	var pos := runner_state.position
	
	if pos.x < limits.position.x:
		runner_state.position.x = limits.position.x
		if runner_state.velocity.x < 0:
			runner_state.velocity.x = 0
	elif pos.x > limits.end.x:
		runner_state.position.x = limits.end.x
		if runner_state.velocity.x > 0:
			runner_state.velocity.x = 0
			
	if pos.y < limits.position.y:
		runner_state.position.y = limits.position.y
		if runner_state.velocity.y < 0:
			runner_state.velocity.y = 0
	elif pos.y > limits.end.y:
		runner_state.position.y = limits.end.y
		if runner_state.velocity.y > 0:
			runner_state.velocity.y = 0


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
