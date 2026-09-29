class_name PowerUpOrb
extends RefCounted

## Um orbe coletavel no Field. So dado: quem o desenha e a apresentacao.

var position: Vector2
## "bulwark", "overdrive", "arc_guard", "pulse", "amplify" ou "drag_field".
var kind: String
## Aviso de spawn (power-ups.md, regra 3): enquanto > 0 o orbe pisca e ainda nao pode ser coletado.
var warning_left: float


func _init(orb_position: Vector2, orb_kind: String, warning: float = 0.0) -> void:
	position = orb_position
	kind = orb_kind
	warning_left = warning


func is_armed() -> bool:
	return warning_left <= 0.0
