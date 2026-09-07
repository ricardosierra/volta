class_name GridSpace
extends RefCounted

## Única ponte mundo<->célula do projeto (TASKS.md TERR-002 DoD: "nenhuma outra classe faz
## conversão por conta própria"). cell_size é sempre injetado pelo chamador — vem de
## TerritoryBalance.tres (packages/shared/config/balance/territory.tres) quando o grid é
## montado para uma partida real, nunca um literal aqui (CLAUDE.md regra 4). Guarda width/
## height para poder recortar posições fora do Field na própria conversão (bounds clamping,
## TASKS.md TERR-002 passo 3).

var cell_size: float
var width: int
var height: int


func _init(size: float, grid_width: int, grid_height: int) -> void:
	cell_size = size
	width = grid_width
	height = grid_height


## floor() explícito, nunca int() truncado: a célula (0,0) cobre [0, cell_size) em ambos os
## eixos, então -0.001 pertence à célula -1, não à célula 0 — int() arredondaria para 0 e
## quebraria a fronteira exatamente na origem (TASKS.md TERR-002: "comportamento exato na
## fronteira entre células"). O resultado é recortado aos limites do grid: uma posição de
## mundo momentaneamente fora do Field (física, teleporte) nunca produz um índice inválido.
func world_to_cell(world_pos: Vector2) -> Vector2i:
	var cx := int(floor(world_pos.x / cell_size))
	var cy := int(floor(world_pos.y / cell_size))
	cx = clampi(cx, 0, width - 1)
	cy = clampi(cy, 0, height - 1)
	return Vector2i(cx, cy)


func cell_to_world_center(cell: Vector2i) -> Vector2:
	return Vector2((cell.x + 0.5) * cell_size, (cell.y + 0.5) * cell_size)


func cell_rect(cell: Vector2i) -> Rect2:
	return Rect2(float(cell.x) * cell_size, float(cell.y) * cell_size, cell_size, cell_size)
