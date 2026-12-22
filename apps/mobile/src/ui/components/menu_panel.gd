class_name MenuPanel
extends Control

## Coluna central das telas de menu: véu sobre o que está atrás, largura máxima de telefone
## (em tablet e paisagem os botões não esticam pela tela) e rolagem quando não cabe.
##
## O que vai em `footer` fica sempre à vista: embaixo com o aparelho em pé, numa coluna à
## direita com ele deitado. Sair e continuar nunca dependem de rolar.

signal layout_changed(wide: bool)

const MAX_WIDTH_DP: float = 420.0
const SIDE_DP: float = 24.0
const WIDE_ASPECT: float = 1.2
const WIDE_COLUMN_DP: float = 520.0
const WIDE_FOOTER_DP: float = 260.0
const WIDE_GAP_DP: float = 32.0

var column: VBoxContainer
var footer: VBoxContainer
## Largura da coluna de ações com o aparelho deitado.
var footer_width_dp: float = WIDE_FOOTER_DP:
	set(value):
		footer_width_dp = value
		_arrange()

var _scroll: ScrollContainer
var _veil: ColorRect
var _anchor_bottom: bool = false
var _wide: bool = false
var _more: ColorRect


## `veil` é a opacidade do fundo; `bottom` ancora a coluna embaixo (zona do polegar).
func _init(palette: ThemePalette, veil: float, separation_dp: float = 12.0, bottom: bool = false) -> void:
	_anchor_bottom = bottom
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_veil = ColorRect.new()
	_veil.color = palette.tint(palette.background, veil)
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_veil)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_scroll)
	column = VBoxContainer.new()
	column.add_theme_constant_override("separation", DesignUnits.to_int_units(separation_dp))
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.alignment = BoxContainer.ALIGNMENT_END if bottom else BoxContainer.ALIGNMENT_CENTER
	_scroll.add_child(column)
	footer = VBoxContainer.new()
	footer.add_theme_constant_override("separation", DesignUnits.to_int_units(separation_dp))
	footer.alignment = BoxContainer.ALIGNMENT_CENTER
	footer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	footer.minimum_size_changed.connect(_arrange)
	add_child(footer)
	_more = ColorRect.new()
	_more.color = palette.tint(palette.text_main, 0.22)
	_more.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_more)
	var bar := _scroll.get_v_scroll_bar()
	bar.changed.connect(_mark_more)
	bar.value_changed.connect(func(_value: float) -> void: _mark_more())
	resized.connect(_arrange)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_arrange()


## Um fio no pé da lista enquanto houver conteúdo abaixo dela.
func _mark_more() -> void:
	var bar := _scroll.get_v_scroll_bar()
	_more.visible = bar.value + bar.page < bar.max_value - 1.0
	_more.position = _scroll.position + Vector2(0.0, _scroll.size.y)
	_more.size = Vector2(_scroll.size.x, DesignUnits.to_units(1.0))


func is_wide() -> bool:
	return _wide


func _arrange() -> void:
	_place_columns()
	_mark_more()


func _place_columns() -> void:
	var insets := SafeArea.insets(get_viewport()) if is_inside_tree() else Vector4.ZERO
	var side := DesignUnits.to_units(SIDE_DP)
	var area := Rect2(insets.x + side, insets.y + side,
			size.x - side * 2.0 - insets.x - insets.z, size.y - side * 2.0 - insets.y - insets.w)
	var wide := size.x > size.y * WIDE_ASPECT
	if wide != _wide:
		_wide = wide
		layout_changed.emit(wide)
	if footer.get_child_count() == 0:
		_center(_scroll, area, DesignUnits.to_units(MAX_WIDTH_DP))
	elif wide:
		_arrange_wide(area)
	else:
		var height := footer.get_combined_minimum_size().y
		var width := minf(area.size.x, DesignUnits.to_units(MAX_WIDTH_DP))
		footer.position = Vector2(area.get_center().x - width * 0.5, area.end.y - height)
		footer.size = Vector2(width, height)
		_center(_scroll, Rect2(area.position, Vector2(area.size.x, area.size.y - height - side * 0.5)), width)


func _arrange_wide(area: Rect2) -> void:
	var gap := DesignUnits.to_units(WIDE_GAP_DP)
	var aside := DesignUnits.to_units(footer_width_dp)
	var main := minf(area.size.x - gap - aside, DesignUnits.to_units(WIDE_COLUMN_DP + WIDE_FOOTER_DP - footer_width_dp))
	var left := area.get_center().x - (main + gap + aside) * 0.5
	_scroll.position = Vector2(left, area.position.y)
	_scroll.size = Vector2(main, area.size.y)
	footer.position = Vector2(left + main + gap, area.position.y)
	footer.size = Vector2(aside, area.size.y)


func _center(control: Control, area: Rect2, max_width: float) -> void:
	var width := minf(area.size.x, max_width)
	control.position = Vector2(area.get_center().x - width * 0.5, area.position.y)
	control.size = Vector2(width, area.size.y)


func label(text: String, size_dp: float, color: Color, font: Font = null) -> Label:
	var node := Label.new()
	node.text = text
	node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	node.add_theme_font_size_override("font_size", DesignUnits.to_int_units(size_dp))
	node.add_theme_color_override("font_color", color)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if font:
		node.add_theme_font_override("font", font)
	column.add_child(node)
	return node


func button(node_name: String, text: String, variant: VButton.Variant, palette: ThemePalette, height_dp: float = 60.0, size_dp: float = 18.0, parent: Control = null) -> VButton:
	var node := VButton.new()
	node.name = node_name
	node.text = text
	node.variant = variant
	node.set_palette(palette)
	node.custom_minimum_size.y = DesignUnits.to_units(height_dp)
	node.add_theme_font_size_override("font_size", DesignUnits.to_int_units(size_dp))
	(parent if parent else column).add_child(node)
	return node


func gap(dp: float) -> void:
	var node := Control.new()
	node.custom_minimum_size.y = DesignUnits.to_units(dp)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(node)
