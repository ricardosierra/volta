class_name TerritoryGrid
extends RefCounted

## Grid denso de território: dois PackedByteArray paralelos indexados por y*width+x
## (ADR-0002, docs/architecture/territory-system.md §2). Consultas O(1), contagem de
## claim mantida incrementalmente (nunca recontada por varredura no caminho quente).
##
## NEUTRAL_OWNER e BLOCKED são constantes de PROTOCOLO do byte-encoding, não números de
## balanceamento (CLAUDE.md regra 4) — nenhum design vai "rebalancear" o valor 254. A
## escolha de 254/255 em vez do "0 = neutro" genérico do ADR-0002 existe porque runner_id
## já ocupa 0..N-1 nesta base de código (o player nasce com id 0 —
## apps/mobile/src/gameplay/match_director.gd, apps/mobile/src/gameplay/modes/rules/
## time_bonus_rule.gd): usar 0 como sentinela colidiria com um runner real.
const NEUTRAL_OWNER: int = 254
const BLOCKED: int = 255
const NO_ARC: int = 255
const NEIGHBOR_DX: Array[int] = [1, -1, 0, 0]
const NEIGHBOR_DY: Array[int] = [0, 0, 1, -1]
const FRONTIER_SCAN_LIMIT_CELLS: int = 16

var width: int
var height: int
var cell_count: int

var _owner: PackedByteArray
var _arc: PackedByteArray
var _claim_count: PackedInt32Array
var _playable_count: int = 0
var _space: GridSpace
var _arc_cells_by_owner: Dictionary = {}


## Redimensiona os arrays e aplica a geometria bloqueada (obstáculos estáticos do Field —
## ArenaDefinition.blocked_rects já convertidos em células pelo chamador). `blocked` é uma
## lista de coordenadas, não uma máscara byte-a-byte: mais simples de montar a partir da
## arena e mais barato quando poucas células são bloqueadas.
func setup(w: int, h: int, blocked: Array[Vector2i] = []) -> void:
	width = w
	height = h
	cell_count = w * h

	_owner = PackedByteArray()
	_owner.resize(cell_count)
	_owner.fill(NEUTRAL_OWNER)

	_arc = PackedByteArray()
	_arc.resize(cell_count)
	_arc.fill(NO_ARC)

	_claim_count = PackedInt32Array()
	_arc_cells_by_owner.clear()

	for b in blocked:
		if is_valid(b.x, b.y):
			_owner[cell_index(b.x, b.y)] = BLOCKED

	_recompute_playable_count()


## Reinicia dono, arco e contagem de claim para uma nova partida no MESMO grid, preservando
## a geometria bloqueada: ela é estática por arena e só `setup()` a redefine. Sem isso, um
## rematch na mesma arena perderia os obstáculos (bug real encontrado nesta tarefa: a
## implementação anterior fazia `_owner.fill(254)` cego, apagando células bloqueadas).
func reset() -> void:
	for i in range(cell_count):
		if _owner[i] != BLOCKED:
			_owner[i] = NEUTRAL_OWNER
	_arc.fill(NO_ARC)
	_claim_count.fill(0)
	_arc_cells_by_owner.clear()


func is_valid(x: int, y: int) -> bool:
	return x >= 0 and x < width and y >= 0 and y < height


func cell_index(x: int, y: int) -> int:
	return y * width + x


## Fora do grid conta como barreira (B01, docs/architecture/territory-system.md §7): capturar
## contra a parede precisa que a borda externa nunca pareça "neutra" para o flood fill.
func owner_of(x: int, y: int) -> int:
	if is_valid(x, y):
		return _owner[cell_index(x, y)]
	return BLOCKED


func arc_owner_of(x: int, y: int) -> int:
	if is_valid(x, y):
		return _arc[cell_index(x, y)]
	return BLOCKED


func nearest_arc_point(owner_id: int, origin: Vector2, radius: float) -> Vector2:
	if _space == null or radius <= 0.0:
		return Vector2(-1.0, -1.0)

	var nearest := Vector2(-1.0, -1.0)
	var nearest_distance := INF
	var radius_squared := radius * radius
	var arc_cells: Dictionary = _arc_cells_by_owner.get(owner_id, {})
	for raw_idx in arc_cells.keys():
		var idx: int = raw_idx
		var x := idx % width
		var y := idx / width
		if arc_owner_of(x, y) != owner_id:
			arc_cells.erase(raw_idx)
			continue
		var point := _space.cell_to_world_center(Vector2i(x, y))
		var distance := origin.distance_squared_to(point)
		if distance <= radius_squared and distance < nearest_distance:
			nearest_distance = distance
			nearest = point
	return nearest


func arc_length_of(owner_id: int) -> int:
	return (_arc_cells_by_owner.get(owner_id, {}) as Dictionary).size()


## Há célula de Arc de `owner_id` a até `radius` de `origin`? Olha só a vizinhança, então o
## custo não cresce com o comprimento do Arc.
func has_arc_near(owner_id: int, origin: Vector2, radius: float) -> bool:
	var center := cell_at(origin)
	var reach := maxi(1, int(ceil(radius / _space.cell_size)))
	for y in range(maxi(0, center.y - reach), mini(height, center.y + reach + 1)):
		var row := y * width
		for x in range(maxi(0, center.x - reach), mini(width, center.x + reach + 1)):
			if _arc[row + x] == owner_id:
				return true
	return false


## Retorna o ponto jogável mais próximo que encosta no Claim do Runner. A IA usa este
## ponto para sair de casa por uma fronteira real, em vez de repetir um quadrado fixo que
## pode ficar todo dentro do Claim depois de uma captura grande.
func nearest_claim_frontier(owner_id: int, origin: Vector2, radius: float) -> Vector2:
	if _space == null or radius <= 0.0:
		return Vector2(-1.0, -1.0)

	var center := cell_at(origin)
	var radius_cells := mini(maxi(1, int(ceil(radius / _space.cell_size))), FRONTIER_SCAN_LIMIT_CELLS)
	var nearest := Vector2(-1.0, -1.0)
	var nearest_distance := INF
	for y in range(maxi(0, center.y - radius_cells), mini(height, center.y + radius_cells + 1)):
		for x in range(maxi(0, center.x - radius_cells), mini(width, center.x + radius_cells + 1)):
			if not _is_frontier_cell(x, y, owner_id):
				continue
			var point := _space.cell_to_world_center(Vector2i(x, y))
			var distance := origin.distance_squared_to(point)
			if distance < nearest_distance:
				nearest_distance = distance
				nearest = point
	return nearest


func is_blocked(x: int, y: int) -> bool:
	return owner_of(x, y) == BLOCKED


## Ativa a conversão mundo->célula (TERR-002). Precisa ser chamado explicitamente depois de
## setup() com o cell_size vindo de configuração (TerritoryBalance) — nunca com um literal
## embutido aqui, para não hardcodar um número de balanceamento (CLAUDE.md regra 4).
func configure_grid_space(cell_size: float) -> void:
	assert(cell_count > 0, "configure_grid_space() chamado antes de setup()")
	_space = GridSpace.new(cell_size, width, height)


## Delega a GridSpace (DoD da TERR-002: "nenhuma outra classe faz conversão por conta
## própria") — TerritoryGrid nunca reimplementa o floor()/clamp por conta própria.
func cell_at(world_pos: Vector2) -> Vector2i:
	assert(_space != null, "TerritoryGrid.cell_at() chamado antes de configure_grid_space()")
	return _space.world_to_cell(world_pos)


func grid_space() -> GridSpace:
	return _space


func set_owner(x: int, y: int, runner_id: int) -> void:
	if not is_valid(x, y):
		return
	var idx := cell_index(x, y)
	var old := _owner[idx]
	if old == runner_id or old == BLOCKED:
		return

	_ensure_claim_capacity(runner_id)
	if old != NEUTRAL_OWNER and old < _claim_count.size():
		_claim_count[old] -= 1

	_owner[idx] = runner_id
	_claim_count[runner_id] += 1


func seed_claim(runner_id: int, center_x: int, center_y: int, size: int) -> void:
	var half := size / 2
	for y in range(center_y - half, center_y - half + size):
		for x in range(center_x - half, center_x - half + size):
			if is_valid(x, y) and not is_blocked(x, y):
				set_owner(x, y, runner_id)


## Morte do Runner: o Claim inteiro volta a ser neutro. Custo O(mapa) — aceitável porque só
## acontece em morte, não no caminho quente por tick (T6, docs/architecture/territory-
## system.md §1).
func release_claim(runner_id: int) -> void:
	for i in range(cell_count):
		if _owner[i] == runner_id:
			_owner[i] = NEUTRAL_OWNER
	_ensure_claim_capacity(runner_id)
	_claim_count[runner_id] = 0


## Devolve uma célula ao neutro, mantendo a contagem do dono.
func release_cell(index: int) -> void:
	var old := _owner[index]
	if old == NEUTRAL_OWNER or old == BLOCKED:
		return
	_owner[index] = NEUTRAL_OWNER
	_claim_count[old] -= 1


func claim_cells(runner_id: int) -> int:
	if runner_id < 0 or runner_id >= _claim_count.size():
		return 0
	return _claim_count[runner_id]


## Percentual sobre células JOGÁVEIS (total - bloqueadas), nunca sobre o mapa inteiro
## (TASKS.md TERR-001 passo 5). _playable_count é calculado uma vez em setup(): O(1) aqui,
## em vez de recontar bloqueadas a cada chamada (chamado por runner, por tick, em
## check_end_conditions — precisa ser barato).
func claim_percent(runner_id: int) -> float:
	if _playable_count <= 0:
		return 0.0
	return float(claim_cells(runner_id)) / float(_playable_count)


func playable_cells() -> int:
	return _playable_count


func owner_snapshot() -> PackedByteArray:
	return _owner.duplicate()


func arc_snapshot() -> PackedByteArray:
	return _arc.duplicate()


func register_arc_cell(owner_id: int, cell_index_value: int) -> void:
	if not _arc_cells_by_owner.has(owner_id):
		_arc_cells_by_owner[owner_id] = {}
	var cells: Dictionary = _arc_cells_by_owner[owner_id]
	cells[cell_index_value] = true


func unregister_arc_cell(owner_id: int, cell_index_value: int) -> void:
	var cells: Dictionary = _arc_cells_by_owner.get(owner_id, {})
	cells.erase(cell_index_value)


func _ensure_claim_capacity(runner_id: int) -> void:
	if runner_id >= _claim_count.size():
		_claim_count.resize(runner_id + 1)


func _recompute_playable_count() -> void:
	var playable := 0
	for i in range(cell_count):
		if _owner[i] != BLOCKED:
			playable += 1
	_playable_count = playable


func _is_frontier_cell(x: int, y: int, owner_id: int) -> bool:
	if not is_valid(x, y) or is_blocked(x, y) or owner_of(x, y) == owner_id:
		return false
	for i in range(4):
		if owner_of(x + NEIGHBOR_DX[i], y + NEIGHBOR_DY[i]) == owner_id:
			return true
	return false
