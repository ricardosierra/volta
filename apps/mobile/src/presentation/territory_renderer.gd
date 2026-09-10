class_name TerritoryRenderer
extends Node2D

## Opacidade dos retângulos de arena. Bloco é obstáculo (papel `raised`), perigo é morte
## (papel `danger`) — cor semântica, nunca hex.
const BLOCK_ALPHA: float = 0.8
const HAZARD_ALPHA: float = 0.5

var arena: ArenaDefinition
var _palette: ThemePalette

func set_arena(a: ArenaDefinition) -> void:
	arena = a
	queue_redraw()


func set_palette(palette: ThemePalette) -> void:
	_palette = palette
	queue_redraw()

func _draw() -> void:
	if not arena:
		return
		
	var colors := _colors()

	# Draw blocks
	for r in arena.blocked_rects:
		draw_rect(r, colors.tint(colors.raised, BLOCK_ALPHA))

	# Draw hazards
	for r in arena.hazard_rects:
		draw_rect(r, colors.tint(colors.danger, HAZARD_ALPHA))


## Os papéis de cor do tema. Sem injeção cai no ThemePalette padrão, cujos valores são os
## mesmos de neon.tres.
func _colors() -> ThemePalette:
	if _palette == null:
		_palette = ThemePalette.new()
	return _palette
