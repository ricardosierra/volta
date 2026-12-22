class_name HudOverlay
extends Control

## Desenho vetorial da HUD por cima do campo: risco e Surge junto do Runner, setas de ameaça
## na borda da tela e o power-up ativo com o tempo que resta (docs/ui/hud.md).
##
## Só desenha o que recebe em `state`; quem lê a partida é o MatchHud.

const RISK_DP: float = 18.0
const RISK_GROWTH: float = 1.35
const PIP_DP: float = 5.0
const PIP_GAP_DP: float = 4.0
const ARROW_DP: float = 15.0
const POWER_DP: float = 26.0
const EDGE_DP: float = 26.0
const GESTURE_SEC: float = 1.5
const GESTURE_REACH_DP: float = 62.0
const GESTURE_FINGER_DP: float = 17.0
const GESTURE_HEIGHT: float = 0.74
const GESTURE_HEIGHT_WIDE: float = 0.91
const GUIDE_ARROW_DP: float = 26.0
## Um círculo no piso visto pela câmera da partida (seno da inclinação, 61 graus).
const GUIDE_SQUASH: float = 0.87

## Chaves: stick {center, knob, radius}, risk_at, risk, risk_heat, surge, surge_max, threats [{dir, color, near}],
## power_glyph, power_left, bottom_inset, dead, clock, gesture, guide {at, on_screen, radius, dir}.
var state: Dictionary = {}

var _palette: ThemePalette
var _font: Font


func setup(palette: ThemePalette, tabular: Font) -> void:
	_palette = palette
	_font = tabular
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func refresh(next: Dictionary) -> void:
	state = next
	queue_redraw()


func _draw() -> void:
	if state.is_empty():
		return
	if bool(state.get("dead", false)):
		_draw_edges()
	for threat in state.get("threats", []):
		_draw_threat(threat)
	_draw_risk()
	_draw_power()
	_draw_stick()
	_draw_guide()
	if bool(state.get("gesture", false)):
		_draw_gesture(fmod(float(state["clock"]), GESTURE_SEC) / GESTURE_SEC)


## O gesto a fazer, na zona do polegar: o dedo pousa, arrasta e solta.
func _draw_gesture(phase: float) -> void:
	var slide := smoothstep(0.12, 0.70, phase)
	var alpha := smoothstep(0.0, 0.12, phase) * (1.0 - smoothstep(0.80, 1.0, phase))
	var reach := DesignUnits.to_units(GESTURE_REACH_DP)
	var start := Vector2(size.x * 0.5 - reach, size.y * (GESTURE_HEIGHT_WIDE if size.x > size.y else GESTURE_HEIGHT))
	var finger := start + Vector2(reach * 2.0 * slide, 0.0)
	var radius := DesignUnits.to_units(GESTURE_FINGER_DP)
	draw_line(start, finger, _palette.tint(_palette.primary, alpha), DesignUnits.to_units(5.0), true)
	draw_circle(finger, radius, _palette.tint(_palette.background, alpha), true, -1.0, true)
	draw_circle(finger, radius, _palette.tint(_palette.text_main, alpha), false, DesignUnits.to_units(3.0), true)


## Onde a dica manda ir: um halo que pulsa em volta do alvo ou, fora da tela, a seta na borda.
func _draw_guide() -> void:
	var guide: Dictionary = state.get("guide", {})
	if guide.is_empty():
		return
	var pulse := 0.5 + 0.5 * sin(float(state["clock"]) * 5.0)
	if not guide["on_screen"]:
		_draw_edge_arrow(guide["dir"], _palette.text_main, DesignUnits.to_units(GUIDE_ARROW_DP) * lerpf(0.9, 1.15, pulse))
		return
	var radius: float = float(guide["radius"]) * lerpf(0.92, 1.08, pulse)
	draw_set_transform(guide["at"], 0.0, Vector2(1.0, GUIDE_SQUASH))
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 64, _palette.tint(_palette.text_main, lerpf(0.55, 1.0, pulse)), DesignUnits.to_units(2.5), true)
	draw_set_transform(Vector2.ZERO)


## O direcional flutuante, onde o dedo tocou. Some ao soltar.
func _draw_stick() -> void:
	var stick: Dictionary = state.get("stick", {})
	if stick.is_empty():
		return
	var center: Vector2 = stick["center"]
	draw_circle(center, stick["radius"], _palette.tint(_palette.background, 0.35))
	draw_arc(center, stick["radius"], 0.0, TAU, 48, _palette.tint(_palette.text_main, 0.35), DesignUnits.to_units(1.5), true)
	draw_circle(stick["knob"], float(stick["radius"]) * 0.42, _palette.tint(_palette.text_main, 0.55))


## Ao morrer a tela escurece nas bordas, sem esconder o placar.
func _draw_edges() -> void:
	var band := minf(size.x, size.y) * 0.16
	var dark := _palette.tint(_palette.background, 0.55)
	var clear := _palette.tint(_palette.background, 0.0)
	_gradient([Vector2.ZERO, Vector2(size.x, 0), Vector2(size.x - band, band), Vector2(band, band)], dark, clear)
	_gradient([Vector2(size.x, size.y), Vector2(0, size.y), Vector2(band, size.y - band), size - Vector2(band, band)], dark, clear)
	_gradient([Vector2(0, size.y), Vector2.ZERO, Vector2(band, band), Vector2(band, size.y - band)], dark, clear)
	_gradient([Vector2(size.x, 0), size, size - Vector2(band, band), Vector2(size.x - band, band)], dark, clear)


func _gradient(corners: Array, outer: Color, inner: Color) -> void:
	draw_polygon(PackedVector2Array(corners), PackedColorArray([outer, outer, inner, inner]))


func _draw_risk() -> void:
	var at: Vector2 = state.get("risk_at", Vector2(-1.0, -1.0))
	if at.x < 0.0:
		return
	var text: String = state.get("risk", "")
	if not text.is_empty():
		var heat: float = state.get("risk_heat", 0.0)
		var color := _palette.text_main.lerp(_palette.warning, heat)
		# O tamanho da fonte é fixo e quem cresce é a transformação: cada corpo novo faria o motor
		# rasterizar outro atlas de letras no meio da partida (engasgos de 100 ms).
		var pixels := DesignUnits.to_int_units(RISK_DP * RISK_GROWTH)
		var width := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels).x
		var origin := Vector2(-width * 0.5, 0.0)
		draw_set_transform(at, 0.0, Vector2.ONE * lerpf(1.0 / RISK_GROWTH, 1.0, heat))
		draw_string_outline(_font, origin, text, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels,
				DesignUnits.to_int_units(4.0), _palette.background)
		draw_string(_font, origin, text, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels, color)
		draw_set_transform(Vector2.ZERO)
	_draw_surge(at + Vector2(0.0, DesignUnits.to_units(8.0)))


## Um traço por nível. Os vazios aparecem para dizer quanto falta.
func _draw_surge(at: Vector2) -> void:
	var level: int = state.get("surge", 0)
	var total: int = state.get("surge_max", 0)
	if level <= 0 or total <= 0:
		return
	var pip := DesignUnits.to_units(PIP_DP)
	var step := pip + DesignUnits.to_units(PIP_GAP_DP)
	var left := at.x - (step * float(total) - DesignUnits.to_units(PIP_GAP_DP)) * 0.5
	for index in range(total):
		var box := Rect2(left + step * float(index), at.y, pip, pip)
		draw_rect(box.grow(1.5), _palette.tint(_palette.background, 0.8))
		draw_rect(box, _palette.success if index < level else _palette.tint(_palette.text_main, 0.25))


func _draw_threat(threat: Dictionary) -> void:
	var near: float = threat["near"]
	_draw_edge_arrow(threat["dir"], _palette.tint(threat["color"], lerpf(0.45, 1.0, near)),
			DesignUnits.to_units(ARROW_DP) * lerpf(0.8, 1.35, near))


func _draw_edge_arrow(direction: Vector2, color: Color, length: float) -> void:
	var inset := DesignUnits.to_units(EDGE_DP)
	var half := size * 0.5 - Vector2(inset, inset)
	var top := float(state.get("top_inset", 0.0))
	var center := Vector2(size.x * 0.5, (size.y + top) * 0.5)
	half.y -= top * 0.5
	var reach := minf(half.x / maxf(absf(direction.x), 0.001), half.y / maxf(absf(direction.y), 0.001))
	var tip := center + direction * reach
	var side := direction.orthogonal() * length * 0.62
	var points := PackedVector2Array([tip, tip - direction * length + side, tip - direction * length * 0.62, tip - direction * length - side])
	draw_colored_polygon(points, color)
	points.append(tip)
	draw_polyline(points, _palette.background, 2.0, true)


func _draw_power() -> void:
	var glyph: VGlyph.Kind = state.get("power_glyph", VGlyph.Kind.NONE)
	if glyph == VGlyph.Kind.NONE:
		return
	var radius := DesignUnits.to_units(POWER_DP)
	var margin := DesignUnits.to_units(24.0)
	var center := size - Vector2(margin + radius, margin + radius + float(state.get("bottom_inset", 0.0)))
	var left: float = state.get("power_left", 0.0)
	draw_circle(center, radius, _palette.tint(_palette.surface, 0.88))
	draw_arc(center, radius, 0.0, TAU, 48, _palette.tint(_palette.text_main, 0.15), DesignUnits.to_units(3.0), true)
	if left > 0.0:
		draw_arc(center, radius, -PI * 0.5, -PI * 0.5 + TAU * left, 48, _palette.success, DesignUnits.to_units(3.0), true)
	VGlyph.draw_glyph(self, glyph, center, radius * 0.62, _palette.text_main)
