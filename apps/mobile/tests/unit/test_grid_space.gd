extends GutTest

## GridSpace: única ponte mundo<->célula do projeto (TASKS.md TERR-002). Arredondamento
## explícito por floor() e clamp aos limites do grid — sem depender de comportamento
## implícito de conversão float->int (fonte clássica do bug "capturou uma célula a mais").

var space: GridSpace


func before_each() -> void:
	space = GridSpace.new(16.0, 4, 4) # grid 4x4, célula de 16 unidades -> Field 64x64


func test_world_to_cell_maps_origin_to_cell_zero() -> void:
	assert_eq(space.world_to_cell(Vector2(0.0, 0.0)), Vector2i(0, 0))


func test_world_to_cell_uses_floor_at_exact_cell_boundary() -> void:
	# x=16.0 é o INÍCIO da célula 1, não o fim da célula 0 (floor(16.0/16.0) == 1).
	assert_eq(space.world_to_cell(Vector2(16.0, 0.0)), Vector2i(1, 0))
	# 15.999... ainda pertence à célula 0.
	assert_eq(space.world_to_cell(Vector2(15.999, 0.0)), Vector2i(0, 0))


func test_world_to_cell_maps_all_four_field_corners() -> void:
	assert_eq(space.world_to_cell(Vector2(0.0, 0.0)), Vector2i(0, 0), "canto superior esquerdo")
	assert_eq(space.world_to_cell(Vector2(63.9, 0.0)), Vector2i(3, 0), "canto superior direito")
	assert_eq(space.world_to_cell(Vector2(0.0, 63.9)), Vector2i(0, 3), "canto inferior esquerdo")
	assert_eq(space.world_to_cell(Vector2(63.9, 63.9)), Vector2i(3, 3), "canto inferior direito")


func test_world_to_cell_clamps_positions_outside_the_field() -> void:
	assert_eq(space.world_to_cell(Vector2(-100.0, -100.0)), Vector2i(0, 0))
	assert_eq(space.world_to_cell(Vector2(10000.0, 10000.0)), Vector2i(3, 3))


func test_world_to_cell_handles_negative_positions_near_the_boundary() -> void:
	# -0.001 já é a célula -1 antes do clamp; depois do clamp, vira a borda 0.
	assert_eq(space.world_to_cell(Vector2(-0.001, 0.0)), Vector2i(0, 0))


func test_cell_to_world_center_returns_the_middle_of_the_cell() -> void:
	assert_eq(space.cell_to_world_center(Vector2i(0, 0)), Vector2(8.0, 8.0))
	assert_eq(space.cell_to_world_center(Vector2i(2, 1)), Vector2(40.0, 24.0))


func test_cell_rect_matches_cell_size_and_position() -> void:
	var r := space.cell_rect(Vector2i(1, 2))
	assert_eq(r.position, Vector2(16.0, 32.0))
	assert_eq(r.size, Vector2(16.0, 16.0))


func test_round_trip_through_cell_center_stays_in_the_same_cell() -> void:
	for y in range(4):
		for x in range(4):
			var cell := Vector2i(x, y)
			var center := space.cell_to_world_center(cell)
			assert_eq(space.world_to_cell(center), cell, "ida e volta pelo centro da célula (%d,%d)" % [x, y])
