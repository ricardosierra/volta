extends GutTest

## O planejador de voltas dos bots só lê a grade e devolve pontos.

var _grid: TerritoryGrid
var _planner: ExcursionPlanner


func before_each() -> void:
	_grid = TerritoryGrid.new()
	_grid.setup(60, 60)
	_grid.configure_grid_space(16.0)
	_grid.seed_claim(1, 30, 30, 7)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	_planner = ExcursionPlanner.new(rng)


func test_plan_leaves_the_claim_and_stays_inside_the_field() -> void:
	var plan := _planner.plan(_grid, 1, Vector2(30.5, 30.5), 8.0, 10.0, 0.5, 1.0, PackedVector2Array())
	assert_eq(plan.size(), 2)
	for point in plan:
		assert_ne(_grid.owner_of(int(point.x), int(point.y)), 1, "o contorno passa fora do Claim")
		assert_true(_grid.is_valid(int(point.x), int(point.y)))


func test_nearest_home_points_into_the_claim() -> void:
	var home := _planner.nearest_home(_grid, 1, Vector2(45.5, 30.5), 40)
	assert_eq(_grid.owner_of(int(home.x), int(home.y)), 1)


func test_nearest_home_does_not_cross_the_own_arc() -> void:
	for y in range(20, 42):
		_grid._arc[_grid.cell_index(38, y)] = 1
	var home := _planner.nearest_home(_grid, 1, Vector2(45.5, 30.5), 14)
	assert_eq(home, Vector2(-1.0, -1.0), "o Arc fecha o caminho mais curto")


func test_same_seed_gives_the_same_plan() -> void:
	var again := RandomNumberGenerator.new()
	again.seed = 5
	var other := ExcursionPlanner.new(again)
	var a := _planner.plan(_grid, 1, Vector2(30.5, 30.5), 8.0, 10.0, 0.5, 1.0, PackedVector2Array())
	var b := other.plan(_grid, 1, Vector2(30.5, 30.5), 8.0, 10.0, 0.5, 1.0, PackedVector2Array())
	assert_eq(a, b, "R8.5: determinístico")
