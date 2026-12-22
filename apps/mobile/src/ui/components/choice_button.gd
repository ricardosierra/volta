class_name ChoiceButton
extends VButton

## Botão que mostra a escolha atual e abre a lista: ícone, valor, rótulo à direita e seta.

const PIXELS_DP: float = 17.0
const CAPTION_DP: float = 13.0
const GLYPH_DP: float = 11.0
const INSET_DP: float = 18.0

var glyph: VGlyph.Kind = VGlyph.Kind.NONE
var value: String = ""
var caption: String = ""


func show_choice(kind: VGlyph.Kind, chosen: String, label: String) -> void:
	glyph = kind
	value = chosen
	caption = label
	accessibility_name = "%s: %s" % [label, chosen]
	queue_redraw()


func _draw() -> void:
	var colors := _colors()
	var font := get_theme_font("font")
	var inset := DesignUnits.to_units(INSET_DP)
	var middle := size.y * 0.5
	var radius := DesignUnits.to_units(GLYPH_DP)
	VGlyph.draw_glyph(self, glyph, Vector2(inset + radius, middle), radius, colors.primary)
	var pixels := DesignUnits.to_int_units(PIXELS_DP)
	draw_string(font, Vector2(inset * 1.8 + radius * 2.0, middle + pixels * 0.36), value,
			HORIZONTAL_ALIGNMENT_LEFT, size.x * 0.6, pixels, colors.text_main)
	var arrow := size.x - inset - radius * 0.4
	var half := radius * 0.5
	draw_polyline(PackedVector2Array([Vector2(arrow - half, middle - radius * 0.6), Vector2(arrow + half * 0.4, middle),
			Vector2(arrow - half, middle + radius * 0.6)]), colors.text_muted, DesignUnits.to_units(1.8), true)
	var small := DesignUnits.to_int_units(CAPTION_DP)
	var width := font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, small).x
	draw_string(font, Vector2(arrow - inset * 0.9 - width, middle + small * 0.36), caption,
			HORIZONTAL_ALIGNMENT_LEFT, -1, small, colors.text_muted)
