class_name TerritoryView
extends Node2D

## Desenha o território capturado em **1 draw call**, com custo constante: capturar 20 % do
## mapa custa o mesmo que capturar 1 % (critério 5 da Fase 3 no ROADMAP).
##
## A grade vira uma `Image` de 1 pixel por célula, virada em `ImageTexture` e esticada sobre
## a arena com um único `draw_texture_rect`. Desenhar `draw_rect` por célula seria O(células
## capturadas) por quadro e derrubaria o orçamento de render — 128×128 são 16 384 chamadas.
##
## Lê `TerritoryGrid` e nada mais escreve nela. A simulação não sabe que esta classe existe:
## quem avisa é o sinal `territory_changed` do MatchDirector, ligado pelo composition root.

## A cor por dono vem de `ThemePalette.player_colors` — o MESMO papel que pinta o Runner, o
## Arc que ele desenha e a moldura da HUD. Enquanto esta lista era local, o jogador aparecia
## em quatro tons diferentes na mesma tela.
##
## Daltonismo: matiz não basta. Quem separa os rivais é a **forma** do núcleo
## (`RunnerMark.for_runner`); a cor é reforço, nunca a única pista.

## Opacidade do território pintado. Alta o bastante para ler de relance, baixa o bastante
## para a grade da ArenaView continuar visível por baixo e dar noção de distância.
const FILL_ALPHA: float = 0.55
const TERRITORY_SHADER_PATH: String = "res://assets/shaders/territory.gdshader"

var grid: TerritoryGrid

var _palette: ThemePalette
var _texture: ImageTexture
var _image: Image
var _palette_texture: ImageTexture
var _material: ShaderMaterial
var _rect: Rect2
var _elapsed: float = 0.0


func setup(territory_grid: TerritoryGrid, arena_limits: Rect2, palette: ThemePalette = null) -> void:
	grid = territory_grid
	_rect = arena_limits
	_palette = palette
	# Acima da ArenaView (-100), abaixo das RunnerView (padrão 0).
	z_index = -50
	# A textura tem 1 pixel por célula e é esticada até o tamanho da arena. Sem filtro
	# nearest o esticamento interpola e a borda do território sai borrada — num jogo de
	# grade a fronteira precisa ser dura, é ela que o jogador lê para decidir a rota.
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if not grid:
		return
	_image = Image.create(grid.width, grid.height, false, Image.FORMAT_RGBA8)
	# color-data: índice de dono codificado no canal vermelho, não uma cor de tela.
	_image.fill(Color(0.0, 0.0, 0.0, 1.0))
	_texture = ImageTexture.create_from_image(_image)
	_palette_texture = _create_palette_texture()
	_material = ShaderMaterial.new()
	_material.shader = load(TERRITORY_SHADER_PATH) as Shader
	_material.set_shader_parameter("indexed_texture", _texture)
	_material.set_shader_parameter("palette", _palette_texture)
	_material.set_shader_parameter("palette_size", float(_owner_count()))
	_material.set_shader_parameter("grid_size", Vector2(grid.width, grid.height))
	_material.set_shader_parameter("fill_alpha", FILL_ALPHA)
	material = _material
	refresh()


func _create_palette_texture() -> ImageTexture:
	var colors := _colors()
	var count := _owner_count()
	var palette_image := Image.create(count, 1, false, Image.FORMAT_RGBA8)
	for index in range(count):
		palette_image.set_pixel(index, 0, colors.player_color(index))
	return ImageTexture.create_from_image(palette_image)


func _owner_count() -> int:
	var colors := _colors()
	return maxi(1, colors.player_colors.size())


## Os papéis de cor do tema. Sem injeção — num teste que instancia a view sozinha — cai no
## ThemePalette padrão, cujos valores são os mesmos de neon.tres.
func _colors() -> ThemePalette:
	if _palette == null:
		_palette = ThemePalette.new()
	return _palette


func _process(delta: float) -> void:
	_elapsed += delta
	if _material:
		_material.set_shader_parameter("time", _elapsed)


## Redesenha a textura inteira a partir da grade. Chamado só quando um Seal muda a grade
## (sinal `territory_changed`), nunca por quadro.
func refresh() -> void:
	if not grid or _image == null:
		return
	for y in range(grid.height):
		for x in range(grid.width):
			_image.set_pixel(x, y, _index_for(grid.owner_of(x, y)))
	_texture.update(_image)
	queue_redraw()


## color-data: o retorno não é cor de tela — é o índice do dono codificado no canal
## vermelho, que o shader usa para amostrar a textura de paleta. 0 = neutro, 255 = bloqueado.
func _index_for(owner_id: int) -> Color:
	if owner_id == TerritoryGrid.NEUTRAL_OWNER:
		return Color(0.0, 0.0, 0.0, 1.0)  # color-data: índice 0 = neutro
	if owner_id == TerritoryGrid.BLOCKED:
		return Color(1.0, 0.0, 0.0, 1.0)  # color-data: índice 255 = bloqueado
	var encoded := float((owner_id % _owner_count()) + 1) / 255.0
	return Color(encoded, 0.0, 0.0, 1.0)


func _draw() -> void:
	if _texture == null:
		return
	draw_texture_rect(_texture, _rect, false)
