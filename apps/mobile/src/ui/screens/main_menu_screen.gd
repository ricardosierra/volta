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
const TITLE_DP: float = 64.0
const TITLE_TOP_DP: float = 76.0
const PLAY_HEIGHT_DP: float = 84.0
const PLAY_SIZE_DP: float = 28.0
const MODE_HEIGHT_DP: float = 56.0
const BOTTOM_DP: float = 36.0
const GAP_DP: float = 12.0
const FOOTER_ALPHA: float = 0.80

var _title: Label
var _play: VButton
var _mode: VButton
var _status: Label
var _gear: VIconButton
var _footer_top: float = 0.0


func on_pushed(_args: Dictionary = {}) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var colors := palette()
	_title = _label(tr("menu_titulo"), TITLE_DP, colors.text_main, display_font())
	_title.add_theme_color_override("font_outline_color", colors.background)
	_title.add_theme_constant_override("outline_size", DesignUnits.to_int_units(8.0))
	_status = _label("", 14.0, colors.text_main, tabular_font())
	_mode = _button("ModeButton", VButton.Variant.SECONDARY, 17.0, func() -> void: modes_requested.emit())
	_play = _button("PlayButton", VButton.Variant.PRIMARY, PLAY_SIZE_DP, func() -> void: play_requested.emit())
	_play.text = tr("menu_play")
	_gear = VIconButton.new()
	_gear.name = "SettingsButton"
	_gear.setup(VGlyph.Kind.GEAR, tr("menu_settings"), colors)
	_gear.pressed.connect(func() -> void: settings_requested.emit())
	add_child(_gear)
	resized.connect(_arrange)
	_arrange()


## Modo escolhido, nível e recorde nele.
func show_progress(progress: PlayerProgress, mode_id: String) -> void:
	_mode.text = tr("menu_modo") % tr("modo_%s" % mode_id)
	var best := progress.best_score(mode_id)
	var line := tr("menu_nivel") % progress.level()
	if best > 0:
		line += "   " + tr("menu_recorde") % LocaleFormat.integer(best)
	_status.text = line


func _arrange() -> void:
	var insets := SafeArea.insets(get_viewport()) if is_inside_tree() else Vector4.ZERO
	var side := DesignUnits.to_units(SIDE_MARGIN_DP)
	var width := minf(size.x - side * 2.0, DesignUnits.to_units(MAX_WIDTH_DP))
	var left := (size.x - width) * 0.5
	var gap := DesignUnits.to_units(GAP_DP)
	_title.position = Vector2(left, insets.y + minf(DesignUnits.to_units(TITLE_TOP_DP), size.y * 0.08))
	_title.size = Vector2(width, DesignUnits.to_units(TITLE_DP * 1.2))
	var gear_side := _gear.custom_minimum_size.x
	_gear.position = Vector2(size.x - insets.z - gear_side - DesignUnits.to_units(10.0), insets.y + DesignUnits.to_units(10.0))
	_gear.size = _gear.custom_minimum_size
	var y := size.y - insets.w - DesignUnits.to_units(BOTTOM_DP)
	y = _place(_play, left, y, width, DesignUnits.to_units(PLAY_HEIGHT_DP)) - gap
	y = _place(_mode, left, y, width, DesignUnits.to_units(MODE_HEIGHT_DP)) - gap
	y = _place(_status, left, y, width, DesignUnits.to_units(22.0))
	_footer_top = y - gap
	queue_redraw()


## Encosta o controle em `bottom` e devolve o topo dele.
func _place(control: Control, left: float, bottom: float, width: float, height: float) -> float:
	control.position = Vector2(left, bottom - height)
	control.size = Vector2(width, height)
	return bottom - height


## Faixa chapada atrás das ações: o campo continua vivo em cima e não disputa com elas.
func _draw() -> void:
	draw_rect(Rect2(0.0, _footer_top, size.x, size.y - _footer_top), palette().tint(palette().background, FOOTER_ALPHA))


func _label(text: String, size_dp: float, color: Color, font: Font) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", DesignUnits.to_int_units(size_dp))
	label.add_theme_color_override("font_color", color)
	add_child(label)
	return label


func _button(node_name: String, variant: VButton.Variant, size_dp: float, action: Callable) -> VButton:
	var button := VButton.new()
	button.name = node_name
	button.variant = variant
	button.set_palette(palette())
	button.add_theme_font_size_override("font_size", DesignUnits.to_int_units(size_dp))
	button.pressed.connect(action)
	add_child(button)
	return button
