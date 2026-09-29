class_name PowerUpOrb
extends RefCounted

## Um orbe coletável no Field. Só dado: quem o desenha é a apresentação.

var position: Vector2
## "bulwark" ou "overdrive" — o mesmo `id` do PowerUpEffect correspondente.
var kind: String


func _init(orb_position: Vector2, orb_kind: String) -> void:
	position = orb_position
	kind = orb_kind
