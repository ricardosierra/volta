class_name MatchFieldRenderer
extends RefCounted

## Desenha a moldura de HUD de MatchScreen. Extraído por tamanho de função (Regra 8 do
## CLAUDE.md).
##
## Desde o Plano 02-06 (Fase 2) os Runners não são mais desenhados aqui — as RunnerView
## reais (apps/mobile/src/presentation/runner_view.gd), sob a GameCamera real, já os mostram.
##
## Desde o Plano 02-07: este renderer NUNCA pinta área opaca sobre a área de jogo. A
## MatchScreen vive num CanvasLayer, que desenha por cima do mundo 2D — o fundo de viewport
## inteira que existia aqui (#050b15) e o preenchimento do campo (#091f2d) escondiam a
## partida inteira. No aparelho aparecia só um retângulo vazio, sem jogador e sem inimigos.
## As faixas de HUD são translúcidas de propósito: o jogo ocupa a tela e a interface flutua
## por cima.

## Opacidade das faixas de HUD. Alta o bastante para o texto ler, baixa o bastante para o
## jogo continuar visível atrás.
const BAND_ALPHA: float = 0.72

## Opacidade da moldura da área de jogo e do sulco que separa faixa de campo.
const FRAME_ALPHA: float = 0.55
const GROOVE_ALPHA: float = 0.30


static func draw(canvas: CanvasItem, state: Dictionary) -> void:
	var size: Vector2 = state["size"]
	if size.x <= 0.0 or size.y <= 0.0:
		return

	_draw_header_band(canvas, state)
	_draw_play_area_frame(canvas, state)
	_draw_footer_band(canvas, state)


## Os papéis de cor do tema, vindos no estado que a MatchScreen monta. Sem eles — num teste
## que chama draw() com um estado mínimo — cai no ThemePalette padrão, cujos valores são os
## mesmos de neon.tres.
##
## A moldura da HUD leva a cor do **jogador** (`player.1`), a mesma do Runner, do Arc e do
## território dele. Antes era um teal próprio, e o jogador tinha quatro cores na mesma tela.
static func _colors(state: Dictionary) -> ThemePalette:
	var palette: Variant = state.get("palette")
	if palette is ThemePalette:
		return palette
	return ThemePalette.new()


## Faixa de HUD acima do campo — do topo da tela até a borda superior do campo real
## (state["field"], o MESMO retângulo que a GameCamera usa para enquadrar o mundo em
## root.gd::_frame_camera_to). Antes, este retângulo era fixo (y=28..218) e independente do
## campo: numa tela com safe area no topo a faixa não acompanhava o cabeçalho real e podia
## sobrepor o campo — o bug "moldura não coincide" registrado em STATE.md.
static func _draw_header_band(canvas: CanvasItem, state: Dictionary) -> void:
	var size: Vector2 = state["size"]
	var field: Rect2 = state["field"]
	var header := Rect2(
		MatchScreen.panel_margin(), 28.0,
		size.x - MatchScreen.panel_margin() * 2.0,
		maxf(0.0, field.position.y - 28.0 - 20.0)
	)
	var colors := _colors(state)
	canvas.draw_rect(header, colors.tint(colors.surface, BAND_ALPHA))
	canvas.draw_rect(
		Rect2(header.position, Vector2(6.0, header.size.y)), colors.player_color(0))
	canvas.draw_line(
		Vector2(header.position.x + 28.0, header.end.y - 2.0),
		Vector2(header.end.x - 28.0, header.end.y - 2.0),
		colors.tint(colors.player_color(0), GROOVE_ALPHA),
		2.0
	)


static func _draw_play_area_frame(canvas: CanvasItem, state: Dictionary) -> void:
	# Só contorno e cantos: o interior é o mundo real, visto pela GameCamera. Preencher
	# aqui é o bug que o Plano 02-07 corrigiu.
	var field: Rect2 = state["field"]
	var colors := _colors(state)
	canvas.draw_rect(field, colors.tint(colors.player_color(0), FRAME_ALPHA), false, 3.0)
	_draw_field_brackets(canvas, field, colors.player_color(0))


static func _draw_field_brackets(canvas: CanvasItem, field: Rect2, color: Color) -> void:
	var length := 34.0
	var left := field.position.x
	var right := field.end.x
	var top := field.position.y
	var bottom := field.end.y

	canvas.draw_line(Vector2(left, top + length), Vector2(left, top), color, 5.0)
	canvas.draw_line(Vector2(left, top), Vector2(left + length, top), color, 5.0)
	canvas.draw_line(Vector2(right - length, top), Vector2(right, top), color, 5.0)
	canvas.draw_line(Vector2(right, top), Vector2(right, top + length), color, 5.0)
	canvas.draw_line(Vector2(left, bottom - length), Vector2(left, bottom), color, 5.0)
	canvas.draw_line(Vector2(left, bottom), Vector2(left + length, bottom), color, 5.0)
	canvas.draw_line(Vector2(right - length, bottom), Vector2(right, bottom), color, 5.0)
	canvas.draw_line(Vector2(right, bottom - length), Vector2(right, bottom), color, 5.0)


## Faixa de HUD abaixo do campo — da borda inferior de state["field"] até perto do fim da
## tela. Mesma razão do header acima: nunca um número independente do campo.
static func _draw_footer_band(canvas: CanvasItem, state: Dictionary) -> void:
	var size: Vector2 = state["size"]
	var field: Rect2 = state["field"]
	var footer_top := field.end.y + 20.0
	var footer := Rect2(
		MatchScreen.panel_margin(), footer_top,
		size.x - MatchScreen.panel_margin() * 2.0,
		maxf(0.0, size.y - footer_top - 28.0)
	)
	var colors := _colors(state)
	canvas.draw_rect(footer, colors.tint(colors.surface, BAND_ALPHA))
	canvas.draw_line(
		Vector2(footer.position.x + 24.0, footer.position.y),
		Vector2(footer.end.x - 24.0, footer.position.y),
		colors.tint(colors.player_color(0), GROOVE_ALPHA),
		2.0
	)
