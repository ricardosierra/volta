class_name MenuPanel
extends Control

## Coluna central das telas de menu: véu sobre o que está atrás, largura máxima de telefone
## (em tablet e paisagem os botões não esticam pela tela) e rolagem quando não cabe.

const MAX_WIDTH_DP: float = 420.0
const SIDE_DP: float = 24.0

var column: VBoxContainer

var _scroll: ScrollContainer
var _veil: ColorRect
var _anchor_bottom: bool = false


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
	resized.connect(_arrange)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_arrange()


func _arrange() -> void:
	var insets := SafeArea.insets(get_viewport()) if is_inside_tree() else Vector4.ZERO
	var side := DesignUnits.to_units(SIDE_DP)
	var width := minf(size.x - side * 2.0 - insets.x - insets.z, DesignUnits.to_units(MAX_WIDTH_DP))
	_scroll.position = Vector2((size.x - width) * 0.5, insets.y + side)
	_scroll.size = Vector2(width, size.y - insets.y - insets.w - side * 2.0)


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


func button(node_name: String, text: String, variant: VButton.Variant, palette: ThemePalette, height_dp: float = 60.0, size_dp: float = 18.0) -> VButton:
	var node := VButton.new()
	node.name = node_name
	node.text = text
	node.variant = variant
	node.set_palette(palette)
	node.custom_minimum_size.y = DesignUnits.to_units(height_dp)
	node.add_theme_font_size_override("font_size", DesignUnits.to_int_units(size_dp))
	column.add_child(node)
	return node


func gap(dp: float) -> void:
	var node := Control.new()
	node.custom_minimum_size.y = DesignUnits.to_units(dp)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(node)
