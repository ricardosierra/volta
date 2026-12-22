class_name MainMenuScreen
extends Screen

## Menu principal. O fundo é o próprio jogo: uma partida de bots ao vivo, que explica a regra
## antes de qualquer texto. A marca fica em cima, as ações na metade de baixo, que é a zona
## do polegar (docs/ui/design-system.md §3).

signal play_requested
signal modes_requested
signal settings_requested

const SIDE_MARGIN_DP: float = 24.0
const MAX_WIDTH_DP: float = 420.0
const TITLE_DP: float = 66.0
const TITLE_TOP_DP: float = 84.0
const PLAY_HEIGHT_DP: float = 84.0
const PLAY_SIZE_DP: float = 28.0
const MODE_HEIGHT_DP: float = 60.0
const BOTTOM_DP: float = 28.0
const GAP_DP: float = 12.0
const STATUS_DP: float = 15.0
const PANEL_ALPHA: float = 0.92
## A partir desta proporção as ações vão para uma coluna à direita e o campo fica à esquerda.
const WIDE_ASPECT: float = 1.2

var _mark: BrandMark
var _play: VButton
var _mode: ChoiceButton
var _level: Label
var _best: Label
var _xp: ProgressLine
var _gear: VIconButton
var _panel: Rect2


func on_pushed(_args: Dictionary = {}) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var colors := palette()
	_mark = BrandMark.new()
	add_child(_mark)
	_mark.setup(colors, display_font(), TITLE_DP, tr("menu_titulo"))
	_level = _label(colors.text_main, HORIZONTAL_ALIGNMENT_LEFT)
	_best = _label(colors.text_muted, HORIZONTAL_ALIGNMENT_RIGHT)
	_xp = ProgressLine.new(colors, 4.0)
	add_child(_xp)
	_mode = ChoiceButton.new()
	_add_button(_mode, "ModeButton", VButton.Variant.SECONDARY, func() -> void: modes_requested.emit())
	_play = VButton.new()
	_add_button(_play, "PlayButton", VButton.Variant.PRIMARY, func() -> void: play_requested.emit())
	_play.add_theme_font_size_override("font_size", DesignUnits.to_int_units(PLAY_SIZE_DP))
	_play.text = tr("menu_play")
	_gear = VIconButton.new()
	_gear.name = "SettingsButton"
	_gear.setup(VGlyph.Kind.GEAR, tr("menu_settings"), colors)
	_gear.pressed.connect(func() -> void: settings_requested.emit())
	add_child(_gear)
	resized.connect(_arrange)
	_arrange()


## Modo escolhido, nível, quanto falta para o próximo e recorde no modo.
func show_progress(progress: PlayerProgress, mode_id: String) -> void:
	var glyph: VGlyph.Kind = ModeSelectScreen.GLYPHS.get(mode_id, VGlyph.Kind.FLAG)
	_mode.show_choice(glyph, tr("modo_%s" % mode_id), tr("menu_modo"))
	_level.text = tr("menu_nivel") % progress.level()
	_xp.fraction = progress.level_fraction(progress.xp())
	var best := progress.best_score(mode_id)
	_best.text = tr("menu_recorde") % LocaleFormat.integer(best) if best > 0 else ""


## Fração da tela coberta por marca (x), ações embaixo (y) e ações à direita (z). A câmera do
## fundo centra a partida no que sobra.
func covered() -> Vector3:
	if size.x <= 0.0 or size.y <= 0.0:
		return Vector3.ZERO
	if _is_wide():
		return Vector3(0.0, 0.0, _panel.size.x / size.x)
	return Vector3((_mark.position.y + _mark.size.y) / size.y, _panel.size.y / size.y, 0.0)


func _is_wide() -> bool:
	return size.x > size.y * WIDE_ASPECT


func _arrange() -> void:
	var insets := SafeArea.insets(get_viewport()) if is_inside_tree() else Vector4.ZERO
	var side := DesignUnits.to_units(SIDE_MARGIN_DP)
	var wide := _is_wide()
	var width := minf(size.x - side * 2.0, DesignUnits.to_units(MAX_WIDTH_DP))
	if wide:
		width = minf(width, size.x * 0.40)
	var left := size.x - insets.z - side - width if wide else (size.x - width) * 0.5
	var bottom := size.y - insets.w - DesignUnits.to_units(BOTTOM_DP)
	var top := _arrange_actions(left, bottom, width)
	_panel = Rect2(left - side, 0.0, size.x - left + side, size.y) if wide else Rect2(0.0, top - side, size.x, size.y - top + side)
	_arrange_mark(insets, wide)
	var gear_side := _gear.custom_minimum_size.x
	var corner := DesignUnits.to_units(10.0)
	_gear.position = Vector2(size.x - insets.z - gear_side - corner, insets.y + corner)
	_gear.size = _gear.custom_minimum_size
	queue_redraw()


func _arrange_mark(insets: Vector4, wide: bool) -> void:
	var height := _mark.custom_minimum_size.y
	if wide:
		_mark.position = Vector2(0.0, insets.y + DesignUnits.to_units(40.0))
		_mark.size = Vector2(_panel.position.x, height)
		return
	_mark.position = Vector2(0.0, insets.y + minf(DesignUnits.to_units(TITLE_TOP_DP), size.y * 0.10))
	_mark.size = Vector2(size.x, height)


## Empilha de baixo para cima e devolve o topo do bloco.
func _arrange_actions(left: float, bottom: float, width: float) -> float:
	var gap := DesignUnits.to_units(GAP_DP)
	var y := _place(_play, left, bottom, width, DesignUnits.to_units(PLAY_HEIGHT_DP)) - gap
	y = _place(_mode, left, y, width, DesignUnits.to_units(MODE_HEIGHT_DP)) - gap * 1.6
	y = _place(_xp, left, y, width, _xp.custom_minimum_size.y) - gap * 0.6
	_place(_level, left, y, width, DesignUnits.to_units(STATUS_DP * 1.4))
	return _place(_best, left, y, width, DesignUnits.to_units(STATUS_DP * 1.4))


## Encosta o controle em `bottom` e devolve o topo dele.
func _place(control: Control, left: float, bottom: float, width: float, height: float) -> float:
	control.position = Vector2(left, bottom - height)
	control.size = Vector2(width, height)
	return bottom - height


## Painel chapado atrás das ações: o campo continua vivo ao lado e não disputa com elas.
func _draw() -> void:
	var colors := palette()
	draw_rect(_panel, colors.tint(colors.background, PANEL_ALPHA))
	var line := DesignUnits.to_units(1.0)
	var edge := Rect2(_panel.position, Vector2(line, _panel.size.y)) if _is_wide() else Rect2(_panel.position, Vector2(_panel.size.x, line))
	draw_rect(edge, colors.tint(colors.text_main, 0.12))


func _label(color: Color, alignment: HorizontalAlignment) -> Label:
	var label := Label.new()
	label.horizontal_alignment = alignment
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", tabular_font())
	label.add_theme_font_size_override("font_size", DesignUnits.to_int_units(STATUS_DP))
	label.add_theme_color_override("font_color", color)
	add_child(label)
	return label


func _add_button(button: VButton, node_name: String, variant: VButton.Variant, action: Callable) -> void:
	button.name = node_name
	button.variant = variant
	button.set_palette(palette())
	button.pressed.connect(action)
	add_child(button)
