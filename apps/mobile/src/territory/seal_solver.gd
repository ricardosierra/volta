class_name SealSolver
extends RefCounted

## Vizinhança 4-conectada, na ordem direita/esquerda/baixo/cima. Constante de módulo em vez
## de `Array` montado dentro do laço: `solve()` roda por Seal, e alocar dois arrays por
## chamada é justamente o que o TERR-006 passo 5 manda evitar.
const NEIGHBOR_DX: Array[int] = [1, -1, 0, 0]
const NEIGHBOR_DY: Array[int] = [0, 0, 1, -1]

## Pure function to solve the seal logic via exterior flood-fill.
static func solve(runner_id: int, grid: TerritoryGrid, arc_tracker: ArcTracker) -> SealResult:
	var result := SealResult.new()
	result.runner_id = runner_id

	if arc_tracker.length() == 0:
		return result

	var bbox := _compute_bounding_box(arc_tracker, grid)
	result.bounding_box = bbox

	# A célula tem um só marcador de Arc: um rival que atravessa um Arc protegido (Arc Guard,
	# Bulwark) escreve por cima. A lista do tracker é que diz por onde o Arc passou; sem ela o
	# flood fill vazaria pelo furo e a volta fechada não capturaria nada.
	var own_arc: Dictionary = {}
	for idx in arc_tracker._cells:
		own_arc[idx] = true

	var visited := _flood_fill_exterior(bbox, grid, runner_id, own_arc)
	_collect_captured_cells(bbox, grid, runner_id, own_arc, visited, result)

	_append_arc_cells(arc_tracker, grid, runner_id, result)

	return result


## As células do próprio Arc entram na captura (viram Claim, R4.3) e, se o Arc foi desenhado
## POR CIMA do Claim de um inimigo, a mudança de dono precisa ser contabilizada como roubo —
## `_collect_captured_cells` não as vê, porque lá elas são barreira.
##
## Sem isto o `stolen_from_owners` fica menor que o número de células que o inimigo perde de
## fato, e o `SealApplier` deixa de disparar `squeezed` (R4.6) num Squeeze legítimo: o
## inimigo é zerado em silêncio.
static func _append_arc_cells(arc_tracker: ArcTracker, grid: TerritoryGrid, runner_id: int, result: SealResult) -> void:
	for idx in arc_tracker._cells:
		result.captured_cells.append(idx)

		var previous_owner: int = grid._owner[idx]
		if previous_owner == TerritoryGrid.NEUTRAL_OWNER or previous_owner == TerritoryGrid.BLOCKED:
			continue
		if previous_owner == runner_id:
			continue

		if not result.stolen_from_owners.has(previous_owner):
			result.stolen_from_owners[previous_owner] = 0
		result.stolen_from_owners[previous_owner] += 1


## Região de busca do Seal: **união da bbox do Arc com a bbox da porção de Claim próprio
## adjacente ao Arc**, expandida em 1 célula e cortada pelo Field
## (docs/architecture/territory-system.md §4 e caso B13).
##
## A união com o Claim adjacente é o que trata o Claim côncavo: quando o Claim abraça uma
## área maior que a bbox do Arc, o contorno real é Claim + Arc, e uma busca limitada à bbox
## do Arc começaria o flood fill de dentro da região cercada. Sem a união, o caso B13 depende
## de sorte geométrica.
static func _compute_bounding_box(arc_tracker: ArcTracker, grid: TerritoryGrid) -> Rect2i:
	var min_x: int = grid.width
	var max_x: int = 0
	var min_y: int = grid.height
	var max_y: int = 0

	var runner_id: int = arc_tracker.runner_id

	for idx in arc_tracker._cells:
		var x: int = idx % grid.width
		var y: int = idx / grid.width
		if x < min_x: min_x = x
		if x > max_x: max_x = x
		if y < min_y: min_y = y
		if y > max_y: max_y = y

		# Porção de Claim adjacente: as células do próprio Claim encostadas neste ponto do
		# Arc entram na região de busca. É por onde o contorno continua quando quem fecha a
		# volta é o Claim, não o Arc.
		for i in range(4):
			var nx: int = x + NEIGHBOR_DX[i]
			var ny: int = y + NEIGHBOR_DY[i]
			if not grid.is_valid(nx, ny):
				continue
			if grid.owner_of(nx, ny) != runner_id:
				continue
			if nx < min_x: min_x = nx
			if nx > max_x: max_x = nx
			if ny < min_y: min_y = ny
			if ny > max_y: max_y = ny

	min_x = maxi(0, min_x - 1)
	max_x = mini(grid.width - 1, max_x + 1)
	min_y = maxi(0, min_y - 1)
	max_y = mini(grid.height - 1, max_y + 1)

	return Rect2i(min_x, min_y, max_x - min_x + 1, max_y - min_y + 1)


## Flood fill a partir da borda da bounding box, marcando como "visitado" (exterior) tudo
## que não é claim nem arc do runner_id. O que sobra não-visitado é a região fechada.
static func _flood_fill_exterior(bbox: Rect2i, grid: TerritoryGrid, runner_id: int, own_arc: Dictionary) -> PackedByteArray:
	var min_x: int = bbox.position.x
	var min_y: int = bbox.position.y
	var max_x: int = bbox.position.x + bbox.size.x - 1
	var max_y: int = bbox.position.y + bbox.size.y - 1
	var bbox_w: int = bbox.size.x

	var visited := PackedByteArray()
	visited.resize(bbox.size.x * bbox.size.y)
	visited.fill(0)

	var queue := PackedInt32Array()

	for x in range(min_x, max_x + 1):
		_enqueue_if_exterior(x, min_y, min_x, min_y, bbox_w, grid, runner_id, own_arc, queue, visited)
		_enqueue_if_exterior(x, max_y, min_x, min_y, bbox_w, grid, runner_id, own_arc, queue, visited)

	for y in range(min_y + 1, max_y):
		_enqueue_if_exterior(min_x, y, min_x, min_y, bbox_w, grid, runner_id, own_arc, queue, visited)
		_enqueue_if_exterior(max_x, y, min_x, min_y, bbox_w, grid, runner_id, own_arc, queue, visited)

	var q_idx: int = 0
	while q_idx < queue.size():
		var pt_idx: int = queue[q_idx]
		q_idx += 1

		var lx: int = pt_idx % bbox_w
		var ly: int = pt_idx / bbox_w
		var gx: int = min_x + lx
		var gy: int = min_y + ly

		for i in range(4):
			var nx: int = gx + NEIGHBOR_DX[i]
			var ny: int = gy + NEIGHBOR_DY[i]

			if nx >= min_x and nx <= max_x and ny >= min_y and ny <= max_y:
				_enqueue_if_exterior(nx, ny, min_x, min_y, bbox_w, grid, runner_id, own_arc, queue, visited)

	return visited


## As células não visitadas pelo flood fill exterior (e que não são barreira) foram
## fechadas pelo Seal: entram em captured_cells, e quem era dono/arco alheio entra em
## stolen_from_owners/swallowed_arcs.
static func _collect_captured_cells(bbox: Rect2i, grid: TerritoryGrid, runner_id: int, own_arc: Dictionary, visited: PackedByteArray, result: SealResult) -> void:
	var min_x: int = bbox.position.x
	var min_y: int = bbox.position.y
	var max_x: int = bbox.position.x + bbox.size.x - 1
	var max_y: int = bbox.position.y + bbox.size.y - 1
	var bbox_w: int = bbox.size.x

	for y in range(min_y, max_y + 1):
		for x in range(min_x, max_x + 1):
			var lx: int = x - min_x
			var ly: int = y - min_y
			var local_idx: int = ly * bbox_w + lx

			if visited[local_idx] == 0:
				var global_idx: int = grid.cell_index(x, y)
				var is_our_claim: bool = grid._owner[global_idx] == runner_id
				var is_our_arc: bool = own_arc.has(global_idx)
				var is_blocked: bool = grid.is_blocked(x, y)

				if not is_our_claim and not is_our_arc and not is_blocked:
					result.captured_cells.append(global_idx)

					var owner: int = grid._owner[global_idx]
					if owner != 254 and owner != 255:
						if not result.stolen_from_owners.has(owner):
							result.stolen_from_owners[owner] = 0
						result.stolen_from_owners[owner] += 1

					var arc_owner: int = grid._arc[global_idx]
					if arc_owner != 255 and arc_owner != runner_id:
						if not result.swallowed_arcs.has(arc_owner):
							result.swallowed_arcs.append(arc_owner)


static func _enqueue_if_exterior(gx: int, gy: int, min_x: int, min_y: int, bbox_w: int, grid: TerritoryGrid, runner_id: int, own_arc: Dictionary, queue: PackedInt32Array, visited: PackedByteArray) -> void:
	var lx: int = gx - min_x
	var ly: int = gy - min_y
	var local_idx: int = ly * bbox_w + lx

	if visited[local_idx] == 1:
		return

	var global_idx: int = grid.cell_index(gx, gy)
	var is_our_claim: bool = grid._owner[global_idx] == runner_id
	var is_our_arc: bool = own_arc.has(global_idx)

	if not is_our_claim and not is_our_arc:
		visited[local_idx] = 1
		queue.append(local_idx)
