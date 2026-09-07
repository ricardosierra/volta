extends GutTest

## ArcRasterizer: supercover 4-conectado (docs/architecture/territory-system.md §3,
## TASKS.md TERR-003 ⚠️ RISK-002). Sem 4-conectividade garantida o flood fill do Seal vaza
## pela diagonal e captura o mapa inteiro — o teste de propriedade abaixo é a primeira
## defesa contra isso, antes de qualquer SealSolver existir (TASKS.md README: "a
## rasterização do Arc vem antes do solver").

func _assert_four_connected_path(path: Array[Vector2i], p0: Vector2i, p1: Vector2i, context: String) -> void:
	assert_true(path.size() > 0, "%s: caminho vazio" % context)
	assert_eq(path[0], p0, "%s: primeira célula deveria ser a origem" % context)
	assert_eq(path[path.size() - 1], p1, "%s: última célula deveria ser o destino" % context)

	var seen: Dictionary = {}
	for i in range(path.size()):
		var cell: Vector2i = path[i]
		assert_false(seen.has(cell), "%s: célula duplicada em %s" % [context, cell])
		seen[cell] = true

		if i > 0:
			var prev: Vector2i = path[i - 1]
			var manhattan: int = absi(cell.x - prev.x) + absi(cell.y - prev.y)
			assert_eq(manhattan, 1, "%s: passo %s -> %s não é 4-conectado" % [context, prev, cell])


func test_property_10000_random_paths_are_always_four_connected() -> void:
	seed(20260824)
	for i in range(10000):
		var p0 := Vector2i(randi_range(-64, 64), randi_range(-64, 64))
		var p1 := Vector2i(randi_range(-64, 64), randi_range(-64, 64))
		var path := ArcRasterizer.supercover_line(p0, p1)
		_assert_four_connected_path(path, p0, p1, "caso aleatório #%d (%s -> %s)" % [i, p0, p1])


func test_horizontal_line() -> void:
	var path := ArcRasterizer.supercover_line(Vector2i(0, 5), Vector2i(6, 5))
	_assert_four_connected_path(path, Vector2i(0, 5), Vector2i(6, 5), "horizontal")
	assert_eq(path.size(), 7, "linha horizontal não deveria inserir célula extra")


func test_vertical_line() -> void:
	var path := ArcRasterizer.supercover_line(Vector2i(3, 0), Vector2i(3, 8))
	_assert_four_connected_path(path, Vector2i(3, 0), Vector2i(3, 8), "vertical")
	assert_eq(path.size(), 9, "linha vertical não deveria inserir célula extra")


func test_exact_45_degree_diagonal() -> void:
	var path := ArcRasterizer.supercover_line(Vector2i(0, 0), Vector2i(4, 4))
	_assert_four_connected_path(path, Vector2i(0, 0), Vector2i(4, 4), "diagonal 45")
	assert_eq(path.size(), 9, "diagonal 45 de 4 passos vira uma escada de 9 células 4-conectadas")


func test_almost_diagonal_line() -> void:
	var path := ArcRasterizer.supercover_line(Vector2i(0, 0), Vector2i(9, 7))
	_assert_four_connected_path(path, Vector2i(0, 0), Vector2i(9, 7), "quase-diagonal")


func test_twenty_cell_jump() -> void:
	# Overdrive / hitch de frame: o Runner pula muitas células num único tick.
	var path := ArcRasterizer.supercover_line(Vector2i(0, 0), Vector2i(20, 3))
	_assert_four_connected_path(path, Vector2i(0, 0), Vector2i(20, 3), "salto de 20 células")


func test_same_cell_returns_single_point() -> void:
	var path := ArcRasterizer.supercover_line(Vector2i(5, 5), Vector2i(5, 5))
	assert_eq(path, [Vector2i(5, 5)] as Array[Vector2i])


func test_reverse_direction_is_also_four_connected() -> void:
	var backward := ArcRasterizer.supercover_line(Vector2i(5, 3), Vector2i(0, 0))
	_assert_four_connected_path(backward, Vector2i(5, 3), Vector2i(0, 0), "direção invertida")
