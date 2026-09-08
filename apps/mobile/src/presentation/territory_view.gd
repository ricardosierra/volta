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

## Cor por dono. O índice é o runner_id; donos além disto reusam a paleta ciclicamente.
## Daltonismo: as cores dos rivais diferem em matiz E em luminosidade, não só em matiz
## (regra de assets do Jogos/CLAUDE.md).
const OWNER_COLORS: Array[Color] = [
	Color("2dd4bf"),  # jogador — ciano, o mesmo da moldura do HUD
	Color("f472b6"),  # rosa claro
	Color("fbbf24"),  # âmbar
	Color("a78bfa"),  # violeta
]

## Opacidade do território pintado. Alta o bastante para ler de relance, baixa o bastante
## para a grade da ArenaView continuar visível por baixo e dar noção de distância.
const FILL_ALPHA: float = 0.55

var grid: TerritoryGrid

var _texture: ImageTexture
var _image: Image
var _rect: Rect2


func setup(territory_grid: TerritoryGrid, arena_limits: Rect2) -> void:
	grid = territory_grid
	_rect = arena_limits
	# Acima da ArenaView (-100), abaixo das RunnerView (padrão 0).
	z_index = -50
	# A textura tem 1 pixel por célula e é esticada até o tamanho da arena. Sem filtro
	# nearest o esticamento interpola e a borda do território sai borrada — num jogo de
	# grade a fronteira precisa ser dura, é ela que o jogador lê para decidir a rota.
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if not grid:
		return
	_image = Image.create(grid.width, grid.height, false, Image.FORMAT_RGBA8)
	_image.fill(Color(0.0, 0.0, 0.0, 0.0))
	_texture = ImageTexture.create_from_image(_image)
	refresh()


## Redesenha a textura inteira a partir da grade. Chamado só quando um Seal muda a grade
## (sinal `territory_changed`), nunca por quadro.
func refresh() -> void:
	if not grid or _image == null:
		return
	for y in range(grid.height):
		for x in range(grid.width):
			_image.set_pixel(x, y, _color_for(grid.owner_of(x, y)))
	_texture.update(_image)
	queue_redraw()


func _color_for(owner_id: int) -> Color:
	if owner_id == TerritoryGrid.NEUTRAL_OWNER or owner_id == TerritoryGrid.BLOCKED:
		return Color(0.0, 0.0, 0.0, 0.0)
	var base := OWNER_COLORS[owner_id % OWNER_COLORS.size()]
	return Color(base.r, base.g, base.b, FILL_ALPHA)


func _draw() -> void:
	if _texture == null:
		return
	draw_texture_rect(_texture, _rect, false)
