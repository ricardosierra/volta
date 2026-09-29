class_name DragField
extends RefCounted

## Area que reduz a velocidade de quem entra, inclusive de quem a soltou (power-ups.md §6).
## Visivel, estatica e contornavel: serve para negar rota, nao para pegar alguem.

var position: Vector2
var radius: float
var remaining: float


func _init(field_position: Vector2, field_radius: float, duration: float) -> void:
	position = field_position
	radius = field_radius
	remaining = duration


func contains(point: Vector2) -> bool:
	return position.distance_to(point) <= radius
