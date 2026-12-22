class_name InputDriver
extends RefCounted

## Um esquema de controle: traduz eventos de entrada numa direção desejada
## (docs/gameplay/controls.md). A simulação não sabe qual está ativo.


func poll(_delta: float) -> Vector2:
	return Vector2.ZERO


## Assume o rumo atual do Runner, para trocar de esquema no meio da partida sem dar um tranco.
func align(_direction: Vector2) -> void:
	pass
