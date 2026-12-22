class_name StandingRow
extends Control

## Uma linha da classificação: colocação, marca do Runner, nome, barra de território e
## percentual. A marca é a mesma forma do corpo dele na arena, para a cor não ser a única
## pista.

const HEIGHT_DP: float = 38.0

var _palette: ThemePalette
var _font: Font
var _rank: int
var _runner_id: int
var _name: String
var _claim: float
var _shown: float = 0.0
var _scale_to: float = 1.0
var _is_player: bool


func setup(palette: ThemePalette, tabular: Font, rank: int, runner_id: int, label: String, claim: float, top_claim: float, is_player: bool) -> void:
	_palette = palette
	_font = tabular
	_rank = rank
	_runner_id = runner_id
	_name = label
	_claim = claim
	_scale_to = maxf(top_claim, 0.01)
	_is_player = is_player
	custom_minimum_size.y = DesignUnits.to_units(HEIGHT_DP)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Enche a barra a partir de zero.
func reveal(delay: float) -> void:
	var tween := create_tween()
	tween.tween_interval(delay)
	tween.tween_method(func(value: float) -> void:
		_shown = value
		queue_redraw(), 0.0, 1.0, 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _draw() -> void:
	var color := _palette.player_color(_runner_id)
	if _is_player:
		draw_rect(Rect2(Vector2.ZERO, size), _palette.tint(_palette.text_main, 0.07))
	var u := DesignUnits.units_per_dp()
	var middle := size.y * 0.5
	var pixels := int(15.0 * u)
	var baseline := middle + pixels * 0.35
	var text := _palette.text_main if _is_player else _palette.tint(_palette.text_main, 0.78)
	draw_string(_font, Vector2(10.0 * u, baseline), str(_rank), HORIZONTAL_ALIGNMENT_LEFT, -1, pixels, text)
	var mark := PackedVector2Array()
	for point in RunnerMark.points(RunnerMark.for_runner(_runner_id)):
		mark.append(Vector2(38.0 * u, middle) + point * 7.0 * u)
	draw_colored_polygon(mark, color)
	draw_string(_font, Vector2(54.0 * u, baseline), _name, HORIZONTAL_ALIGNMENT_LEFT, 92.0 * u, pixels, text)
	var bar := Rect2(150.0 * u, middle - 3.0 * u, maxf(0.0, size.x - 224.0 * u), 6.0 * u)
	draw_rect(bar, _palette.tint(_palette.text_main, 0.10))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * _claim / _scale_to * _shown, bar.size.y)), color)
	draw_string(_font, Vector2(size.x - 70.0 * u, baseline), LocaleFormat.percent(_claim * _shown, 1),
			HORIZONTAL_ALIGNMENT_RIGHT, 62.0 * u, pixels, text)
