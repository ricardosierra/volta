class_name Screen
extends Control

## Base de toda tela. A paleta chega por injeção da ScreenStack, nunca por singleton
## (docs/ui/design-system.md §1, ADR-0009): a tela pede **papéis** de cor, nunca hex.

signal back_requested
signal exit_requested

var _theme: ThemeService
var _fallback_palette: ThemePalette


## Chamado pela ScreenStack antes de on_pushed(), porque é on_pushed() que monta a UI.
func set_theme_service(service: ThemeService) -> void:
	_theme = service


## Os papéis de cor da tela. Fora da árvore montada — num teste unitário que instancia a
## tela sozinha — cai num ThemePalette padrão, cujos valores são os mesmos de neon.tres.
## Devolver null aqui trocaria um defeito de cor por um crash.
func palette() -> ThemePalette:
	if _theme != null:
		return _theme.palette()
	if _fallback_palette == null:
		_fallback_palette = ThemePalette.new()
	return _fallback_palette


## Fonte dos números: figuras de largura fixa (docs/ui/hud.md, regra 1).
func tabular_font() -> Font:
	return _fonts().tabular_font()


## Peso 800, para título e aviso.
func display_font() -> Font:
	return _fonts().display_font()


func _fonts() -> ThemeService:
	if _theme == null:
		_theme = ThemeService.new()
		_theme.load_theme()
	return _theme


func on_pushed(args: Dictionary = {}) -> void:
	pass

func on_popped() -> void:
	pass

func on_focus_gained() -> void:
	pass

func on_focus_lost() -> void:
	pass

func handle_back_button() -> bool:
	return false # Return true if handled internally
