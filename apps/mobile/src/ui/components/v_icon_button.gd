class_name VIconButton
extends Button

## Botão só de ícone (docs/ui/design-system.md §2): alvo mínimo de 48 dp e nome acessível.

const MIN_SIDE_DP: float = 48.0
const GLYPH_FRACTION: float = 0.46

var glyph: VGlyph.Kind = VGlyph.Kind.NONE:
	set(value):
		glyph = value
		queue_redraw()

var _palette: ThemePalette


func setup(kind: VGlyph.Kind, label: String, palette: ThemePalette, side_dp: float = MIN_SIDE_DP) -> void:
	glyph = kind
	_palette = palette
	tooltip_text = label
	accessibility_name = label
	focus_mode = Control.FOCUS_NONE
	var side := DesignUnits.to_units(maxf(side_dp, MIN_SIDE_DP))
	custom_minimum_size = Vector2(side, side)
	add_theme_stylebox_override("normal", StyleKit.empty())
	add_theme_stylebox_override("hover", StyleKit.empty())
	add_theme_stylebox_override("focus", StyleKit.empty())
	add_theme_stylebox_override("pressed", StyleKit.flat(palette, palette.tint(palette.text_main, 0.12), palette.radius_md))


func _pressed() -> void:
	UiFeedback.tap()


func _draw() -> void:
	var color := _palette.text_main if _palette else Color.WHITE
	VGlyph.draw_glyph(self, glyph, size * 0.5, minf(size.x, size.y) * GLYPH_FRACTION * 0.5, color)
