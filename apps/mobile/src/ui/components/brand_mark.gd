class_name BrandMark
extends Control

## A marca do jogo escrita com a fonte da interface, com o O feito do que se faz na partida:
## um rastro que saiu, deu a volta e está a um passo de fechar.
##
## `trace` vai de 0 a 1 enquanto o laço é desenhado.

const LETTERS: Array[String] = ["V", "O", "L", "T", "A"]
const LOOP_INDEX: int = 1
## Altura da maiúscula e peso da haste da Saira 800, em frações do corpo.
const CAP: float = 0.715
const STROKE: float = 0.15
const TRACKING: float = 0.035
## O laço começa à direita, no alto, e para antes de se encontrar: é a folga que o faz ler
## como rastro e não como letra pintada.
const START_ANGLE: float = -0.35
const SWEEP: float = 5.15
const HEAD: float = 0.105
const SEGMENTS: int = 72

var trace: float = 1.0:
	set(value):
		trace = clampf(value, 0.0, 1.0)
		queue_redraw()

var _palette: ThemePalette
var _font: Font
var _size_dp: float = 64.0


func setup(palette: ThemePalette, display: Font, size_dp: float, label: String) -> void:
	_palette = palette
	_font = display
	_size_dp = size_dp
	accessibility_name = label
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(_width(), _pixels() * CAP)
	queue_redraw()


## Desenha o laço. Devolve o Tween para quem quiser esperar o fim.
func play(trace_sec: float) -> Tween:
	trace = 0.0
	var tween := create_tween()
	tween.tween_property(self, "trace", 1.0, trace_sec).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	return tween


func _pixels() -> float:
	return DesignUnits.to_units(_size_dp)


func _advance(index: int) -> float:
	if index == LOOP_INDEX:
		return _pixels() * CAP * 1.04
	return _font.get_string_size(LETTERS[index], HORIZONTAL_ALIGNMENT_LEFT, -1, int(_pixels())).x


func _width() -> float:
	var total := -_pixels() * TRACKING
	for index in range(LETTERS.size()):
		total += _advance(index) + _pixels() * TRACKING
	return total


func _draw() -> void:
	if _font == null:
		return
	var pixels := _pixels()
	var cap := pixels * CAP
	var x := (size.x - _width()) * 0.5
	var baseline := (size.y + cap) * 0.5
	for index in range(LETTERS.size()):
		var advance := _advance(index)
		if index == LOOP_INDEX:
			_draw_loop(Vector2(x + advance * 0.5, baseline - cap * 0.5), cap * 0.5, pixels)
		else:
			_letter(Vector2(x, baseline), LETTERS[index], int(pixels))
		x += advance + pixels * TRACKING


## Contorno na cor do fundo: a marca fica sobre o campo ao vivo e precisa ler em cima de tudo.
func _letter(at: Vector2, letter: String, pixels: int) -> void:
	draw_string_outline(_font, at, letter, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels, DesignUnits.to_int_units(6.0), _palette.background)
	draw_string(_font, at, letter, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels, _palette.text_main)


func _draw_loop(center: Vector2, outer: float, pixels: float) -> void:
	var stroke := pixels * STROKE
	var radius := outer - stroke * 0.5
	var rim := DesignUnits.to_units(6.0)
	var end := START_ANGLE + SWEEP * trace
	var head := center + Vector2.from_angle(end) * radius
	if trace > 0.0:
		draw_arc(center, radius, START_ANGLE, end, SEGMENTS, _palette.background, stroke + rim, true)
	draw_circle(head, pixels * HEAD + rim * 0.5, _palette.background, true, -1.0, true)
	if trace > 0.0:
		draw_arc(center, radius, START_ANGLE, end, SEGMENTS, _palette.primary, stroke, true)
	draw_circle(head, pixels * HEAD, _palette.text_main, true, -1.0, true)
