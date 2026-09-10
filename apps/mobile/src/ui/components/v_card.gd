class_name VCard
extends PanelContainer

## O cartão do design system (docs/ui/design-system.md §2): `bg.surface`, raio `md`, padding
## `md`. Era um esqueleto que não pintava nada — um PanelContainer nu com o painel padrão do
## Godot por cima do campo.

var _palette: ThemePalette


## Injetado por quem monta a tela. Aplicar na hora, e não só em _ready(), mantém um cartão
## fora da árvore com a mesma aparência do cartão em jogo.
func set_palette(palette: ThemePalette) -> void:
	_palette = palette
	_apply_style()


func _ready() -> void:
	_apply_style()


func _apply_style() -> void:
	var colors := _colors()
	var box := StyleKit.surface(colors, colors.radius_md)
	var pad := float(colors.space_units(colors.space_md))
	box.content_margin_left = pad
	box.content_margin_right = pad
	box.content_margin_top = pad
	box.content_margin_bottom = pad
	add_theme_stylebox_override("panel", box)


## Os papéis de cor do tema. Sem injeção cai no ThemePalette padrão, cujos valores são os
## mesmos de neon.tres.
func _colors() -> ThemePalette:
	if _palette == null:
		_palette = ThemePalette.new()
	return _palette
