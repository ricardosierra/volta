class_name ProgressLine
extends Control

## Barra de progresso fina, com o valor sempre escrito ao lado por quem a usa
## (docs/ui/design-system.md §2, VProgressBar).

var fraction: float = 0.0:
	set(value):
		fraction = clampf(value, 0.0, 1.0)
		queue_redraw()

var _palette: ThemePalette


func _init(palette: ThemePalette, height_dp: float = 6.0) -> void:
	_palette = palette
	custom_minimum_size.y = DesignUnits.to_units(height_dp)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), _palette.tint(_palette.text_main, 0.14))
	draw_rect(Rect2(Vector2.ZERO, Vector2(size.x * fraction, size.y)), _palette.primary)
