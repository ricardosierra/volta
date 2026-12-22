class_name HudPopups
extends Control

## Textos efêmeros da partida (docs/ui/hud.md, "Elementos efêmeros"): o ganho que sobe do
## ponto de fechamento e os avisos no centro-alto, no máximo três ao mesmo tempo.
##
## Rótulos reaproveitados: nada é instanciado durante a partida.

const POOL: int = 8
## Todo texto usa o mesmo corpo e chega ao tamanho pedido por escala: um corpo novo por aviso
## faria o motor rasterizar outro atlas de letras a cada captura.
const BASE_DP: float = 32.0
const RISE_DP: float = 46.0
const IN_SEC: float = 0.12
const HOLD_SEC: float = 0.5
const OUT_SEC: float = 0.28
const MAX_STACK: int = 3
const STACK_TOP_FRACTION: float = 0.20
const STACK_STEP_DP: float = 40.0

var _labels: Array[Label] = []
var _next: int = 0
var _stack: Array[Label] = []
var _palette: ThemePalette


func setup(palette: ThemePalette, display_font: Font) -> void:
	_palette = palette
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for index in range(POOL):
		var label := Label.new()
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.add_theme_font_override("font", display_font)
		label.add_theme_color_override("font_outline_color", palette.background)
		label.add_theme_constant_override("outline_size", DesignUnits.to_int_units(4.0))
		label.add_theme_font_size_override("font_size", DesignUnits.to_int_units(BASE_DP))
		label.visible = false
		add_child(label)
		_labels.append(label)


## Texto que nasce em `at` e sobe.
func rise(at: Vector2, text: String, color: Color, size_dp: float) -> void:
	var label := _take(text, color, size_dp)
	label.position = _keep_inside(at - label.size * 0.5, label.size)
	_animate(label, label.position - Vector2(0.0, DesignUnits.to_units(RISE_DP)))


## Aviso no centro-alto. O mais novo entra embaixo; passando de três, o mais antigo sai.
func announce(text: String, color: Color, size_dp: float = 26.0) -> void:
	while _stack.size() >= MAX_STACK:
		var oldest: Label = _stack.pop_front()
		oldest.visible = false
	var label := _take(text, color, size_dp)
	_stack.append(label)
	var slot := _stack.size() - 1
	var top := size.y * STACK_TOP_FRACTION + DesignUnits.to_units(STACK_STEP_DP) * float(slot)
	label.position = Vector2((size.x - label.size.x) * 0.5, top)
	_animate(label, label.position)


func clear() -> void:
	for label in _labels:
		label.visible = false
	_stack.clear()


func _take(text: String, color: Color, size_dp: float) -> Label:
	var label := _labels[_next]
	_next = (_next + 1) % POOL
	_stack.erase(label)
	if label.has_meta("tween"):
		var running := label.get_meta("tween") as Tween
		if running and running.is_valid():
			running.kill()
	label.text = text
	label.add_theme_color_override("font_color", color)
	label.set_meta("fit", size_dp / BASE_DP)
	label.reset_size()
	label.pivot_offset = label.size * 0.5
	label.modulate.a = 1.0
	label.visible = true
	return label


func _animate(label: Label, target: Vector2) -> void:
	var fit := Vector2.ONE * float(label.get_meta("fit"))
	label.scale = fit * 0.7
	var tween := create_tween()
	label.set_meta("tween", tween)
	tween.tween_property(label, "scale", fit, IN_SEC).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(label, "position", target, IN_SEC + HOLD_SEC + OUT_SEC) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(label, "modulate:a", 0.0, OUT_SEC).set_delay(IN_SEC + HOLD_SEC)
	tween.tween_callback(func() -> void:
		label.visible = false
		_stack.erase(label))


func _keep_inside(at: Vector2, box: Vector2) -> Vector2:
	var margin := DesignUnits.to_units(12.0)
	return at.clamp(Vector2(margin, margin), (size - box - Vector2(margin, margin)).max(Vector2(margin, margin)))
