class_name ArenaSpace
extends RefCounted

## Conversão entre as unidades da simulação (Vector2, `cell_size` por célula) e o palco 3D,
## onde 1 célula = 1 unidade e a origem é o centro do campo.
##
## Um só lugar converte: a escala antiga era diferente em X e em Z (0,42 × 0,72) para caber
## o mapa inteiro em retrato, e por isso andar para o lado parecia mais lento que subir.

var cell_size: float = 1.0
var field_cells: Vector2 = Vector2.ZERO


func _init(definition: ArenaDefinition) -> void:
	cell_size = maxf(definition.cell_size, 0.001)
	field_cells = Vector2(definition.width_cells, definition.height_cells)


func to_world(point: Vector2, height: float = 0.0) -> Vector3:
	return Vector3(
		point.x / cell_size - field_cells.x * 0.5,
		height,
		point.y / cell_size - field_cells.y * 0.5)


func to_sim(world: Vector3) -> Vector2:
	return Vector2(world.x + field_cells.x * 0.5, world.z + field_cells.y * 0.5) * cell_size


## Distância da simulação em células.
func cells(distance: float) -> float:
	return distance / cell_size


## Rotação em Y de um modelo cujo "para frente" é +X.
func yaw(direction: Vector2) -> float:
	return -direction.angle()
