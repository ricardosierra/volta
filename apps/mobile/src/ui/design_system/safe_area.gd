class_name SafeArea
extends RefCounted

## Recorte seguro da tela (notch, barra de status, barra de gestos) em **unidades da
## viewport**, que é o espaço em que todo Control do projeto trabalha.
##
## Existe porque `DisplayServer.get_display_safe_area()` engana de duas formas:
##
## 1. **Unidade.** Devolve pixels do sistema. A UI vive na viewport base de 1080 × 1920 e o
##    aparelho renderiza numa janela de outro tamanho: usar o número cru como offset erra
##    pela razão entre os dois (2× num telefone comum).
## 2. **Origem.** Em desktop não descreve a janela: devolve a área de trabalho em
##    coordenadas de TELA. Num Mac com dois monitores isso mediu
##    `[P: (2940, 1292), S: (5120, 2100)]` — e 1292 virou "altura do notch", empurrando a
##    HUD da partida para dentro do campo, no meio da tela.
##
## Só é recorte de verdade quando cabe dentro da janela. Fora disso o recorte é zero.

## Devolve (esquerda, topo, direita, baixo) em unidades da viewport.
static func insets(viewport: Viewport) -> Vector4:
	if viewport == null:
		return Vector4.ZERO

	var window := DisplayServer.window_get_size()
	if window.x <= 0 or window.y <= 0:
		return Vector4.ZERO

	var safe := DisplayServer.get_display_safe_area()
	if safe.size.x <= 0 or safe.size.y <= 0:
		return Vector4.ZERO

	# Recorte maior que a janela, ou começando fora dela, é área de trabalho de desktop —
	# não é notch de ninguém.
	if safe.size.x > window.x or safe.size.y > window.y:
		return Vector4.ZERO
	if safe.position.x < 0 or safe.position.y < 0:
		return Vector4.ZERO

	var visible := viewport.get_visible_rect().size
	var scale_x: float = visible.x / float(window.x)
	var scale_y: float = visible.y / float(window.y)

	return Vector4(
		float(safe.position.x) * scale_x,
		float(safe.position.y) * scale_y,
		float(window.x - (safe.position.x + safe.size.x)) * scale_x,
		float(window.y - (safe.position.y + safe.size.y)) * scale_y
	)


static func top(viewport: Viewport) -> float:
	return insets(viewport).y


static func bottom(viewport: Viewport) -> float:
	return insets(viewport).w
