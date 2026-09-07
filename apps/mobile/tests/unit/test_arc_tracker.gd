extends GutTest

## ArcTracker (TASKS.md TERR-004): ordem de desenho, comprimento e limpeza do Arc de um
## Runner, com detecção de auto-interseção. Invariante central: toda célula em `_cells` tem
## grid._arc == runner_id, e nenhuma célula com grid._arc == runner_id fica de fora de
## `_cells` — os dois nunca divergem.

var grid: TerritoryGrid
var tracker: ArcTracker


func before_each() -> void:
	grid = TerritoryGrid.new()
	grid.setup(20, 20, [])
	tracker = ArcTracker.new(1, grid)


func test_mark_writes_the_arc_owner_on_the_grid() -> void:
	tracker.mark(Vector2i(2, 2), Vector2i(2, 2))
	assert_eq(grid.arc_owner_of(2, 2), 1)
	assert_eq(tracker.length(), 1)


func test_mark_preserves_draw_order() -> void:
	tracker.mark(Vector2i(0, 0), Vector2i(0, 0))
	tracker.mark(Vector2i(0, 0), Vector2i(3, 0))

	var expected: Array[int] = [
		grid.cell_index(0, 0),
		grid.cell_index(1, 0),
		grid.cell_index(2, 0),
		grid.cell_index(3, 0),
	]
	assert_eq(Array(tracker._cells), Array(expected))


func test_clear_removes_all_arc_cells_from_the_grid() -> void:
	tracker.mark(Vector2i(0, 0), Vector2i(5, 0))
	assert_eq(tracker.length(), 6)

	tracker.clear()

	assert_eq(tracker.length(), 0)
	for x in range(6):
		assert_eq(grid.arc_owner_of(x, 0), TerritoryGrid.NO_ARC)


func test_contains_reports_membership_by_cell_index() -> void:
	tracker.mark(Vector2i(1, 1), Vector2i(1, 1))
	var idx := grid.cell_index(1, 1)
	assert_true(tracker.contains(idx))
	assert_false(tracker.contains(grid.cell_index(9, 9)))


func test_revisiting_the_current_tip_does_not_duplicate_or_signal() -> void:
	var fired := 0
	tracker.self_intersect.connect(func(_id: int, _cell: Vector2i) -> void: fired += 1)

	tracker.mark(Vector2i(4, 4), Vector2i(4, 4))
	tracker.mark(Vector2i(4, 4), Vector2i(4, 4)) # runner parado na mesma célula

	assert_eq(tracker.length(), 1, "revisitar a própria ponta não deveria duplicar")
	assert_eq(fired, 0, "ficar parado não é auto-interseção")


func test_crossing_own_arc_emits_self_intersect_exactly_once() -> void:
	var fired: Array = []
	tracker.self_intersect.connect(func(runner_id: int, cell: Vector2i) -> void: fired.append([runner_id, cell]))

	# Desenha um anel que volta a cruzar a célula inicial (2,2):
	# (2,2) -> (2,5) -> (5,5) -> (5,2) -> (2,2)
	tracker.mark(Vector2i(2, 2), Vector2i(2, 5))
	tracker.mark(Vector2i(2, 5), Vector2i(5, 5))
	tracker.mark(Vector2i(5, 5), Vector2i(5, 2))
	tracker.mark(Vector2i(5, 2), Vector2i(2, 2))

	assert_eq(fired.size(), 1, "cruzar o próprio Arc deveria emitir self_intersect exatamente uma vez")
	assert_eq(fired[0][0], 1)
	assert_eq(fired[0][1], Vector2i(2, 2))


func test_arc_grid_state_never_diverges_from_the_tracked_list() -> void:
	tracker.mark(Vector2i(0, 0), Vector2i(6, 4))
	tracker.mark(Vector2i(6, 4), Vector2i(1, 9))

	var tracked: Dictionary = {}
	for idx in tracker._cells:
		tracked[idx] = true

	var on_grid: Dictionary = {}
	for idx in range(grid.cell_count):
		if grid._arc[idx] == 1:
			on_grid[idx] = true

	assert_eq(tracked.size(), tracker._cells.size(), "_cells não deveria conter índice repetido")
	assert_eq(on_grid.size(), tracked.size(), "toda célula marcada no grid está na lista, e vice-versa")
	for idx in tracked.keys():
		assert_true(on_grid.has(idx))
