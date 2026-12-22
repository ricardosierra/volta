class_name CanvasFit
extends RefCounted

## Escolhe a tela de referência pela orientação da janela.
##
## A referência é 1080 × 1920. Numa janela deitada, caber 1920 de altura encolhia a
## interface inteira a menos de um terço: o texto de 14 dp saía com 4. Deitada, a referência
## também deita, e o lado curto continua valendo 390 dp nas duas posições.

const SHORT_SIDE: int = 1080
const LONG_SIDE: int = 1920


static func base_size(window: Vector2i) -> Vector2i:
	return Vector2i(LONG_SIDE, SHORT_SIDE) if window.x > window.y else Vector2i(SHORT_SIDE, LONG_SIDE)


static func apply(window: Window) -> void:
	var wanted := base_size(window.size)
	if window.content_scale_size != wanted:
		window.content_scale_size = wanted
