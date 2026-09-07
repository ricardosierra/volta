extends GutTest

## TerritoryGrid (ADR-0002, docs/architecture/territory-system.md §2, TASKS.md TERR-001).
## Grid denso de dois PackedByteArray paralelos: consultas O(1), contagem incremental,
## Σ claim_count + neutras + bloqueadas == total sempre — o invariante que sustenta o resto
## da fase (RISK-001/002 morrem ou contaminam o projeto aqui).

var grid: TerritoryGrid


func before_each() -> void:
	grid = TerritoryGrid.new()


func test_setup_starts_all_cells_neutral_with_no_arc() -> void:
	grid.setup(4, 3, [])
	assert_eq(grid.width, 4)
	assert_eq(grid.height, 3)
	assert_eq(grid.cell_count, 12)
	for y in range(3):
		for x in range(4):
			assert_eq(grid.owner_of(x, y), TerritoryGrid.NEUTRAL_OWNER, "célula (%d,%d) deveria nascer neutra" % [x, y])
			assert_eq(grid.arc_owner_of(x, y), TerritoryGrid.NO_ARC)
			assert_false(grid.is_blocked(x, y))


func test_setup_applies_blocked_cells() -> void:
	grid.setup(4, 4, [Vector2i(1, 1), Vector2i(2, 2)])
	assert_true(grid.is_blocked(1, 1))
	assert_true(grid.is_blocked(2, 2))
	assert_false(grid.is_blocked(0, 0))
	assert_eq(grid.owner_of(1, 1), TerritoryGrid.BLOCKED)


func test_cell_index_matches_row_major_layout() -> void:
	grid.setup(5, 5, [])
	assert_eq(grid.cell_index(0, 0), 0)
	assert_eq(grid.cell_index(4, 0), 4)
	assert_eq(grid.cell_index(0, 1), 5)
	assert_eq(grid.cell_index(2, 3), 3 * 5 + 2)


func test_out_of_bounds_query_is_treated_as_blocked() -> void:
	grid.setup(4, 4, [])
	assert_true(grid.is_blocked(-1, 0), "fora do grid conta como barreira (B01)")
	assert_true(grid.is_blocked(4, 0))
	assert_eq(grid.owner_of(-1, -1), TerritoryGrid.BLOCKED)


func test_seed_claim_creates_exact_square_area() -> void:
	grid.setup(10, 10, [])
	grid.seed_claim(0, 5, 5, 3) # centro (5,5), tamanho 3 -> 3x3 = 9 células

	var claimed := 0
	for i in range(grid.cell_count):
		if grid._owner[i] == 0:
			claimed += 1

	assert_eq(claimed, 9)
	assert_eq(grid.claim_cells(0), 9)
	for y in range(4, 7):
		for x in range(4, 7):
			assert_eq(grid.owner_of(x, y), 0, "(%d,%d) deveria pertencer ao seed_claim" % [x, y])


func test_seed_claim_never_overwrites_blocked_cells() -> void:
	grid.setup(5, 5, [Vector2i(2, 2)])
	grid.seed_claim(0, 2, 2, 3)
	assert_true(grid.is_blocked(2, 2), "seed_claim não pode desbloquear uma célula")
	assert_eq(grid.claim_cells(0), 8, "3x3 menos a célula bloqueada no centro")


func test_release_claim_returns_cells_to_neutral_and_zeroes_count() -> void:
	grid.setup(10, 10, [])
	grid.seed_claim(1, 5, 5, 3)
	assert_eq(grid.claim_cells(1), 9)

	grid.release_claim(1)

	assert_eq(grid.claim_cells(1), 0)
	for y in range(4, 7):
		for x in range(4, 7):
			assert_eq(grid.owner_of(x, y), TerritoryGrid.NEUTRAL_OWNER)


func test_reset_preserves_blocked_cells_but_clears_ownership_and_arc() -> void:
	grid.setup(5, 5, [Vector2i(0, 0)])
	grid.seed_claim(0, 3, 3, 1)
	grid.set_owner(1, 1, 0)

	grid.reset()

	assert_true(grid.is_blocked(0, 0), "reset não pode desbloquear geometria da arena")
	assert_eq(grid.owner_of(3, 3), TerritoryGrid.NEUTRAL_OWNER)
	assert_eq(grid.claim_cells(0), 0)


func test_claim_percent_excludes_blocked_cells_from_denominator() -> void:
	# 4x4 = 16 células, 4 bloqueadas (linha y=0) -> 12 jogáveis. 3 reivindicadas -> 25%.
	grid.setup(4, 4, [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0)])
	grid.set_owner(0, 1, 2)
	grid.set_owner(1, 1, 2)
	grid.set_owner(2, 1, 2)

	assert_almost_eq(grid.claim_percent(2), 3.0 / 12.0, 0.0001)


func test_stealing_a_cell_updates_both_owners_count() -> void:
	grid.setup(5, 5, [])
	grid.set_owner(0, 0, 1)
	assert_eq(grid.claim_cells(1), 1)

	grid.set_owner(0, 0, 2) # runner 2 rouba a célula de runner 1

	assert_eq(grid.claim_cells(1), 0)
	assert_eq(grid.claim_cells(2), 1)


func test_cell_ownership_sum_invariant_after_random_writes() -> void:
	# TASKS.md TERR-001 DoD: Σ claim_count + neutras + bloqueadas == total, verificado após
	# 1000 escritas aleatórias — checado por varredura completa, não por fé.
	grid.setup(16, 16, [Vector2i(0, 0), Vector2i(15, 15)])
	seed(1234)

	for i in range(1000):
		var x := randi() % 16
		var y := randi() % 16
		var runner_id := randi() % 6
		grid.set_owner(x, y, runner_id)

	var neutral_and_blocked := 0
	var claimed_total := 0
	for idx in range(grid.cell_count):
		var owner: int = grid._owner[idx]
		if owner == TerritoryGrid.NEUTRAL_OWNER or owner == TerritoryGrid.BLOCKED:
			neutral_and_blocked += 1
		else:
			claimed_total += 1

	var counted_total := 0
	for runner_id in range(6):
		counted_total += grid.claim_cells(runner_id)

	assert_eq(counted_total, claimed_total, "claim_count somado deve bater com varredura completa do _owner")
	assert_eq(claimed_total + neutral_and_blocked, grid.cell_count)


func test_cell_at_delegates_to_configured_grid_space() -> void:
	grid.setup(4, 4, [])
	grid.configure_grid_space(16.0)
	assert_eq(grid.cell_at(Vector2(20.0, 33.0)), Vector2i(1, 2))


func test_cell_at_clamps_positions_outside_the_field() -> void:
	grid.setup(4, 4, [])
	grid.configure_grid_space(16.0)
	assert_eq(grid.cell_at(Vector2(-500.0, -500.0)), Vector2i(0, 0))
	assert_eq(grid.cell_at(Vector2(5000.0, 5000.0)), Vector2i(3, 3))
