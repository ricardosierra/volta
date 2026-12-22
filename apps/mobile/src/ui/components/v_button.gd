class_name VButton
extends Button

## O botão do design system (docs/ui/design-system.md §2): altura mínima de 60 dp, três
## variantes e estado que se lê na **caixa**, não na cor do rótulo.
##
## Era um esqueleto — "Theme overrides would be applied here from ThemeService" — e por isso
## todo botão do jogo saía com o cinza padrão do Godot, ou com um StyleBox de hex montado à
## mão em cada tela. Agora a caixa sai do `StyleKit`, que só conhece papéis.

enum Variant {
	PRIMARY,  ## ação principal da tela; o maior alvo, preenchido com o acento
	SECONDARY,  ## ação de apoio; superfície com borda discreta
	GHOST,  ## ação terciária; sem caixa até o toque
}

const MIN_HEIGHT_DP: float = 60.0

## Respiro interno, em dp.
const PAD_X_DP: float = 12.0
const PAD_Y_DP: float = 8.0

const PRESSED_DARKEN: float = 0.22
const PRESSED_SCALE: float = 0.97
const PRESS_SEC: float = 0.06
const RELEASE_SEC: float = 0.12

var variant: Variant = Variant.SECONDARY:
	set(value):
		variant = value
		_apply_style()

var _palette: ThemePalette


## Injetado por quem monta a tela. Aplicar na hora, e não só em _ready(), mantém um botão
## fora da árvore (um teste, um preview) com a mesma aparência do botão em jogo.
func set_palette(palette: ThemePalette) -> void:
	_palette = palette
	_apply_style()


func _ready() -> void:
	custom_minimum_size = Vector2(
		custom_minimum_size.x,
		maxf(custom_minimum_size.y, DesignUnits.to_units(MIN_HEIGHT_DP))
	)
	_apply_style()
	button_down.connect(_squeeze.bind(PRESSED_SCALE, PRESS_SEC))
	button_up.connect(_squeeze.bind(1.0, RELEASE_SEC))


## O botão cede sob o dedo: responde antes de a ação acontecer.
func _squeeze(amount: float, duration: float) -> void:
	pivot_offset = size * 0.5
	create_tween().tween_property(self, "scale", Vector2.ONE * amount, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


## Toque de UI: som curto e pulso mínimo, iguais em todo botão do jogo.
func _pressed() -> void:
	UiFeedback.tap()


func _apply_style() -> void:
	var colors := _colors()
	var radius: int = colors.radius_sm

	match variant:
		Variant.PRIMARY:
			_apply_primary(colors, radius)
		Variant.GHOST:
			_apply_ghost(colors, radius)
		_:
			_apply_secondary(colors, radius)

	add_theme_color_override("font_disabled_color", colors.tint(colors.text_muted, 0.5))
	add_theme_stylebox_override(
		"disabled", _pad(colors, StyleKit.flat(colors, colors.tint(colors.surface, 0.5), radius)))
	# O anel de foco padrão do Godot é um contorno branco de 1 px, que num tema escuro lê
	# como borda de erro. O foco aqui é o mesmo halo de elevação do resto do jogo.
	add_theme_stylebox_override(
		"focus", _pad(colors, StyleKit.outline(colors, colors.tint(colors.primary, 0.55), radius)))


## O acento preenchido: o único botão da tela que se lê de longe.
func _apply_primary(colors: ThemePalette, radius: int) -> void:
	# `font_focus_color` é um estado à parte no tema do Godot e cai no branco padrão se
	# ninguém o define. Num botão preenchido com o acento isso dá branco sobre ciano —
	# 1,9:1, ilegível — e aparece justo no botão que recebe foco na entrada da tela.
	for role in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		add_theme_color_override(role, colors.text_inverse)
	add_theme_stylebox_override(
		"normal", _pad(colors, StyleKit.flat(colors, colors.primary, radius)))
	add_theme_stylebox_override(
		"hover", _pad(colors, StyleKit.flat(colors, colors.primary, radius)))
	add_theme_stylebox_override(
		"pressed", _pad(colors, StyleKit.flat(colors, colors.primary.darkened(PRESSED_DARKEN), radius)))


## Apoio: superfície com borda discreta. O rótulo não muda de cor entre estados — é assim
## que um estado escapa do contraste mínimo sem ninguém perceber. Quem muda é a caixa.
func _apply_secondary(colors: ThemePalette, radius: int) -> void:
	for role in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		add_theme_color_override(role, colors.text_main)
	add_theme_stylebox_override("normal", _pad(colors, StyleKit.surface(colors, radius)))
	add_theme_stylebox_override(
		"hover", _pad(colors, StyleKit.raised(colors, colors.primary, radius)))
	add_theme_stylebox_override(
		"pressed", _pad(colors, StyleKit.raised(colors, colors.primary, radius)))


## Terciário: sem caixa até o toque.
func _apply_ghost(colors: ThemePalette, radius: int) -> void:
	add_theme_color_override("font_color", colors.text_muted)
	for role in ["font_hover_color", "font_pressed_color", "font_focus_color"]:
		add_theme_color_override(role, colors.text_main)
	add_theme_stylebox_override("normal", StyleKit.empty())
	add_theme_stylebox_override(
		"hover", _pad(colors, StyleKit.outline(colors, colors.tint(colors.text_main, 0.14), radius)))
	add_theme_stylebox_override(
		"pressed", _pad(colors, StyleKit.raised(colors, colors.primary, radius)))


func _pad(colors: ThemePalette, box: StyleBoxFlat) -> StyleBoxFlat:
	var pad_x := float(colors.space_units(int(PAD_X_DP)))
	var pad_y := float(colors.space_units(int(PAD_Y_DP)))
	box.content_margin_left = pad_x
	box.content_margin_right = pad_x
	box.content_margin_top = pad_y
	box.content_margin_bottom = pad_y
	return box


## Os papéis de cor do tema. Sem injeção cai no ThemePalette padrão, cujos valores são os
## mesmos de neon.tres.
func _colors() -> ThemePalette:
	if _palette == null:
		_palette = ThemePalette.new()
	return _palette
