class_name SplashScreen
extends Screen

## Abertura: o laço da marca se desenha e o menu entra. Um segundo e pouco
## (docs/ui/screens.md: no máximo 1,5 s); tocar pula.

signal finished

const MARK_DP: float = 72.0
const TRACE_SEC: float = 0.70
const HOLD_SEC: float = 0.35

var _done: bool = false


func on_pushed(_args: Dictionary = {}) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var background := ColorRect.new()
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.color = palette().background
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	var mark := BrandMark.new()
	add_child(mark)
	mark.setup(palette(), display_font(), MARK_DP, tr("menu_titulo"))
	mark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var tween := mark.play(TRACE_SEC)
	tween.tween_interval(HOLD_SEC)
	tween.tween_callback(_finish)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed or event is InputEventScreenTouch and event.pressed:
		_finish()


func _finish() -> void:
	if _done:
		return
	_done = true
	finished.emit()
