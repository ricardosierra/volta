class_name ArenaView
extends Node2D

## Desenha o chão e a borda da Arena em coordenadas de MUNDO, sob os Runners.
##
## Sem isto a partida rodava sobre o cinza padrão do Godot: o Runner se movia, a câmera o
## seguia, e na tela nada mudava — não havia referência estática para o olho perceber
## movimento. "Câmera que ninguém percebe" (meta da Fase 2) não é verificável sem isso.
##
## Lê `Arena` (simulação) e nada mais; a simulação continua sem saber que esta classe existe.
## O território capturado NÃO é desenhado aqui — é da Fase 3 (TER-*), com render de custo
## constante em 1 draw call. Aqui é só o campo vazio.

## Espaçamento da grade em células. 8 dá uma malha legível sem virar textura de ruído nas
## 42 células que a câmera enquadra.
const GRID_STEP_CELLS: int = 8
const BACKGROUND_SHADER_PATH: String = "res://assets/shaders/field_background.gdshader"

## Opacidade da malha. A grade existe para o olho perceber movimento, não para competir com
## o Runner: fica na borda do visível e a linha maior a cada 4 dá a referência de escala.
const GRID_ALPHA: float = 0.16
const MAJOR_GRID_ALPHA: float = 0.24
const BORDER_ALPHA: float = 0.85
const MARK_ALPHA: float = 0.18
const CENTER_DOT_ALPHA: float = 0.12
const CENTER_RING_ALPHA: float = 0.10
const CENTER_HALO_ALPHA: float = 0.06

var arena: Arena
var _palette: ThemePalette
var _background: ColorRect
var _background_material: ShaderMaterial
var _elapsed: float = 0.0


func setup(game_arena: Arena, palette: ThemePalette = null) -> void:
	arena = game_arena
	_palette = palette
	# Fica atrás de qualquer RunnerView, que são irmãos adicionados depois.
	z_index = -100
	_build_background()
	queue_redraw()


func _build_background() -> void:
	if not arena:
		return

	_background = ColorRect.new()
	_background.position = arena.limits.position
	_background.size = arena.limits.size
	_background.color = Color.WHITE
	_background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_background.z_index = -1
	_background_material = ShaderMaterial.new()
	_background_material.shader = load(BACKGROUND_SHADER_PATH) as Shader
	var colors := _colors()
	_background_material.set_shader_parameter("bg_color", colors.background)
	_background_material.set_shader_parameter("grid_color", colors.tint(colors.primary, GRID_ALPHA))
	_background_material.set_shader_parameter("grid_scale", Vector2(32.0, 32.0))
	_background.material = _background_material
	add_child(_background)


func _process(delta: float) -> void:
	_elapsed += delta
	if _background_material:
		_background_material.set_shader_parameter("time", _elapsed)


func _draw() -> void:
	if not arena:
		return

	var limits := arena.limits
	_draw_grid(limits)
	_draw_field_marks(limits)
	var colors := _colors()
	draw_rect(limits, colors.tint(colors.primary, BORDER_ALPHA), false, 6.0)


func _draw_grid(limits: Rect2) -> void:
	if not arena.definition:
		return
	var step := arena.definition.cell_size * float(GRID_STEP_CELLS)
	if step <= 0.0:
		return

	var colors := _colors()
	var line_color := colors.tint(colors.primary, GRID_ALPHA)
	var major_line_color := colors.tint(colors.primary, MAJOR_GRID_ALPHA)
	var x := limits.position.x + step
	var column := 1
	while x < limits.end.x:
		var color := major_line_color if column % 4 == 0 else line_color
		var width := 2.0 if column % 4 == 0 else 1.0
		draw_line(Vector2(x, limits.position.y), Vector2(x, limits.end.y), color, width)
		x += step
		column += 1

	var y := limits.position.y + step
	var row := 1
	while y < limits.end.y:
		var color := major_line_color if row % 4 == 0 else line_color
		var width := 2.0 if row % 4 == 0 else 1.0
		draw_line(Vector2(limits.position.x, y), Vector2(limits.end.x, y), color, width)
		y += step
		row += 1


func _draw_field_marks(limits: Rect2) -> void:
	var colors := _colors()
	var corner_size := minf(180.0, minf(limits.size.x, limits.size.y) * 0.12)
	var mark_color := colors.tint(colors.primary, MARK_ALPHA)
	var center := limits.get_center()

	draw_circle(center, 18.0, colors.tint(colors.primary, CENTER_DOT_ALPHA))
	draw_arc(center, 54.0, 0.0, TAU, 48, colors.tint(colors.primary, CENTER_RING_ALPHA), 2.0)
	draw_arc(center, 100.0, 0.0, TAU, 64, colors.tint(colors.primary, CENTER_HALO_ALPHA), 2.0)
	_draw_corner_mark(Vector2(limits.position.x, limits.position.y), corner_size, mark_color, 1, 1)
	_draw_corner_mark(Vector2(limits.end.x, limits.position.y), corner_size, mark_color, -1, 1)
	_draw_corner_mark(Vector2(limits.position.x, limits.end.y), corner_size, mark_color, 1, -1)
	_draw_corner_mark(Vector2(limits.end.x, limits.end.y), corner_size, mark_color, -1, -1)


func _draw_corner_mark(origin: Vector2, length: float, color: Color, x_sign: int, y_sign: int) -> void:
	draw_line(origin, origin + Vector2(length * x_sign, 0.0), color, 3.0)
	draw_line(origin, origin + Vector2(0.0, length * y_sign), color, 3.0)


## Os papéis de cor do tema. Sem injeção — num teste que instancia a view sozinha — cai no
## ThemePalette padrão, cujos valores são os mesmos de neon.tres.
func _colors() -> ThemePalette:
	if _palette == null:
		_palette = ThemePalette.new()
	return _palette
