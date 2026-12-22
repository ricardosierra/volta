class_name MatchHudBuilder
extends RefCounted

## Fábrica de rótulo e botão no padrão do design system. A HUD da partida mora em `ui/hud/`
## (MatchHud); daqui saem só as peças que outras telas reaproveitam.
##
## Toda cor daqui vem de `ThemePalette` (papéis) e todo StyleBox sai do `StyleKit`, que é a
## fábrica do design system. A paleta é sempre um parâmetro: esta é uma fábrica estática, e
## uma fábrica estática que resolve o próprio tema vira singleton disfarçado.

## Opacidade da sombra de texto sobre o campo. O texto da HUD flutua sobre a partida; sem
## sombra ele some quando o Runner passa por baixo.
const SHADOW_ALPHA_SOFT: float = 0.55
## 48 dp, o alvo de toque mínimo, em unidades da viewport.
const MIN_TOUCH_TARGET_HEIGHT: float = 136.0

## Os papéis de cor do tema. Sem injeção — num teste que chama a fábrica direto — cai no
## ThemePalette padrão, cujos valores são os mesmos de neon.tres.
static func _colors(palette: ThemePalette) -> ThemePalette:
	if palette != null:
		return palette
	return ThemePalette.new()


static func make_hud_label(text: String, alignment: HorizontalAlignment, font_size: int, palette: ThemePalette = null) -> Label:
	var colors := _colors(palette)
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", colors.text_main)
	label.add_theme_color_override(
		"font_shadow_color", colors.tint(colors.background, SHADOW_ALPHA_SOFT))
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 2)
	label.horizontal_alignment = alignment
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


## Botão de ação de apoio da HUD. A caixa e os estados vêm do próprio `VButton`, que é o
## componente do design system — esta fábrica só decide texto, tamanho de alvo e corpo.
static func make_button(text: String, minimum_size: Vector2, font_size: int, palette: ThemePalette = null) -> VButton:
	var button := VButton.new()
	button.text = text
	var touch_size := minimum_size
	touch_size.y = maxf(touch_size.y, MIN_TOUCH_TARGET_HEIGHT)
	button.custom_minimum_size = touch_size
	button.add_theme_font_size_override("font_size", font_size)
	button.variant = VButton.Variant.SECONDARY
	button.set_palette(_colors(palette))
	return button
