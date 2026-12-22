class_name HudTopBar
extends Control

## Faixa fixa da HUD: território, posição e tempo, mais o botão de pausa (docs/ui/hud.md).
## Fundo chapado e translúcido; números de largura fixa para nada tremer.
##
## A borda de baixo é o campo inteiro numa linha: o seu pedaço, o de cada rival e o que ainda
## está livre. O traço claro marca a meta que encerra a partida.

const CONTENT_DP: float = 58.0
const STRIP_DP: float = 5.0
const GOAL_DP: float = 2.0
const BACKING_ALPHA: float = 0.78
const VALUE_DP: float = 24.0
const RANK_DP: float = 22.0

var pause_button: VIconButton

var _palette: ThemePalette
var _claim: Label
var _rank: Label
var _trend: VGlyph
var _time: Label
var _shares: Array[Dictionary] = []
var _goal: float = 0.0
var _top_inset: float = 0.0
var _alarm: bool = false


func setup(palette: ThemePalette, tabular: Font) -> void:
	_palette = palette
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_claim = _label(tabular, VALUE_DP, HORIZONTAL_ALIGNMENT_LEFT)
	_rank = _label(tabular, RANK_DP, HORIZONTAL_ALIGNMENT_CENTER)
	_time = _label(tabular, VALUE_DP, HORIZONTAL_ALIGNMENT_RIGHT)
	_trend = VGlyph.new(VGlyph.Kind.NONE)
	add_child(_trend)
	pause_button = VIconButton.new()
	pause_button.name = "PauseButton"
	pause_button.setup(VGlyph.Kind.PAUSE, tr("match_pausar"), palette)
	add_child(pause_button)


## Altura total ocupada, contando a área segura do topo.
func extent() -> float:
	return _top_inset + DesignUnits.to_units(CONTENT_DP)


func arrange(width: float, top_inset: float) -> void:
	_top_inset = top_inset
	size = Vector2(width, extent())
	var margin := DesignUnits.to_units(20.0)
	var row := Rect2(margin, top_inset, width - margin * 2.0, DesignUnits.to_units(CONTENT_DP))
	var button := pause_button.custom_minimum_size
	pause_button.position = Vector2(row.end.x - button.x + DesignUnits.to_units(10.0), row.get_center().y - button.y * 0.5)
	pause_button.size = button
	_claim.position = Vector2(row.position.x, row.position.y)
	_claim.size = Vector2(row.size.x * 0.4, row.size.y)
	_rank.position = Vector2(width * 0.5 - row.size.x * 0.15, row.position.y)
	_rank.size = Vector2(row.size.x * 0.3, row.size.y)
	var trend_side := DesignUnits.to_units(12.0)
	_trend.size = Vector2(trend_side, trend_side)
	_trend.position = Vector2(width * 0.5 + DesignUnits.to_units(26.0), row.get_center().y - trend_side * 0.5)
	_time.position = Vector2(width * 0.55, row.position.y)
	_time.size = Vector2(pause_button.position.x - width * 0.55 - DesignUnits.to_units(2.0), row.size.y)
	queue_redraw()


func set_claim(fraction: float) -> void:
	var text := LocaleFormat.percent(fraction, 1)
	if _claim.text != text:
		_claim.text = text


## `shares` é a lista de {color, fraction}, o jogador primeiro; `goal` é a fração que encerra
## a partida, ou 0 quando o modo não tem meta.
func set_shares(shares: Array[Dictionary], goal: float) -> void:
	_shares = shares
	_goal = goal
	queue_redraw()


## `trend`: 1 subiu, -1 caiu, 0 parado.
func set_rank(rank: int, total: int, trend: int) -> void:
	var text := "%d/%d" % [rank, total]
	if _rank.text != text:
		_rank.text = text
	_rank.add_theme_color_override("font_color", _palette.success if rank == 1 else _palette.text_main)
	_trend.kind = VGlyph.Kind.UP if trend > 0 else (VGlyph.Kind.DOWN if trend < 0 else VGlyph.Kind.NONE)
	_trend.tint = _palette.success if trend > 0 else _palette.danger


## Segundos a mostrar. `alarm` pinta de perigo e pulsa (Final Push).
func set_time(seconds: float, alarm: bool, pulse: float) -> void:
	var whole := maxi(0, ceili(seconds))
	var text := "%d:%02d" % [whole / 60, whole % 60]
	if _time.text != text:
		_time.text = text
	if alarm != _alarm:
		_alarm = alarm
		_time.add_theme_color_override("font_color", _palette.danger if alarm else _palette.text_main)
	_time.modulate.a = lerpf(0.6, 1.0, pulse) if alarm else 1.0


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), _palette.tint(_palette.background, BACKING_ALPHA))
	var strip := DesignUnits.to_units(STRIP_DP)
	var top := size.y - strip
	draw_rect(Rect2(0.0, top, size.x, strip), _palette.tint(_palette.text_main, 0.10))
	var x := 0.0
	for share in _shares:
		var width := size.x * float(share["fraction"])
		draw_rect(Rect2(x, top, width, strip), share["color"])
		x += width
	if _goal > 0.0:
		var mark := DesignUnits.to_units(GOAL_DP)
		draw_rect(Rect2(size.x * _goal - mark * 0.5, top - strip * 0.6, mark, strip * 1.6), _palette.text_main)


func _label(font: Font, size_dp: float, alignment: HorizontalAlignment) -> Label:
	var label := Label.new()
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", DesignUnits.to_int_units(size_dp))
	label.add_theme_color_override("font_color", _palette.text_main)
	label.horizontal_alignment = alignment
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	return label
